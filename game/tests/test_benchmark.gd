extends "res://tests/test_inspection_hall.gd"
## Exercise the same sampler as the export. Never replace a player's reports.

const Bench = preload("res://scripts/benchmark.gd")
var checked_focus := false
var checked_hero := false
var drifted := false


func _records() -> Array[String]:
	var result: Array[String] = [_ledger()]
	for name in ["settings.cfg","practice_records.json","profile.json","comparison.json","comparison.txt"]:
		var path: String = "user://"+name
		result.append(FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "missing")
	return result


func _probe() -> void:
	if not game.profiling:
		return
	if not checked_focus:
		_check(root.gui_disable_input and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED,"ignore mouse motion while measuring")
		game._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
		_check(not paused,"losing focus does not change to a pause menu")
		paused = false
		checked_focus = true
	if game.director.is_practice():
		Input.action_press("crouch")
		Input.action_press("move_forward")
		checked_hero = true
		var hero: EyesSurvivor = game.player
		if not hero.controls_locked or hero.crouching or absf(hero.velocity.z) > 0.001:
			drifted = true


func _run() -> void:
	var before := _records()
	var blocked := root.gui_disable_input
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	process_frame.connect(_probe)
	cases += 1
	var baseline := await Bench.sample(game,PackedStringArray(["1","balanced"]))
	process_frame.disconnect(_probe)
	Input.action_release("crouch")
	Input.action_release("move_forward")
	_check(checked_focus and checked_hero and not drifted,"fixed view with held keyboard controls")
	_check(baseline.size() == 6 and baseline.all(func(row):
		return row.quality == "balanced" and is_equal_approx(row.scale,0.83) and row.frames == 3 and row.seed == 271126),"two original views and minimum sampling duration")
	_check(baseline.all(func(row):
		return (0<=row.p50_ms and row.p50_ms<=row.p95_ms and row.p95_ms<=row.p99_ms
		and row.visible_objects>=0 and row.primitives>=0
		and (row.video_bytes==null or row.video_bytes>0) and (row.texture_bytes==null or row.texture_bytes>0))),
		"ordered percentiles and explicit unavailable memory counters")
	_check(not game.profiling and root.gui_disable_input == blocked,"restore event handling")

	cases += 1
	var rooms := await Bench.sample(game,PackedStringArray(["3","compare","realms"]))
	_check(rooms.size() == 24,"two presets, four realms and three runs")
	for level in ["low","high"]:
		for room in TrialSet.Realm.NAMES:
			var runs: Array[int] = []
			for row in rooms:
				if row.mode == room and row.quality == level:
					_check(row.seed == 1 and row.frames == 3 and is_equal_approx(row.scale,0.67 if level == "low" else 1.0),"realm resolution, sample count and seed")
					runs.append(row.run)
			_check(runs == [1,2,3],room+" three runs on "+level)
	_check(_records() == before,"sampling preserves settings, records and prior reports")

	cases += 1
	var text := Bench.comparison(rooms)
	for room in TrialSet.Realm.NAMES.values():
		_check(text.count(room) == 2,room+" has two summary rows")
	if DisplayServer.get_name() == "headless":
		_check(text.contains("Simulation only"),"never label a headless capture as graphics timing")
	var example: Array[Dictionary] = rooms.slice(0,3,true)
	for i in 3:
		example[i].avg_ms = [11.0,12.0,155.0][i]
		example[i].p95_ms = [19.0,22.0,180.0][i]
		example[i].draw_calls = [212,184,199][i]
	var line := Bench.comparison(example).strip_edges().rsplit("\n",true,1)[-1]
	var fields := line.split(" ",false)
	_check(fields[-3] == "12.00" and fields[-2] == "22.00" and fields[-1] == "199","independent medians resist an outlier")

	game.queue_free()
	await process_frame
	await process_frame
	print("Benchmark: %d cases, %d assertions, %d failures" % [cases,assertions,failures])
	quit(1 if failures or cases != 3 else 0)
