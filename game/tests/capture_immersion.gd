extends "res://tests/capture_observatory.gd"
## Staged fixtures for display coverage, real attack captions and image scaling.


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
	game.qa_capture = "fixture"
	game.qa_done = true
	game.mute_requested = true
	game.ui.settings.audio = true
	game.ui.settings.mix = 1
	game.ui.settings.quality = 2
	game.ui.settings.scale_3d = 100.0
	game.ui.settings.fov = 79.0
	game.ui.settings.dynamic_lights = true
	game.ui.settings.stats = false
	game.ui.sync_settings_controls()
	game.set_physics_process(false)
	print("DISPLAY ",root.size," logical ",root.get_visible_rect()," design ",game.ui.root.get_global_rect())
	await _capture("title")
	game.start_match("survivor","Keeper","standard",1,"carnival")
	game.player.set_physics_process(false)
	game.director.step(8.0)
	game.ui.toast("",0)
	game._pause()
	await _capture("settings")
	game._resume()
	await physics_frame
	var point: Vector3 = game.hall.to_global(Vector3(-3.45,0,7.75))
	game.player.global_position = point+Vector3.BACK*6.0
	game.player.rotation.y = 0.0
	game.player.respawn_shield = 0.0
	# The northern playbill hides this patch of floor. The opposite socket
	# can see under the sign from up close.
	game._set_socket(2,true)
	game.summon_kind = 0
	if not game._summon(point):
		push_error("The Eye could not summon in the centre of Carnival")
		quit(1)
		return
	game.player.global_position = point+Vector3.BACK*1.41
	game.player.head.look_at(point+Vector3.UP*1.31)
	await physics_frame
	game._update_shadows(2.01)
	game._update_shadows(0.016)
	game.player.global_position = point+Vector3.BACK*2.18
	game.player.head.look_at(point+Vector3.UP*1.18)
	game._update_shadows(0.58)
	game.picture.step(game)
	if game.shadows[0].node.state != "windup":
		push_error("No telegraph for the HUD capture")
		failed = true
	await _capture("danger")
	game.ui.settings.scale_3d = 67.0
	game.ui.settings.quality = 0
	game._apply_settings(game.ui.settings,false)
	await _capture("economy")
	game._return_to_menu()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
