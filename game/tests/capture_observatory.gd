extends SceneTree
## Staged cameras for visual comparison. Supply one absolute output directory.

var game
var output: String
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _capture(view: String, frames: int = 2) -> void:
	for i in range(frames):
		await process_frame
	await RenderingServer.frame_post_draw
	var path := output.path_join(view + ".png")
	var image := root.get_texture().get_image()
	if image.save_png(path) != OK:
		push_error("Cannot save " + path)
		failed = true
	else:
		print("QA_CAPTURE ",path," ",image.get_size())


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
	game.soundscape.set_enabled(false)
	game.ui.settings.audio = false
	game.ui.settings.reduced_motion = false
	game._apply_settings(game.ui.settings,false)
	game.set_physics_process(false)
	game.menu_elapsed = 2.5
	await _capture("menu")
	game.start_match("eye","Keeper","story",271126)
	game.director.step(8.0)
	for actor in game.actors:
		actor.active = false
	game.ui.toast("",0)
	await _capture("eye")
	game.start_match("survivor","Keeper","story",271126)
	game.director.step(8.0)
	game.player.active = false
	game.player.respawn_shield = 0.0
	game.ui.toast("",0)
	await _capture("arena")
	game.player.global_position = Vector3(-10,0,-12)
	game.player.head.look_at(Vector3(0,7.8,-21))
	await _capture("iris")

	var plate := EyesArena.TRAP_POSITIONS[0]
	game.player.global_position = plate+Vector3(0,0.1,1.75)
	game.player.head.look_at(plate)
	game.eye_yaw = 2.09
	game.eye_pitch = -0.45
	game._update_eye_rotation()
	if not game._activate_trap(0):
		push_error("Fixture could not arm the western plate")
		failed = true
	game._update_traps(0.6)
	await _capture("warning")
	game._update_traps(0.91)
	await _capture("active",12)

	game.start_match("survivor","Keeper","story",271126)
	game.director.step(8.0)
	game.player.active = false
	game.player.respawn_shield = 0.0
	game.player.head.rotation = Vector3.ZERO
	for i in range(3):
		game.director.deliver_mote()
	for symbol in game.director.echo_sequence:
		game.director.input_echo(symbol)
	game.director.charge_relay(12.0,true)
	game.ui.minimap.show()
	game.ui.toast("",0)
	await _capture("escape")
	# Lock the camera for unobstructed material and anatomy comparisons.
	game.ui.root.hide()
	game.menu_camera.current = true
	game.menu_camera.fov = 70
	game.menu_camera.position = Vector3(-3.7,6,-14)
	game.menu_camera.look_at(EyesArena.SOCKETS[0])
	await _capture("anatomy")
	game.menu_camera.position = Vector3(19,3,7)
	game.menu_camera.look_at(Vector3(-2,4,-21))
	await _capture("trusses")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
