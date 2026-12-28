extends SceneTree
## Ordinary-input completion of the inspection hall. The driver reads the
## visible clues and positions, and sends movement and interaction actions.
## No transforms, clocks or progress values are injected into the game.

const MAIN_SCENE = preload("res://scenes/main.tscn")
const Rules = preload("res://scripts/annex_trials.gd")
const MOVEMENT = ["move_left", "move_right", "move_forward", "move_back"]
var game
var rules: Rules
var failure: String = ""
var distance: float = 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.physics_ticks_per_second = 60
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "test-only-no-file"
	game.qa_done = true
	var failures := 0
	var sessions := 0
	for id: String in Rules.IDS:
		failure = ""
		distance = 0.0
		if not game.start_practice(id, "Keeper", 271126):
			printerr("FAIL: could not start " + id)
			failures += 1
			continue
		game.soundscape.set_enabled(false)
		rules = game.director.annex
		await _wait(3)
		while _live():
			var stage := rules.stage
			await _section(id, stage)
			if _live() and rules.stage == stage:
				failure = "Checkpoint did not advance"
		_stop()
		Input.action_release("interact")
		Input.action_release("jump")
		var events := 0
		var results := 0
		for event: Dictionary in game.event_log:
			events += 1 if event.kind == "practice_completed" else 0
			results += 1 if event.kind == "result" else 0
		var success: bool = failure.is_empty() and rules.errors == 0 and rules.completed and game.director.practice.completed \
			and game.director.phase == "ended" and events == 1 and results == 0 and distance > 1.0 and game.player.health == 100.0
		if not success:
			failures += 1
			printerr("FAIL: %s stage %d at %s · %s · %s · %s" % [id, rules.stage, _feet(), failure, rules.feedback, rules.hint()])
		print("INSPECTION_ROUTE_RESULT " + JSON.stringify({"trial_id": id, "success": success, "errors": rules.errors,
			"seconds": snappedf(game.director.practice.elapsed, 0.01), "distance": snappedf(distance, 0.01), "events": events}))
		sessions += 1
		await process_frame
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Inspection ordinary-input routes: %d sessions, %d failures" % [sessions, failures])
	quit(1 if failures > 0 else 0)


func _feet() -> Vector3:
	var p: Vector3 = game.hall.to_local(game.player.global_position)
	return Vector3(p.x, 0, p.z)


func _live() -> bool:
	return failure.is_empty() and game.director.phase == "practice"


func _wait(frames: int) -> void:
	for i in range(frames):
		if not _live():
			return
		var previous := _feet()
		await physics_frame
		distance += previous.distance_to(_feet())
		if game.director.practice.elapsed > 150.0:
			failure = "Route timeout"
		elif rules.errors > 0:
			failure = "Rejected action or failed hazard"


func _stop() -> void:
	for key in MOVEMENT:
		Input.action_release(key)
	Input.action_release("crouch")


func _walk(target: Vector3, brace: bool = false) -> void:
	if not _live():
		return
	if brace:
		Input.action_press("crouch")
	for tick in range(600):
		var direction := target - _feet()
		if not _live() or direction.length() < (0.32 if brace else 0.55):
			break
		# Analog stick strengths control both axes without writing the camera.
		var local: Vector3 = game.player.global_basis.inverse() * direction.normalized()
		for i in range(4):
			var strength: float = [-local.x, local.x, -local.z, local.z][i]
			if strength > 0.0:
				Input.action_press(MOVEMENT[i], strength)
			else:
				Input.action_release(MOVEMENT[i])
		await _wait(1)
	_stop()
	await _wait(12)
	if _live() and _feet().distance_to(target) > 0.8:
		failure = "Movement stalled en route to %s" % target


