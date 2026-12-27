extends "res://tests/test_inspection_routes.gd"
## Solo uses the Workshop input driver and the TAB grid, Squad issues Work.
## Run both roles against the actual Story Eye by default. To reproduce a
## particular run, pass -- [survivor|squad|both] [difficulty] [realm].
var route_failures := 0
var difficulty := "story"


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
	var rooms := ["carnival","dollhouse","void","archive"]
	var args := OS.get_cmdline_user_args()
	if args.size() > 3 or (args.size() and args[0] not in roles and args[0] != "both") \
			or (args.size() >= 2 and args[1] not in ["story","standard","ruthless"]) \
			or (args.size() == 3 and args[2] not in rooms):
		_reject("expected -- [survivor|squad|both] [story|standard|ruthless] [realm]")
		quit(1)
		return
	if args.size() >= 1 and args[0] != "both":
		roles = [args[0]]
	if args.size() >= 2:
		difficulty = args[1]
	if args.size() == 3:
		rooms = [args[2]]
	print("PRESSURE ",difficulty," ",rooms," ",roles)
	for id: String in rooms:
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
	print("Realm pressure: %d sessions, %d failures" % [roles.size()*rooms.size(),route_failures])
	quit(1 if route_failures else 0)


func _reject(reason: String) -> void:
	printerr("FAIL: ",reason)
	route_failures += 1


func _live() -> bool:
	return failure.is_empty() and game.elapsed < 240.0 and game.director.phase != "ended" and not game.punishment


func _match(role: String, seed_value: int, id: String) -> void:
	failure = ""
	distance = 0.0
	game.start_match(role,"Keeper",difficulty,seed_value,id)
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


# Advanced runs play the same rooms, using the HUD to sprint between
# contacts, take a low profile during waits and mend as soon as possible.
func _wait(frames: int) -> void:
	if difficulty == "story" or game.contract != "carnival":
		await super._wait(frames)
		return
	var moving := MOVEMENT.any(func(key): return Input.is_action_pressed(key))
	var dance := rules.trial_id == "marionette" and rules.hint().begins_with("[ ")
	var low := not moving and not dance and not Input.is_action_pressed("crouch")
	if low:
		Input.action_press("crouch")
	if moving and not dance and game.player.stamina >= 12.0:
		Input.action_press("sprint")
	for i in frames:
		if not _live():
			break
		if game.player.health <= 70.0 and game.player.ability_cooldown <= 0.0:
			_event("ability",true)
			_event("ability",false)
		await super._wait(1)
	Input.action_release("sprint")
	if low:
		Input.action_release("crouch")


func _cross() -> void:
	var room = game.hall.passage
	var rush: bool = difficulty == "ruthless" and room.id == "carnival"
	while _live() and game.inspection.travelling:
		# Use the boisterous shortcut on the first leg. On the way back,
		# the lower gallery offers a sheltered place to catch a breath.
		if rush and room.crossings == 0 and room.index == 1 and not room.shortcut:
			var boards: Vector3 = room.gates[room.side].position
			await _walk(boards + Vector3.FORWARD*1.35)
			await _tap()
			if _live() and not room.shortcut:
				failure = "Could not open the marked boards"
				return
		elif rush and room.crossings == 1 and room.index == 2:
			var rest: float = game.elapsed
			while _live() and not game.player_seen and game.player.health <= 70 and game.player.ability_cooldown > 0 and game.elapsed-rest < 35.0:
				await _wait(1)
		var start: float = game.elapsed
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
	print("SOLO_WING ",room.id," ",room.wing," completed=",room.crossings," hp=",game.player.health," breach=",room.shortcut)
