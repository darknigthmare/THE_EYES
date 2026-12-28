extends "res://tests/capture_foundry.gd"
## Real water in the condenser and an existing patch near the south side.
## Both share a single clipped camera with an observer-only body.


func _active(name_part: String) -> void:
	var job = game.picture.silver
	if not is_instance_valid(job.panel) or not String(job.panel.name).begins_with(name_part) or not is_instance_valid(job.likeness):
		push_error("Missing reflection of "+name_part)
		failed = true
	else:
		print("PLATE ",job.panel.name," ",job.target.size," ",job.passes)


func _run() -> void:
	if not await _prepare():
		return
	game.start_match("survivor","Keeper","standard",271126)
	var player: EyesSurvivor = game.player
	player.set_physics_process(false)
	player.active = false
	game.ui.settings.quality = 2
	game.ui.settings.scale_3d = 100
	game._apply_settings(game.ui.settings,false)
	game.ui.hud.hide()
	game.gloves.hide()
	var marks = game.arena.get_node("EnvironmentalDecay")
	var pool: Vector3 = marks.to_global(marks._pools[-1])
	player.global_position = pool+Vector3.BACK*1.41
	await _view("rain",player.head.global_position,pool,68)
	_active("Pool")
	var target: SubViewport = game.picture.silver.target
	marks.wet_step(pool,.83)
	marks._splash(.14)
	await _capture("ripple",5)
	player.global_position = Vector3(-17.,.72,-11.57)
	await _view("condensate",player.head.global_position,Vector3(-17.,1.62,-12.65),61)
	_active("Water")
	if target!=game.picture.silver.target:
		failed = true
		push_error("Shared target replaced")
	game._return_to_menu()
	await process_frame
	await process_frame
	if is_instance_valid(target):
		failed = true
		push_error("Plate retained on return to title")
	await _finish()
