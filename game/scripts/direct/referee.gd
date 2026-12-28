extends RefCounted
## Remote participants submit intent. The host resolves reach, visibility,
## time, character motion, consequences and the shared result.
const Room = preload("res://scripts/direct/room.gd")
const Hunter = preload("res://scripts/hunter.gd")
const Hazards = preload("res://scripts/hazard_array.gd")
const Kit = preload("res://scripts/field_kit.gd")
const TOOLS_HELD := ["light_align","strings_cut"]
const LEASE := 0.6
const FRESH := 0.29
const PRESS := 1
const CROUCH := 2
const GUARD := 4
const SUCCESS := "ok"
const DENY := "Unavailable."
const MISS := "No valid target in reach."
const LOCKED := "Wait for the trial to open."
const LOST := "That action has expired."
var game
var room: Room
var actions := {}
var leases := {}
var echo_slot := Room.ABSENT
var echo_started := 0.0
var attempt := 0
var serial := 0
var signals := {}
var signal_at := {}
var kits := {}


func configure(host, seats: Room) -> void:
	game = host
	room = seats
	game.trial_world.third.remote_hold = _station_work
	for slot in room.seats:
		if room.online(slot):
			connect_seat(slot)


func connect_seat(slot: int) -> void:
	if not room.online(slot) or slot==0:
		return
	actions[slot] = {"last":-1.0,"stick":Vector2.ZERO,"buttons":0,"aim":Vector2.ZERO}
	if slot==Room.EYE:
		game.tracking.clear()
		game.eye_yaw = game.eye_camera.rotation.y
		game.eye_pitch = game.eye_camera.rotation.x
		actions[slot].aim = Vector2(game.eye_yaw,game.eye_pitch)
		return
	var actor: EyesSurvivor = game.actors[slot]
	game.trial_world.cancel_actor(actor)
	actor.remote = true
	if not kits.has(slot):
		var gear := Kit.new()
		game.kit.add_child(gear)
		gear.configure(game,actor)
		kits[slot] = gear
	actor.can_crawl = true
	actor.bot_crouch = false
	actor.bot_sprint = false
	actor.bot_jump = false
	actor.remote_move = Vector2.ZERO
	actor.move_target = actor.global_position
	game.squad_world.interrupt_actor(actor)
	var bot: Dictionary = game.bots[slot-1]
	bot.task = "partner"
	bot.think = 0.0
	bot.repath = 0.0
	bot.action_time = 0.0
	bot.mote = -1
	bot.hiding = 0.0


func disconnect_seat(slot: int) -> void:
	if not actions.has(slot):
		return
	actions.erase(slot)
	if slot==Room.EYE:
		game.tracking.clear()
		game.ai_decision_left = 1.0
		return
	if echo_slot==slot:
		_end_echo()
	_cancel(slot)
	var actor: EyesSurvivor = game.actors[slot]
	# Keep the body and its wounds. Release the objective for any teammate
	# before the AI can receive a new assignment.
	if game.director.is_live():
		game.trial_world.release(actor)
		game.director.trial_set.cards.held.erase(actor.get_instance_id())
		game.trial_world.third.examined.erase(actor.get_instance_id())
		game.trial_world.third.keeper.readers.erase(actor.get_instance_id())
	actor.remote = false
	kits[slot].cancel()
	kits[slot].beam.hide()
	actor.remote_move = Vector2.ZERO
	actor.can_crawl = false
	actor.guarding = false
	actor.bot_jump = false
	actor.bot_crouch = false
	actor.bot_sprint = false
	actor.move_target = actor.global_position
	game.bots[slot-1].think = 0.0
	game.bots[slot-1].repath = 0.0


