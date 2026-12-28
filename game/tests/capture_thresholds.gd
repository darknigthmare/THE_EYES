extends "res://tests/capture_records.gd"
## Eight sightlines through the actual render meshes from the ramp turn.


func _run() -> void:
	if not await _prepare():
		return
	for id: String in ["archive","void","dollhouse","carnival"]:
		game.start_match("survivor","Keeper","standard",271126,id)
		game.director.step(8.1)
		game.player.set_physics_process(false)
		game.player.respawn_shield = 0.0
		for room: Wing in game.hall.passage.rooms:
			await _place(room,Vector2(-3.75,0.22),Vector2(2,0),1.85)
			await _capture(id+("-loft" if room.plan.side<0 else "-cellar"))
		game._return_to_menu()
		await process_frame
	await _finish()
