extends SceneTree
## Interactive scene test. Only the host fixture moves the remote player
## between stations. Every action thereafter comes from the live input path.
const Bay = preload("res://scripts/third_apparatus.gd")
const Props = preload("res://scripts/trial_apparatus.gd")
const Room = preload("res://scripts/direct/room.gd")
var contract := "first"
var held_part := false
var began_work := false
const MAIN = preload("res://scenes/main.tscn")
var game
var panel
var link
var target := ""
var fail := ""
var state := "arrival"
var idle := 0
var mark := 0
var stamp := 0
var seen := 0
var answer := 0
var symbols := [-1,-1,-1,-1]
var launched := false
var rejoined := false
var reserved := false
var moved := false
var origin := Vector3.ZERO
var stopped := false
var lit := false
var healed := false
var tipped := false
var paid := false
var done := false
var health := 0.0
var current_hold := {}
var earlier := 0
var winner := ""
var biggest := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.max_fps = 60
	var args := OS.get_cmdline_user_args()
	if args.size() not in [4,5] or args[0] not in ["host","decline","eye","survivor"] or not args[2].is_absolute_path():
		quit(1)
		return
	target = args[0]
	if args.size()==5:
		contract = args[4]
	game = MAIN.instantiate()
	root.add_child(game)
	await process_frame
	game.ui.settings.audio = false
	game._apply_settings(game.ui.settings,false)
	game.direct.endpoint = args[1].to_int()
	panel = game.ui.direct_sheet
	panel.entry.pressed.emit()
	link = game.direct.link
	link.response.connect(_response)
	if target=="eye" and args[3]=="18000":
		# Deliberately stall ENet polling inside only this scene's build.
		# A coroutine timer would keep polling and miss the failure.
		link.begin_view.connect(func(_seats):
			print("SCENE cold import")
			OS.delay_msec(18000)
		,CONNECT_ONE_SHOT)
	if target=="host":
		panel.count.select(2)
		panel.selection.select(Room.CONTRACTS.find(contract))
		panel.selection.item_selected.emit(panel.selection.selected)
		panel.create.pressed.emit()
		if link.host:
			var file := FileAccess.open(args[2],FileAccess.WRITE)
			file.store_string(link.invitation)
			file.close()
			print("PRIVATE_ROOM_READY")
		else:
			fail = panel.status.text
	else:
		var value := FileAccess.get_file_as_string(args[2])
		if target=="decline":
			value = "0000000000000000" if value!="0000000000000000" else "1111111111111111"
		panel.join_ip.text = "127.0.0.1"
		panel.join_code.text = value
		panel.role.select(0 if target=="survivor" else 1)
		panel.join.pressed.emit()
	var since := Time.get_ticks_msec()
	while not done and fail.is_empty():
		await process_frame
		stamp = Time.get_ticks_msec()
		if stamp-since>(137000 if contract!="first" else 94000):
			fail = "timeout in "+state
			break
		if target=="decline":
			if link.wire==null:
				if not "declined" in panel.status.text or not panel.layer.visible:
					fail = "wrong invite not reported"
				done = true
		elif target=="host":
			_host()
		else:
			_guest()
	if target!="decline" and fail.is_empty():
		if not game.ui.result_panel.visible or winner!="survivors" or not game.report.is_empty():
			fail = "missing result or unexpected ledger"
		if FileAccess.file_exists("user://last_observance.json"):
			fail = "private play overwrote a local result"
		if target=="survivor" and (not rejoined or not stopped):
			fail = "survivor did not receive movement and reclaim a seat"
		if target=="eye" and not paid:
			fail = "remote blink was not charged"
		if target=="host" and not link.settling.is_empty():
			fail = "the game never restored its live connection timeout"
		if target=="host" and (not moved or not tipped or not reserved or not rejoined or not lit or not healed):
			fail = "missing movement, signal, AI takeover, return, lamp or dressing"
	if fail.is_empty():
		print("PRIVATE_OK role=%s winner=%s samples=%d peak_bytes=%d contract=%s"%[target,winner,seen,biggest,contract])
	else:
		printerr("FAIL: "+target+" "+fail)
	game._return_to_menu()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if fail.is_empty() else 1)


