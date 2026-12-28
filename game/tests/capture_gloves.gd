extends "res://tests/capture_register.gd"
## Staged lens for the survivor's hands and actual carried geometry.

func _fit(role: String, contract: String) -> void:
	game.start_match("survivor",role,"standard",271126,contract)
	game.player.set_physics_process(false)
	game.director.step(8.0)
	game.ui.hud.hide()
	game.ui.toast("",0.0)


func _pose(label: String, reviving := false) -> void:
	var source: Node3D = game.trial_world.cargo_source(game.player)
	game.gloves.show_cargo(source)
	game.gloves.step(game.player,0.5,source!=null,reviving,false)
	await _capture(label,3)


# Isolate the same posed mesh from world geometry, UI, shadow passes and
# changing particle counts. No physics or scripts share this viewport.
func _sample() -> void:
	var chamber := SubViewport.new()
	chamber.size = Vector2i(512,320)
	chamber.world_3d = World3D.new()
	chamber.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(chamber)
	var lens := Camera3D.new()
	chamber.add_child(lens)
	lens.fov = game.player.camera.fov
	lens.current = true
	var model := preload("res://scripts/survivor_hands.gd").new()
	lens.add_child(model)
	model.fit(game.player)
	model.step(game.player,.5,true,false,false)
	for detail in [0,2]:
		model.detail(detail)
		for frame in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var calls := chamber.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var triangles := chamber.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		print("QA_GLOVE detail=",detail," visible primitives=",triangles," draws=",calls)
	chamber.queue_free()


func _run() -> void:
	if not await _prepare():
		return
	game.ui.settings.quality = 2
	game.ui.settings.scale_3d = 100
	game._apply_settings(game.ui.settings,false)
	_fit("Runner","first")
	var start: Vector3 = game.player.global_position
	game.player.global_position = game._mote_position(0)+Vector3.BACK
	if not game._pickup(game.player,0):
		push_error("Missing glass")
		quit(1)
		return
	game.player.global_position = start
	await _pose("glass")
	await _sample()
	game.gloves.detail(0)
	await _pose("low")
	game.gloves.detail(2)
	game.player.camera.fov = 95
	await _pose("wide")
	_fit("Veil","second")
	var id: int = game.player.get_instance_id()
	var state = game.director.trial_set
	state.pickup_relic(id,4)
	await _pose("crown")
	game.trial_world.release(game.player)
	state.take_ember(id)
	await _pose("ember")
	_fit("Tinker","third")
	game.director.trial_set.third.pickup_cell(game.player.get_instance_id(),0)
	await _pose("cell")
	game.trial_world.release(game.player)
	game.gloves.action_left = 1.0
	await _pose("turn")
	game.player.guarding = true
	await _pose("brace")
	_fit("Keeper","first")
	await _pose("heal",true)
	game.kit.thrower.aim(false)
	await _pose("throw")
	game.kit.thrower.reset()
	game.kit.thrower.aim(true)
	await _pose("probe")
	game.kit.thrower.reset()
	game.player.health -= 30
	await _pose("hurt")
	await _finish()
