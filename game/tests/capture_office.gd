extends "res://tests/capture_foundry.gd"
## Staged reads of the two faces, trays, effective shelf and raised hands.


func _run() -> void:
	if not await _prepare():
		return
	game.start_match("survivor","Veil","standard",271126,"second")
	game.player.set_physics_process(false)
	game.ui.settings.quality = 2
	game.ui.settings.scale_3d = 100
	game._apply_settings(game.ui.settings,false)
	game.ui.hud.hide()
	game.director.step(8.)
	game.ui.toast("",0.)
	game.arena.set_process(false)
	var props: EyesTrialApparatus = game.apparatus
	var center := props.VAULT_DESK
	var rules: TrialSet = props.state
	var id: int = game.player.get_instance_id()
	game.player.position = center+Vector3.BACK*2.166
	props.refresh(.2)
	await _view("stage",center+Vector3(1.48,1.66,8.231),center+Vector3(0,1.749,0),63)
	rules.cards.team = true
	rules.read_vault()
	props.refresh(.44)
	await _view("split",center+Vector3(-.25,1.64,2.52),center+Vector3(0,2.488,0),58)
	rules.step(4.05)
	props.refresh(.4)
	await _view("back",center+Vector3(.28,1.64,-2.759),center+Vector3(0,2.465,0),55)
	rules.step(4.1)
	rules.read_vault()
	props.refresh(.44)
	game.ui.hud.show()
	game.ui.toast("",0.)
	game._update_hud()
	await _view("read",center+Vector3(.126,1.62,2.64),center+Vector3(0,2.486,0),67)
	game.ui.hud.hide()
	game.player.position = props.RELIC_POSITIONS[4]+Vector3.BACK*1.63
	for i in [0,2,4,5]:
		var point := props.RELIC_POSITIONS[i]
		await _view("shape%d"%i,point+Vector3(.311,1.41,1.633),point+Vector3(0,1.,0),64)
	rules.cards.covered = 4
	props.refresh(.42)
	var crown := props.RELIC_POSITIONS[4]
	await _view("covered",crown+Vector3(.312,1.53,1.762),crown+Vector3(.024,1.08,0),56)
	var false_one := preload("res://scripts/false_witness.gd").new()
	game.add_child(false_one)
	false_one.appear(crown+Vector3.LEFT*1.1,"Runner",false,10.,PI+.33)
	false_one.carry_copy(props.relic_nodes[4])
	false_one.step(1.,game.player.camera,false,false)
	await _view("false",crown+Vector3(.271,1.47,2.742),crown+Vector3(-.727,1.29,.23),53)
	false_one.queue_free()
	rules.pickup_relic(id,4)
	props.refresh(.11)
	game.gloves.show_cargo(game.trial_world.cargo_source(game.player))
	game.gloves.examining = true
	game.gloves.step(game.player,.5,true,false,false)
	await _view("inspect",crown+Vector3(.1,1.56,1.97),crown+Vector3(.23,.94,.13),68)
	game.gloves.show_cargo(null)
	game.gloves.step(game.player,.5,false,false,false)
	rules.release_actor(id)
	rules.pickup_relic(id,rules.vault_targets[1])
	rules.deposit_relic(id,2)
	props.refresh(.33)
	var pan := props.CRADLE_POSITIONS[2]
	await _view("refused",pan+Vector3(.25,1.47,1.778),pan+Vector3(.02,.77,0),56)
	rules.step(.65)
	rules.deposit_relic(id,1)
	props.refresh(.36)
	pan = props.CRADLE_POSITIONS[1]
	await _view("lock",pan+Vector3(.223,1.52,1.636),pan+Vector3(0,.958,0),59)
	await _finish()
