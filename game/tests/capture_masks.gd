extends "res://tests/capture_foundry.gd"
## Staged positions, actual cases, wearer and presentation. No scores.


func _run() -> void:
	if not await _prepare():
		return
	game.start_practice("masks","Keeper",271126)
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
	await _view("cradles",o+Vector3(0,1.65,14.4),o+Vector3(0,1.65,6.7),82)
	game.ui.hud.hide()
	game.ui.practice_view.guide_panel.hide()
	var works = h.works
	for i in 3:
		var rack: Node3D = works.cases[i]
		await _view("face%d"%i,rack.to_global(Vector3(.238,1.62,2.035)),rack.to_global(Vector3(0,1.562,.133)),57)
	r.crack_face(1)
	h.advance(2.46)
	var rack: Node3D = works.cases[1]
	await _view("cracked",rack.to_global(Vector3(-.25,1.597,2.029)),rack.to_global(Vector3(0,1.555,.036)),57)
	h.advance(6.)
	r.interact(2)
	h.advance(.06)
	await _view("return",o+Vector3(6,1.56,8.2),o+Vector3(1,1.03,-1),71)
	await _view("phantom",o+Vector3(.34,1.56,-4.6),o+Vector3(0,2.612,-9.6),65)
	game._return_to_menu()
	game.start_match("eye","Keeper","standard",r.IDS.find("masks")+1,"inspection")
	game.director.step(8.)
	game.player.camera.current = true
	game.ui.hud.hide()
	h = game.hall
	var actor: EyesSurvivor = game.inspection.operator
	for a in game.actors:
		a.set_physics_process(false)
	actor.global_position = h.to_global(Vector3(0,0,6.3))
	actor.rotation.y = PI
	actor.tag.hide()
	for i in 3:
		h.rules.interact(i)
		h.advance(.1,actor)
		var skull: Node3D = actor.rig.skull
		await _view("worn%d"%i,skull.global_position+Vector3(.202,.063,.713),skull.global_position-Vector3.UP*.079,50)
	await _finish()
