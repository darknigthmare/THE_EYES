extends "res://tests/capture_register.gd"
## Staged at the working wheel. Use the actual hold and effort paths.

func _run() -> void:
	if not await _prepare():
		return
	game.start_match("survivor","Tinker","standard",271126)
	var player: EyesSurvivor = game.player
	player.set_physics_process(false)
	game.director.step(8.0)
	player.respawn_shield = 0.
	player.global_position = Vector3(0.,0.,16.41)
	player.camera.fov = 77.
	player.head.rotation.x = .18
	game.ui.toast("",0.)
	await physics_frame
	player.take_stride(true,6.)
	player.take_stride(false,1.64)
	Input.action_press("interact")
	game._update_player_objectives(4.4)
	game.gloves.action_left = .65
	game.gloves.step(player,.3,false,false,false)
	game._update_hud()
	if not game.ui.work_dial.visible:
		push_error("Missing operator readout")
	await _capture("effort",4)
	player.take_stride(false,1.4)
	game.ui.settings.reduced_motion = true
	game._update_player_objectives(2.4)
	game._update_hud()
	await _capture("steady",3)
	Input.action_release("interact")
	await _finish()
