extends "res://tests/capture_register.gd"
## Fixed lens and positions for comparing the real observatory surfaces and
## the working devices. The first shot retains the live survivor interface.


func _view(id: String, origin: Vector3, at: Vector3, fov := 70.0) -> void:
	var lens: Camera3D = game.player.camera
	lens.fov = fov
	lens.global_position = origin
	lens.look_at(at)
	await _capture(id,3)


func _run() -> void:
	if not await _prepare():
		return
	game.start_match("survivor","Keeper","standard",271126)
	game.player.active = false
	game.player.set_physics_process(false)
	game.ui.toast("",0)
	game.ui.settings.quality = 2
	game.ui.settings.scale_3d = 100
	game._apply_settings(game.ui.settings,false)
	game._update_hud()
	await _capture("arrival")
	game.ui.hud.hide()
	game.player.camera.cull_mask &= ~2
	game.gloves.hide()
	await _view("wheel",Vector3(1.75,1.58,18.3),Vector3(-0.2,1.9,14),61)
	game.player.camera.cull_mask |= 2
	game.director.relay_progress = 2.0/3
	game.arena.workshop.pressure(game.director.relay_progress)
	await _view("dial",Vector3(0.23,1.65,16.12),Vector3(-0.02,2.955,14.4),42)
	await _view("plate",Vector3(0.02,1.03,16.22),Vector3(0.02,0.66,14),52)
	game.player.camera.cull_mask &= ~2
	await _view("nave",Vector3(5,1.54,16.3),Vector3(-2,3.8,0),75)
	await _view("crossing",Vector3(12.6,1.6,11.6),Vector3(4.6,2.4,6.6))
	await _view("floor",Vector3(13.3,1.52,10.8),Vector3(9.8,0,9.7),54)
	await _view("basin",Vector3(-19.1,1.59,-8.8),Vector3(-16.9,1.9,-13))
	game.arena.workshop.deposit(game.arena,2)
	game.arena.workshop.step(game.arena,0.52)
	await _view("filled",Vector3(-17.15,1.73,-10.73),Vector3(-16.95,2.14,-13.1),54)
	await _view("keys",Vector3(18.8,1.65,-9.6),Vector3(16.7,1.9,-13))
	game.arena.show_echo(2)
	game.arena.workshop.step(game.arena,0.11)
	await _view("echo",Vector3(17.27,1.61,-10.89),Vector3(17.03,1.98,-12.63),54)
	game.arena.show_echo(-1)
	await _view("portal",Vector3(-3.2,1.66,-13.6),Vector3(0,2.4,-22.1))
	await _view("lower",Vector3(8.9,1.5,20.2),Vector3(5.2,1.15,16))
	await _view("perimeter",Vector3(-20,1.62,13),Vector3(-27,3,7))
	await _finish()
