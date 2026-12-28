extends "res://tests/capture_register.gd"
## Capture a pad, an explicit conflict and a slowed practice drill. All
## preference edits stay in memory and no attempt is opened in the notebook.


func _run() -> void:
	if not await _prepare():
		return
	var ui: EyesInterface = game.ui
	var sheet = ui.binding_sheet
	game.controls.restore()
	ui.settings_button.pressed.emit()
	await _capture("settings")
	ui.bindings_button.pressed.emit()
	sheet.select("Field")
	await _capture("field")
	sheet._listen(0,"desktop")
	sheet._assign(KEY_R)
	await _capture("swap")
	sheet._finish_dialog()
	sheet.select("Comfort")
	sheet._simplify()
	await _capture("comfort")
	sheet.dirty = false
	sheet.close()
	game._return_to_menu()
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	game.controls.observe(pad)
	game.start_practice("glass","Runner",432)
	game.player.set_physics_process(false)
	ui.toast("",0)
	game._update_hud()
	await _capture("practice")
	game._return_to_menu()
	var lobby := preload("res://scripts/observance_rules.gd").preset("classic",271126)
	game.start_observance(lobby,"Runner",false)
	ui.toast("",0)
	game._update_hud()
	await _capture("gamepad")
	var action := InputEventAction.new()
	action.action = "shortcuts"
	action.pressed = true
	game._unhandled_input(action)
	await _capture("actions")
	ui.shortcuts.back.pressed.emit()
	game._return_to_menu()
	game.start_match("eye","Keeper","standard",271126,"first")
	game.director.step(8.0)
	ui.toast("",0)
	game._update_hud()
	await _capture("powers")
	await _finish()