func navigate(peer: int, epoch: int, seq: int, stick: Vector2, aim: Vector2, buttons: int, socket: int, now: float, held := 0) -> bool:
	var slot := room.slot_of(peer)
	if not actions.has(slot) or not stick.is_finite() or not aim.is_finite() or stick.length_squared()>1.001:
		return false
	if held<0 or buttons<0 or buttons>7 or absf(aim.x)>PI+0.001 or absf(aim.y)>1.401:
		return false
	if slot==Room.EYE and (held!=0 or socket!=game.director.eye_socket or buttons!=0 or not stick.is_zero_approx()):
		return false
	if not room.validate(peer,epoch,"move",seq,now):
		return false
	var state: Dictionary = actions[slot]
	# Bound each turn against elapsed host time. A delayed or dropped aim
	# sample cannot increase the per-second turning budget indefinitely.
	var age := clampf(now-state.last,0.0,0.25)
	var prior: Vector2 = state.aim
	var turn := Vector2(angle_difference(prior.x,aim.x),aim.y-prior.y)
	if slot==Room.EYE or state.last>=0:
		turn = turn.limit_length(15.0*age)
		aim = prior+turn
	aim.x = wrapf(aim.x,-PI,PI)
	aim.y = clampf(aim.y,-1.4 if slot==Room.EYE else -1.35,0.35 if slot==Room.EYE else 1.35)
	state.last = now
	state.aim = aim
	if slot==Room.EYE:
		game.eye_yaw = aim.x
		game.eye_pitch = aim.y
		game._update_eye_rotation()
	else:
		var actor: EyesSurvivor = game.actors[slot]
		if not actor.eliminated and slot!=echo_slot:
			actor.rotation.y = aim.x
			actor.pitch = aim.y
			actor.head.rotation.x = actor.pitch
			state.stick = stick.limit_length(1.0)
			state.buttons = buttons
			if held>0:
				_renew(slot,held,now)
	return true


func prepare(now: float) -> void:
	for slot in actions:
		if slot==Room.EYE:
			continue
		var actor: EyesSurvivor = game.actors[slot]
		var input: Dictionary = actions[slot]
		var valid: bool = now-input.last<FRESH and not actor.eliminated and slot!=echo_slot
		actor.remote_move = input.stick if valid else Vector2.ZERO
		var buttons: int = input.buttons if valid and not actor.downed else 0
		actor.bot_sprint = bool(buttons&PRESS)
		actor.bot_crouch = bool(buttons&CROUCH)
		actor.guarding = bool(buttons&GUARD) and actor.carrying<0 and not game.trial_world.has_cargo(actor) and not actor.aiding and game.director.is_live()
		if actor.downed or actor.eliminated or actor.guarding:
			_cancel(slot)
	if echo_slot!=Room.ABSENT:
		var actor: EyesSurvivor = game.actors[echo_slot]
		if not _echo_legal(actor) or now-echo_started>32.0:
			_end_echo()
	for id in signals.keys():
		if signals[id].until<=now:
			if signals[id].has("label"):
				signals[id].label.queue_free()
			signals.erase(id)


func step_kits(delta: float) -> void:
	for slot in kits:
		var gear: Kit = kits[slot]
		if slot==echo_slot:
			gear.cancel()
			gear.beam.hide()
		gear.step(delta)


func bank() -> void:
	for gear in kits.values():
		gear.bank()


func _equip(slot: int, action: String, arg: int, now: float) -> String:
	var gear: Kit = kits[slot]
	var actor := gear.actor
	gear.feedback = ""
	match action:
		"lamp":
			var before := gear.beam.visible
			gear.toggle_lamp()
			if gear.beam.visible!=before:
				return SUCCESS
		"swap":
			if not leases.has(slot) and gear.change_tool():
				return SUCCESS
		"dress":
			if not game.director.is_live() or actor.guarding or actor.aiding or leases.has(slot):
				return DENY
			if gear._start_dressing():
				return _hold(slot,"dress",now)
		"tool":
			# The supplied tool ID guards against a delayed rack request.
			# Ballistic origin and velocity come from the server's own camera.
			if not game.director.is_live() or leases.has(slot) or Kit.TOOLS.keys().find(gear.utility)!=arg:
				return DENY
			if gear._utility():
				if gear.thrower.aiming and not gear.thrower.release():
					return DENY
				return SUCCESS
	return gear.feedback if not gear.feedback.is_empty() else DENY


