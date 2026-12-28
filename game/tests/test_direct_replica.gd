extends "res://tests/test_inspection_hall.gd"
const Fixture = preload("res://tests/direct_fixture.gd")
const Shape = preload("res://scripts/direct/frame_shape.gd")
const Link = preload("res://scripts/direct/link.gd")
var fixture := Fixture.new()


func _act(id: String, pressed := true) -> void:
	var event := InputEventAction.new()
	event.action = id
	event.pressed = pressed
	game._unhandled_input(event)


func _room() -> void:
	cases += 1
	var sheet = game.ui.direct_sheet
	_check(game.direct.link==null and not sheet.layer.visible,"offline until explicit open")
	sheet.entry.pressed.emit()
	_check(sheet.form.visible and sheet.layer.visible and game.direct.link.wire==null,"view does not begin a connection")
	_check(not sheet.retry.visible and "UDP" in sheet.status.text and not game.direct.is_processing(),"no expired return on first open")
	_check(sheet.selection.item_count==Link.Room.CONTRACTS.size() and "WHISPERS" in sheet.preview.text,"initial bay selection")
	sheet.selection.select(1)
	sheet.selection.item_selected.emit(1)
	_check("CLOCK" in sheet.preview.text,"show alternate rooms before creating a server")
	sheet.join_ip.text = "0.0.0.0"
	sheet.join_code.text = "abcdef0123456789"
	sheet.join.pressed.emit()
	_check(game.direct.link.wire==null and "private" in sheet.status.text,"no wildcard dial")
	sheet.back.pressed.emit()
	_check(not sheet.layer.visible and sheet.join_code.text.is_empty(),"close masks the invite")
	game.direct.link.queue_free()
	game.direct.link = null


func _schema() -> void:
	cases += 1
	for peer in fixture.states:
		var slot: int = fixture.room.slot_of(peer)
		for state in fixture.states[peer]:
			var encoded := Link.encode(state)
			var frame := Link.decode(encoded)
			_check(Shape.valid(frame,slot,7),"server sends a valid state %d / %s"%[peer,frame.get("rev")])
			_check(encoded.size()<Link.PAYLOAD,"seven-seat test fits MTU")
			_check(not Shape.valid(frame,1 if slot==-1 else -1,7),"role cannot change midstream")
			_check(not Shape.valid({"phase":"ended"},slot,7),"reject partial frame")
			var old: Vector2 = frame.levers
			for bad in [Vector2(-1,0),Vector2.INF,Vector2(0,NAN),Vector2(18,23),{},1]:
				frame.levers = bad
				_check(not Shape.valid(frame,slot,7),"two bounded lever timers required")
			frame.levers = old
			frame.aim = Vector2(NAN,0)
			_check(not Shape.valid(frame,slot,7),"reject nonfinite aim")
	var unsafe: Dictionary = fixture.states[Fixture.BODY][1].duplicate(true)
	unsafe.own.erase("winded")
	_check(not Shape.valid(unsafe,1,7),"no ambiguous sprint recovery")
	unsafe.own.winded = 0
	_check(not Shape.valid(unsafe,1,7),"boolean sprint state only")
	unsafe = fixture.states[Fixture.BODY][1].duplicate(true)
	unsafe.traps[0][0] = 1000000000
	_check(not Shape.valid(unsafe,1,7),"reject invalid geometry index")
	unsafe = fixture.states[Fixture.BODY][1].duplicate(true)
	unsafe.actors[0][0] = 6
	_check(not Shape.valid(unsafe,1,7),"no duplicate body")
	unsafe = fixture.states[Fixture.BODY][1].duplicate(true)
	unsafe.hunters[0][7][0] = Vector3.INF
	_check(not Shape.valid(unsafe,1,7),"check filament endpoints")
	for peer in fixture.states:
		var slot: int = fixture.room.slot_of(peer)
		unsafe = fixture.states[peer][1].duplicate(true)
		var view: Dictionary = unsafe.eye if slot==-1 else unsafe.team
		for rows in [[[3,Vector3.ZERO]],[[1,Vector3.UP]],[[0,Vector3.INF]],[[2,Vector3(0,0,24)]],[[1,Vector3.ZERO],[1,Vector3.RIGHT]],[]]:
			view.motes = rows
			_check(Shape.valid(unsafe,slot,7)==rows.is_empty(),"validate unique in-bounds floor objects per role")
		view.erase("motes")
		_check(not Shape.valid(unsafe,slot,7),"no stale objects on missing data")
	for peer in fixture.states:
		var slot: int = fixture.room.slot_of(peer)
		unsafe = fixture.states[peer][1].duplicate(true)
		unsafe.effects.iris = [unsafe.time,true]
		_check(Shape.valid(unsafe,slot,7),"public command effort")
		for flash in [[-2,true],[unsafe.time+0.01,true],[unsafe.time-1.,false],[NAN,false],[unsafe.time,0],[unsafe.time,true,1],{}]:
			unsafe.effects.iris = flash
			_check(not Shape.valid(unsafe,slot,7),"reject an invalid command tell")
		unsafe.effects.erase("iris")
		unsafe.effects.bell = [1,Vector3(24,1.2,-6)]
		_check(Shape.valid(unsafe,slot,7),"legitimate sound sector")
		unsafe.effects.bell = [2,EyesArena.STATIONS.silent+Vector3.UP*1.6]
		_check(Shape.valid(unsafe,slot,7),"legitimate basin toll")
		for bell in [[1,Vector3(-11.21,1.2,0)],[1,Vector3.INF],[],[-1,Vector3(0,1.2,0)],[4,Vector3(42,1.2,0)]]:
			unsafe.effects.bell = bell
			_check(not Shape.valid(unsafe,slot,7),"reject invalid acoustic origin")
	unsafe = fixture.states[Fixture.BODY][1].duplicate(true)
	for row in [[121.,0.,0.,0.,-1],[0.,INF,0.,0.,1],[1.,0.,2.,0.,0],[1.,0.,1.,4.,0],[1.,1.,1.,1.,3],{},[3.]]:
		unsafe.own.meter = row
		_check(not Shape.valid(unsafe,1,7),"reject invalid noise gauge")
	unsafe = fixture.states[Fixture.BODY][1].duplicate(true)
	unsafe.own.echo = [1,3,-2,0]
	_check(Shape.valid(unsafe,1,7),"private crossed impression")
	for row in [[0,0,1,1],[1,1,5,0],[1,0,-3,0],[1,-1.0,3,1],[1,2,4,0],[1,3,-1,0]]:
		unsafe.own.echo = row
		_check(not Shape.valid(unsafe,1,7),"valid typed beat and visible glyph required")
	_check(Link.decode(PackedByteArray()).is_empty(),"empty datagram")
	unsafe = {"s":"x".repeat(9000)}
	_check(Link.encode(unsafe).is_empty(),"bounded uncompressed payload")


