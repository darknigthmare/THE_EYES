extends SceneTree
## Scene fixtures for all annex drills. The driver supplies movement samples
## to the rules. Each E action goes through player reach and world ray tests.

const MAIN_SCENE = preload("res://scenes/main.tscn")
const Rules = preload("res://scripts/annex_trials.gd")
const Driver = preload("res://tests/test_annex_trials.gd")
var game
var failures: int = 0
var assertions: int = 0
var cases: int = 0
var visits: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func _run() -> void:
	Engine.physics_ticks_per_second = 60
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.qa_capture = "test-only-no-file"
	game.qa_done = true
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	var ledger_before := _ledger()
	await _test_admission()
	await _test_glass_shelter()
	for id: String in Rules.IDS:
		await _test_drill(id)
	await _test_return()
	_check(_ledger() == ledger_before, "annex practice leaves the competitive ledger intact")
	game._return_to_menu()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Inspection hall: %d cases, %d assertions, %d failures" % [cases, assertions, failures])
	quit(1 if failures > 0 else 0)


func _ledger() -> String:
	return FileAccess.get_sha256("user://last_observance.json") if FileAccess.file_exists("user://last_observance.json") else "missing"


func _start(id: String) -> void:
	_check(game.start_practice(id, "Keeper", 271126), id + " starts")
	game.soundscape.set_enabled(false)
	await physics_frame
	await physics_frame
	game._physics_process(1.0 / 60.0)
	_check(game.hall != null and game.hall.visible and not game.arena.visible and not game.apparatus.visible, id + " has its own room")
	_check(game.director.phase == "practice" and game.director.practice.slot_id == "annex" and game.director.annex.trial_id == id,
		id + " has its own active rule set")
	_check(game.hall.to_local(game.player.global_position).is_equal_approx(Rules.SPAWN), id + " starts in the south vestibule")
	_check(game.bots.is_empty() and game.shadows.is_empty() and game.actors.size() == 1, id + " is a solo workshop drill")


func _place(local: Vector3) -> void:
	game.player.global_position = game.hall.to_global(local + Vector3.UP * 0.05)
	game.player.velocity = Vector3.ZERO


func _test_admission() -> void:
	cases += 1
	await _start("threads")
	var rules: Rules = game.director.annex
	var tow: Vector3 = game.hall.points[0].position
	_place(tow + Vector3.RIGHT * 3.0)
	game._interact_player()
	_check(not rules.stations()[0].lit, "an out-of-range tow request is rejected")
	_place(tow + Vector3.RIGHT * 1.6)
	game._pause()
	var elapsed: float = game.director.practice.elapsed
	game._interact_player()
	game._physics_process(10.0)
	_check(paused and not rules.stations()[0].lit and game.director.practice.elapsed == elapsed, "pause blocks interactions and timers")
	game._resume()
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.15, 3.5, 3.0)
	collision.shape = shape
	wall.add_child(collision)
	wall.position = tow + Vector3(0.8, 1.5, 0)
	game.hall.add_child(wall)
	await physics_frame
	await physics_frame
	game._interact_player()
	_check(not rules.stations()[0].lit, "a real architecture wall blocks a nearby sled")
	wall.queue_free()
	await physics_frame
	await physics_frame
	game._interact_player()
	_check(rules.stations()[0].lit, "removing the wall admits the same request")
	var prior := int(game.practice_journal.trials.threads.completions)
	game._show_practice_catalog()
	_check(game.hall == null and int(game.practice_journal.trials.threads.completions) == prior, "abandoning a tether never awards a completion")


