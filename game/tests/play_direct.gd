extends SceneTree
## Multi-process fixture. The three peers share a private invite file only.
## Authority positions characters at the stations, never tells the survivor
## an answer and does not award seals directly.
const Link = preload("res://scripts/direct/link.gd")
const Room = preload("res://scripts/direct/room.gd")
const MAIN = preload("res://scenes/main.tscn")
var link := Link.new()
var game
var target := "host"
var port := Room.PORT
var path := ""
var fail := ""
var done := false
var started := false
var now := 0
var lag := 0
var pending := []
var last := {}
var frames := 0
var received := 0
var dropped := 0
var sent := 0
var state := "begin"
var transition := 0
var last_order := -1000
var pulse := -1000
var sequence := [-1,-1,-1,-1]
var answer := 0
var returned := false
var paid := false
var winner := ""
var max_frame := 0
var next_frame := 0
var old_epoch := 0
var old_health := 0.0
var single_hold := false
var motion_seen := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.max_fps = 60
	var args := OS.get_cmdline_user_args()
	if args.size()!=4 or args[0] not in ["host","survivor","eye","decline"] or not args[2].is_absolute_path():
		printerr("Run tools/check_direct.py from the source checkout.")
		quit(1)
		return
	target = args[0]
	port = args[1].to_int()
	path = args[2]
	lag = args[3].to_int()
	link.name = "Direct"
	root.add_child(link)
	link.begin_view.connect(_start_client)
	link.frame_received.connect(_packet)
	link.response.connect(_reply)
	link.closed.connect(_closed)
	var since := Time.get_ticks_msec()
	if target=="host":
		game = MAIN.instantiate()
		root.add_child(game)
		await process_frame
		game.qa_capture = "private-fixture"
		game.qa_done = true
		game.set_physics_process(false)
		game.set_process(false)
		game.ui.settings.audio = false
		game.start_observance(Room.rules(5,18465),"Keeper",false)
		for actor in game.actors:
			actor.set_physics_process(false)
		await physics_frame
		fail = link.listen("127.0.0.1",5,port)
		if fail.is_empty():
			var invite := FileAccess.open(path,FileAccess.WRITE)
			invite.store_string(link.invitation)
			invite.close()
			print("PRIVATE_ROOM_READY")
	else:
		var code := FileAccess.get_file_as_string(path)
		if target=="decline":
			code = "0000000000000000" if code!="0000000000000000" else "1111111111111111"
		fail = link.join("127.0.0.1",code,"eye" if target=="decline" else target,port)
	var previous := Time.get_ticks_msec()
	while not done and fail.is_empty():
		await process_frame
		now = Time.get_ticks_msec()
		var delta := clampf((now-previous)/1000.0,0.0,0.1)
		previous = now
		if now-since>64000:
			fail = "timeout in "+state
			break
		if target=="host":
			_host(delta)
		else:
			_client()
	if fail.is_empty() and target!="decline" and winner!="survivors":
		fail = "inconsistent winner"
	if fail.is_empty():
		print("PRIVATE_OK role=%s winner=%s frames=%d skipped=%d lag_ms=%d peak_bytes=%d"%[target,winner,frames,dropped,lag,max_frame])
	else:
		printerr("FAIL: "+target+" "+fail)
	link.close()
	if game!=null:
		game.soundscape.stop_all()
		game.queue_free()
	link.queue_free()
	await process_frame
	await process_frame
	quit(0 if fail.is_empty() else 1)


func _start_client(ids: PackedByteArray) -> void:
	if ids.size()!=5 or target=="decline":
		fail = "unexpected admission"
	started = true
	if returned:
		if link.seat.epoch==old_epoch or link.seat.slot!=1:
			fail = "rejoin did not replace the input epoch"
		state = "deposit"
	else:
		state = "move" if target=="survivor" else "socket"
	transition = now


func _closed(reason: String) -> void:
	if target=="decline" and not started:
		done = true
	elif not done:
		fail = reason


func _reply(action: String, result: String, _id: int) -> void:
	if result!="ok":
		fail = "unexpected request result "+action+" "+result+" in "+state