func _response(action: String, result: String, _id: int) -> void:
	if action in ["dress","use","echo","lamp","signal","socket","stop"] or result!="ok":
		print("INPUT ",target," ",action," ",result," at ",stamp)


func _step(next: String) -> void:
	state = next
	print("SCENE ",target," ",next," at ",stamp)
	mark = stamp


func _act(id: String, value := true) -> void:
	var event := InputEventAction.new()
	event.action = id
	event.pressed = value
	game._unhandled_input(event)


func _use(hold := false) -> void:
	Input.action_press("interact")
	_act("interact")
	if not hold:
		_release()
	idle = stamp


func _release() -> void:
	Input.action_release("interact")
	_act("interact",false)


func _host() -> void:
	if not launched:
		if panel.start.disabled or link.room.seats.size()!=2 or not link.room.can_begin():
			return
		panel.start.pressed.emit()
		if not game.direct.active or not link.host:
			fail = "host could not begin from lobby"
			return
		print("SCENE layout ",Room.layout(game.director.trial_set))
		launched = true
		game.squad_world.set_order("hold")
		origin = game.actors[1].global_position
		_step("building")
		return
	if state=="building":
		if link.loading:
			if game.elapsed!=0.0:
				fail = "preparation elapsed during scene building"
			return
		_act("pause")
		_step("menu")
		return
	if game.direct.finished:
		if state!="end":
			_step("end")
		if stamp-mark>1800:
			winner = game.director.winner
			biggest = link.high_water
			seen = link.snapshots
			done = true
		return
	var actor: EyesSurvivor = game.actors[1]
	var director: TrialDirector = game.director
	if state in ["menu","walk"]:
		# Measure actual planar travel, even when the menu spans the entire
		# walk. Server physics and idle frames do not run in lockstep.
		var travel := actor.global_position-origin
		moved = moved or Vector2(travel.x,travel.z).length()>=0.35
		lit = lit or actor.lamp.visible
		tipped = tipped or link.referee.signals.has(1)
		if stamp-mark>7000:
			fail = "walk moved=%s lamp=%s ping=%s socket=%d phase=%s stick=%s eye=%s awaiting=%d"%[
				moved,lit,tipped,director.eye_socket,director.phase,actor.remote_move,game.direct.human_eye(),link.awaiting.size()]
			return
	if state=="menu":
		if stamp-mark>720:
			if paused or game.elapsed<=0.0:
				fail = "host menu stopped the match"
			game.ui.pause_resume_button.pressed.emit()
			_step("walk")
		return
	if state=="walk":
		if moved and tipped and lit and director.phase=="preparation":
			director.grace_left = minf(0.35,director.grace_left)
		if moved and tipped and lit and director.eye_socket==1 and director.cooldowns.blink>0.0:
			actor.health = 58.0
			actor.respawn_shield = 60.0
			health = actor.health
			_step("wait")
	if contract!="first":
		_alternate_host(actor,director)
		return
	if state=="wait":
		actor.global_position = game._mote_position(0)+Vector3(0,0.06,1)
		if actor.carrying==0:
			_step("depart")
	if state=="depart" and not actor.remote:
		if actor.carrying!=-1 or not game.whispers.reachable(game,actor,0) or game.arena.mote_heights[0]>0.4:
			fail = "the disconnected carrier did not leave recoverable glass"
		reserved = true
		_step("reserve")
	if state=="reserve" and actor.remote:
		if actor.health!=health or actor.carrying!=-1 or game.motes_state[0]!=game.whispers.AVAILABLE:
			fail = "seat replacement duplicated cargo or healed wounds"
		rejoined = true
		_step("whispers")
	if state=="whispers":
		if actor.carrying>=0:
			actor.global_position = EyesArena.STATIONS.silent+Vector3(0,0.08,2)
		elif director.motes_delivered<3:
			actor.global_position = game._mote_position(director.motes_delivered)+Vector3(0,0.08,1)
		else:
			actor.global_position = EyesArena.STATIONS.echoes+Vector3(0,0.08,2)
			_step("echo")
	if state=="echo" and director.seals.echoes:
		actor.global_position = EyesArena.STATIONS.relay+Vector3(0,0.08,2)
		_step("wheel")
	if state=="wheel":
		var lease: Dictionary = link.referee.leases.get(1,{})
		if lease.is_empty() and not current_hold.is_empty() and not director.seals.relay:
			if current_hold.kind=="relay" or actor.health<=health:
				var gear = link.referee.kits[1]
				fail = "%s interrupted (age %.3f, last stick %.3f, travelled %.3f, move %s, hp %.1f, shielding %s, aid %s, lock %.2f)"%[
					current_hold.kind,game.elapsed-current_hold.until+link.Referee.LEASE,
					game.elapsed-link.referee.actions.get(1,{}).get("last",0.0),gear.start.distance_to(actor.global_position),actor.remote_move,
					actor.health,actor.guarding,actor.aiding,actor.invulnerability]
		current_hold = lease
	if state=="wheel" and stamp-idle>1500:
		idle = stamp
		var gear = link.referee.kits[1]
		print("AID hp=%.1f dress=%.2f supply=%d relay=%.2f lease=%s"%[actor.health,gear.dressing,gear.bandages,director.relay_progress,link.referee.leases.get(1,{}).get("kind","")])
	if state=="wheel" and actor.health>health and link.referee.kits[1].bandages==1:
		healed = true
	if state=="wheel" and director.phase=="escape":
		actor.global_position = EyesArena.EXIT_POSITION+Vector3(0,0.08,1)
		_step("door")