func _event(action: String, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


func _tap() -> void:
	if not _live():
		return
	_event("interact", true)
	await _wait(2)
	_event("interact", false)
	await _wait(2)


func _use(point: Dictionary) -> void:
	await _walk(point.position)
	await _tap()


func _section(id: String, stage: int) -> void:
	var points: Array[Dictionary] = game.hall.points
	match id:
		"labyrinth":
			if stage == 3:
				await _use(points[0])
				return
			var z: float = points[0].position.z
			var lane: Vector3
			for i in range(3):
				if points[i].label == "OPEN":
					lane = points[i].position
			await _walk(Vector3(lane.x, 0, z + 3.0))
			# Wait in the service spine for a fresh six-second opening.
			while _live() and not rules.hint().contains("Shift in 5."):
				await _wait(1)
			if not _live():
				return
			for point in game.hall.points:
				if point.label == "OPEN":
					lane = point.position
			await _walk(Vector3(lane.x, 0, z + 3.0))
			await _walk(Vector3(lane.x, 0, z - 3.0))
			await _walk(Vector3(points[3].position.x, 0, z - 3.0))
			await _use(points[3])
		"threads", "abyss":
			await _use(points[0])
			await _walk(points[1].position, true)
			if id == "threads":
				await _tap()
			elif _live():
				_event("interact", true)
				await _wait(70)
				_event("interact", false)
				await _wait(2)
		"illusions":
			for point in points:
				if rules.hint().contains(point.label):
					await _use(point)
					await _wait(65)
					return
		"glass":
			if stage == 3:
				await _use(points[0])
				return
			for point in points:
				if point.label.contains("SHIELD"):
					await _use(point)
					if point.label == "LOW SHIELD":
						Input.action_press("crouch")
					await _wait(245)
					Input.action_release("crouch")
					return
		"babel":
			var load_target: int = points[3].label.get_slice(" ", 1).to_int()
			for i in range(3):
				if i + 1 != 6 - load_target:
					await _use(points[i])
			await _use(points[3])
		"mirrors":
			var arrow := "LEFT" if rules.hint().contains("LEFT") else "RIGHT"
			for i in range(3):
				await _use(points[i])
				if _live() and game.hall.points[i].label == arrow + " / scratch":
					await _tap()
					for tick in 90:
						if not _live() or not rules.hint().contains("rises"):
							break
						await _wait(1)
					await _walk(points[i].position+Vector3.FORWARD*3.95)
					return
		"chains":
			var light := 0 if points[0].label == "LIGHT" else 1
			await _use(points[light])
			await _use(points[1 - light])
			await _use(points[2])
		"marionette":
			await _use(points[0])
			while _live() and rules.stage == stage:
				var cue := rules.hint()
				if cue.begins_with("[ "):
					match cue.get_slice(" ", 1):
						"BOW":
							Input.action_press("crouch")
						"JUMP":
							_event("jump", true)
						"STEP":
							Input.action_press("move_forward")
					await _wait(8)
					_event("jump", false)
					_stop()
				await _wait(1)
		"spiral":
			await _use(points[0])
			await _walk(points[1].position)
			await _use(points[2])
		"time":
			await _use(points[0])
			await _walk(points[1].position + Vector3.BACK * 1.2)
			await _tap()
			await _use(points[2])
		"gauntlet":
			if stage == 0:
				await _walk(points[0].position + Vector3.BACK * 2.0)
				while _live() and game.hall.points[0].label != "DARK":
					await _wait(1)
			elif stage == 1:
				await _walk(points[0].position)
			await _walk(points[1].position, stage == 2)
			await _tap()
		"carousel":
			await _walk(Vector3(0, 0, 7))
			while _live() and rules.stage == stage:
				for point in game.hall.points:
					if point.label == "OPEN" and _feet().distance_to(point.position) < 1.2:
						await _tap()
						return
				await _wait(1)
		"masks":
			await _use(points[Rules.THREATS.find(points[3].label)])
			await _use(points[3])
			await _use(points[4])
		"bone":
			var route := stage % 2
			await _use(points[route])
			await _use(points[route + 2])
			if route == 0:
				await _use(points[4])
			await _use(points[5])
		"whispers":
			await _use(points[0])
			if not _live():
				return
			var claims: Array[Dictionary] = game.hall.points
			for i in range(1, 4):
				var parts: PackedStringArray = claims[i].label.split(" > ")
				if parts[0] == claims[0].label:
					await _use(points[1 + Rules.LANES.find(parts[1])])
					return
