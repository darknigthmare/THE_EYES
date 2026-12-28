extends "res://tests/capture_register.gd"
## Training instruments only. The Eye fixtures use the same staged witness
## viewed from either side of the solid central monument.


func _run() -> void:
	if not await _prepare():
		return
	game.start_practice("light","Keeper",271126)
	game.player.set_physics_process(false)
	game.player.global_position = Vector3(-15,0,-6.8)
	game.player.look_at(Vector3(-18,0,-13))
	game.player.head.look_at(Vector3(-18,0.12,-13))
	game.player.pitch = game.player.head.rotation.x
	game.ui.toast("",0)
	await physics_frame
	await physics_frame
	game.ui.study.toggle(game)
	await _capture("reach")
	game.ui.minimap.show()
	await _capture("refuges")
	game._return_to_menu()
	game.start_observance(preload("res://scripts/observance_rules.gd").preset("training",34,1),"Veil",false)
	game.director.step(game.director.grace_left)
	game.ui.toast("",0)
	await physics_frame
	await physics_frame
	var lesson = game.lesson
	lesson._look(lesson.witness.target_point())
	game.ui.study.toggle(game)
	await _capture("blocked")
	lesson.command(MOUSE_BUTTON_RIGHT)
	game._set_socket(2,true)
	game.ui.toast("",0)
	lesson._look(lesson.witness.target_point())
	game.ui.study.step(game,0.25)
	await _capture("sight")
	await _finish()