func _guest() -> void:
	if state=="reserve":
		if stamp-mark>800:
			panel.entry.pressed.emit()
			if not panel.retry.visible:
				fail = "return action missing"
				return
			panel.retry.pressed.emit()
			_step("contact")
		return
	if game.direct.finished:
		winner = game.director.winner
		done = true
		return
	if not game.direct.active:
		if state=="arrival" and not panel.start.disabled and panel.start.visible:
			panel.start.pressed.emit()
			_step("ready")
		elif link.wire==null:
			fail = "left room in "+state+" / "+panel.status.text
		return
	if link.loading:
		return
	var client = game.direct.replica
	if client==null or client.last.is_empty():
		return
	var frame: Dictionary = client.last
	if game.contract!=contract or (contract!="first" and not frame.has("devices")):
		fail = "wrong observance after join"
		return
	seen += 1
	if state=="ready":
		if target=="survivor":
			_act("ping")
			_act("lamp")
			origin = client.poses[link.seat.slot][1]
			Input.action_press("move_forward")
		_step("walk")
	if target=="eye":
		if state=="walk" and frame.phase=="hunt":
			_act("choice_2")
			_step("watch")
		paid = paid or frame.socket==1 and frame.eye.energy<100.0
		return
	var point: Vector3 = game.player.global_position
	if state=="walk":
		# Release only once authoritative movement has returned over ENet.
		# A wall-clock tap can begin and end between two physics frames.
		var travel: Vector3 = client.poses[link.seat.slot][1]-origin
		if not stopped and Vector2(travel.x,travel.z).length()>=0.6:
			Input.action_release("move_forward")
			stopped = true
			print("INPUT survivor acknowledged walk ",travel," at ",stamp)
	if contract!="first":
		_alternate_guest(frame,point)
		return
	if state=="walk":
		if point.distance_to(EyesArena.MOTE_POSITIONS[0])<1.6:
			_use()
			_step("take")
	elif state=="take" and frame.own.cargo==0:
		earlier = link.seat.epoch
		_act("pause")
		game.ui.pause_exit.pressed.emit()
		_step("reserve")
	elif state=="contact":
		if link.seat.epoch==earlier or link.seat.slot!=1 or frame.own.hp!=58.0 or frame.own.cargo!=-1 or game.arena.mote_heights[0]>0.4 or not game.arena.motes[0].visible:
			fail = "wrong character after return"
		rejoined = true
		_step("whispers")
	elif state=="whispers" and stamp-idle>360:
		if frame.seals&1 and point.distance_to(EyesArena.STATIONS.echoes)<2.6:
			_use()
			_step("echo")
		elif frame.own.cargo>=0 and point.distance_to(EyesArena.STATIONS.silent)<2.6:
			_use()
		else:
			for mote in frame.team.motes:
				if frame.own.cargo<0 and point.distance_to(mote[1])<1.6:
					_use()
	elif state=="echo":
		if frame.seals&2 and point.distance_to(EyesArena.STATIONS.relay)<2.6:
			Input.action_press("dress")
			_act("dress")
			_step("dress")
			return
		_answer(frame)
	elif state=="dress" and frame.own.hp>58.0 and frame.own.gear.supply==1:
		Input.action_release("dress")
		_act("dress",false)
		_use(true)
		_step("wheel")
	elif state=="wheel" and frame.phase=="escape" and point.distance_to(EyesArena.EXIT_POSITION)<1.9:
		_release()
		_use(true)
		_step("door")


