extends "res://tests/capture_register.gd"
## Staged in the running squad HUD. Audio disabled throughout.


func _reading(id: String) -> void:
	game._update_hud()
	game.gloves.show_cargo(game.trial_world.cargo_source(game.player))
	game.gloves.step(game.player,0.5,true,false,false)
	await _capture(id,3)


func _run() -> void:
	if not await _prepare():
		return
	game.start_observance(preload("res://scripts/direct/room.gd").rules(5,271126),"Runner",false)
	for actor in game.actors:
		actor.set_physics_process(false)
	game.ui.settings.quality = 2
	game.ui.settings.scale_3d = 100
	game._apply_settings(game.ui.settings,false)
	game.director.step(25.)
	game.squad_world.state.set_live(true)
	game.player.respawn_shield = 0.
	game.ui.toast("",0.)
	game.player.global_position = EyesArena.MOTE_POSITIONS[0]+Vector3.BACK
	game._pickup(game.player,0)
	game.player.global_position = Vector3(-23,0.01,-4)
	game.player.camera.look_at(EyesArena.STATIONS.silent+Vector3.UP*1.52)
	game.arena.place_mote(1,Vector3(-19,0,-1))
	game.ui.minimap.show()
	await _reading("map")
	game.ui.minimap.hide()
	await _reading("quiet")
	for i in 3:
		game._report_step(game.player,0.95)
		game.whispers.step(game,0.25)
	await _reading("alarm")
	game.controls.options.large_text = true
	game.ui.settings.reduced_motion = true
	game._apply_settings(game.ui.settings,false)
	await _reading("large")
	for i in 4:
		game._report_step(game.player,0.95)
		game.whispers.step(game,0.25)
	await _reading("bell")
	game.whispers.step(game,112.)
	await _reading("last")
	await _finish()
