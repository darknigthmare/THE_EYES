extends RefCounted
## Only the host advances gameplay. This view reuses the chamber, local
## controls, rig, captions and HUD while interpolating permitted transforms.
const Link = preload("res://scripts/direct/link.gd")
const Shape = preload("res://scripts/direct/frame_shape.gd")
const StationView = preload("res://scripts/direct/station_view.gd")
const Stage = preload("res://scripts/direct/stage_view.gd")
const Kit = preload("res://scripts/field_kit.gd")
const Hazards = preload("res://scripts/hazard_array.gd")
const MOVEMENT := 1.0/18.0
const HEARTBEAT := 0.21
var game
var link: Link
var stage := Stage.new()
var stations := StationView.new()
var bays := PackedByteArray([0,0,0])
var alternate := false
var slot := 0
var eye := false
var bodies: Array[EyesSurvivor] = []
var cast_ids := PackedByteArray()
var last := {}
var poses := {}
var idle := 0.0
var refresh := 0.0
var pulse := 0.0
var channeling := false
var held_action := "interact"
var cue := []
var local_order := 0


func configure(controller, transport: Link, ids: PackedByteArray) -> bool:
	game = controller
	link = transport
	stage.game = game
	if ids.size() not in [5,6,7] or not link.seat.get("slot") is int or ids.size()!=link.seat.get("count"):
		return false
	slot = link.seat.slot
	eye = slot==Link.Room.EYE
	if not eye and (slot<1 or slot>=ids.size()):
		return false
	for id in ids:
		if id>=8:
			return false
	# A presentation-only seed. No client receives the host's sequence.
	var contract: String = link.seat.get("contract","first")
	if not link.seat.get("bays",bays) is PackedByteArray or not Link.Room.accepts(contract,link.seat.get("bays",bays)):
		return false
	bays = link.seat.get("bays",bays).duplicate()
	alternate = contract!="first"
	var data := Link.Room.rules(ids.size(),1,contract,bays)
	if eye:
		data.eye = "human"
		data.recovery = "final"
	# Build each rig just once. The scene keeps the local camera first
	# while the server's participant order remains stable across rejoin.
	cast_ids = ids.duplicate()
	if not eye:
		cast_ids[0] = ids[slot]
		cast_ids[slot] = ids[0]
	var identity := 0 if eye else ids[slot]
	var roles := EyesSurvivor.ARCHETYPES.keys()
	if not game.start_observance(data,roles[identity%4],identity>=4).is_empty():
		return false
	bodies.assign(game.actors)
	if not eye:
		bodies[0] = bodies[slot]
		bodies[slot] = game.player
		game.guidance = null
	for i in ids.size():
		var a: EyesSurvivor = bodies[i]
		a.set_physics_process(false)
		a.hide()
		a.eliminated = true
	if eye:
		game.eye_camera.current = true
	else:
		game.player.camera.current = true
		game.player.can_crawl = true
	game.director.echo_sequence.clear()
	game.director.trial_set.vault_targets.fill(-1)
	var third: ThirdTrials = game.director.trial_set.third
	third.strings_half = -1
	third._strings_rounds.clear()
	for score: Array in third.chimes_sequences:
		score.fill(-1)
	if bays[2]==2:
		game.apparatus.third.belfry.last_phrase = -1
	game.apparatus.refresh(0.)
	game.strategy = null
	game.director.trial_set.set_live(false)
	game.ui.hud.hide()
	return true


func close() -> void:
	game.player.set_physics_process(true)
	game.ui._refresh_bindings()
	game.ui._exit_overlays()
	game.controls.clear()
	poses.clear()
	bodies.clear()