func command(peer: int, epoch: int, seq: int, action: String, arg: int, serial_id: int, now: float) -> String:
	var slot := room.slot_of(peer)
	if not actions.has(slot) or action not in Room.ACTIONS or arg<0 or arg>7 or serial_id<0 or serial_id>0x7fffffff:
		return DENY
	if not room.validate(peer,epoch,"socket" if action=="socket" else "act",seq,now):
		return LOST
	if game.director.phase=="ended" or game.get_tree().paused:
		return DENY
	if slot==Room.EYE:
		return _eye(action,arg)
	var actor: EyesSurvivor = game.actors[slot]
	if action=="stop":
		_cancel(slot)
		return SUCCESS
	if actor.eliminated:
		return DENY
	if action=="signal":
		return _ping(slot,actor,arg,now)
	if actor.downed:
		return DENY
	if slot==echo_slot:
		return _answer(actor,action,arg,serial_id,now)
	if action in ["lamp","swap","dress","tool"]:
		return _equip(slot,action,arg,now)
	if action=="jump":
		actor.bot_jump = true
		return SUCCESS
	if not game.director.is_live():
		return LOCKED
	if action=="ability":
		return SUCCESS if game.squad_world.try_ability(actor) else DENY
	if action=="drop" and (actor.carrying>=0 or game.trial_world.has_cargo(actor)):
		_cancel(slot)
		game.trial_world.release(actor)
		game.soundscape.play("drop")
		return SUCCESS
	if action in ["reverse","reset_trial"] and not actor.guarding:
		_cancel(slot)
		return SUCCESS if game.trial_world.interact(actor,-1 if action=="reverse" else 1,action=="reset_trial") else MISS
	if action=="use" and not actor.guarding:
		return _interact(slot,actor,now)
	return DENY


func _eye(action: String, arg: int) -> String:
	var director: TrialDirector = game.director
	if action=="cycle":
		game.summon_kind = (game.summon_kind+1)%Hunter.KINDS.size()
		return SUCCESS
	if not director.is_live():
		return LOCKED
	if action=="socket" and arg<4:
		if not game._set_socket(arg):
			return DENY
		actions[Room.EYE].aim = Vector2(game.eye_yaw,game.eye_pitch)
		return SUCCESS
	if game.socket_warning_left>0.0 or arg!=director.eye_socket:
		return "Check the active socket."
	match action:
		"plate":
			var index: int = game._aimed_trap()
			if index>=0 and game._activate_trap(index):
				return SUCCESS
		"mechanism":
			var index: int = game._aimed_trap()
			if index>=0 and game.hazards.cycle(index,false):
				return SUCCESS
		"focus":
			var target: EyesSurvivor = game._aimed_actor()
			if target!=null and game._mark(target):
				return SUCCESS
		"summon","witness","blackout":
			var hit: Dictionary = game._aimed_floor()
			if hit.is_empty():
				return MISS
			if action=="summon":
				return SUCCESS if game._summon(hit.position) else DENY
			if game.powers!=null and game.powers.issue(action,hit.position):
				return SUCCESS
	return DENY



func _ping(slot: int, actor: EyesSurvivor, arg: int, now: float) -> String:
	if arg>=Kit.PINGS.size() or float(signal_at.get(slot,0.0))>now:
		return DENY
	var kind: String = "Need help" if actor.downed else Kit.PINGS[arg]
	var at := actor.target_point()
	if kind in ["Danger","Objective","Item"]:
		var to := at-actor.head.global_basis.z*19.0
		var query := PhysicsRayQueryParameters3D.create(at,to,1)
		var hit := actor.get_world_3d().direct_space_state.intersect_ray(query)
		at = at.lerp(to,0.28) if hit.is_empty() else hit.position+hit.normal*0.1
	var flag: Label3D = game.arena.inscription(kind.to_upper(),at+Vector3.UP*0.28,Color("eed4a5"),22,game.kit)
	flag.fixed_size = true
	flag.pixel_size = 0.00155
	signals[slot] = {"point":at,"index":Kit.PINGS.find(kind),"until":now+4.0,"label":flag}
	signal_at[slot] = now+6.0
	game.ui.toast(actor.display_name+"   /   "+kind,2.1)
	if not game.controls.options.mute_signals:
		game.soundscape.play_at("echo",at,1.3,-16)
	return SUCCESS


func _near(actor: EyesSurvivor, point: Vector3, reach: float) -> bool:
	return game.trial_world._within(actor,point,reach)


