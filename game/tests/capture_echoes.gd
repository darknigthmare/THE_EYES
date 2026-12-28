extends "res://tests/capture_register.gd"
## Staged view of the same four controls under three input methods.

func _run() -> void:
	if not await _prepare():
		return
	game.start_match("survivor","Veil","standard",271126,"first")
	game.player.set_physics_process(false)
	game.director.step(8.)
	game.player.global_position = EyesArena.STATIONS.echoes+Vector3(0,.1,2.4)
	game.player.look_at(EyesArena.STATIONS.echoes+Vector3(0,.1,0))
	game.recital.plant(game.elapsed,10.,2)
	game._interact_player()
	game._update_echo(.79)
	game._update_hud()
	await _capture("stamp")
	game._update_echo(1.8)
	game._update_hud()
	await _capture("crossed")
	game._update_echo(2.9)
	game._update_hud()
	await _capture("reply")
	game.controls.pad = true
	game.ui._refresh_bindings()
	game._replay_echo()
	game._update_echo(4.3)
	await _capture("pad")
	await _finish()
