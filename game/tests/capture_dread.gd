extends "res://tests/capture_observatory.gd"
## Staged views of the fifth contract, physical costumes and peripheral hauntings.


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

	game.start_match("survivor","Keeper","story",2,"inspection")
	game.director.step(8.0)
	game.player.active = false
	game.ui.toast("",0)
	game._update_hud()
	await _capture("inspection")

	game.start_match("eye","Keeper","story",1,"inspection")
	game.director.step(8.0)
	for actor in game.actors:
		actor.active = false
	game.ui.toast("",0)
	game._update_hud()
	await _capture("watch")

	game.start_match("squad","Keeper","story",271126)
	game.ui.root.hide()
	game.menu_camera.current = true
	game.menu_camera.fov = 64
	game.menu_camera.position = Vector3(0,1.37,15.25)
	game.menu_camera.look_at(Vector3(0,1.1,17.92))
	game.player.active = false
	for i in game.bots.size():
		var actor: EyesSurvivor = game.bots[i].actor
		actor.global_position = Vector3((i-1.5)*0.94,0.0,17.92)
		actor.rotation.y = (i-1.5)*0.18
		actor.active = false
	await _capture("crew",5)

	game.menu_camera.fov = 58
	game.menu_camera.position = Vector3(-21,1.7,-11.8)
	game.menu_camera.look_at(Vector3(-25.245,1.37,-14.03))
	var decay = game.arena.get_node("EnvironmentalDecay")
	decay._appear(1)
	decay._physics_process(1.6)
	decay.set_physics_process(false)
	await _capture("apparition")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
