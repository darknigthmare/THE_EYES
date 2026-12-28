extends "res://tests/capture_foundry.gd"
## Fixed views of both score faces, the four identities and a paid shift.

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
	game.director.step(8.)
	game.arena.set_process(false)
	var props: EyesThirdApparatus = game.apparatus.third
	var desk := props.CHIMES_DESK
	var state: ThirdTrials = props.state
	var id: int = game.player.get_instance_id()
	var keeper = game.trial_world.third.keeper
	game.player.position = desk+Vector3.BACK*2.14
	props.refresh(.2)
	await _view("stage",Vector3(.34,2.65,22.72),desk+Vector3.UP*1.83,65)
	keeper.read(true,false)
	keeper.step(.88)
	props.refresh(.1)
	await _view("desk",desk+Vector3(.06,1.56,2.052),desk+Vector3(0,1.88,0),56)
	game.ui.hud.show()
	game.ui.toast("",0.)
	game._update_hud()
	await _view("read",desk+Vector3(.06,1.56,2.22),desk+Vector3(0,1.88,0),68)
	game.ui.hud.hide()
	state.bells.muted = 4.
	props.refresh(.1)
	await _view("back",desk+Vector3(.1,1.61,-2.116),desk+Vector3(0,1.88,0),54)
	keeper.step(4.)
	for i in 4:
		var spot := props.BELL_POSITIONS[i]
		state.step(.55)
		if i%2==0:
			state.toggle_damper(id,i)
		props.refresh(.34)
		props.strike(i,i%2==0)
		props.refresh(.122)
		await _view("bell%d"%i,spot+Vector3(.34,1.58,3.257),spot+Vector3(0,1.77,0),66)
	var pos := props.BELL_POSITIONS[2]
	await _view("tongue",pos+Vector3(.53,1.32,1.36),pos+Vector3(.024,2.452,0),54)
	state.mark_rail(0)
	for i in 4:
		state.strike_bell(id,state.chimes_sequences[0][i])
		state.step(.5)
	props.refresh(.21)
	var rail := props.BELL_POSITIONS[0]
	await _view("rail",rail+Vector3(-1.42,1.62,-3.96),rail+Vector3(-1.25,1.72,0),62)
	keeper.step(4.)
	props.refresh(.55)
	await _view("brake",rail+Vector3(-1.42,1.62,-3.96),rail+Vector3(-1.25,1.72,0),62)
	await _finish()
