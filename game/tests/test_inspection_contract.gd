extends "res://tests/test_inspection_routes.gd"
## Three competitive sessions. Human movement uses the same informed input
## driver as the Workshop. The Eye seat deliberately issues no commands.
var route_failures := 0


func _run() -> void:
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture"
	game.qa_done = true
	game.ui.settings.audio = false
	var journal: Dictionary = game.practice_journal.duplicate(true)
	var ledger := FileAccess.get_sha256("user://last_observance.json") if FileAccess.file_exists("user://last_observance.json") else ""
	for row in [["survivor",2],["eye",1],["squad",3]]:
		await _match(row[0],row[1])
	game.start_match("survivor","Keeper","story",271126,"first")
	await physics_frame
	if game.hall != null or game.inspection != null or game.arena.eyes[0].get_parent() != game.arena \
			or game.arena.trap_meshes[0].get_parent() != game.arena or game.socket_points != EyesArena.SOCKETS \
			or game.trap_points != EyesArena.TRAP_POSITIONS or game.navigation.region != Rect2i(-25,-22,51,45):
		_reject("standard arena was not restored")
	if journal != game.practice_journal or (FileAccess.get_sha256("user://last_observance.json") if FileAccess.file_exists("user://last_observance.json") else "") != ledger:
		_reject("a test session wrote a ledger")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Inspection matches: 3 sessions, %d failures" % route_failures)
	quit(1 if route_failures else 0)


func _reject(reason: String) -> void:
	printerr("FAIL: ",reason)
	route_failures += 1


func _live() -> bool:
	return failure.is_empty() and game.elapsed < 180.0 and game.director.phase != "ended" and not game.punishment


func _match(role: String, seed_value: int) -> void:
	failure = ""
	distance = 0.0
	game.start_match(role,"Keeper","story",seed_value,"inspection")
	if game.inspection == null or game.director.is_practice() or game.hall == null:
		_reject("missing match for "+role)
		return
	if role == "squad":
		game.squad_world.set_order("work")
	var director: TrialDirector = game.director
	while _live():
		rules = director.annex
		if role != "survivor" or director.phase == "preparation" or rules != game.hall.rules:
			await physics_frame
			continue
		if director.phase == "escape":
			await _walk(game.inspection.EXIT)
			Input.action_press("interact")
			await _wait(96)
			Input.action_release("interact")
			break
		if game.player.health < 75:
			_event("ability",true)
			_event("ability",false)
		var stage := rules.stage
		await _section(rules.trial_id,stage)
		if _live() and rules.stage == stage:
			failure = "stalled in "+rules.trial_id
	_stop()
	Input.action_release("interact")
	var seals := 0
	var results := 0
	for event in game.event_log:
		if event.kind == "seal":
			seals += 1
		elif event.kind == "result":
			results += 1
		elif event.kind == "practice_completed":
			_reject("practice event in "+role)
	var ok := failure.is_empty() and director.winner == "survivors" and director.escaped_count == 1 and seals == 3 and results == 1
	print("INSPECTION_MATCH ",role," ",director.trial_set.slot_trials.values()," seals=",seals," results=",results,
		" elapsed=",snappedf(game.elapsed,0.01)," wounds=",game.metrics.wounds," win=",director.winner)
	if not ok:
		_reject(role+" "+failure+" "+director.phase+" "+director.annex.trial_id+" "+director.annex.hint())
	await process_frame
