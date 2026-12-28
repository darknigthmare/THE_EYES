extends "res://tests/test_realm_pressure.gd"
## Capture a real completed solo route for the optional native review fixture.
## Use -- <absolute_directory> without touching any account or journal file.


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].is_absolute_path():
		printerr("Provide an absolute destination folder.")
		quit(1)
		return
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "review-only"
	game.qa_done = true
	game.ui.settings.audio = false
	await _match("survivor",1,"carnival")
	if route_failures==0:
		DirAccess.make_dir_recursive_absolute(args[0])
		var file := FileAccess.open(args[0].path_join("route.json"),FileAccess.WRITE)
		if file!=null:
			file.store_string(JSON.stringify(game.ui.review.live))
			file.close()
		else:
			_reject("cannot write route")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if route_failures>0 else 0)
