extends "res://tests/capture_register.gd"
## Staged look-away cycle on real cameras with the ordinary HUD.

func _run() -> void:
	if not await _prepare():
		return
	for room in ["first","carnival","archive","dollhouse","void"]:
		game.start_match("survivor","Veil","standard",271126,room)
		game.director.step(8.1)
		game.ui.toast("",0)
		game.player.respawn_shield = 0.0
		game.player.set_physics_process(false)
		game.player.head.rotation.x = -0.084
		var point: Vector3 = game.player.global_position+Vector3.FORWARD*3.35
		game.perceptions.stage_at(point,Basis.IDENTITY)
		game.perceptions.step(1.0)
		if room=="archive":
			await _capture("closed")
		game.player.rotation.y = PI
		game.perceptions.step(0.44)
		game.player.rotation.y = 0
		game.perceptions.step(1.2)
		if not game.perceptions.changed:
			push_error("Missing change in "+room)
			failed = true
		await _capture(room)
		game._return_to_menu()
	await _finish()
