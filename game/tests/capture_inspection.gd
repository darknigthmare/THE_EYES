extends "res://tests/capture_observatory.gd"
## Staged views of the actual catalogue and inspection room, with the player HUD.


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
	game._show_practice_catalog()
	for page in [2,3]:
		game.ui.practice_view._turn_page(1)
		await _capture("page%d" % page)
	for id in ["labyrinth","masks","carousel"]:
		game.start_practice(id,"Keeper",271126)
		game.player.active = false
		if id == "masks":
			var station: Vector3 = game.hall.points[0].position
			game.player.global_position = game.hall.to_global(station+Vector3(-1,0,3.8))
			game.player.head.look_at(game.hall.to_global(station+Vector3.UP*1.45))
			game.ui.set_practice_guide_collapsed(true)
		game._update_hud()
		await _capture(id)
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
