extends "res://tests/capture_foundry.gd"
## Staged poses use the assembly's own physical anchors and the same events
## as a local player. The full route is exercised separately in test_tow.


func _run() -> void:
	if not await _prepare():
		return
	game.start_practice("threads","Keeper",271126)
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
	await _view("start",o+Vector3(.32,1.58,14.6),o+Vector3(0,.61,9.3),67)
	game.ui.hud.hide()
	game.ui.practice_view.guide_panel.hide()
	await _view("bed",o+Vector3(.942,1.1,12.391),o+Vector3(.0,.451,11.027),47)
	await _view("loom",o+Vector3(-4.64,1.61,8.603),o+Vector3(-8.27,1.64,7.5),61)
	var tray: Vector3 = h.works.trays.pockets[1]
	await _view("tray",o+tray+Vector3(1.07,1.85,1.92),o+tray+Vector3.DOWN*.1,65)
	await _view("table",o+Vector3(-.386,3.98,14.95),o+Vector3(0,.813,.4),70)
	game.player.global_position = o+r.tow.near
	h.advance(.017)
	h.interact()
	for i in 52:
		game.player.global_position += Vector3(-.059,0,-.106)
		h.advance(1./60.)
	# The local body normally sits outside the first-person render pass.
	# Show the same Keeper skeleton as a teammate sees from the long side.
	var actor: EyesSurvivor = game.player
	var costume := actor.SurvivorRig.new()
	actor.add_child(costume)
	costume.build(actor.archetype,actor.params.color,false)
	actor.rotation.y = .49
	actor.velocity = Vector3(-1.21,0,-2.14)
	costume.pose(actor,.17)
	game.gloves.hide()
	await _view("tension",o+Vector3(-6.87,1.488,10.36),o+Vector3(-1.89,.839,7.47),44)
	costume.hide()
	actor.velocity = Vector3.ZERO
	game.gloves.show()
	game.ui.hud.show()
	game.ui.toast("",0.)
	game._update_hud()
	await _view("haul",game.player.global_position+Vector3.UP*1.6,o+r.tow.near,77)
	h.alternate(game.player)
	for i in 84:
		h.advance(1./60.)
	game.ui.hud.hide()
	game.gloves.hide()
	costume.show()
	costume.pose(actor,.038)
	await _view("slack",o+Vector3(-5.71,1.,7.422),o+Vector3(-2.87,.801,6.1),54)
	costume.hide()
	r.warn_sweep(-1.)
	h.advance(4.58)
	await _view("sweep",o+Vector3(2.12,1.57,10.545),o+Vector3(.0,1.371,7.533),62)
	await _finish()