func apply(data: Dictionary) -> bool:
	if not Shape.valid(data,slot,bodies.size()):
		return false
	if alternate!=data.has("devices") or (alternate and bays!=data.devices.bays):
		return false
	if not last.is_empty() and (data.rev<=last.rev or data.time<last.time):
		return true
	var first := last.is_empty()
	var d: TrialDirector = game.director
	idle = 0.0
	game.elapsed = data.time
	d.phase = data.phase
	d.winner = data.winner
	d.outcome_reason = data.reason
	d.alive_count = data.alive
	if bays[0]==0:
		d.motes_delivered = roundi(data.progress[0]*3)
	if bays[1]==0:
		d.echo_index = roundi(data.progress[1]*4)
	if bays[2]==0:
		d.relay_progress = data.progress[2]
	if not first and data.socket!=last.socket:
		game.soundscape.play("blink",1,-15)
	if first or data.socket!=last.socket:
		game._set_socket(data.socket,true,data.opening)
		if not first and not eye:
			game.soundscape.play_at("gimbal",game.eye_origin(),1.0,-11.0)
	if first or not eye or data.socket!=last.socket:
		game.eye_yaw = data.aim.x
		game.eye_pitch = data.aim.y
		game._update_eye_rotation()
	game.socket_warning_left = data.opening
	if data.effects.has("iris") and (first or data.effects.iris!=last.effects.get("iris",[])):
		game.show_effort(data.effects.iris[0],data.effects.iris[1],not first)
	if eye:
		d.energy = data.eye.energy
		d.terror = data.eye.terror
		d.rage = data.eye.rage
		d.cooldowns = data.eye.commands.cooldowns.duplicate()
		game.summon_kind = Link.Views.Hunter.KINDS.find(data.eye.commands.species)
		if not first and last.eye.energy<100.0 and d.energy>=100.0:
			game.soundscape.play("capacitor",1.0,-14.0)
	for i in 3:
		var id: String = Link.Views.SEALS[i]
		var done := bool(data.seals&(1<<i))
		if done and not d.seals[id]:
			game.arena.set_seal(id,true,first)
			if not first:
				game.soundscape.play("seal",1,-10)
				game.ui.toast(game.ui.trial_name(id)+" — seal broken.",3)
				game.arena.spray(EyesArena.STATIONS[id]+Vector3.UP*2,Color("89d8c5"),0.65)
		d.seals[id] = done
		if done:
			d.trial_set.mark_slot_complete(id)
	if bays[0]==0 and (first or data.progress[0]!=last.progress[0]):
		game.arena.workshop.deposit(game.arena,d.motes_delivered,first)
		if not first:
			game.soundscape.play("deposit",1.0,-12)
			game.soundscape.machine("float",d.motes_delivered)
	d.levers = data.levers
	game.arena.workshop.levers.read(d,game.arena.reduced_motion)
	game.arena.workshop.pressure(d.relay_progress)
	if not first:
		for i in 2:
			if d.levers[i]>last.levers[i]:
				game._relay_sound(i)
	if bays[2]==0 and not first and data.progress[2]>last.progress[2]:
		if floori(data.progress[2]*3)>floori(last.progress[2]*3):
			game.soundscape.play("checkpoint",1.0,-12)
			game.soundscape.machine("pawl")
	if first or data.phase!=last.phase:
		game.arena.open_exit(data.phase=="escape" or data.seals==7,first)
		if data.phase=="escape":
			game.ui.toast("The north door is open.",5)
			if not first:
				game.soundscape.play("exit",1,-7)
				game.soundscape.machine("tumbler")
		elif data.phase=="hunt":
			game.ui.toast("The observance begins.",3)
	_actors(data)
	if not eye:
		_own(data.own,first)
		_symbol(data.own.echo)
	if not first and data.effects.has("bell") and data.effects.bell!=last.effects.get("bell",[]):
		game.soundscape.play_at("clapper",data.effects.bell[1],1.0,-6.0)
		if not eye and not data.own.meter.is_empty():
			game.whispers.notify(game,data.own.meter[4])
	if not first and not eye and not data.own.meter.is_empty() and data.own.meter[2]>0.0:
		if last.own.meter.is_empty() or last.own.meter[2]<=0.0:
			game.soundscape.play("crazing",1.0,-7.0)
	stage.apply(data,bodies)
	if alternate:
		stations.read(self,data.devices,first)
		if not eye and game.trial_world.has_cargo(game.player):
			game.kit.thrower.cancel_aim()
	last = data
	_clock()
	game.ui.hud.show()
	if data.phase=="ended":
		game._end_match({"winner":d.winner,"reason":d.outcome_reason})
	return true


