extends "res://tests/capture_foundry.gd"
## Inscriptions, recognition, carrier, smoke and sight screen at the ritual.


func _run() -> void:
	if not await _prepare():
		return
	game.start_match("survivor","Keeper","standard",271126,"second")
	game.player.set_physics_process(false)
	game.ui.settings.quality = 2
	game.ui.settings.scale_3d = 100
	game._apply_settings(game.ui.settings,false)
	game.ui.hud.hide()
	game.director.step(8.)
	game.ui.toast("",0.)
	game.arena.set_process(false)
	var props: EyesTrialApparatus = game.apparatus
	var center := props.RITUAL_CENTER
	var rules: TrialSet = props.state
	var id: int = game.player.get_instance_id()
	game.player.position = center+Vector3.BACK*2.166
	props.refresh(.2)
	await _view("stage",center+Vector3(-1.38,1.66,8.231),center+Vector3(0,1.749,0),63)
	await _view("cup",props.EMBER_POSITION+Vector3(-.386,1.684,1.216),props.EMBER_POSITION+Vector3(0,1.14,0),54)
	rules.read_tablet()
	game.ui.hud.show()
	game.ui.toast("",0.)
	game._update_hud()
	await _view("read",center+Vector3(.138,1.64,2.24),center+Vector3(0,2.216,0),63)
	game.ui.hud.hide()
	rules.take_ember(id)
	game.trial_world.step(.01)
	props.refresh(.18)
	game.gloves.show_cargo(game.trial_world.cargo_source(game.player))
	game.gloves.step(game.player,.5,true,false,false)
	await _view("hands",center+Vector3(.1,1.56,2.24),center+Vector3(.23,.94,.13),68)
	game.gloves.show_cargo(null)
	game.gloves.step(game.player,.5,false,false,false)
	for i in 3:
		rules.light_vessel(id,rules.ritual_sequence[i])
		rules.step(.36)
	props.refresh(.2)
	var order := rules.ritual_sequence
	var point := props.VESSEL_POSITIONS[order[1]]
	var ray := (center-point).normalized()
	await _view("lit",point+ray*1.451+Vector3.UP*1.587,point+Vector3.UP*1.237,61)
	await _view("bank",center+Vector3(.254,1.51,-2.14),center+Vector3(0,2.265,0),55)
	rules.light_vessel(id,order[4])
	rules.step(.54)
	props.refresh(.21)
	point = props.VESSEL_POSITIONS[order[4]]
	ray = (center-point).normalized()
	await _view("smoke",point+ray*1.882+Vector3.UP*1.637,point+Vector3.UP*1.388,57)
	rules.take_ember(id)
	for i in range(2,5):
		rules.light_vessel(id,order[i])
		rules.step(.36)
	rules.warn_veil(.72)
	rules.step(2.42)
	props.refresh(.21)
	await _view("veil",center+Vector3(-.246,1.73,6.14),center+Vector3(0,1.68,0),69)
	rules.step(3.2)
	game.trial_world.step(.02)
	for i in 20:
		game.trial_world.step(.035)
		game.director.step(.035)
	props.refresh(.2)
	await _view("walk",center+Vector3(.35,1.73,4.163),center+Vector3(0,1.387,0),68)
	await _finish()
