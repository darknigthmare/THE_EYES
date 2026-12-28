extends "res://tests/capture_foundry.gd"
## Same numbered device on its dock, in the player's hands and in the refuge.

func _run() -> void:
	if not await _prepare():
		return
	game.start_match("survivor","Tinker","standard",271126,"third")
	game.player.set_physics_process(false)
	game.ui.settings.quality = 2
	game.ui.settings.scale_3d = 100
	game._apply_settings(game.ui.settings,false)
	game.ui.hud.hide()
	game.ui.toast("",0.)
	game.director.step(8.0)
	var props: EyesThirdApparatus = game.apparatus.third
	var actor: EyesSurvivor = game.player
	var id := actor.get_instance_id()
	var cell := props.CELL_POSITIONS[1]
	var lamp := props.LAMP_POSITIONS[1]
	var home := props.BASE_REFUGE
	var state: ThirdTrials = props.state
	game.arena.set_process(false)
	props.refresh(.2)
	await _view("home",home+Vector3(.34,1.66,3.98),home+Vector3(0,1.87,0),62)
	await _view("dock",cell+Vector3(.59,1.58,1.56),cell+Vector3(0,1.13,0),55)
	await _view("approach",cell+Vector3(3.2,1.64,4.2),lamp+Vector3(.87,1.49,.62))
	await _view("cold",lamp+Vector3(2.49,1.66,.35),lamp+Vector3(0,1.76,0),76)
	actor.global_position = cell+Vector3.BACK
	if not game.trial_world.perform(actor,"light_pickup",1):
		push_error("Missing cell")
		quit(1)
		return
	actor.global_position = lamp+Vector3(2.42,0,1.94)
	var origin := actor.global_position+Vector3.UP*1.52
	var at := lamp+Vector3.UP*1.55
	game.gloves.show_cargo(game.trial_world.cargo_source(actor))
	for i in [100,32,0]:
		state.light_charge[id] = i
		props.show_carry(actor,1)
		props.refresh(.3)
		game.gloves.step(actor,.5,true,false,false)
		await _view("carrying%d"%i,origin,at,79)
	state.light_charge[id] = 34.
	state.light_contact(id,16.5,"")
	props.show_carry(actor,1)
	props.refresh(.1)
	game.gloves.step(actor,.5,true,false,false)
	game.ui.hud.show()
	game.ui.toast("",0.)
	game._update_hud()
	await _view("warning",origin,at,79)
	game.ui.minimap.show()
	game._update_hud()
	await _capture("map",3)
	game.ui.minimap.hide()
	game.kit.toggle_lamp()
	game.trial_world.step(.02)
	game._update_hud()
	await _capture("warm",3)
	game.kit.toggle_lamp()
	game.ui.hud.hide()
	game.gloves.hide()
	state.light_charge[id] = 100
	state.update_light_hold(id,1,1.16,true)
	props.refresh(.1)
	await _view("align",lamp+Vector3(2.22,1.64,.18),lamp+Vector3(0,2.1,0),64)
	state.update_light_hold(id,1,1.,true)
	props.show_carry(actor,-1)
	props.refresh(.5)
	game.ui.toast("",0.)
	await _view("lit",lamp+Vector3(2.49,1.66,.35),lamp+Vector3(0,1.76,0),76)
	await _view("reach",cell+Vector3(3.2,1.64,4.2),lamp+Vector3(.87,1.49,.62))
	await _finish()