func _interact(slot: int, actor: EyesSurvivor, now: float) -> String:
	_cancel(slot)
	var subject: EyesSurvivor = game.squad_world.nearby_downed(actor)
	if subject!=null:
		# Two peers can arrive before the next physics step. Reserve here
		# and accrue zero time until eligibility is checked again by work().
		if not game.squad_world.reserve_rescue(actor,subject):
			return DENY
		return _hold(slot,"rescue",now,game.actors.find(subject))
	for shadow in game.shadows:
		if shadow.node.cut(actor):
			return SUCCESS
	if game.director.phase=="escape" and _near(actor,EyesArena.EXIT_POSITION,3.2):
		return _hold(slot,"exit",now)
	# No world position or relic index comes from the network. The host
	# resolves the same nearest visible handle as a local survivor.
	var option: Dictionary = game.trial_world.nearest(actor)
	if option.get("kind") in TOOLS_HELD:
		var t: ThirdTrials = game.director.trial_set.third
		var id := actor.get_instance_id()
		if option.kind=="strings_cut" and (t.strings_cooldown>ThirdTrials.EPSILON or t.must_release(id)):
			return LOCKED
		if option.kind=="light_align" and (t.charge_for(id)<=ThirdTrials.EPSILON or t.carried_cell(id)!=option.index):
			return option.title
		return _hold(slot,option.kind,now,option.index)
	if not option.is_empty() and game.trial_world.interact(actor):
		return SUCCESS
	if actor.carrying>=0 and _near(actor,EyesArena.STATIONS.silent,3.0):
		return SUCCESS if game._deliver(actor) else DENY
	if actor.carrying<0 and game.director.trial_for_slot("silent")=="silent" and not game.director.seals.silent:
		for i in 3:
			if game._pickup(actor,i):
				return SUCCESS
	var lever: int = game.Relay.lever_at(game,actor) if game.director.trial_for_slot("relay")=="relay" else -1
	if lever>=0:
		return SUCCESS if game.director.pull(lever) else game.Relay.prompt(game.director,lever)
	if game.director.trial_for_slot("relay")=="relay" and not game.director.seals.relay and _near(actor,EyesArena.STATIONS.relay,3.0) and actor.wheel_break<=0.:
		return _hold(slot,"relay",now)
	if _echo_legal(actor) and echo_slot==Room.ABSENT:
		echo_slot = slot
		_restart_echo(now)
		return SUCCESS
	return MISS


func _echo_legal(actor: EyesSurvivor) -> bool:
	return game.director.trial_for_slot("echoes")=="echoes" and not game.echo_open and not game.director.seals.echoes and game.director.phase=="hunt" and (
		not actor.eliminated and not actor.downed and _near(actor,EyesArena.STATIONS.echoes,3.0))


func _restart_echo(now: float) -> void:
	attempt += 1
	echo_started = now
	game.recital.begin(now)
	actions[echo_slot].stick = Vector2.ZERO
	actions[echo_slot].buttons = 0


func _end_echo() -> void:
	game.recital.stop()
	echo_slot = Room.ABSENT


func _answer(actor: EyesSurvivor, action: String, arg: int, id: int, now: float) -> String:
	if action=="leave":
		_end_echo()
		return SUCCESS
	if id!=attempt or not _echo_legal(actor):
		return LOST
	if action=="repeat":
		_restart_echo(now)
		return SUCCESS
	if action!="echo" or arg not in range(4) or now-echo_started+1e-8<game.recital.duration():
		return DENY
	var correct: bool = game.director.input_echo(arg)
	if game.director.seals.echoes:
		_end_echo()
	if not correct:
		actor.gaze = minf(90.0,actor.gaze+18.0)
		return "Wrong symbol. Repeat or start again."
	return SUCCESS


# Only the currently visible symbol is delivered to its operator.
func cue(slot: int, now: float) -> Array:
	if slot!=echo_slot or echo_slot==Room.ABSENT:
		return []
	var t: float = now-echo_started-game.Reel.LEAD
	var view: Vector2i = game.recital.sample(game.director.echo_sequence,t)
	return [attempt,view.x,view.y,game.director.echo_index]


func _hold(slot: int, kind: String, now: float, subject := -1) -> String:
	serial += 1
	var actor: EyesSurvivor = game.actors[slot]
	leases[slot] = {"id":serial,"kind":kind,"until":now+LEASE,"last":now,"renew":now,"subject":subject,"work":0.0,"health":actor.health}
	return SUCCESS


func heartbeat(peer: int, epoch: int, seq: int, id: int, now: float) -> bool:
	var slot := room.slot_of(peer)
	if not leases.has(slot) or leases[slot].id!=id or now>=leases[slot].until:
		return false
	if not room.validate(peer,epoch,"beat",seq,now):
		return false
	return _renew(slot,id,now)


