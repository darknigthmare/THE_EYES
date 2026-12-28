extends "res://tests/capture_register.gd"
## Staged views of the analog instruments, field tools and rescue.

const Lobby = preload("res://scripts/observance_rules.gd")


func _run() -> void:
	if not await _prepare():
		return
	for i in 3:
		var rules := Lobby.preset("custom",123+i)
		rules.count = 1
		rules.contract = "first"
		rules.recovery = "punishment"
		game.start_observance(rules,"Tinker",false)
		game.director.step(25.1)
		game.player.respawn_shield = 0.0
		game._hurt(game.player,101.0,"test")
		game.ui.toast("",0)
		game.player.pitch = -0.5 if i==1 else 0.0
		game.player.head.rotation.x = game.player.pitch
		game._update_punishment(1.37)
		await _capture(["pulse","descent","clerk"][i],3)
		game._return_to_menu()
	game.start_observance(Lobby.preset("classic",271126),"Runner",true)
	game.director.step(25.1)
	game.player.respawn_shield = 0.0
	game.ui.toast("",0)
	game.player.rotation.y = 2.23
	game.player.head.rotation.x = -0.37
	game.kit.toggle_lamp()
	await _capture("supply")
	game.player.rotation.y = 0.17
	game.player.head.rotation.x = 0
	game.kit._utility()
	game.kit.step(0.1)
	game.gloves.step(game.player,0.12,false,false,false)
	await _capture("pebble")
	game.kit.cancel()
	game.kit.toggle_lamp()
	game.squad_world.state.set_live(true)
	game._hurt(game.player,101.0,"test")
	var helper: EyesSurvivor = game.bots[0].actor
	helper.global_position = game.player.global_position+Vector3(-0.2,0,-1.34)
	helper.move_target = helper.global_position
	helper.rotation.y = PI
	game.player.head.position.y = 0.55
	game.player.head.rotation.x = 0.25
	await physics_frame
	game.squad_world.state.begin_revive(helper.get_instance_id(),game.player.get_instance_id())
	game.squad_world.state.advance_revive(helper.get_instance_id(),game.player.get_instance_id(),2.45)
	helper.rig.pose(helper,0.5)
	game.gloves.step(game.player,0.5,false,false,false)
	game.ui.toast("",0)
	await _capture("aid",4)
	await _finish()
