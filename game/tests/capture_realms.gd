extends "res://tests/capture_observatory.gd"
## Staged views of the realm entrances, return map and psychological effects.


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].is_absolute_path() or DisplayServer.get_name() == "headless":
		push_error("Use a native renderer and an absolute capture directory.")
		quit(1)
		return
	output = args[0]
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.soundscape.set_enabled(false)
	game.set_physics_process(false)

	game.ui.settings.reduced_motion = false
	game.menu_camera.fov = 64
	for id: String in TrialSet.Realm.NAMES:
		game.start_match("survivor","Keeper","story",1,id)
		game.director.step(8.0)
		game.ui.root.hide()
		game.menu_camera.current = true
		game.player.set_physics_process(false)
		game.menu_camera.position = game.hall.to_global(Vector3(2.2,1.66,6.6))
		game.menu_camera.look_at(game.hall.to_global(Vector3(-3.2,3.0,-13)))
		if id == "archive":
			# The centre is the interior of a maze in this draw.
			game.menu_camera.position = game.hall.to_global(Vector3(-5.3,1.72,-6.8))
			game.menu_camera.look_at(game.hall.to_global(Vector3(-6.1,2.9,-15.0)))
		await _capture(id)
		if id == "archive":
			game.director.annex.completed = true
			game.director.settle_annex()
			game.inspection.step(1.0/60)
			var wing = game.hall.passage
			game.player.global_position = game.hall.to_global(Vector3(7.5,0,-8.5))
			game.player.camera.current = true
			game.player.rotation.y = -PI/2
			game.player.head.look_at(wing.station.global_position+Vector3.UP*1.35)
			game.ui.root.show()
			game.ui.minimap.show()
			game.ui.toast("",0)
			game._update_hud()
			await _capture("crossing")

	game.start_match("survivor","Keeper","story",271126)
	game.ui.root.hide()
	game.menu_camera.current = true
	game.menu_camera.fov = 58
	game.menu_camera.position = Vector3(-19,1.8,-14.5)
	game.menu_camera.look_at(Vector3(-26.5,1.75,-14.5))
	await physics_frame
	var decay = game.arena.get_node("EnvironmentalDecay")
	decay._rng.seed = 7343
	decay._seek_periphery("hollow")
	decay._physics_process(1.38)
	decay.set_physics_process(false)
	if not decay._figure.visible:
		push_error("Missing wall impression")
		failed = true
	else:
		game.menu_camera.position = decay._figure.global_position+Vector3(3.2,0.2,0.26)
		game.menu_camera.look_at(decay._figure.global_position)
		await _capture("hollow")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
