extends "res://tests/test_inspection_hall.gd"
## Walk from the normal spawn to both records in each realm. No transforms,
## speed, noclip, collision layers, door states or solution flags are assigned.
## Isolate exploration from combat. All gates and player physics run at 60 Hz.
const Layout = preload("res://scripts/record_plan.gd")
const Wing = preload("res://scripts/record_wing.gd")
const DT := 1.0/60
var steps := 0
var total_shifts := 0


func _run() -> void:
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.set_physics_process(false)
	for realm: String in Layout.NAMES:
		game.start_match("survivor","Keeper","standard",271126,realm)
		game.director.step(8.1)
		game.soundscape.set_enabled(false)
		await physics_frame
		await physics_frame
		var spawn: Vector3 = game.player.global_position
		for room: Wing in game.hall.passage.rooms:
			cases += 1
			var success := await _outing(room,spawn)
			_check(success,room.plan.title+" complete out and back with changing doors")
			if not success:
				print("RECORD STALLED ",realm," ",room.plan.title," at ",room.coords(game.player.global_position),
					" action=",room._action(game.player)," held=",room.held," state=",room.state," fitted=",room.fitted)
				break
			total_shifts += room.changed
			print("RECORD_ROUTE ",realm," ",room.plan.number," ",room.plan.clue()," shifts=",room.changed)
		game._return_to_menu()
		await process_frame
	_check(cases==8 and total_shifts>=8,"all eight physical visits include a change of access")
	_check(game.chronicle.snapshot().discoveries==255,"the Register holds all eight records")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Record routes: %d outings, %d ticks, %d shifts, %d assertions, %d failures"%[cases,steps,total_shifts,assertions,failures])
	quit(1 if failures>0 else 0)


func _step(room: Wing) -> void:
	steps += 1
	room.step(DT)
	await physics_frame


func _tap(room: Wing, action: String) -> void:
	for down in [true,false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await _step(room)


func _walk(room: Wing, goal: Vector3) -> bool:
	var actor: EyesSurvivor = game.player
	var path := PackedVector2Array()
	var index := 0
	var last := actor.global_position
	var last_phase := ""
	var start := steps
	var reached := false
	var target := Vector2(goal.x,goal.z)
	while steps-start<2200:
		var pos := Vector2(actor.global_position.x,actor.global_position.z)
		if pos.distance_to(target)<0.48 and absf(goal.y-actor.global_position.y)<0.32:
			reached = true
			break
		if (steps-start)%180==179:
			if actor.global_position.distance_to(last)<0.8:
				break
			last = actor.global_position
		if room.state!=last_phase or (steps-start)%60==0:
			path = game._path(actor.global_position,goal)
			last_phase = room.state
			index = 0
			if path.is_empty():
				break
		while index<path.size() and pos.distance_to(path[index])<0.44:
			index += 1
		var direction := (path[index] if index<path.size() else target)-pos
		actor.rotation.y = atan2(-direction.x,-direction.y)
		Input.action_press("move_forward")
		await _step(room)
	Input.action_release("move_forward")
	if not reached:
		print("WALK FAILED ",room.plan.title," from ",room.to_local(actor.global_position)," to ",room.to_local(goal),
			" next=",path.slice(index,index+3)," state=",room.state," opened=",room.opened)
	for i in 12:
		await _step(room)
	return reached


func _outing(room: Wing, spawn: Vector3) -> bool:
	var layout := room.plan
	var actor: EyesSurvivor = game.player
	for i in 2:
		var approach := layout.shelves[i]-Vector2(1.28,0)
		if not await _walk(room,room.to_global(layout.point(approach))):
			return false
		_check(room._action(actor)==str(i),layout.title+" reachable support "+str(i))
		await _tap(room,"interact")
		if room.held!=i or not game.trial_world.has_cargo(actor):
			return false
		_check(game.trial_world.cargo_source(actor)==room.works.bars[i],layout.title+" correct first person prop")
		if not await _walk(room,room.to_global(layout.point(Vector2(9,0)))):
			return false
		if i==0:
			await _tap(room,"drop")
			_check(room.held<0 and room.dropped[i],layout.title+" put down over walkable floor")
			await _tap(room,"interact")
			_check(room.held==i and not room.dropped[i],layout.title+" lift from floor again")
		await _tap(room,"interact")
		if not room.fitted[i] or game.trial_world.has_cargo(actor):
			return false
		_check(room.works.bridge.visible==(i==1),layout.title+" requires both supports")
	if not await _walk(room,room.to_global(layout.point(Vector2(15.65,0)))):
		return false
	await _tap(room,"interact")
	_check(not room.found and not room.works.book.visible,layout.title+" incorrect initial dial does not reveal the record")
	for turn in 4:
		if room.dial==layout.answer:
			break
		await _tap(room,"reverse")
	await _tap(room,"interact")
	_check(room.found and room.works.book.visible and room.reading>0,layout.title+" correct dial opens the book")
	_check(game.chronicle.snapshot().discoveries & (1<<layout.number)!=0,layout.title+" unlocks its own account")
	var selected := room.dial
	await _tap(room,"reverse")
	await _tap(room,"interact")
	_check(room.dial==selected and room.works.book.visible,layout.title+" stays unlocked when read again")
	if not await _walk(room,spawn):
		return false
	return not room.inside and actor.is_on_floor()
