extends "res://tests/capture_foundry.gd"
## Staged demonstration of the physical pocket, both fronts and loss of glass.


func _run() -> void:
	if not await _prepare():
		return
	game.start_practice("glass","Keeper",271126)
	var player: EyesSurvivor = game.player
	player.set_physics_process(false)
	player.active = false
	game.ui.settings.quality = 2
	game.ui.settings.scale_3d = 100
	game._apply_settings(game.ui.settings,false)
	game.ui.toast("",.0)
	var h = game.hall
	var r = h.rules
	var o: Vector3 = h.global_position
	h.advance(1.74)
	game._update_hud()
	await _view("stage",player.head.global_position,o+Vector3(0,1.34,6.),82)
	game.ui.hud.hide()
	game.ui.practice_view.guide_panel.hide()
	game.gloves.hide()
	var at: Vector3 = o+r.Wave.station(0,r.wave.home[0])
	var pane: Vector3 = o+r.wave.screen()
	player.global_position = at
	h.works.order("reflect",Vector3.ZERO)
	h.works.order("fracture",Vector3.ZERO)
	h.interact()
	h.advance(2.021)
	await _view("pocket",at+Vector3(-1.3,1.53,2.7),at+Vector3(0,1.29,-.65),63)
	await _view("wire",pane+Vector3(.34,1.66,2.83),pane+Vector3(0,1.25,-1.02),59)
	await _view("fronts",o+Vector3(6.56,6.35,8.35),o+Vector3(1,.0,2.),75)
	h.advance(.57)
	await _view("break",pane+Vector3(-.72,1.49,2.61),pane+Vector3(.13,.96,0),69)
	h.advance(1.51)
	h.advance(1.2)
	at = o+r.Wave.station(1,r.wave.home[1])
	player.global_position = at
	h.interact()
	h.advance(2.94)
	await _view("low",at+Vector3(-.43,1.03,2.91),at+Vector3(0,1.16,-.821),58)
	h.alternate(player)
	h.advance(1.17)
	h.advance(.92)
	at = o+r.Wave.station(2,r.wave.home[2])
	player.global_position = at
	h.interact()
	h.advance(4.05)
	h.advance(1.61)
	await _view("horn",o+Vector3(-3.724,1.35,-10.52),o+Vector3(-5.76,1.411,-13.3),51)
	await _view("switch",o+Vector3(-.648,1.657,-12.141),o+Vector3(0,1.143,-13.866),52)
	await _finish()
