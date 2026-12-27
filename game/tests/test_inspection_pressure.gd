extends "res://tests/test_inspection_hall.gd"
## Play each opening through the first seal. Use normal power costs and sight
## checks. A wall may hide a plate or an early finish may pre-empt the blink.


func _run() -> void:
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture"
	game.qa_done = true
	game.ui.settings.audio = false
	var exercised := {"mark":0,"trap":0,"summon":0,"blink":0}
	for i in Rules.IDS.size():
		await _opening(i+1,exercised)
	for power in exercised:
		_check(exercised[power] > 0,"used "+power+" against at least one operator")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Inspection pressure: %d cases, %d assertions, %d failures" % [cases,assertions,failures])
	quit(1 if failures else 0)


func _opening(seed_value: int, exercised: Dictionary) -> void:
	cases += 1
	game.start_match("eye","Keeper","story",seed_value,"inspection")
	var director: TrialDirector = game.director
	var trial: Rules = director.annex
	var used := {"mark":false,"trap":false,"summon":false,"blink":false}
	while game.elapsed < 85.0 and not director.seals.silent and director.phase != "ended":
		await physics_frame
		if director.phase != "hunt" or director.seals.silent:
			continue
		var actor: EyesSurvivor = game.inspection.operator
		if not used.mark and actor != null:
			used.mark = game._mark(actor)
		if not used.trap:
			used.trap = game._activate_trap(6)
		if not used.summon:
			used.summon = game._summon(game.hall.to_global(Vector3(0,0,6)))
		if not used.blink and game.elapsed >= 13.0:
			used.blink = game._set_socket(1)
	for power in used:
		if used[power]:
			exercised[power] += 1
	_check(trial.trial_id == Rules.IDS[seed_value-1], "seed selects the expected opening")
	_check(used.values().count(true) >= 2, trial.trial_id+" exposed to Eye powers")
	_check(trial.completed and director.seals.silent and director.phase == "hunt",trial.trial_id+" earned the first seal")
	print("INSPECTION_PRESSURE ",trial.trial_id," powers=",used," elapsed=",snappedf(game.elapsed,0.01),
		" wounds=",game.metrics.wounds," mistakes=",trial.errors)
	game._return_to_menu()
	await process_frame
