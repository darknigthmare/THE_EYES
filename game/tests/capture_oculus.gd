extends "res://tests/capture_register.gd"
## Matched lenses for socket tissue, actuation and the first-person sight cone.


func _view(id: String, local_eye: Node3D, at: Vector3, target := Vector3.ZERO, fov := 56.) -> void:
	var lens: Camera3D = game.menu_camera
	lens.current = true
	lens.global_position = local_eye.to_global(at)
	lens.look_at(local_eye.to_global(target))
	lens.fov = fov
	await _capture(id,3)


func _run() -> void:
	if not await _prepare():
		return
	game.ui.settings.quality = 2
	game.ui.settings.scale_3d = 100
	game._apply_settings(game.ui.settings,false)
	game.menu_elapsed = 2.5
	await _capture("title")
	game.start_match("survivor","Keeper","standard",271126)
	game.director.step(8.0)
	game.ui.hud.hide()
	game.gloves.hide()
	game.player.active = false
	game.player.set_physics_process(false)
	var arena: EyesArena = game.arena
	arena.set_process(false)
	var eye = arena.eyes[0]
	eye.look_at(Vector3(0,1.58,0))
	eye.animate(0.55,true)
	await _view("face",eye,Vector3(0,0,-8.3))
	await _view("near",eye,Vector3(0.05,0.3,-4.41),Vector3(-0.2,0,-1.23),53)
	await _view("veil",eye,Vector3(4.3,-1.4,-5.7))
	await _view("corner",eye,Vector3(-1.1,0.061,-3.14),Vector3(-1.68,0.07,-1.22),47)
	arena.pulse_iris(0,true)
	eye.animate(0.18,false)
	await _view("focus",eye,Vector3(0,0,-6.8))
	arena.set_socket(1)
	await _view("blink",eye,Vector3(0,0,-7.2))
	eye.animate(0.6,true)
	await _view("rest",eye,Vector3(0,0,-7.2))
	game._set_socket(0,true)
	eye.animate(0.6,true)
	await _view("aisle",eye,eye.to_local(Vector3(-8.1,1.54,-8.)),Vector3.DOWN*1.6,64)
	game.ui.settings.dynamic_lights = false
	game.ui.settings.quality = 0
	game._apply_settings(game.ui.settings,false)
	await _view("low",eye,Vector3(0,0,-8.3))
	await _finish()
