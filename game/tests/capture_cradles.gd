extends "res://tests/capture_foundry.gd"

func _run() -> void:
	if not await _prepare():
		return
	game.start_match("survivor","Keeper","standard",271126)
	game.player.active = false
	game.player.set_physics_process(false)
	game.ui.settings.quality = 2
	game.ui.settings.scale_3d = 100
	game._apply_settings(game.ui.settings,false)
	game.ui.hud.hide()
	game.gloves.hide()
	var arena: EyesArena = game.arena
	arena.set_process(false)
	await _view("intake",Vector3(-18.64,1.66,6.99),Vector3(-21,1.127,9),58)
	await _view("bottle",Vector3(12.824,1.41,-2.62),Vector3(14,1.436,-3.0),52)
	arena.place_mote(0,Vector3(-20.14,0,8.52))
	await _view("drop",Vector3(-18.64,1.46,6.99),Vector3(-20.68,0.791,9),61)
	await _view("plate",Vector3(4.41,1.62,16.76),Vector3(5,0,14),57)
	arena.set_trap(3,"warning")
	arena.update_trap_warning(3,0.83)
	await _view("alarm",Vector3(4.41,1.62,16.76),Vector3(5,0,14),57)
	game.ui.settings.dynamic_lights = false
	game._apply_settings(game.ui.settings,false)
	await _view("unlit",Vector3(4.41,1.62,16.76),Vector3(5,0,14),57)
	arena.set_trap(3,"active")
	await _view("needles",Vector3(4.41,1.62,16.76),Vector3(5,0.61,14),57)
	await _finish()
