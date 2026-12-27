extends SceneTree
## Exercise the same pilot and admission path used by an inspection squad,
## isolated from Eye combat. Only spawn establishes a body position.

const MAIN_SCENE = preload("res://scenes/main.tscn")
const Rules = preload("res://scripts/annex_trials.gd")
const Pilot = preload("res://scripts/inspection_pilot.gd")
const DT := 1.0 / 60.0
const ROLES = ["Keeper", "Tinker", "Runner", "Veil"]
var game
var failures := 0
var sessions := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.physics_ticks_per_second = 60
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "test-only-no-file"
	game.qa_done = true
	# Drive the hall once per physics tick for the bot, not the idle human.
	game.set_physics_process(false)
	for id: String in Rules.IDS:
		await _route(id, 271126, ROLES[sessions % ROLES.size()])
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Inspection pilot: %d sessions, %d failures" % [sessions, failures])
	quit(1 if failures > 0 or sessions != Rules.IDS.size() else 0)


func _route(id: String, seed_value: int, role: String) -> void:
	if not game.start_practice(id, role, seed_value):
		printerr("FAIL: could not start " + id)
		failures += 1
		return
	game.soundscape.set_enabled(false)
	var rules: Rules = game.hall.rules
	var pilot := Pilot.new()
	var actor := EyesSurvivor.new()
	game.add_child(actor)
	actor.reset_body(game.hall.to_global(Rules.SPAWN), role, true)
	var distance := 0.0
	var last := actor.global_position
	for tick in range(90 * 60):
		game.director.step(DT)
		pilot.step(game, actor, DT)
		game.hall.advance(DT, actor)
		await physics_frame
		distance += actor.global_position.distance_to(last)
		last = actor.global_position
		if rules.completed:
			break
	var events := 0
	for event: Dictionary in game.event_log:
		events += 1 if event.kind == "practice_completed" else 0
	var passed: bool = rules.completed and rules.errors == 0 and distance > 1.0 and events == 1 \
		and game.director.phase == "ended" and game.director.practice.completed
	if not passed:
		failures += 1
		printerr("FAIL: %s stage %d at %s aiming at %s · %s · %s" % [id, rules.stage,
			game.hall.to_local(last), game.hall.to_local(actor.move_target), rules.feedback, rules.hint()])
	print("INSPECTION_PILOT_RESULT " + JSON.stringify({"trial_id": id, "role": role, "seed": seed_value,
		"distance": snappedf(distance, 0.01), "seconds": snappedf(game.director.practice.elapsed, 0.01),
		"errors": rules.errors, "events": events, "success": passed}))
	sessions += 1
	actor.queue_free()
	game._return_to_menu()
	await process_frame
