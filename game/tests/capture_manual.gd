extends "res://tests/capture_register.gd"
## Staged screens in the real menus and the live HUD, with practice data.


func _run() -> void:
	if not await _prepare():
		return
	var ui: EyesInterface = game.ui
	game.menu_elapsed = 2.5
	await _capture("title")
	ui.credits_button.pressed.emit()
	await _capture("credits",5)
	ui.book.select(0)
	await _capture("manual")
	ui.book.show_trial(10)
	await _capture("index",6)
	ui.book.select(3)
	await _capture("controls",6)
	ui.close_field_manual()
	game.start_match("survivor","Veil","standard",271126)
	game.player.set_physics_process(false)
	game.ui.toast("",0)
	game.elapsed = 2.0
	game._update_hud()
	await _capture("card")
	ui.bindings.options.large_text = true
	ui.bindings.changed.emit()
	game._update_hud()
	await _capture("card-large")
	game._open_field_manual()
	ui.book.select(1)
	await _capture("index-large",6)
	paused = false
	await _finish()