func _seat(peer: int) -> void:
	cases += 1
	var eye := peer==Fixture.EYE
	var wire := fixture.connect_view(game,peer)
	var client = game.direct.replica
	_check(client!=null and game.direct.active and game.mode==("eye" if eye else "survivor"),"playable role")
	if client==null:
		return
	_check(game.director.echo_sequence.is_empty(),"no authority secret in the display director")
	for i in client.bodies.size():
		var body: EyesSurvivor = client.bodies[i]
		_check(not body.is_physics_processing() and Link.Views.identity(body)==fixture.ids[i],"correct rig and no local physics")
	_check(fixture.show(game,peer,0) and game.ui.hud.visible,"first complete frame reveals HUD")
	_check(fixture.show(game,peer,1) and game.director.phase=="hunt","join the hunt")
	_check(game.shadows.size()==1 and game.shadows[0].node.snare!=null and not game.shadows[0].node.snare.armed,"remote hunter with unarmed pins")
	_check(game.powers.warned>0 and game.powers.witness!=null and game.traps[2].state=="warning","warning and double")
	_check(fixture.show(game,peer,0) and game.director.phase=="hunt","ignore older state")
	var frame: Dictionary = client.last.duplicate(true)
	frame.rev += 1
	if not eye:
		frame.own.cargo = 0
		frame.own.meter = [83.,0.9,0.8,0.,-1]
		game.soundscape.captions.clear()
		_check(client.apply(frame) and game.soundscape.captions.key=="crazing","private warning comes from a permitted snapshot")
		client.hud()
		_check(game.ui.whisper_meter.visible and "STOP" in game.ui.whisper_meter.condition.text,"server needle reaches the local HUD")
		frame = frame.duplicate(true)
		frame.rev += 1
		frame.own.meter = [82.,0.,0.,3.45,-1]
	var centre: Vector3 = game.get_viewport().get_camera_3d().global_position
	var origin := Vector3(snappedf(centre.x,6.),1.2,snappedf(centre.z,6.))
	frame.effects.bell = [1,origin]
	game.soundscape.captions.clear()
	_check(client.apply(frame) and game.soundscape.captions.key=="clapper","strike audible for both roles")
	game.soundscape.captions.clear()
	frame = frame.duplicate(true)
	frame.rev += 1
	_check(client.apply(frame) and game.soundscape.captions.key.is_empty(),"repeated views do not restart the bell")
	frame = frame.duplicate(true)
	frame.rev += 1
	frame.effects.iris = [frame.time-0.18,true]
	_check(client.apply(frame),"replicate physical socket effort")
	client.hud()
	var node = game.arena.eyes[frame.socket]
	_check(node.charge>0.7 and node.charge<0.75 and game.ui.eye_label.text.begins_with("SURGE"),"late tell has a matching HUD and remaining time")
	node.animate(0.1,false)
	var before: float = node.charge
	frame = frame.duplicate(true)
	frame.rev += 1
	game.soundscape.captions.clear()
	_check(client.apply(frame) and node.charge==before and game.soundscape.captions.key.is_empty(),"the same tell cannot restart on another packet")
	# Resume the canned sequence, which has its own monotonically increasing IDs.
	for index in range(2,fixture.states[peer].size()):
		fixture.states[peer][index].rev += 6
	var point := Vector3(1,0,18)
	client.stage._motes([[1,point]])
	_check(game.arena.motes[1].visible and not game.arena.motes[0].visible and game._mote_position(1)==point,"each peer sees only advertised glass")
	_check(game.arena.mote_heights[1]<0.4 and game.arena.cradles[1].position==EyesArena.MOTE_POSITIONS[1],"dropped glass without migrating stand")
	client.stage._motes([])
	_check(not game.arena.motes[1].visible,"no afterimage on removal")
	game.ui.minimap.show()
	client.hud()
	_check(game.ui.map_whispers.is_empty(),"no stale floor markers on a client")
	game.ui.minimap.hide()
	client.stage._motes([[1,EyesArena.MOTE_POSITIONS[1]]])
	_check(game.arena.motes[1].visible and game.arena.mote_heights[1]>1.4,"recovered capsule returns to holder height")
	game.ui.minimap.show()
	client.hud()
	_check(game.ui.map_whispers.size()==(0 if eye else 1),"whisper recovery map is survivor-only")
	game.ui.minimap.hide()
	game._pause()
	_check(game.ui.pause_panel.visible and not paused and game.direct.overlay and "CONTINUES" in game.ui.pause_notice.text,"private pause is local")
	var count := wire.inputs.size()
	_act("ability")
	_check(count==wire.inputs.size(),"no menu command leak")
	game._resume()
	_check(not game.direct.overlay and not game.ui.pause_panel.visible,"resume")
	if eye:
		_act("choice_2")
		_act("eye_plate")
		_act("witness")
		_check(wire.inputs==[["socket",1,0],["plate",0,0],["witness",0,0]],"Eye sends visible socket with intents")
		_check(game.director.eye_socket==0,"no speculative paid switch")
		_check(game.actors.filter(func(a): return a.visible).size()==client.last.actors.size(),"Eye renders only authorized bodies")
	else:
		_check(game.player==client.bodies[1] and game.player.health==73 and game.ui.squad_size==7,"own position and health")
		_check(client.stage.signals.size()==1 and "HOST ONLY" in game.ui.squad_keys_label.text,"only host orders AI")
		_act("ability")
		_act("jump")
		_act("next_ping")
		_act("ping")
		_check(wire.inputs==[["ability",0,0],["jump",0,0],["signal",1,0]],"named survivor actions")
	_check(fixture.show(game,peer,2) and game.director.relay_progress>0.50,"cosmetic rewind cannot decrease server progress")
	_check(game.shadows[0].node.snare.armed and game.powers.dark_left>0 and game.traps[2].state=="active","live filament and sector")
	if not eye:
		_check(game.echo_open and game.ui.echo_panel.visible and game.echo_showing,"operator receives the current cue")
		client._symbol([client.cue[0],3,-2,0])
		_check(game.ui.echo_stamps[3].crossed and game.echo_showing and game.arena.workshop.lit==-1,"crossed cue on guest without a physical key")
		count = wire.inputs.size()
		game._echo_input(2)
		_check(wire.inputs.size()==count,"no early answer")
	_check(fixture.show(game,peer,3),"post-teaching frame")
	_check(game.shadows.is_empty() and not game.powers.rim.visible and game.powers.witness==null and game.traps[2].state=="idle","effects expire without a local simulation")
	if not eye:
		game._echo_input(1)
		_check(wire.inputs.back()[0]=="echo" and wire.inputs.back()[2]==client.cue[0],"answer includes the attempt")
	_check(fixture.show(game,peer,4),"relay frame")
	game.ui.work_dial.step(game)
	_check(not game.ui.work_dial.visible if eye else game.ui.work_dial.visible and game.ui.work_dial.title=="WHEEL","wheel work restricted to operator")
	if not eye:
		_check(not game.echo_open and not game.ui.echo_panel.visible,"server ends the cue")
		game.controls.options.toggle_interact = false
		Input.action_press("interact")
		_act("interact")
		client.tick(0.1)
		_check(wire.pulses==[client.last.own.lease],"heartbeat spends the right lease")
		_check(wire.turns.back()[4]==client.last.own.lease,"held movement sample uses the same server lease")
		Input.action_release("interact")
		_act("interact",false)
		_check(wire.inputs.back()[0]=="stop" and not client.channeling,"release")
		client.tick(0.1)
		_check(wire.turns.back()[4]==0,"no lease in movement after release")
		var cancelled: Dictionary = client.last.own.duplicate(true)
		cancelled.lease = 0
		cancelled.work = ""
		client.channeling = true
		client._own(cancelled,false)
		_check(not client.channeling and "Wheel released" in game.ui.notification.text,"host ends a held wheel")
		client.last.own.work = "dress"
		client.held_action = "dress"
		client.channeling = true
		var stock: int = game.kit.bandages
		client._own(cancelled,false)
		_check(not client.channeling and "Dressing interrupted" in game.ui.notification.text and game.kit.bandages==stock,"interrupted dressing is visible and free")
		game.ui.toast("",0.0)
		client._own(cancelled,false)
		_check(game.ui.notification.text.is_empty(),"released actions do not repeat an interruption")
	_check(fixture.show(game,peer,5) and game.direct.finished and game.ui.result_panel.visible,"shared terminal view")
	_check(game.report.is_empty() and "NO REWARDS" in game.ui.result_stats.text and not game.ui.continue_button.visible,"no campaign write")
	game._return_to_menu()
	_check(not game.direct.active and game.player.is_physics_processing(),"restore offline controller")
	wire.queue_free()
	game.direct.link = null
	await process_frame