func _test_glass_shelter() -> void:
	cases += 1
	await _start("glass")
	var rules: Rules = game.director.annex
	var hall = game.hall
	var previous := Vector3.ZERO
	for stage in 3:
		await physics_frame
		var shelter := Vector3.ZERO
		for point in hall.points:
			var at: Vector3 = hall.to_global(point.position)
			var solid: bool = point.label.contains("SHIELD")
			var north := Vector3.FORWARD*2.7
			var low := at + Vector3.UP*0.68
			var high := at + Vector3.UP*1.55
			_check(game.has_sight(low+north,low) != solid,point.label+" transmits the expected low sight ray")
			_check(game.has_sight(high+north,high) == (point.label != "SHIELD"),point.label+" transmits the expected high sight ray")
			if solid:
				shelter = at
				_place(point.position)
		if stage > 0:
			_check(game.has_sight(previous,previous+Vector3.LEFT*2.4),"old side panel removed")
		var centre := shelter+Vector3.UP*0.73
		_check(game.has_sight(centre,centre+Vector3.LEFT*2.4),"side entry before the wave")
		game._interact_player()
		await physics_frame
		_check(not game.has_sight(centre,centre+Vector3.LEFT*2.4),"left panel deployed")
		_check(not game.has_sight(centre,centre+Vector3.RIGHT*2.4),"right panel deployed")
		_check(game.has_sight(centre,centre+Vector3.BACK*3.0),"retreat stays open")
		_check(hall.occupies_floor(centre+Vector3.RIGHT*1.35),"do not spawn a hunter inside a wing")
		previous = centre
		rules.step(4.1,hall.to_local(shelter),true,0.0,false)
		hall.advance(0.0)
		_check(rules.stage == stage+1,"shelter accepts the wave")
	_check(hall.points.size() == 1 and game.has_sight(previous,previous+Vector3.LEFT*2.4),"last shield retracts at the emitter")
	game._show_practice_catalog()


func _visit(index: int) -> void:
	var rules: Rules = game.director.annex
	var station: Dictionary = rules.stations()[index]
	_place(station.position)
	# The previous movement sample may have just activated another row.
	game.hall.advance(0.0)
	if rules.trial_id == "carousel":
		var jaw := Vector3.BACK.rotated(Vector3.UP,index*TAU/3.0)
		var drive: MeshInstance3D = game.hall.drive
		_check(drive != null and (drive.basis*jaw).dot(station.position.normalized()) > 0.999,"drive jaw follows brake %d" % index)
	_check(game.hall.points[index].position.is_equal_approx(station.position), rules.trial_id + " displayed station follows the current row")
	game._interact_player()
	visits += 1


func _test_drill(id: String) -> void:
	cases += 1
	var record: Dictionary = game.practice_journal.trials[id].by_archetype.Keeper
	var attempts := int(record.attempts)
	var completions := int(record.completions)
	await _start(id)
	var rules: Rules = game.director.annex
	visits = 0
	Driver.solve(rules, _visit)
	if game.director.phase != "ended":
		game.hall.advance(0.01)
	_check(visits > 0 and rules.errors == 0 and rules.completed, id + " admits every intended station action")
	_check(game.director.phase == "ended" and game.director.practice.completed and game.director.progress_for_slot("annex") == 1.0, id + " ends on its own objective")
	_check(game.ui.practice_view.result_panel.visible and not game.ui.result_panel.visible, id + " uses workshop results")
	game.director.settle_annex()
	game._interact_player()
	var events := 0
	var matches := 0
	for event: Dictionary in game.event_log:
		events += 1 if event.kind == "practice_completed" else 0
		matches += 1 if event.kind == "result" else 0
	_check(events == 1 and matches == 0 and game.director.winner.is_empty(), id + " completes exactly once without a match result")
	var saved: Dictionary = game.practice_journal.trials[id].by_archetype.Keeper
	_check(int(saved.attempts) == attempts + 1 and int(saved.completions) == completions + 1 and int(saved.last_seed) == 271126, id + " records one Keeper attempt and completion")
	var old_hall = game.hall
	game._show_practice_catalog()
	_check(game.hall == null and game.mode == "menu" and game.ui.practice_view.catalog_panel.visible, id + " returns to the workshop catalogue")
	await process_frame
	_check(not is_instance_valid(old_hall), id + " releases its previous room")


func _test_return() -> void:
	cases += 1
	_check(game.start_practice("silent", "Keeper", 271126), "observatory drill still starts")
	_check(game.hall == null and game.director.annex == null and game.arena.visible and game.apparatus.visible, "observatory drill restores the original room")
	game.start_match("survivor", "Keeper", "story", 271126, "third")
	game.soundscape.set_enabled(false)
	await physics_frame
	_check(game.hall == null and game.director.phase == "preparation" and not game.director.is_practice(), "normal play has no remaining annex authority")
	_check(game.player.global_position.distance_to(EyesArena.SPAWN) < 0.2 and not game.ui.practice_enabled, "normal spawn and HUD restored")