func _actors(data: Dictionary) -> void:
	var visible := {}
	for entry in data.actors:
		var index: int = entry[0]
		var body := bodies[index]
		visible[index] = entry
		if not poses.has(index) or body.global_position.distance_squared_to(entry[1])>9.0:
			body.global_position = entry[1]
			body.rotation.y = entry[3].x
			body.pitch = entry[3].y
			body.head.rotation.x = body.pitch
		var bits: int = entry[4]
		if body.downed!=bool(bits&2):
			body.set_downed(bool(bits&2))
			game.soundscape.play_at("hurt" if body.downed else "recover",entry[1],1.0,-14)
		body.crouching = bool(bits&1)
		body.eliminated = bool(bits&4)
		body.guarding = bool(bits&8)
		body.carrying = 0 if bits&16 else -1
		body.under_care = bool(bits&32)
		if bits&64 and not is_instance_valid(body.lamp):
			Kit.attach_lamp(body,SpotLight3D.new(),false)
		if is_instance_valid(body.lamp):
			body.lamp.visible = bool(bits&64)
		body.visible = not body.eliminated
		body.active = body.visible
		body.velocity = entry[2]
		if not eye:
			var row: Dictionary = game.squad_world.state.members[body.get_instance_id()]
			row.state = "eliminated" if body.eliminated else "downed" if body.downed else "active"
			row.bleed_left = entry[5].y
			row.revive_progress = entry[5].z
			body.health = entry[5].x
	for index in bodies.size():
		if not visible.has(index):
			bodies[index].eliminated = true
			bodies[index].hide()
	poses = visible
	if not eye:
		game.squad_world.order = data.team.order
		for bot in game.bots:
			var id := bodies.find(bot.actor)
			bot.task = "host" if id==0 else "partner" if data.team.humans&(1<<id) else "AI"


func _own(own: Dictionary, first: bool) -> void:
	var body: EyesSurvivor = game.player
	body.health = own.hp
	body.stamina = own.stamina
	body.gaze = own.gaze
	body.carrying = own.cargo
	body.ability_cooldown = own.ability
	body.ability_left = own.power
	body.respawn_shield = own.protected
	body.siphon_left = own.siphon
	body.thread_left = own.thread
	body.aiding = own.work=="rescue"
	body.controls_locked = game.direct.overlay or link.loading or not own.echo.is_empty()
	game.marked_until[body.get_instance_id()] = game.elapsed+own.marked
	game.player_seen = own.seen
	var kit: Kit = game.kit
	kit.next_ping = own.signal
	var gear: Dictionary = own.gear
	kit.battery = gear.battery
	kit.dressing = gear.dressing
	kit.utility = Kit.TOOLS.keys()[gear.utility]
	kit.bandages = gear.supply
	kit.thrower.ready_left = gear.ready
	kit.recharge = gear.recharge
	kit.beam.visible = gear.light
	body.mask_left = gear.mask
	if kit.thrower.aiming and (body.downed or body.eliminated or body.guarding or body.carrying>=0 or gear.flying or not own.echo.is_empty()):
		kit.thrower.cancel_aim()
	if body.downed or body.eliminated:
		game.kit.beam.hide()
		channeling = false
		game.controls.latched.clear()
	if first:
		return
	if gear.utility!=last.own.gear.utility:
		game.ui.toast(Kit.TOOLS[kit.utility]+"   /   "+Kit.DIRECTIONS[kit.utility],4.0)
		game.soundscape.play("ratchet",0.82,-15)
	if gear.light!=last.own.gear.light:
		game.soundscape.play("shutter",1.04 if gear.light else 0.84,-13)
	if gear.dressing>0.0 and last.own.gear.dressing<=0.0:
		game.soundscape.play("gauze",0.86,-13)
	if gear.supply<last.own.gear.supply and own.hp>last.own.hp:
		game.soundscape.play("recover")
		game.ui.toast("Dressing secured.",2.0)
	if gear.mask>0.0 and last.own.gear.mask<=0.0:
		game.soundscape.play("porcelain",0.86,-14)
	if last.own.hp>own.hp:
		body.impact_left = 0.32
		game.soundscape.play("hurt")
	if last.own.gaze<67 and own.gaze>=67:
		game.soundscape.play_at("iris",game.eye_origin(),0.89,-13)
	if own.seen!=last.own.seen:
		game.soundscape.play("sight" if own.seen else "hidden",1.0,-17)
	if last.own.cargo<0 and own.cargo>=0:
		game.soundscape.play("pickup")
	if last.own.lease>0 and own.lease==0:
		# A stationary action may end on the host while the key is still
		# held locally. Report the loss without spending or restarting it.
		if channeling and game.director.phase=="hunt" and not game.direct.overlay:
			if last.own.work=="dress" and gear.supply==last.own.gear.supply and own.hp<=last.own.hp:
				game.ui.toast("Dressing interrupted. Stand still and begin again.",2.6)
			elif last.own.work=="relay" and not game.director.seals.relay:
				game.ui.toast("Wheel released. Move within reach and begin again.",2.6)
		channeling = false
		game.controls.latched.erase(held_action)


