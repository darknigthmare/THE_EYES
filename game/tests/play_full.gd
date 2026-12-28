extends "res://tests/play_room.gd"
## Eight live game instances. Competing interactions and a timeout on the
## host must produce one owner, one rescue and one shared Eye victory.
const Link = preload("res://scripts/direct/link.gd")
var slot := -2
var action_sent := false
var entered := false
var watched_down := false
var helper := 0
var care_granted := false
var care_response := false
var grant := false
var observed := false
var report_sent := false
var progress_at := 0
var first_care := -1.0
var progress := 0.0


func _run() -> void:
	Engine.max_fps = 40
	var args := OS.get_cmdline_user_args()
	if args.size()!=4 or not args[2].is_absolute_path():
		quit(1)
		return
	target = args[0]
	game = MAIN.instantiate()
	root.add_child(game)
	await process_frame
	game.ui.settings.audio = false
	game._apply_settings(game.ui.settings,false)
	game.direct.endpoint = args[1].to_int()
	panel = game.ui.direct_sheet
	panel.entry.pressed.emit()
	link = game.direct.link
	if target=="host":
		slot = 0
		panel.count.select(2)
		panel.create.pressed.emit()
		if link.host:
			var file := FileAccess.open(args[2],FileAccess.WRITE)
			file.store_string(link.invitation)
			file.close()
			print("PRIVATE_ROOM_READY")
		else:
			fail = panel.status.text
	else:
		panel.join_ip.text = "127.0.0.1"
		panel.join_code.text = FileAccess.get_file_as_string(args[2])
		panel.role.select(1 if target=="eye" else 0)
		link.response.connect(_reply)
		panel.join.pressed.emit()
	var since := Time.get_ticks_msec()
	while not done and fail.is_empty():
		await process_frame
		stamp = Time.get_ticks_msec()
		if stamp-since>132000:
			fail = "full room timeout in "+state
			break
		if stamp>=progress_at:
			progress_at = stamp+12000
			print("FULL ",target," state=",state," time=",stamp," seat=",slot)
		if target=="host":
			_host_full()
		else:
			_player()
	if fail.is_empty() and (not game.ui.result_panel.visible or game.director.winner!="eye" or game.director.outcome_reason!="hunt_timeout" or not game.report.is_empty()):
		fail = "missing shared Eye win"
	if fail.is_empty():
		print("PRIVATE_OK role=%s winner=eye slot=%d samples=%d peak_bytes=%d grant=%d care=%d"%[target,slot,seen,biggest,int(grant),int(care_granted)])
	else:
		printerr("FAIL: "+target+" "+fail)
	game._return_to_menu()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if fail.is_empty() else 1)


