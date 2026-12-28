extends "res://tests/test_inspection_hall.gd"
## Real InputMap events and the main scene, isolated records and settings.
const Controls = preload("res://scripts/controls.gd")
const Ruleset = preload("res://scripts/observance_rules.gd")
const PAD := Controls.PAD
const KEYS := Controls.KEYBOARD
var path := "user://qa_controls_%d.json"%OS.get_process_id()


func _key(code: Key, down := true) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	return event


func _button(code: JoyButton, down := true) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.device = 1
	event.button_index = code
	event.pressed = down
	return event


func _axis(code: JoyAxis, amount: float, device := 0) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = code
	event.axis_value = amount
	event.device = device
	return event


func _feed(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(event: InputEvent) -> void:
	_feed(event)
	var up = event.duplicate()
	up.pressed = false
	_feed(up)


func _documents() -> void:
	cases += 1
	var controls := Controls.new(path)
	_check(controls.load_records(),"empty document")
	var defaults := controls.snapshot()
	for column in [KEYS,PAD]:
		_check(Controls._conflict(defaults,column)=="","default inputs have no collisions "+column)
		for id in Controls.ACTIONS:
			_check(InputMap.has_action(id) and controls.describe(id,column)!="","installed and named "+id+" "+column)
			var code := Controls._code(defaults,id,column)
			if code!=0:
				var event := Controls._event_for(code,column)
				if event is not InputEventJoypadMotion:
					event.pressed = true
				event.device = 2
				_check(event.is_action_pressed(id),"physical event accepted "+id+" "+column)
	_check(_key(KEY_C).is_action_pressed("crouch") and _key(KEY_UP).is_action_pressed("move_forward"),"default aliases")
	_check(controls.propose("jump",KEYS,KEY_C).has("ok") and not _key(KEY_C).is_action_pressed("crouch"),"explicit key displaces optional alias")
	_check(controls.propose("lamp",KEYS,KEY_ESCAPE).has("error") and controls.propose("sprint",PAD,JOY_BUTTON_START+1).has("error"),"pause cannot be shadowed")
	_check(controls.propose("pause",KEYS,KEY_W).has("error"),"fixed escape")
	_check(controls.propose("move_forward",PAD,JOY_BUTTON_A+1).has("error"),"fixed stick")
	_check(controls.propose("interact",KEYS,KEY_R).get("swap")=="reverse" and controls.describe("interact")=="E","a proposal does not mutate live bindings")
	_check(controls.propose("interact",KEYS,KEY_R,true).has("ok") and controls.prompt("Hold E / R replay")=="Hold R / E replay","atomic confirmed swap and non-recursive labels")
	_check(controls.propose("eye_focus",KEYS,-MOUSE_BUTTON_XBUTTON1).has("ok") and controls.prompt("RMB",true)=="M4","side button")
	_check(controls.propose("witness",KEYS,KEY_C).has("ok") and controls.prompt("F   Witness",true)=="C   Witness","reuse in exclusive contexts")
	_check(controls.prompt("N   OPEN / S / A+B / VITALITY")=="N   OPEN / S / A+B / VITALITY","unchanged compass and puzzle words")
	controls.observe(_button(JOY_BUTTON_A))
	_check(controls.prompt("A moves A+B, B moves B+C, C moves C+A.")=="A moves A+B, B moves B+C, C moves C+A.","puzzle letters never turn into gamepad labels")
	_check(controls.prompt("F   Witness",true)=="X   Witness","Eye-specific pad hint")
	controls.options.deadzone = 0.3
	controls.options.quiet_hud = true
	_check(controls.save_records(),"save edited profile")
	var again := Controls.new(path)
	_check(again.load_records() and again.options.quiet_hud and again.describe("interact")=="R" and again.describe("witness")=="C","reopen complete profile")
	again.restore()
	_check(again.options==Controls.OPTIONS and again.save_records(),"reset all preferences")
	_check(DirAccess.remove_absolute(path)==OK and controls.load_records() and controls.recovered_from_backup and controls.describe("interact",KEYS)=="R","backup restores an interrupted replace")
	for mutation in [{"desktop":{"interact":KEY_W}},{"pad":{"lamp":JOY_BUTTON_START+1}},{"desktop":{"lamp":"1"}},{"schema_version":99}]:
		var broken := defaults.duplicate(true)
		broken.merge(mutation,true)
		var file := FileAccess.open(path,FileAccess.WRITE)
		var data := JSON.stringify(broken)
		file.store_string(data)
		file.close()
		var invalid := Controls.new(path)
		_check(not invalid.load_records() and invalid.read_only and invalid.describe("interact")=="E","unusable document safely defaults")
		_check(not invalid.save_records() and FileAccess.get_file_as_string(path)==data,"preserve conflicting or newer document")
	_clear_files()


func _axes() -> void:
	cases += 1
	var controls := Controls.new(path)
	controls.install()
	var rt := JOY_AXIS_TRIGGER_RIGHT
	_check(not controls.dispatch(_axis(rt,0.12)) and controls.dispatch(_axis(rt,0.61)),"ignore trigger jitter")
	_check(not controls.dispatch(_axis(rt,0.86)) and not controls.dispatch(_axis(rt,0.29)),"one command per pull")
	_check(controls.dispatch(_axis(rt,0.81,1)) and controls.dispatch(_axis(rt,0.1)) and controls.dispatch(_axis(rt,0.51)),"independent devices and re-arm")
	controls.observe(_axis(rt,0.9))
	_check(controls.pad and controls.describe("interact")=="X" and controls.prompt("H  Guide")=="RS MENU  Guide","pad labels including indirect commands")
	controls.observe(_key(KEY_R))
	_check(not controls.pad and controls.describe("interact")=="E","last active device")
	controls.options.deadzone = 0.24
	_feed(_axis(JOY_AXIS_RIGHT_X,0.18))
	_check(controls.look().is_zero_approx(),"ignore stick drift")
	_feed(_axis(JOY_AXIS_RIGHT_X,0.55))
	var normal := controls.look()
	controls.options.turn = 2.0
	_check(normal.x>0 and is_equal_approx(controls.look().x,normal.x*2.0),"stick speed scales aim")
	controls.options.curve = 2.0
	_check(controls.look().x<normal.x*2.0,"nonlinear fine aim")
	_feed(_axis(JOY_AXIS_LEFT_Y,-0.6))
	_check(controls.move().y<0.0 and controls.move().length()<0.8,"partial tilt")
	_feed(_axis(JOY_AXIS_LEFT_Y,0.0))
	_feed(_axis(JOY_AXIS_RIGHT_X,0.0))
	controls.options.toggle_interact = true
	controls.latch(_key(KEY_E),Vector3.ZERO)
	controls.latch(_key(KEY_E,false),Vector3.ZERO)
	_check(controls.active("interact"),"hold survives release")
	controls.expire(Vector3.RIGHT,0.1)
	_check(not controls.active("interact"),"leaving a station stops a hold")
	controls.latch(_key(KEY_SPACE),Vector3.ZERO)
	_check(controls.jump_left>0.1,"jump buffered")
	controls.expire(Vector3.ZERO,0.2)
	_check(controls.jump_left==0,"jump expires")
	controls.clear()


func _clear_files() -> void:
	for suffix in ["",".bak",".tmp",".bak.tmp"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)



func _menus() -> void:
	cases += 1
	var ui: EyesInterface = game.ui
	var sheet = ui.binding_sheet
	_check(ui.solo_button.has_focus(),"keyboard and pad can start from the title")
	ui.settings_button.pressed.emit()
	_check(ui.pause_resume_button.has_focus() and ui.menu.focus_behavior_recursive==Control.FOCUS_BEHAVIOR_DISABLED,"settings get exclusive focus")
	ui.bindings_button.pressed.emit()
	_check(sheet.layer.visible and sheet.tabs.Movement.has_focus() and ui.pause_panel.mouse_behavior_recursive==Control.MOUSE_BEHAVIOR_DISABLED,"sheet owns focus and mouse")
	await process_frame
	_tap(_button(JOY_BUTTON_DPAD_DOWN))
	await process_frame
	_check(sheet.tabs.Field.has_focus(),"navigate to field with D-pad")
	_tap(_button(JOY_BUTTON_A))
	await process_frame
	_check(sheet.category=="Field","accept page via controller")
	sheet.select("Field")
	sheet._listen(0,KEYS)
	_tap(_key(KEY_R))
	_check(sheet.pending==KEY_R and sheet.accept.visible and sheet.cancel.has_focus(),"conflict defaults to cancel")
	_tap(_key(KEY_ESCAPE))
	_check(sheet.layer.visible and not sheet.shade.visible and game.controls.describe("interact")=="E","escape only cancels pending swap")
	sheet._listen(0,KEYS)
	_tap(_key(KEY_R))
	sheet.accept.pressed.emit()
	_check(game.controls.describe("interact")=="R" and sheet.cells["0desktop"].text=="R","confirmed remap changes table and game")
	sheet._listen(0,PAD)
	_tap(_button(JOY_BUTTON_START))
	_check(not sheet.shade.visible and sheet.layer.visible,"Start exits capture")
	sheet._reset()
	_tap(_button(JOY_BUTTON_B))
	_check(not sheet.shade.visible and game.controls.describe("interact",KEYS)=="R","B cancels reset")
	sheet.select("Comfort")
	sheet._simplify()
	sheet._value(true,"quiet_hud")
	_check(not ui.controls_label.visible and ui.hint_label.get_theme_font_size("font_size")==23,"minimal HUD and large instructions")
	_tap(_key(KEY_ESCAPE))
	_check(ui.bindings_button.has_focus() and ui.pause_panel.visible and not sheet.layer.visible,"escape returns to settings")
	var saved := Controls.new(path)
	_check(saved.load_records() and saved.options.toggle_sprint and saved.describe("interact")=="R","saved changes persist on close")
	_tap(_key(KEY_ESCAPE))
	_check(ui.menu.visible and not ui.pause_panel.visible and not paused,"back at title")


func _assisted() -> void:
	cases += 1
	var before: Dictionary = game.practice_records.snapshot()
	_check(game.start_practice("silent","Runner",38),"open slower drill")
	game.player.set_physics_process(false)
	game._physics_process(0.2)
	_check(is_equal_approx(game.director.practice.elapsed,0.14),"70 percent puzzle pace")
	game.controls.options.pace = 1.0
	game._physics_process(0.1)
	_check(is_equal_approx(game.director.practice.elapsed,0.21),"changing preferences cannot make an assisted attempt competitive")
	game._update_hud()
	_check("ASSISTED" in game.ui.phase_label.text and game.practice_records._attempt.is_empty(),"assistance disclosed without opening a record")
	game.director._complete_seal("silent")
	_check(game.ui.practice_view.result_panel.visible and "ASSISTED" in game.ui.practice_view.result_record.text,"assisted completion explained")
	_check(game.practice_records.snapshot()==before,"no assisted record changes")
	await process_frame
	game._restart_practice()
	game.player.set_physics_process(false)
	game._physics_process(0.2)
	game.director._complete_seal("silent")
	_check(game.practice_records.snapshot()!=before and "ASSISTED" not in game.ui.practice_view.result_record.text,"fresh full-speed attempt records normally")
	await process_frame
	game.controls.options.pace = 0.5
	game.start_practice("glass","Keeper",24)
	game.player.set_physics_process(false)
	game._physics_process(0.2)
	_check(is_equal_approx(game.director.practice.elapsed,0.1),"annex respects pace")
	_tap(_button(JOY_BUTTON_RIGHT_STICK))
	var menu = game.ui.shortcuts
	_check(paused and menu.layer.visible and "practice_guide" in menu.ids and "squad_work" not in menu.ids,"only drill commands in quick list")
	menu._choose(menu.ids.find("practice_guide"))
	_check(not paused and game.ui.practice_view.guide_collapsed,"quick action routes to guide")
	game._return_to_menu()


func _live() -> void:
	cases += 1
	var ui: EyesInterface = game.ui
	var menu = ui.shortcuts
	game.controls.restore()
	game.controls.options.pace = 0.5
	game.controls.options.toggle_sprint = true
	game.controls.options.mute_signals = true
	var preset := Ruleset.preset("classic",271126)
	game.start_observance(preset,"Runner",false)
	_check(game.practice_pace==1.0,"no effect on normal sessions")
	_tap(_button(JOY_BUTTON_LEFT_SHOULDER))
	_check(game.player.held("sprint") and "RS  Actions" in ui.controls_label.text,"latched sprint and pad prompts")
	_tap(_button(JOY_BUTTON_RIGHT_STICK))
	_check(paused and menu.layer.visible and menu.back.has_focus() and not game.player.held("sprint"),"quick commands pause safely")
	_check("squad_hold" in menu.ids and "signal_5" in menu.ids and "accept_offer" not in menu.ids,"contextual orders")
	var current: float = game.director.grace_left
	game._physics_process(0.25)
	_check(current==game.director.grace_left,"paused commands do not spend trial time")
	menu._choose(menu.ids.find("squad_hold"))
	_check(not paused and game.squad_world.order=="hold","dispatch actual order")
	_tap(_key(KEY_M))
	menu._choose(menu.ids.find("signal_2"))
	_check(game.kit.ping.visible and game.kit.next_ping>0.0 and game.squad_world.order=="work","muting sound retains signal and objective")
	_tap(_key(KEY_M))
	_check(menu.buttons[menu.ids.find("signal_2")].disabled,"signal rate limit shown")
	_tap(_button(JOY_BUTTON_B))
	_check(not paused and not game.player.held("crouch"),"B leaves the list cleanly")
	_tap(_button(JOY_BUTTON_START))
	_check(paused and ui.pause_panel.visible,"controller pause")
	ui.bindings_button.pressed.emit()
	_tap(_key(KEY_F1))
	_check(not ui.help_panel.visible and ui.binding_sheet.layer.visible and paused,"background manual shortcut cannot steal focus")
	_tap(_key(KEY_ESCAPE))
	_tap(_key(KEY_F1))
	await process_frame
	_check(ui.help_panel.visible and ui.help_return_button.has_focus(),"manual opens over pause")
	_tap(_key(KEY_DOWN))
	_check(ui.help_scroll.scroll_vertical>0,"keyboard manual scroll")
	_tap(_key(KEY_ESCAPE))
	await process_frame
	_check(not ui.help_panel.visible and paused and ui.pause_manual_button.has_focus(),"manual returns to owner")
	_tap(_button(JOY_BUTTON_START))
	_check(not paused and not ui.pause_panel.visible,"explicit resume")
	game._return_to_menu()


func _run() -> void:
	_documents()
	_axes()
	game = MAIN_SCENE.instantiate()
	game.settings_path = path+".cfg"
	game.controls = Controls.new(path)
	game.practice_records = PracticeRecords.new(path+".book")
	root.add_child(game)
	await process_frame
	game.qa_capture = "test-no-save"
	game.qa_done = true
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	await _menus()
	await _assisted()
	await _live()
	paused = false
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	_clear_files()
	print("Controls: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)
