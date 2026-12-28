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
	await _view("drawers",Vector3(8.9,1.5,20.2),Vector3(5.2,1.15,16))
	await _view("cold",Vector3(7.08,0.82,18.79),Vector3(7.04,1.075,17.41),54)
	await _view("cable",Vector3(-5.1,1.37,14.7),Vector3(-6.77,0.893,16.9),58)
	await _view("ground",Vector3(-17.7,0.95,-5.27),Vector3(-18.05,0.8,-3.0))
	await _view("crossing",Vector3(12.6,1.6,11.6),Vector3(4.6,2.4,6.6))
	await _view("ward",Vector3(8.13,1.61,12.37),Vector3(9.07,2.23,6.6),60)
	var pane: MeshInstance3D = arena.ward.panes.back()
	var surface: ShaderMaterial = pane.material_override
	surface.set_shader_parameter("presence",1.0)
	surface.set_shader_parameter("aperture",-1.24)
	surface.set_shader_parameter("phase",0.48)
	await _view("witness",Vector3(8.13,1.61,12.37),Vector3(9.07,2.23,6.6),60)
	await _view("hand",Vector3(7.21,1.76,8.52),Vector3(7.9,2.16,6.81),46)
	await _view("slope",Vector3(10.16,1.61,8.16),Vector3(7.94,2.11,6.81),44)
	surface.set_shader_parameter("presence",0.0)
	await _view("tower",Vector3(3.47,1.66,9.7),Vector3(-0.2,3.54,0.2))
	arena.set_seal("silent",true)
	arena.ward.step(0.9,false)
	arena.set_seal("relay",true)
	arena.ward.step(0.41,false)
	await _view("register",Vector3(0,1.62,6.43),Vector3(0,2.512,2.52),58)
	arena.set_seal("echoes",true)
	arena.ward.step(1.0,false)
	await _view("released",Vector3(-9.7,1.54,-2.16),Vector3(0,3.4,0),61)
	await _view("name",Vector3(-0.34,1.68,6.62),Vector3(0,3.95,2.57),52)
	await _finish()