func _rejoin_at_pump(peer: int) -> void:
	cases += 1
	var wire := fixture.connect_view(game,peer)
	var client = game.direct.replica
	var data: Dictionary = fixture.states[peer][1].duplicate(true)
	data.levers = TrialDirector.RETURN-Vector2(.94,.275)
	data.progress[2] = .52
	_check(client.apply(Link.decode(Link.encode(data))),"resume using one mid-travel snapshot")
	var aux = game.arena.workshop.levers
	_check(absf(aux.length-2.25)<.0001 and aux.lamp.visible,"first frame restores halfway shade")
	_check(absf(game.arena.relay_wheel.rotation.z-.52*24.)<.0001,"first frame restores wheel")
	var old := data
	data = old.duplicate(true)
	data.rev += 1
	data.time += .68
	data.levers -= Vector2.ONE*.68
	data.progress[2] = 1./3.
	_check(client.apply(data) and aux.length==4.5 and absf(game.arena.relay_wheel.rotation.z-8.)<.0001,"deployed roof and falling reading")
	_check(client.apply(old) and aux.length==4.5,"old snapshot cannot retract blind")
	game._return_to_menu()
	wire.queue_free()
	game.direct.link = null
	await process_frame


func _run() -> void:
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "private-test"
	game.qa_done = true
	_room()
	await fixture.stage(game)
	_schema()
	await _rejoin_at_pump(Fixture.BODY)
	await _rejoin_at_pump(Fixture.EYE)
	await _seat(Fixture.BODY)
	await _seat(Fixture.EYE)
	game.start_match("survivor","Veil","standard",13)
	_check(game.player.camera.current and game.player.active and game.player.is_physics_processing() and not game.direct.active,"offline after visiting both roles")
	game._pause()
	_check(paused,"offline pause still freezes the simulation")
	game._resume()
	game._return_to_menu()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Private player views: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)