func _symbol(value: Array) -> void:
	if value==cue:
		return
	var before := cue
	cue = value
	if cue.is_empty():
		game.echo_open = false
		game.echo_showing = false
		game.ui.echo_panel.hide()
		game.arena.show_echo(-1)
		if not game.direct.overlay:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if before.is_empty():
		game.controls.clear()
		channeling = false
		game.echo_open = true
		if not game.direct.overlay:
			game.ui.echo_panel.show()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game._present_echo(cue[1],cue[2],cue[3])


func _clock() -> void:
	var d: TrialDirector = game.director
	var left := maxf(0.0,last.deadline-last.time-minf(idle,0.5))
	if d.phase=="preparation":
		d.grace_left = left
	elif d.phase=="hunt":
		d.time_left = left
	elif d.phase=="escape":
		d.escape_left = left


func input(event: InputEvent) -> void:
	if last.is_empty() or game.direct.overlay or idle>2.0:
		return
	if eye:
		_eye_input(event)
		return
	var actor: EyesSurvivor = game.player
	if actor.eliminated:
		game._spectator_input(event)
		return
	if not cue.is_empty():
		var glyph: int = game.controls.choice(event)
		if glyph>=0:
			echo("echo",glyph)
		elif event.is_action_pressed("reverse"):
			echo("repeat")
		elif event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			echo("leave")
		return
	if event.is_action_pressed("ping"):
		ping(1 if actor.downed else game.kit.ping_index)
		return
	if actor.downed or event is InputEventMouseMotion:
		return
	game.controls.latch(event,actor.global_position)
	if event.is_action_pressed("next_ping"):
		game.kit.ping_index = (game.kit.ping_index+1)%Kit.PINGS.size()
		game.ui.toast("P   /   "+Kit.PINGS[game.kit.ping_index],1.6)
	elif event.is_action_pressed("interact") or event.is_action_pressed("dress"):
		var action := "dress" if event.is_action_pressed("dress") else "interact"
		if channeling and held_action==action and not actor.held(action) and last.own.lease>0:
			release()
			return
		if channeling and held_action!=action:
			release()
		held_action = action
		local_order = link.send_action("dress" if action=="dress" else "use")
		channeling = true
		pulse = 0.0
		game.gloves.action_left = 0.46
	elif event.is_action_released(held_action) and not actor.held(held_action):
		release()
	elif event.is_action_pressed("jump"):
		link.send_action("jump")
	elif event.is_action_pressed("ability"):
		link.send_action("ability")
	elif event.is_action_pressed("reverse"):
		link.send_action("reverse")
	elif event.is_action_pressed("reset_trial"):
		link.send_action("reset_trial")
	elif event.is_action_pressed("drop"):
		link.send_action("drop")
	elif event.is_action_pressed("lamp"):
		link.send_action("lamp")
	elif event.is_action_pressed("take_tool"):
		game.kit.thrower.cancel_aim()
		link.send_action("swap")
	elif event.is_action_pressed("tool") and game.director.is_live():
		if game.kit.utility in ["pebble","probe"]:
			if not last.own.gear.flying and actor.carrying<0 and not game.trial_world.has_cargo(actor) and not actor.guarding and game.kit.dressing<=0:
				game.kit.thrower.aim(game.kit.utility=="probe")
		else:
			link.send_action("tool",last.own.gear.utility)
	elif event.is_action_released("tool") and game.kit.thrower.aiming:
		game.kit.thrower.cancel_aim()
		link.send_action("tool",last.own.gear.utility)
		game.gloves.let_go()
	elif event.is_action_pressed("squad_work") or event.is_action_pressed("squad_follow") or event.is_action_pressed("squad_hold"):
		game.ui.toast("The host gives orders. Send a team signal instead.",2.0)


func _eye_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			game._look_as_eye(event.relative*0.0022*game.ui.settings.sensitivity)
		return
	var index: int = game.controls.choice(event)
	if index>=0:
		link.send_action("socket",index)
	elif event.is_action_pressed("view_next"):
		link.send_action("socket",(last.socket+1)%4)
	elif event.is_action_pressed("view_prev"):
		link.send_action("socket",(last.socket+3)%4)
	else:
		var bindings := {"eye_plate":"plate","eye_focus":"focus","ability":"summon","witness":"witness",
			"blackout":"blackout","mechanism":"mechanism","reverse":"cycle"}
		for id in bindings:
			if event.is_action_pressed(id):
				link.send_action(bindings[id],last.socket)
				break


