extends "res://tests/test_inspection_hall.gd"
## Real trial operator and normal navigation, through both side loops to the
## exit. The human Eye issues no commands in this fixture.
const Plan = preload("res://scripts/realm_plan.gd")


func _run() -> void:
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture"
	game.qa_done = true
	game.ui.settings.audio = false
	for id: String in Plan.NAMES:
		await _play(id)
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Realm routes: %d cases, %d assertions, %d failures" % [cases,assertions,failures])
	quit(1 if failures or cases != 4 else 0)


func _play(id: String) -> void:
	cases += 1
	game.start_match("eye","Keeper","story",1,id)
	if game.inspection == null or game.hall.passage == null:
		_check(false,id+" has a physical room")
		return
	var room = game.hall.passage
	var director: TrialDirector = game.director
	var path := {}
	var last_step := -1
	var heights := Vector2.ZERO
	var stalled := 0.0
	while director.phase != "ended" and game.elapsed < 260:
		await physics_frame
		if game.inspection.travelling:
			var carrier: EyesSurvivor = game.inspection.operator
			heights.x = minf(heights.x,carrier.global_position.y)
			heights.y = maxf(heights.y,carrier.global_position.y)
			var progress: int = room.crossings*Plan.CONTACTS+room.index
			if last_step != progress:
				stalled = 0.0
				last_step = progress
				path[room.side] = true
				print("CROSSING ",id," ",room.wing," ",progress," ",snappedf(game.elapsed,0.01))
			stalled += 1.0/60.0
			if stalled > 30.0:
				break
	_check(heights.x < -2.72 and heights.y > 2.72,id+" carrier physically descends and climbs")
	_check(path.has(-1) and path.has(1),id+" traversed both wings")
	_check(last_step == 2*Plan.CONTACTS-1 and room.crossings == 2,id+" passed all eight contacts")
	_check(director.seals.values().count(true) == 3,id+" earned three seals")
	_check(director.winner == "survivors" and director.escaped_count == 1,id+" reached the exit")
	print("REALM_ROUTE ",id," ",director.trial_set.slot_trials.values()," crossings=",room.crossings,
		" winner=",director.winner," elapsed=",snappedf(game.elapsed,0.01))
	if director.winner != "survivors":
		var op: EyesSurvivor = game.inspection.operator
		if op != null:
			print("STALLED ",director.annex.hint()," at ",game.hall.to_local(op.global_position),
				" aiming ",game.hall.to_local(op.move_target)," waypoint ",room.station.position)
	game._return_to_menu()
	await process_frame
