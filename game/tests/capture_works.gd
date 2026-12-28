extends "res://tests/capture_foundry.gd"
## Fixed comparison views of the approach, the opening and permanent stop.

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
	await _view("door",Vector3(-3.2,1.66,-13.6),Vector3(0,2.4,-22.1))
	arena.set_seal("silent",true)
	arena.set_seal("echoes",true)
	await _view("seal",Vector3(0.2,1.6,-17.4),Vector3(0,2.57,-23.1),54)
	arena.set_seal("relay",true)
	arena.open_exit(true)
	arena.lift.step(0.91,false)
	await _view("rising",Vector3(-0.15,1.6,-18.96),Vector3(0,2.22,-23.1))
	arena.lift.step(1.0,false)
	await _view("clear",Vector3(0.2,1.6,-17.4),Vector3(0,2.57,-23.1),54)
	await _view("cage",Vector3(0,1.63,-22.32),Vector3(0.19,1.83,-26.5))
	await _finish()
