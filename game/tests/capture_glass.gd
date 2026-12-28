extends "res://tests/capture_silver.gd"
## Staged poses at a real plate, its proof, a double and the actual opening.


func _run() -> void:
	if not await _prepare():
		return
	game.start_practice("mirrors","Keeper",271126)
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
	h.advance(.02)
	game._update_hud()
	await _view("stage",player.head.global_position,o+Vector3(0,1.56,6.),82)
	game.ui.hud.hide()
	game.ui.practice_view.guide_panel.hide()
	game.gloves.hide()
	var at: Vector3 = o+r.Glass.frame(0,1)
	player.global_position = at+Vector3(.1,0.,2.7)
	await _view("traveller",player.head.global_position,at+Vector3(0,1.436,0),62)
	_active("Silver01")
	var job = game.picture.silver
	var reflected: Image = job.target.get_texture().get_image()
	var lit := 0
	for y in range(0,reflected.get_height(),4):
		for x in range(0,reflected.get_width(),4):
			if reflected.get_pixel(x,y).get_luminance()>.062:
				lit += 1
	if lit<100 or reflected.save_png(output.path_join("return.png"))!=OK:
		push_error("Empty or missing return")
		failed = true
	print("Usable return samples ",lit)
	await _view("plate",at+Vector3(.165,.783,1.223),at+Vector3(0,.499,.094),49)
	await _view("proof",at+Vector3(3.256,1.54,1.673),at+Vector3(3,1.49,.238),55)
	var lane: int = r.gallery.truth[0]
	var other := (lane+1)%3
	var fault: Vector3 = o+r.Glass.frame(0,other)
	player.global_position = fault+Vector3(-.84,0,3.456)
	r.interact(other)
	r.interact(other)
	for i in 106:
		h.advance(1./60.)
	await _view("phantom",player.head.global_position,fault+Vector3(0,1.294,1.27),65)
	h.advance(2.)
	at = o+r.Glass.frame(0,lane)
	player.global_position = at+Vector3(.22,0,3.41)
	r.interact(lane)
	r.interact(lane)
	h.advance(.51)
	await _view("raising",player.head.global_position,at+Vector3(0,1.487,0.),74)
	h.advance(.65)
	await _view("open",player.head.global_position,at+Vector3(0,1.487,0.),74)
	game.ui.settings.quality = 0
	game._apply_settings(game.ui.settings,false)
	await _view("fallback",fault+Vector3(.184,1.646,3.07),fault+Vector3(0,1.536,0),61)
	await _finish()
