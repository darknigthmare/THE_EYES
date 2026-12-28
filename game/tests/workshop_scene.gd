extends "res://tests/test_inspection_hall.gd"
## Shared driver for exercising a single streamed hall. Keep the world on
## a manual clock between physics frames and use real sight and admission.


func _setup() -> void:
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.qa_capture = "fixture"
	game.qa_done = true
	game.mute_requested = true
	game.set_physics_process(false)
	game.player.set_physics_process(false)


func _live(id: String, role: String) -> void:
	game.start_match(role,"Keeper","standard",Rules.IDS.find(id)+1,"inspection")
	game.director.step(20.)
	game.socket_warning_left = 0.
	if game.squad_world!=null:
		game.squad_world.step(.01)
		game.squad_world.set_order("follow")
		game.inspection._select_operator()
	for actor in game.actors:
		actor.set_physics_process(false)
	await physics_frame
	_check(game.hall.rules.trial_id==id and game.director.phase=="hunt",id+" live layout")


func _aim(power: String, request: String, options: Array) -> Vector3:
	for index in [2,1,3,0]:
		game._set_socket(index,true)
		for point: Vector3 in options:
			var ray: Vector3 = game.hall.to_global(point)-game.socket_points[index]
			game.eye_yaw = atan2(-ray.x,-ray.z)
			game.eye_pitch = atan2(ray.y,Vector2(ray.x,ray.z).length())
			game._update_eye_rotation()
			var hit: Dictionary = game._aimed_floor()
			if not hit.is_empty() and game.powers.preview(power,hit.position)==request:
				return hit.position
	return Vector3.INF


func _drive(actor: EyesSurvivor, duration: float, until: Callable) -> void:
	var index: int = game.bots.find_custom(func(d): return d.actor==actor)
	for j in ceili(duration*60.):
		if until.call():
			break
		game.squad_world.drive_bot(game.bots[index],index,1./60.)
		actor._physics_process(1./60.)
		game.hall.advance(1./60.,game.player)
		await physics_frame


func _finish(title: String) -> void:
	game.queue_free()
	await process_frame
	await process_frame
	print("%s: %d cases, %d assertions, %d failures"%[title,cases,assertions,failures])
	quit(1 if failures>0 else 0)