func _renew(slot: int, id: int, now: float) -> bool:
	# A validated movement sample can carry the same intent as a heartbeat.
	# Both paths spend one shared refresh budget. Neither adds work, revives
	# an expired hold or transfers it between different seats.
	var entry: Dictionary = leases.get(slot,{})
	if entry.is_empty() or entry.id!=id or now>=entry.until:
		return false
	if now>=entry.renew:
		entry.renew = now+1.0/Room.RATES.beat
		entry.until = now+LEASE
	return true


func _cancel(slot: int) -> void:
	if not leases.has(slot):
		return
	if leases[slot].kind in TOOLS_HELD:
		game.trial_world.cancel_actor(game.actors[slot])
	if leases[slot].kind=="dress":
		kits[slot].dressing = 0.0
	if leases[slot].kind=="rescue":
		game.squad_world.state.cancel_revive(game.actors[slot].get_instance_id())
	leases.erase(slot)


# The world calls this after warming and charge drain. Count only the
# overlap of the server lease with this step. Moving to a different handle,
# an expired heartbeat, a jolt or lost sight all require a new key press.
func _station_work(actor: EyesSurvivor, delta: float) -> void:
	var slot: int = game.actors.find(actor)
	var entry: Dictionary = leases.get(slot,{})
	if entry.get("kind") not in TOOLS_HELD:
		return
	var option: Dictionary = game.trial_world.nearest(actor)
	if option.get("kind")!=entry.kind or option.index!=entry.subject or actor.remote_move.length()>.05 or actor.bot_jump:
		_cancel(slot)
		return
	var now: float = game.elapsed
	var elapsed := clampf(minf(now,entry.until)-float(entry.last),0.,delta)
	entry.last = now
	if elapsed>0.:
		game.trial_world.third.hold(actor,option,elapsed)
		var t: ThirdTrials = game.director.trial_set.third
		var holds := t.light_holds if entry.kind=="light_align" else t.strings_holds
		var work: Dictionary = holds.get(actor.get_instance_id(),{})
		if work.is_empty():
			_cancel(slot)
			return
		entry.work = work.progress
	if now>=entry.until:
		_cancel(slot)


# Return the additional *rate* for the one shared relay integrator. Work
# uses the overlap of this physics step and the active lease, never client dt.
func work(now: float, delta: float) -> float:
	var rate := 0.0
	for slot in leases.keys():
		var entry: Dictionary = leases[slot]
		var actor: EyesSurvivor = game.actors[slot]
		if not room.online(slot) or actor.downed or actor.eliminated or actor.guarding or actor.health<entry.health or not game.director.is_live():
			_cancel(slot)
			continue
		if entry.kind in TOOLS_HELD:
			continue
		var elapsed := clampf(minf(now,entry.until)-float(entry.last),0.0,delta)
		entry.last = now
		match entry.kind:
			"dress":
				var gear: Kit = kits[slot]
				gear.advance_dressing(elapsed,true,actor.remote_move.length()>0.05 or actor.bot_jump)
				if gear.dressing<=0.0:
					_cancel(slot)
			"relay":
				if not _near(actor,EyesArena.STATIONS.relay,3.0) or game.director.seals.relay or actor.wheel_break>0. or game.Relay.lever_at(game,actor)>=0:
					_cancel(slot)
				elif delta>0.0:
					var speed := 1.4 if actor.archetype=="Tinker" else 1.0
					if actor.archetype=="Tinker" and actor.ability_left>0.0:
						speed *= 1.6
					rate += speed*elapsed/delta
			"rescue":
				var subject: EyesSurvivor = game.actors[entry.subject]
				var member: Dictionary = game.squad_world.state.members[subject.get_instance_id()]
				if member.reviver!=actor.get_instance_id() or not actor.remote_move.is_zero_approx():
					_cancel(slot)
				elif elapsed>0.0 and (not game.squad_world._hold_rescue(actor,subject,elapsed) or not subject.downed):
					_cancel(slot)
				else:
					entry.work = member.revive_progress
			"exit":
				if game.director.phase!="escape" or not _near(actor,EyesArena.EXIT_POSITION,3.2):
					_cancel(slot)
				else:
					entry.work += elapsed
					if entry.work+0.00001>=TrialDirector.EXIT_HOLD:
						game.director.register_escape()
						leases.clear()
						return 0.0
		if now>=entry.until:
			_cancel(slot)
	return rate
