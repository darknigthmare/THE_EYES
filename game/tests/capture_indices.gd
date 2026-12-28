extends "res://tests/capture_foundry.gd"
## Fixed lens witnesses to the archive's three bays and moving shutters.


func _run() -> void:
	if not await _prepare():
		return
	game.start_practice("labyrinth","Keeper",271126)
	game.player.active = false
	game.player.set_physics_process(false)
	game.ui.settings.quality = 2
	game.ui.settings.scale_3d = 100
	game._apply_settings(game.ui.settings,false)
	game.ui.toast("",0.)
	var h = game.hall
	var r = h.rules
	var o: Vector3 = h.global_position
	h.advance(.02)
	game._update_hud()
	await _view("intake",o+Vector3(0,1.65,13.3),o+Vector3(0,1.83,6.7),82)
	game.ui.hud.hide()
	game.ui.practice_view.guide_panel.hide()
	await _view("bays",o+Vector3(0,2.18,15.),o+Vector3(0,2.04,7.),74)
	h.advance(4.)
	await _view("diagram",o+Vector3(-1.99,1.74,11.86),o+Vector3(-3.,1.77,8.63),61)
	var lane: int = r.cycle.PRIMARY[r.cycle.next()]
	var x := 6.*(lane-1.)
	for i in 96:
		h.advance(1./60.)
	await _view("shift",o+Vector3(x-1.,1.32,10.87),o+Vector3(x,1.62,7.),68)
	for i in 90:
		h.advance(1./60.)
	await _view("open",o+Vector3(x-.47,1.36,10.6),o+Vector3(x,1.72,7.),74)
	var arm: Vector3 = h.works.bench.global_position
	await _view("press",arm+Vector3(.63,1.47,1.47),arm+Vector3(0,1.17,.23),54)
	await _finish()
