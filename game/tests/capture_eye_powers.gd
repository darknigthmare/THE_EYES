extends "res://tests/capture_register.gd"


func _aim(point: Vector3) -> void:
	game._set_socket(2,true)
	var ray: Vector3 = point-game.socket_points[2]
	game.eye_yaw = atan2(-ray.x,-ray.z)
	game.eye_pitch = atan2(ray.y,Vector2(ray.x,ray.z).length())
	game._update_eye_rotation()


func _run() -> void:
	if not await _prepare():
		return
	var point := Vector3(-2,0,15)
	game.start_match("eye","Veil","standard",271126)
	game.director.step(8.1)
	_aim(point)
	game.ui.toast("",0)
	await _capture("commands")
	game.powers.input("witness")
	game.powers.input("blackout")
	game.ui.toast("",0)
	game.powers.step(4.5)
	await _capture("seated")
	game._return_to_menu()
	game.start_match("survivor","Tinker","standard",271126)
	game.director.step(8.1)
	game.ui.toast("",0)
	_aim(point)
	game.player.set_physics_process(false)
	game.player.global_position = point+Vector3.BACK*3.1
	game.player.head.rotation.x = -0.13
	game.player.respawn_shield = 0.0
	game.player.camera.current = true
	await physics_frame
	if not game.powers.issue("witness",point) or not game.powers.issue("blackout",point):
		failed = true
		push_error("Missing surface target.")
	else:
		game.powers.step(1.51)
		await _capture("tell")
		game.powers.step(2.4)
		await _capture("outage")
		game.kit.toggle_lamp()
		game.powers.step(0.55)
		await _capture("ash")
	await _finish()
