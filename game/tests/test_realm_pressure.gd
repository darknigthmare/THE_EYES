extends "res://tests/test_inspection_routes.gd"
## Solo uses the Workshop input driver and the TAB grid, Squad issues Work.
## Both sessions run with the actual Story Eye and normal clock. Pass one
## optional role after -- to split the suite across workers.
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
	var roles := ["survivor","squad"]
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		if args.size() != 1 or args[0] not in roles:
			quit(1)
			return
		roles = [args[0]]
	for id: String in ["carnival","dollhouse","void","archive"]:
		for role: String in roles:
			await _match(role,1,id)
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
	print("Realm pressure: %d sessions, %d failures" % [roles.size()*4,route_failures])
	quit(1 if route_failures else 0)


func _reject(reason: String) -> void:
	printerr("FAIL: ",reason)
	route_failures += 1


func _live() -> bool:
	return failure.is_empty() and game.elapsed < 240.0 and game.director.phase != "ended" and not game.punishment


func _match(role: String, seed_value: int, id: String) -> void:
	failure = ""
	distance = 0.0
	game.start_match(role,"Keeper","story",seed_value,id)
	if game.inspection == null or game.director.is_practice() or game.hall == null:
		_reject("missing match for "+role)
		return
	if role == "squad":
		_event("squad_work",true)
		await physics_frame
		_event("squad_work",false)
	var director: TrialDirector = game.director
	while _live():
		rules = director.annex
		if game.inspection.travelling and role == "survivor":
			await _cross()
			continue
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
	var ok: bool = failure.is_empty() and director.winner == "survivors" and director.escaped_count == 1 and seals == 3 and results == 1 \
		and game.hall.passage.crossings == 2 and not game.punishment_used
	print("REALM_MATCH ",id," ",role," ",director.trial_set.slot_trials.values()," seals=",seals," results=",results,
		" elapsed=",snappedf(game.elapsed,0.01)," wounds=",game.metrics.wounds," summons=",game.metrics.shadows_called," win=",director.winner)
	if not ok:
		_reject(role+" "+failure+" "+director.phase+" "+director.annex.trial_id+" "+director.annex.hint())
	await process_frame

func _cross() -> void:
	var room = game.hall.passage
	var start: float = game.elapsed
	while _live() and game.inspection.travelling:
		var goal: Vector3 = room.station.global_position
		var point: int = room.index
		var data := {"path":game._path(game.player.global_position,goal),"path_index":0,"target":goal}
		while _live() and game.inspection.travelling and room.index == point:
			if game.elapsed-start > 42.0:
				failure = "Crossing stalled %s toward %s" % [_feet(),room.station.position]
				break
			var direction: Vector3 = game._path_direction(game.player.global_position,data)
			var local: Vector3 = game.player.global_basis.inverse()*direction
			for i in range(4):
				var strength: float = [-local.x, local.x, -local.z, local.z][i]
				if strength > 0.0:
					Input.action_press(MOVEMENT[i], strength)
				else:
					Input.action_release(MOVEMENT[i])
			await _wait(1)
		_stop()
	print("SOLO_WING ",room.id," ",room.wing," completed=",room.crossings," hp=",game.player.health)