func _host(delta: float) -> void:
	if not started:
		if not link.room.can_begin() or link.room.seats.size()!=2:
			return
		if not link.launch(game):
			fail = "launch failed"
			return
		started = true
		game.director.step(25.0)
		game.squad_world.state.set_live(true)
		game.elapsed = 25.0
		state = "move"
		transition = now
	if link.loading:
		return
	var d: TrialDirector = game.director
	if d.phase=="ended":
		if now-transition>1800:
			done = true
		return
	var actor: EyesSurvivor = game.actors[1]
	var ref: Link.Referee = link.referee
	game.elapsed += delta
	d.step(delta)
	game.socket_warning_left = maxf(0.0,game.socket_warning_left-delta)
	ref.prepare(game.elapsed)
	if state=="move":
		if not actor.remote_move.is_zero_approx():
			actor._physics_process(delta)
			motion_seen = true
		if motion_seen and d.eye_socket==1 and d.cooldowns.blink>0.0:
			actor.health = 58.0
			old_health = actor.health
			actor.global_position = game._mote_position(0)+Vector3(0,0.1,1)
			state = "pickup"
	if state=="pickup" and actor.carrying==0:
		state = "depart"
	if state=="depart" and not actor.remote:
		state = "reserve"
	if state=="reserve" and actor.remote:
		if actor.carrying!=-1 or actor.health!=old_health or not game.whispers.reachable(game,actor,0) or game.arena.mote_heights[0]>0.4:
			fail = "rejoin restored a fresh body"
		state = "deliver"
		returned = true
	if state=="deliver":
		if actor.carrying>=0:
			actor.global_position = EyesArena.STATIONS.silent+Vector3(0,0.1,2)
		elif d.motes_delivered<3:
			actor.global_position = game._mote_position(d.motes_delivered)+Vector3(0,0.1,1)
		else:
			actor.global_position = EyesArena.STATIONS.echoes+Vector3(0,0.1,2)
			state = "glyphs"
	if state=="glyphs" and d.seals.echoes:
		actor.global_position = EyesArena.STATIONS.relay+Vector3(0,0.1,2)
		state = "relay"
	var rate := ref.work(game.elapsed,delta)
	if d.phase=="hunt":
		d.charge_relay(delta*minf(1.8,rate) if rate>0.0 else delta,rate>0.0)
	if state=="relay" and d.phase=="escape":
		state = "exit"
		actor.global_position = EyesArena.EXIT_POSITION+Vector3(0,0.1,1)
	if d.phase=="ended":
		winner = d.winner
		transition = now
		if not returned or not motion_seen or d.escaped_count!=1 or d.seals.values().count(true)!=3:
			fail = "incomplete authority result"
		frames = link.snapshots
		max_frame = link.high_water
		if max_frame>Link.PAYLOAD:
			fail = "fixture exceeded packet size budget"
		print("DIRECT_SENT bytes=%d frames=%d"%[link.sent_bytes,frames])
	link.publish_frames(delta,d.phase=="ended")


func _packet(frame: Dictionary) -> void:
	received += 1
	max_frame = maxi(max_frame,Link.encode(frame).size())
	# Deterministic loss on periodic samples only. The terminal RPC must
	# still converge even when the immediately preceding packet was lost.
	if received%20==0 and frame.phase!="ended":
		dropped += 1
		return
	pending.append({"at":Time.get_ticks_msec()+lag,"data":frame})


func _send(action: String, arg := 0, attempt := 0) -> void:
	last_order = now
	sent += 1
	link.send_action(action,arg,attempt)


func _client() -> void:
	if not started:
		if not link.roster.is_empty() and sent==0:
			link.ready_up(true)
			sent += 1
		return
	if state=="rejoin":
		if now-transition>700:
			fail = link.rejoin()
			state = "waiting"
		return
	if state=="waiting":
		return
	while not pending.is_empty() and now>=pending[0].at:
		last = pending.pop_front().data
		frames += 1
		if last.phase=="ended":
			winner = last.winner
			if last.seals!=7 or (target=="eye" and not paid) or (target=="survivor" and not returned) or dropped==0:
				fail = "client result missing an earlier event"
			done = true
			return
		if target=="eye" and (last.has("own") or last.has("team")):
			fail = "private body fields at the Eye"
		if target=="survivor" and last.has("eye"):
			fail = "private Eye fields on the team"
	if last.is_empty() or last.phase=="preparation":
		return
	if target=="eye":
		if state=="socket":
			_send("socket",1)
			state = "watch"
		if last.socket==1 and last.eye.energy<100.0:
			paid = true
		return
	var own: Dictionary = last.own
	var actor: Vector3 = last.actors[1][1]
	if state=="move":
		if now>=next_frame:
			link.send_motion(Vector2(0,-0.5),Vector2.ZERO,0,0)
			next_frame = now+65
		if actor.distance_to(EyesArena.MOTE_POSITIONS[0])<2:
			_send("use")
			state = "carry"
		return
	if state=="carry":
		if own.cargo==0:
			old_epoch = link.seat.epoch
			returned = true
			link.close(true)
			last.clear()
			pending.clear()
			state = "rejoin"
			transition = now
		return
	if state=="deposit":
		if last.seals&1:
			if actor.distance_to(EyesArena.STATIONS.echoes)<3.0:
				_send("use")
				state = "symbols"
			return
		# The host fixture moves us between stations. Wait for a new
		# coherent sample before each pickup and deposit.
		if now-last_order>lag+190:
			if own.cargo>=0 and actor.distance_to(EyesArena.STATIONS.silent)<3:
				_send("use")
			elif own.cargo<0 and actor.distance_to(EyesArena.STATIONS.silent)>5:
				_send("use")
		return
	if state=="symbols":
		if last.seals&2:
			if actor.distance_to(EyesArena.STATIONS.relay)<3:
				_send("use")
				state = "relay"
			return
		var cue: Array = own.echo
		if cue.is_empty():
			return
		if cue[1]>=0 and cue[2] in range(4):
			sequence[cue[2]] = cue[1]
		if cue[2]>=4 and answer<4 and cue[3]==answer:
			if sequence.has(-1):
				fail = "a teaching cue never arrived"
				return
			_send("echo",sequence[answer],cue[0])
			answer += 1
		return
	if state=="relay" and last.phase=="escape" and actor.distance_to(EyesArena.EXIT_POSITION)<3.2:
		_send("use")
		state = "exit"
	if state=="relay" and own.work=="relay":
		# Deliberately lose the entire heartbeat stream for the wheel.
		# The exit below uses only the independent heartbeat channel.
		if now>=next_frame:
			next_frame = now+65
			link.send_motion(Vector2.ZERO,Vector2.ZERO,0,last.socket,own.lease)
	elif own.lease>0 and now-pulse>=205:
		pulse = now
		link.send_heartbeat(own.lease)