func _answer(frame: Dictionary) -> void:
	var cue: Array = frame.own.echo
	if cue.is_empty():
		return
	if cue[1]>=0 and cue[2] in range(4):
		symbols[cue[2]] = cue[1]
	if cue[2]>=4 and answer<4 and cue[3]==answer:
		if symbols.has(-1):
			fail = "missed glyph"
			return
		_act("choice_%d"%(symbols[answer]+1))
		answer += 1


# Starting from the opt-in menu also covers a genuine random mix. The
# fixture moves to a station on the server. It never gives the guest cargo,
# raises a seal, changes the offer or supplies a clock turn to the client.
func _place(actor: EyesSurvivor, point: Vector3, offset := .91) -> void:
	var position := point+Vector3.BACK*offset
	if actor.global_position.distance_squared_to(position)>.12:
		actor.global_position = position
		actor.velocity = Vector3.ZERO


func _alternate_host(actor: EyesSurvivor, director: TrialDirector) -> void:
	var s := director.trial_set
	var id := actor.get_instance_id()
	var t := s.third
	var west: String = s.slot_trials.silent
	if state=="wait":
		match west:
			"silent":
				_place(actor,game._mote_position(0))
			"vault":
				_place(actor,game.trial_world.shelf(0))
			"light":
				_place(actor,Bay.CELL_POSITIONS[0])
		if game.trial_world.has_cargo(actor) or actor.carrying>=0:
			_step("depart")
	if state=="depart" and not actor.remote:
		if game.trial_world.has_cargo(actor) or actor.carrying>=0 or not t.cell_available(0) or not s.relic_available(0):
			fail = "objective stayed on a departing seat"
		reserved = true
		_step("reserve")
	if state=="reserve" and actor.remote:
		if actor.health!=health or game.trial_world.has_cargo(actor) or actor.carrying>=0:
			fail = "seat replacement duplicated cargo or healed wounds"
		rejoined = true
		_step("west")
	if state=="west":
		if director.seals.silent:
			_step("east")
		elif west=="vault":
			var held := s.carried_relic(id)
			if not s.cards.held.has(id) and s.vault_cradles.count(-1)==4 and held<0:
				_place(actor,Props.VAULT_DESK,2.)
			elif held>=0:
				_place(actor,Props.CRADLE_POSITIONS[s.vault_targets.find(held)])
			else:
				_place(actor,game.trial_world.shelf(s.vault_targets[s.vault_cradles.find(-1)]))
		elif west=="light":
			var cell := t.carried_cell(id)
			_place(actor,Bay.LAMP_POSITIONS[cell] if cell>=0 else Bay.CELL_POSITIONS[t.light_lit.find(false)])
		elif actor.carrying>=0:
			_place(actor,EyesArena.STATIONS.silent,2.)
		else:
			_place(actor,game._mote_position(director.motes_delivered))
	if state=="east":
		if director.seals.echoes:
			_step("aid")
		elif s.slot_trials.echoes=="ritual":
			if s.ritual_index==5:
				_place(actor,Props.RITUAL_CENTER,2.1)
			elif s.ember_owner==id:
				_place(actor,Props.VESSEL_POSITIONS[s.ritual_sequence[s.ritual_index]])
			else:
				_place(actor,Props.EMBER_POSITION)
		elif s.slot_trials.echoes=="strings":
			if game.trial_world.third.examined.get(id,-1)==t.strings_stage:
				_place(actor,Bay.ROPE_POSITIONS[t.strings_answer()])
			else:
				_place(actor,Bay.STRINGS_DESK,1.9)
		else:
			_place(actor,EyesArena.STATIONS.echoes,2.)
	if state=="aid" and actor.health>health and link.referee.kits[1].bandages==1:
		healed = true
		_step("south")
	if state=="south":
		if director.phase=="escape":
			_place(actor,EyesArena.EXIT_POSITION)
			_step("door")
		elif s.slot_trials.relay=="chimes":
			if game.trial_world.third.keeper.readers.get(id,-1)!=t.chimes_phrase:
				_place(actor,Bay.CHIMES_DESK,1.61)
			else:
				_place(actor,t.bells.position(t.chimes_sequences[t.chimes_phrase][t.chimes_index]))
		elif s.slot_trials.relay=="relay":
			_place(actor,EyesArena.STATIONS.relay,2.)
		elif s.clock_hands==s.clock_target:
			_place(actor,Props.CLOCK_CENTER,1.56)
		else:
			var route := s.clock_solution()
			if route.is_empty():
				fail = "stalled clock"
				return
			_place(actor,Props.CLOCK_LEVERS[route[0].x])