func _host_full() -> void:
	if not launched:
		if link.room.seats.size()!=7 or not link.room.can_begin() or panel.start.disabled:
			return
		panel.start.pressed.emit()
		if not game.direct.active:
			fail = "full room start"
			return
		launched = true
		if game.actors.size()!=7 or not game.direct.human_eye() or game.bots.any(func(b): return not b.actor.remote):
			fail = "AI kept a seat"
			return
		_step("inputs")
		return
	if game.direct.finished:
		if state!="end":
			biggest = link.high_water
			seen = link.snapshots
			if state!="timeout" or game.squad_world.counters.revives!=1:
				fail = "match ended before the contested actions"
			if biggest>Link.PAYLOAD:
				fail = "live full room exceeded the single datagram budget"
			_step("end")
		if stamp-mark>2200:
			done = true
		return
	if link.loading:
		if game.elapsed!=0.0 or game.director.grace_left!=25.0:
			fail = "loading stole preparation time"
		return
	var d: TrialDirector = game.director
	var ref: Link.Referee = link.referee
	if state=="inputs":
		if ref.signal_at.size()!=6 or game.summon_kind!=1 or not game.actors[6].lamp.visible:
			return
		if d.phase=="preparation":
			d.grace_left = minf(d.grace_left,0.2)
			return
		for i in [1,2]:
			var partner: EyesSurvivor = game.actors[i]
			partner.global_position = EyesArena.MOTE_POSITIONS[0]+Vector3(-0.74 if i==1 else 0.74,0.08,1.08)
			partner.respawn_shield = 60.0
		_step("contest")
	elif state=="contest":
		var owners: Array = game.actors.filter(func(a): return a.carrying==0)
		if owners.size()>1:
			fail = "duplicate whisper"
			return
		if owners.is_empty() or stamp-mark<1250:
			return
		# Both rescuers stand behind the same wall. Moving one into
		# view would let gaze damage interrupt the six-second race.
		var point := Vector3(9,0,11)
		var patient: EyesSurvivor = game.actors[3]
		patient.global_position = point
		patient.respawn_shield = 0
		patient.invulnerability = 0
		for i in [4,5]:
			game.actors[i].global_position = point+Vector3(-1.28 if i==4 else 1.28,0,0)
			if game.eye_sees(game.actors[i].target_point()):
				fail = "rescue setup leaves a rescuer exposed to the Eye"
				return
		game._hurt(patient,100.0,"Test wound")
		if not patient.downed:
			fail = "did not enter rescue state"
		_step("aid")
	elif state=="aid":
		var row: Dictionary = game.squad_world.state.member(game.actors[3].get_instance_id())
		if stamp-mark>10500:
			var holds := []
			for seat in [4,5]:
				var actor: EyesSurvivor = game.actors[seat]
				var held: Dictionary = ref.leases.get(seat,{})
				holds.append([seat,held.get("kind",""),game.elapsed-ref.actions[seat].last,
					game.squad_world.in_rescue_range(actor,game.actors[3]),actor.velocity])
			fail = "aid %s progress %.3f assisted=%s holds=%s"%[row.state,progress,helper!=0,holds]
			return
		if ref.leases.size()>1:
			fail = "two leases reserved for one casualty"
			return
		if row.reviver!=0:
			if first_care<0.0:
				first_care = game.elapsed
				helper = row.reviver
			if helper!=row.reviver or row.revive_progress<progress:
				fail = "the second rescuer displaced the first"
			progress = row.revive_progress
		if row.state=="active":
			if row.recoveries!=1 or helper==0 or game.elapsed-first_care<5.7:
				fail = "double credit or fast rescue"
			_step("timeout")
			d.time_left = 1.55


func _reply(action: String, result: String, _id: int) -> void:
	if action in ["use","stop"] or result!="ok":
		print("INPUT ",target," ",action," ",result," at ",stamp)
	if action=="use" and slot in [4,5]:
		care_granted = result=="ok"
		care_response = true
	if action=="use" and slot in [1,2]:
		grant = result=="ok"
		report_sent = true


func _player() -> void:
	if game.direct.finished:
		if slot in [1,2] and (not report_sent or (game.player.carrying==0)!=grant):
			fail = "owner does not match the host response"
		if slot in [4,5] and not care_response:
			fail = "missing rescue response"
		if slot in [3,4,5] and (not watched_down or not observed):
			fail = "missing rescue on a participant"
		done = true
		return
	if not game.direct.active:
		if state=="arrival" and not panel.start.disabled and panel.start.visible:
			panel.start.pressed.emit()
			_step("ready")
		elif link.wire==null:
			fail = "disconnected before result in "+state
		return
	if link.loading:
		return
	var client = game.direct.replica
	if client==null or client.last.is_empty():
		return
	seen += 1
	if not entered:
		entered = true
		slot = link.seat.slot
		if slot<0:
			_act("reverse")
			_step("eye")
		else:
			game.kit.ping_index = 6
			_act("ping")
			if slot==6:
				_act("lamp")
			_step("active")
	if slot<0 or client.last.phase!="hunt":
		return
	if slot in [1,2] and not action_sent and game.player.global_position.distance_to(EyesArena.MOTE_POSITIONS[0])<1.6:
		_use()
		action_sent = true
		_step("pickup")
	elif slot in [3,4,5]:
		var patient: EyesSurvivor = client.bodies[3]
		if patient.downed:
			watched_down = true
			if slot!=3 and not action_sent and game.player.global_position.distance_to(patient.global_position)<1.9:
				_use(true)
				action_sent = true
				_step("rescue")
		elif watched_down and patient.health>0.0:
			observed = true
			if action_sent:
				_release()
				action_sent = false
				_step("assisted")
