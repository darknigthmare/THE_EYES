extends "res://tests/capture_register.gd"
## Staged native views. The bridge and reader use the production interactions.
const Wing = preload("res://scripts/record_wing.gd")


func _place(room: Wing, pos: Vector2, target: Vector2, height := 1.4) -> void:
	game.soundscape.captions.clear()
	var actor: EyesSurvivor = game.player
	actor.global_position = room.to_global(room.plan.point(pos,0.012))
	var focus := room.to_global(room.plan.point(target,height))
	var ray := focus-actor.global_position
	actor.rotation.y = atan2(-ray.x,-ray.z)
	actor.camera.look_at(focus)
	game.gloves.step(actor,0.5,false,false,false)
	room.step(0.01)
	game.ui.toast("",0)
	game._update_hud()
	await physics_frame
	await physics_frame
	# Physics is frozen for these views. Sample after each camera cut
	# without carrying the previous room's light contacts across the cut.
	game.picture.bounce.reset()
	game.picture.step(game,0.5)


func _run() -> void:
	if not await _prepare():
		return
	for id: String in ["archive","void","dollhouse","carnival"]:
		game.start_match("survivor","Keeper","standard",271126,id)
		game.director.step(8.1)
		game.player.set_physics_process(false)
		game.player.respawn_shield = 0.0
		var room: Wing = game.hall.passage.rooms[0 if id in ["archive","dollhouse"] else 1]
		await _place(room,Vector2(2.12,0),Vector2(6,room.opened*3.1))
		await _capture(id+"-partitions")
		if id=="archive":
			game.ui.minimap.show()
			room.shift(30.0)
			room.shift(Wing.WARN)
			game._update_hud()
			await _capture(id+"-map")
			game.ui.minimap.hide()
		for i in 2:
			var rack := room.plan.shelves[i]
			if i==0:
				await _place(room,rack-Vector2(2.09,3.8),rack,1.3)
				await _capture(id+"-support")
			await _place(room,rack-Vector2(1.28,0),rack)
			if not room.interact(game.player):
				failed = true
			await _place(room,Vector2(9.4,0),Vector2(11.25,0),1.0)
			if not room.interact(game.player):
				failed = true
		await _place(room,Vector2(9,0),Vector2(13,0),1.02)
		await _capture(id+"-bridge")
		if id=="archive":
			await _place(room,Vector2(14.98,0.12),Vector2(16.9,-0.21),1.24)
			for i in 4:
				if room.dial==room.plan.answer:
					break
				room.interact(game.player,true)
			if not room.interact(game.player) or not room.found:
				failed = true
			game.ui.toast("",0)
			game._update_hud()
			await _capture(id+"-book")
		game._return_to_menu()
		await process_frame
	await _finish()