func _alternate_guest(frame: Dictionary, point: Vector3) -> void:
	var info: Dictionary = frame.devices
	var western: int = info.bays[0]
	var held: bool = frame.own.cargo>=0 or (western==1 and info.vault[9]>=0) or (western==2 and info.light[5]==1)
	var hint: String = game.direct.replica._prompt()
	if state=="walk" and stopped and frame.phase=="hunt" and ("Carry" in hint or "Pick up whisper" in hint):
		_use()
		_step("take")
	elif state=="take" and held:
		earlier = link.seat.epoch
		_act("pause")
		game.ui.pause_exit.pressed.emit()
		_step("reserve")
	elif state=="contact":
		if link.seat.epoch==earlier or link.seat.slot!=1 or frame.own.hp!=58.0 or held:
			fail = "wrong survivor or object after return"
		rejoined = true
		_step("devices")
	elif state=="devices":
		if held_part:
			began_work = began_work or frame.own.lease>0
			if frame.own.lease==0 and (began_work or stamp-idle>1200):
				_release()
				began_work = false
				held_part = false
				idle = stamp
			return
		if not healed and frame.seals&3==3 and frame.own.gear.supply==2:
			Input.action_press("dress")
			_act("dress")
			_step("aid")
			return
		if not frame.own.echo.is_empty():
			_answer(frame)
			return
		if stamp-idle<550:
			return
		if frame.phase=="escape" and point.distance_to(EyesArena.EXIT_POSITION)<1.9:
			_use(true)
			_step("door")
		elif "Pin a visible" in hint:
			_act("reverse")
			idle = stamp
		elif "[ HOLD E ]" in hint or (frame.seals==3 and info.bays[2]==0 and point.distance_to(EyesArena.STATIONS.relay)<2.7):
			_use(true)
			held_part = true
		elif frame.seals==3 and info.bays[2]==1 and info.clock.slice(0,3)!=info.clock.slice(3,6):
			var s: TrialSet = game.director.trial_set
			var way := s.clock_solution()
			if not way.is_empty() and point.distance_to(Props.CLOCK_LEVERS[way[0].x])<1.8:
				if way[0].y==1:
					_use()
				else:
					_act("reverse")
					idle = stamp
		elif "Damper" in hint and "LOUD" in hint:
			_act("reverse")
			idle = stamp
		elif "[ E ]" in hint:
			_use()
	elif state=="aid" and frame.own.hp>58.0 and frame.own.gear.supply==1:
		healed = true
		Input.action_release("dress")
		_act("dress",false)
		_step("devices")