func release() -> void:
	if channeling:
		link.send_action("stop")
	channeling = false
	game.controls.latched.erase(held_action)


func echo(action: String, glyph := 0) -> void:
	if cue.is_empty() or game.direct.overlay or (game.echo_showing and action=="echo") or idle>2.0:
		return
	if action=="echo":
		game.arena.show_echo(glyph,0.31)
		game.soundscape.machine("treadle",glyph)
	link.send_action(action,glyph,cue[0])


func ping(id: int) -> void:
	if not eye and id>=0 and id<Kit.PINGS.size() and not game.player.eliminated:
		link.send_action("signal",1 if game.player.downed else id)


func reply(action: String, reason: String, id: int) -> void:
	if action in ["use","dress"] and id==local_order and reason!=Link.Referee.SUCCESS:
		channeling = false
		game.controls.latched.erase(held_action)
	if reason!=Link.Referee.SUCCESS:
		game.ui.toast(reason,2.1)
		if action=="echo" and not cue.is_empty():
			game.ui.show_echo_step(-1,reason,not game.echo_showing)
			game.soundscape.play("fail",1,-14)
		return
	match action:
		"ability":
			game.soundscape.play("recover" if game.player.archetype=="Keeper" else "pickup",0.8)
		"echo":
			game.soundscape.play("echo",1.14,-12)
		"drop":
			game.soundscape.play("drop")
		"focus":
			game.soundscape.play("sight",1.1,-13)


func _send(delta: float) -> void:
	refresh -= delta
	pulse -= delta
	var a: EyesSurvivor = game.player
	if not eye:
		game.controls.expire(a.global_position,delta)
		if channeling and not a.held(held_action):
			release()
		if channeling and pulse<=0 and last.own.lease>0:
			pulse = HEARTBEAT
			link.send_heartbeat(last.own.lease)
	if refresh>0:
		return
	refresh = maxf(0.0,refresh+MOVEMENT)
	var flags := 0
	var motion := Vector2.ZERO
	var aim := Vector2(game.eye_yaw,game.eye_pitch) if eye else Vector2(a.rotation.y,a.pitch)
	aim.x = wrapf(aim.x,-PI,PI)
	if not eye and not game.direct.overlay and not a.eliminated and not game.echo_open:
		motion = a.move_input().limit_length(1.0)
		if not a.downed:
			flags = int(a.held("sprint")) | int(a.held("crouch"))<<1 | int(a.held("shield"))<<2
	var held: int = last.own.lease if not eye and channeling and not game.direct.overlay else 0
	link.send_motion(motion,aim,flags,last.socket,held)


func _animate(delta: float) -> void:
	for id in poses:
		var body := bodies[id]
		if body.eliminated:
			continue
		var row: Array = poses[id]
		var blend := 1.0-exp(-delta*(31.0 if id==slot else 19.0))
		var length := body.global_position.distance_to(row[1])*blend
		body.global_position = body.global_position.lerp(row[1],blend)
		if id!=slot:
			body.rotation.y = lerp_angle(body.rotation.y,row[3].x,blend)
			body.head.rotation.x = lerpf(body.head.rotation.x,row[3].y,blend)
		var y := 0.55 if body.downed else 0.9 if body.crouching else EyesSurvivor.EYE_HEIGHT
		if not body.downed and absf(body.velocity.y)<0.6:
			body.bob_time += length*1.8
			body.step_accumulator += length
			if id==slot and not body.motion_reduced:
				y += sin(body.bob_time)*0.025*game.controls.options.bob
			if body.step_accumulator>(2.4 if body.crouching else 2.0):
				body.step_accumulator = 0.0
				var loud := 0.12 if body.crouching else 0.95 if body.velocity.length()>4.6 else 0.42
				game.soundscape.footfall(body,loud*body.params.noise,game.elapsed)
		body.head.position.y = lerpf(body.head.position.y,y,minf(1.0,delta*10.0))
		if id==slot:
			body._camera_motion(delta,body.velocity.dot(body.transform.basis.x)*0.22)
	if not eye:
		game._update_spectator()


