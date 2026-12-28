extends "res://tests/capture_register.gd"
## Deterministic active silhouettes. Eyes never pay for an unarmed prop.

func _run() -> void:
	if not await _prepare():
		return
	game.start_match("survivor","Tinker","standard",271126)
	game.player.set_physics_process(false)
	game.ui.toast("",0)
	const INDEX := 2
	var plate := EyesArena.TRAP_POSITIONS[INDEX]
	game.player.global_position = plate+Vector3(1.46,0,3.54)
	game.player.rotation.y = 0.39
	game.player.head.rotation.x = -0.28
	await physics_frame
	for key in game.Hazards.ORDER:
		game.director.step(8.1)
		game.director.charge_relay(0.7,true)
		game._update_traps(4.0)
		game._set_socket(2,true)
		var ray: Vector3 = plate-game.socket_points[2]
		game.eye_yaw = atan2(-ray.x,-ray.z)
		game.eye_pitch = atan2(ray.y,Vector2(ray.x,ray.z).length())
		game._update_eye_rotation()
		if not game.hazards.select(INDEX,key) or not game._activate_trap(INDEX):
			failed = true
			push_error("Missing surface target "+key)
			continue
		game._update_traps(1.51)
		game._update_traps(0.53)
		game.arena.clear_bursts()
		game.ui.toast("",0)
		await _capture(key)
		game._update_traps(0.7)
	await _finish()
