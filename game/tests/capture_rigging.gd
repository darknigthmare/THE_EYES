extends "res://tests/capture_foundry.gd"
## Staged views of the northeast evidence desk and its four physical controls.

func _run() -> void:
	if not await _prepare():
		return
	game.start_match("survivor","Keeper","standard",271126,"third")
	game.player.set_physics_process(false)
	game.ui.settings.quality = 2
	game.ui.settings.scale_3d = 100
	game._apply_settings(game.ui.settings,false)
	game.ui.hud.hide()
	game.ui.toast("",0.)
	game.director.step(8.0)
	var props: EyesThirdApparatus = game.apparatus.third
	var desk := props.STRINGS_DESK
	var state: ThirdTrials = props.state
	var id: int = game.player.get_instance_id()
	game.arena.set_process(false)
	props.refresh(.2)
	await _view("stage",desk+Vector3(.58,1.61,8.34),desk+Vector3(0,2.77,0),62)
	await _view("desk",desk+Vector3(.06,1.56,2.24),desk+Vector3(0,1.784,0),57)
	for i in 4:
		var origin := props.ROPE_POSITIONS[i]
		await _view("tag%d"%i,origin+Vector3(.06,1.53,1.331),origin+Vector3(0,1.289,0),55)
	var choice := state.strings_answer()
	var anchor := props.ROPE_POSITIONS[choice]
	state.mark_rope(id,choice)
	state.clue_cover = 4.8
	props.refresh(.1)
	await _view("marked",anchor+Vector3(.32,1.58,2.38),anchor+Vector3(0,1.34,0),57)
	await _view("covered",desk+Vector3(.1,1.64,2.46),desk+Vector3(0,1.96,0),56)
	await _view("back",desk+Vector3(-.14,1.56,-2.36),desk+Vector3(0,1.98,0),57)
	state.clue_cover = 0.
	state.update_strings_hold(id,choice,1.4,true)
	props.refresh(.27)
	await _view("cut",anchor+Vector3(.46,1.43,1.36),anchor+Vector3(0,1.26,0),54)
	state.update_strings_hold(id,choice,.6,true)
	props.refresh(.49)
	await _view("descend",desk+Vector3(-1.69,2.45,3.8),desk+Vector3(-.84,3.88,0),68)
	for i in 2:
		state.update_strings_hold(id,0,.1,false)
		state.update_strings_hold(id,state.strings_answer(),2.,true)
		props.refresh(1.2)
	game.ui.toast("",0.)
	await _view("released",desk+Vector3(-.22,1.6,6.45),desk+Vector3(.1,2.71,0),68)
	await _finish()