func tick(delta: float) -> void:
	idle += delta
	if idle>2.0 and idle-delta<=2.0:
		game.ui.toast("No recent signal. Waiting for the host…",6)
		release()
	if last.is_empty() or idle>2.0:
		return
	_clock()
	_send(delta)
	if last.levers!=Vector2.ZERO:
		var d: TrialDirector = game.director
		d.levers = (last.levers-Vector2.ONE*minf(idle,.16)).max(Vector2.ZERO)
		game.arena.workshop.levers.read(d,game.arena.reduced_motion)
	game.soundscape.captions.tick(delta)
	game.picture.step(game,delta)
	_animate(delta)
	stage.tick(delta)
	if alternate:
		stations.step(self,delta)
	game.arena.eyes[last.socket].look_at(game.socket_points[last.socket]+game.eye_forward*15.0)
	if not eye:
		var player: EyesSurvivor = game.player
		var source: Node3D = game.trial_world.cargo_source(player)
		game.gloves.show_cargo(source)
		game.gloves.examining = game.director.trial_set.cards.inspecting.has(player.get_instance_id())
		game.gloves.step(player,delta,source!=null,player.aiding,game.echo_open or player.eliminated)
		game.soundscape.set_exertion(0.0 if player.downed or player.eliminated else 1.0-player.stamina/player.params.stamina)
		game.soundscape.observe_player(delta,player,game.player_seen,last.phase=="hunt" and not game.echo_open)
		if game.kit.thrower.aiming:
			game.kit.thrower._preview()
			game.gloves.action_left = 0.17
		if game.kit.dressing>0:
			game.gloves.action_left = 0.28


func kit_text() -> String:
	return "" if eye else game.kit.hud()


func hunter_alert() -> Dictionary:
	return {} if eye or last.is_empty() else last.own.hunter


func trap_alert() -> Dictionary:
	return {} if eye or last.is_empty() else last.own.alarm


func command_hint() -> String:
	var cmd: Dictionary = last.eye.commands
	if last.phase=="preparation":
		return "PREPARATION    /    Wait for the chamber to open."
	if cmd.mark:
		return "[ RMB ]    Focus on survivor"
	if cmd.kind!="":
		return "%s   /   %s\nG   Change mechanism    ·    LMB   Trigger"%[Hazards.NAMES[cmd.kind].to_upper(),cmd.trap.to_upper()]
	return "Look for movement. Switch sockets with 1–4."


func _prompt() -> String:
	var actor: EyesSurvivor = game.player
	var at := actor.global_position
	if actor.eliminated:
		return game.active_hint
	if last.phase=="preparation":
		return "PRIVATE ROOM    /    Find cover and plan your route."
	if game.squad_world.nearby_downed(actor)!=null or last.own.work=="rescue":
		return "[ HOLD E ]    Stay still to rescue your ally."
	if at.distance_to(EyesArena.EXIT_POSITION)<3.15 and last.phase=="escape":
		return "[ HOLD E ]    Pass through the door    %.1f / 1.5 s"%last.own.seconds
	if alternate and last.devices.has("hint"):
		return last.devices.hint
	if bays[0]==0 and actor.carrying>=0 and at.distance_to(EyesArena.STATIONS.silent)<=3 and game.has_sight(actor.target_point(),EyesArena.STATIONS.silent+Vector3.UP*1.65):
		return "[ E ]    Deliver the whisper"
	for row in last.team.motes:
		if game.whispers.reachable(game,actor,row[0]):
			return "[ E ]    Pick up whisper %02d"%(row[0]+1)
	if bays[2]==0 and not game.director.seals.relay and at.distance_to(EyesArena.STATIONS.relay)<3:
		var lever: int = game.Relay.side(at)
		if lever>=0 and game.has_sight(actor.target_point(),game.Relay.centre(lever)+Vector3.UP*1.65):
			return game.Relay.prompt(game.director,lever)
		if game.has_sight(actor.target_point(),EyesArena.STATIONS.relay+Vector3.UP*1.65):
			return game.Relay.wheel(game.director)
	if bays[1]==0 and not game.director.seals.echoes and at.distance_to(EyesArena.STATIONS.echoes)<3:
		return "[ E ]    Listen to the Echoes"
	return ""


func hud() -> void:
	if last.is_empty() or last.phase=="ended":
		return
	if not eye:
		game.active_hint = _prompt()
	game._update_hud()
