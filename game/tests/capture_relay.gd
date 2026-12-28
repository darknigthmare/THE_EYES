extends "res://tests/capture_foundry.gd"
## Staged cameras at the hub, levers and south socket.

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
	game.ui.toast("",0.)
	game.gloves.hide()
	var d: TrialDirector = game.director
	d.step(8.)
	var arena: EyesArena = game.arena
	arena.set_process(false)
	await _view("pump",Vector3(0,1.56,20.),Vector3(0,1.85,14),66)
	await _view("clutch",Vector3(-1.59,1.71,15.92),Vector3(-1.055,1.95,14.4),56)
	d.charge_relay(6.,true)
	d.pull(0)
	d.pull(1)
	d.step(.27)
	arena.workshop.levers.read(d,false)
	arena.workshop.pressure(d.relay_progress)
	await _view("unroll",Vector3(3.2,2.14,18.3),Vector3(.34,2.9,14.8),68)
	d.step(.48)
	arena.workshop.levers.read(d,false)
	await _view("shade",Vector3(.19,1.62,16.45),Vector3(0,2.37,14),84)
	await _view("rim",Vector3(1.82,1.92,15.28),Vector3(1.06,2.05,14.48),62)
	await _view("south",Vector3(0,6.41,19.1),Vector3(0,2.04,16.),68)
	d.step(9.)
	arena.workshop.levers.read(d,false)
	d.rewind_relay()
	arena.workshop.pressure(d.relay_progress)
	await _view("released",Vector3(0,6.41,19.1),Vector3(0,2.04,16.),68)
	await _finish()
