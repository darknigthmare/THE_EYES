extends RefCounted
## Only the foreground sheet receives input. Restore and swap require an
## explicit second action. Escape and Start are permanent ways back.
const Bindings = preload("res://scripts/controls.gd")
const FILTER := Color(0.008,0.013,0.016,0.94)
const EDGE := Color("45534f")
const COMFORT := "Comfort"
const SWITCHES := {
	"toggle_sprint":"Toggle sprint","toggle_crouch":"Toggle crouch","toggle_interact":"Toggle held actions",
	"toggle_shield":"Toggle guard","toggle_dress":"Toggle dressing","large_text":"Larger instructions",
	"quiet_hud":"Hide control ribbon","mute_signals":"Mute allied signals"
}
const ADJUST := {
	"turn":"STICK SPEED","deadzone":"STICK DEADZONE","curve":"AIM CURVE","bob":"HEAD BOB",
	"roll":"SIDE LEAN","impact":"IMPACT KICK","pace":"WORKSHOP PACE  ·  NEXT DRILL"
}
var ui
var bindings: Bindings
var layer: Control
var body: Control
var table: GridContainer
var prefs: Control
var footer: Label
var tabs := {}
var cells := {}
var rows: Array[Label] = []
var tweaks := {}
var values := {}
var shade: Control
var heading: Label
var help: Label
var accept: Button
var cancel: Button
var restore: Button
var done: Button
var category := "Movement"
var capture := ""
var column := ""
var pending := 0
var dirty := false
var previous: Control
var requesting_reset := false


func build(host) -> void:
	ui = host
	bindings = ui.bindings
	layer = ui._full(ui.root,FILTER)
	layer.hide()
	body = ui.panel(layer,Vector2(122,42),Vector2(1196,816),ui.INK,EDGE)
	ui.label(body,"Controls & access",Vector2(36,20),Vector2(760,62),40,ui.PAPER,ui.title_font)
	ui.label(body,"ESC  /  START     ALWAYS RETURN",Vector2(734,40),Vector2(420,28),14,ui.MINT,ui.mono_font).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ui.panel(body,Vector2(36,96),Vector2(1124,1),EDGE)
	var rail := VBoxContainer.new()
	rail.position = Vector2(36,128)
	rail.size = Vector2(213,468)
	rail.add_theme_constant_override("separation",10)
	body.add_child(rail)
	for title in Bindings.PAGES.keys()+[COMFORT]:
		var tab: Button = ui.button(rail,title,Vector2.ZERO,Vector2.ZERO)
		tab.custom_minimum_size = Vector2(210,52)
		tab.pressed.connect(select.bind(title))
		tabs[title] = tab
	var legend: Label = ui.label(body,"L stick     Move\nR stick     Look",Vector2(38,603),Vector2(214,74),15,ui.MUTED,ui.mono_font)
	legend.add_theme_constant_override("line_spacing",10)
	ui.panel(body,Vector2(280,124),Vector2(1,556),EDGE)
	table = GridContainer.new()
	table.columns = 3
	table.position = Vector2(316,123)
	table.size = Vector2(840,0)
	table.add_theme_constant_override("h_separation",15)
	table.add_theme_constant_override("v_separation",10)
	body.add_child(table)
	for title in ["ACTION","KEY / MOUSE","GAMEPAD"]:
		var caption: Label = ui.label(table,title,Vector2.ZERO,Vector2.ZERO,14,ui.GOLD,ui.mono_font)
		caption.custom_minimum_size = Vector2(381 if title=="ACTION" else 214,31)
		if title!="ACTION":
			caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in 9:
		var action: Label = ui.label(table,"",Vector2.ZERO,Vector2.ZERO,18)
		action.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rows.append(action)
		for device in [Bindings.KEYBOARD,Bindings.PAD]:
			var cell: Button = ui.button(table,"",Vector2.ZERO,Vector2.ZERO)
			cell.custom_minimum_size = Vector2(214,47)
			cell.pressed.connect(_listen.bind(i,device))
			cells[str(i)+device] = cell
	_comfort()
	ui.panel(body,Vector2(36,699),Vector2(1124,1),EDGE)
	footer = ui.label(body,"",Vector2(36,723),Vector2(623,75),16,ui.MUTED)
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	restore = ui.button(body,"RESTORE DEFAULTS",Vector2(690,733),Vector2(232,55))
	restore.pressed.connect(_reset)
	done = ui.button(body,"DONE",Vector2(938,733),Vector2(222,55),true)
	done.pressed.connect(close)
	_dialog()


func _comfort() -> void:
	prefs = Control.new()
	prefs.position = Vector2(314,120)
	prefs.size = Vector2(860,566)
	body.add_child(prefs)
	ui.label(prefs,"ACCESS",Vector2(0,0),Vector2(340,29),14,ui.GOLD,ui.mono_font)
	var row := 0
	for key in SWITCHES:
		var toggle := CheckButton.new()
		toggle.text = SWITCHES[key]
		toggle.position = Vector2(0,41+row*51)
		toggle.size = Vector2(366,43)
		toggle.toggled.connect(_value.bind(key))
		prefs.add_child(toggle)
		tweaks[key] = toggle
		row += 1
	var simple: Button = ui.button(prefs,"SIMPLIFIED INPUT",Vector2(0,465),Vector2(366,48))
	simple.pressed.connect(_simplify)
	row = 0
	for key in ADJUST:
		var y := 76*row
		ui.label(prefs,ADJUST[key],Vector2(416,y),Vector2(355,24),13,ui.GOLD,ui.mono_font)
		var value: Label = ui.label(prefs,"",Vector2(761,y),Vector2(76,24),14,ui.PAPER,ui.mono_font)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		values[key] = value
		var bar := HSlider.new()
		bar.position = Vector2(416,y+28)
		bar.size = Vector2(421,32)
		bar.min_value = Bindings.LIMITS[key][0]
		bar.max_value = Bindings.LIMITS[key][1]
		bar.step = 0.01 if key=="deadzone" else 0.05
		bar.value_changed.connect(_value.bind(key))
		prefs.add_child(bar)
		tweaks[key] = bar
		row += 1
	ui.label(prefs,"Reduced motion overrides bob, lean and kick. Slower drills never enter the notebook.",Vector2(0,536),Vector2(846,34),15,ui.MUTED)


func _dialog() -> void:
	shade = ui._full(layer,Color(0.005,0.011,0.015,0.87))
	var panel: Control = ui.panel(shade,Vector2(368,308),Vector2(704,284),ui.INK,ui.GOLD)
	heading = ui.label(panel,"Assign input",Vector2(35,25),Vector2(634,52),30,ui.PAPER,ui.title_font)
	help = ui.label(panel,"",Vector2(35,93),Vector2(619,82),18,ui.MUTED)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	accept = ui.button(panel,"SWAP",Vector2(367,197),Vector2(300,54),true)
	accept.pressed.connect(_confirm)
	cancel = ui.button(panel,"CANCEL",Vector2(35,197),Vector2(310,54))
	cancel.pressed.connect(_finish_dialog)
	shade.hide()


func _note(message: String, warning := false) -> void:
	footer.text = message
	footer.add_theme_color_override("font_color",ui.ROSE if warning else ui.MUTED)


func open() -> void:
	ui.pause_panel.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	ui.pause_panel.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	layer.show()
	select(category)
	tabs[category].grab_focus()
	if bindings.read_only:
		_note("Your existing controls file is protected. Changes last for this session.",true)


func close() -> void:
	if shade.visible:
		_finish_dialog()
		return
	if dirty and not bindings.save_records():
		ui.toast("Controls are active for this session. "+bindings.last_error,6)
	dirty = false
	layer.hide()
	ui.pause_panel.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	ui.pause_panel.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	ui.bindings_button.grab_focus()
	bindings.clear()
	bindings.changed.emit()


func select(title: String) -> void:
	category = title
	for key in tabs:
		tabs[key].add_theme_color_override("font_color",ui.GOLD if key==title else ui.PAPER)
		tabs[key].text = key+"   ›" if key==title else key
	prefs.visible = title==COMFORT
	table.visible = not prefs.visible
	if prefs.visible:
		_sync()
		_note("Toggle actions stay active after release. Press again to stop. Moving away ends a stationary hold.")
		return
	var actions: Array = Bindings.PAGES[title]
	for i in rows.size():
		var shown := i<actions.size()
		rows[i].visible = shown
		if shown:
			rows[i].text = Bindings.ACTIONS[actions[i]][0]
		for device in [Bindings.KEYBOARD,Bindings.PAD]:
			var cell: Button = cells[str(i)+device]
			cell.visible = shown
			if shown:
				var name: String = actions[i]
				cell.text = bindings.describe(name,device)
				cell.disabled = device==Bindings.PAD and name in Bindings.AXES
				cell.tooltip_text = rows[i].text+"   /   "+cell.text
	_note("Select an input to change it. “%s MENU” opens quick actions. Arrow keys and C are available with default movement."%bindings.describe("shortcuts",Bindings.PAD))


func _sync() -> void:
	for key in tweaks:
		var item = tweaks[key]
		if item is HSlider:
			item.set_value_no_signal(bindings.options[key])
			_readout(key)
		else:
			item.set_pressed_no_signal(bindings.options[key])


func _readout(key: String) -> void:
	var number: float = bindings.options[key]
	values[key].text = "%.2f×"%number if key in ["curve","turn"] else "%d%%"%roundi(number*100.0)


func _value(value: Variant, key: String) -> void:
	dirty = true
	bindings.options[key] = value
	if values.has(key):
		_readout(key)
	bindings.changed.emit()


func _simplify() -> void:
	for action in Bindings.TOGGLES:
		bindings.options["toggle_"+action] = true
	bindings.options.pace = 0.7
	bindings.options.bob = 0.
	bindings.options.impact = 0.
	bindings.options.roll = 0.
	bindings.options.large_text = true
	_sync()
	dirty = true
	bindings.changed.emit()
	_note("Simplified input active. Five toggles, larger instructions, steady camera and 70% pace for the next Workshop drill.")


func _popup(focus: Control) -> void:
	previous = focus
	body.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	body.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	shade.show()
	cancel.grab_focus()


func _reset() -> void:
	requesting_reset = true
	heading.text = "Restore all controls?"
	help.text = "This restores every binding and all Comfort options. Other settings and records will stay as they are."
	accept.text = "RESTORE"
	accept.show()
	_popup(restore)


func _listen(i: int, device: String) -> void:
	capture = Bindings.PAGES[category][i]
	column = device
	heading.text = Bindings.ACTIONS[capture][0]
	help.text = ("Press a gamepad button or squeeze a trigger." if device==Bindings.PAD else "Press a key or click a mouse button.")+" Escape or Start cancels."
	accept.hide()
	_popup(cells[str(i)+device])


func _finish_dialog() -> void:
	shade.hide()
	body.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	body.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	capture = ""
	pending = 0
	requesting_reset = false
	previous.grab_focus()


func _confirm() -> void:
	if requesting_reset:
		bindings.restore()
		dirty = true
		_finish_dialog()
		select(category)
		_note("Default controls and Comfort settings restored.")
	else:
		_assign(pending,true)


func _assign(code: int, swap := false) -> void:
	var result := bindings.propose(capture,column,code,swap)
	if result.has("error"):
		help.text = result.error+" Escape or Start cancels."
		return
	if result.has("swap"):
		pending = code
		heading.text = "Swap inputs?"
		help.text = "%s already uses this input. Swap with %s?"%[Bindings.ACTIONS[result.swap][0],Bindings.ACTIONS[capture][0]]
		accept.text = "SWAP"
		accept.show()
		cancel.grab_focus()
		return
	var changed := "%s    /    %s"%[Bindings.ACTIONS[capture][0],bindings.describe(capture,column)]
	dirty = true
	_finish_dialog()
	select(category)
	_note(changed)


func consume(event: InputEvent) -> bool:
	if not layer.visible:
		return false
	if event.is_action_pressed("pause"):
		close()
		return true
	if capture.is_empty() or pending!=0:
		if event.is_action_pressed("ui_cancel"):
			close()
			return true
		return false
	if event is InputEventMouseButton and event.pressed and cancel.get_global_rect().has_point(event.position):
		return false
	if event is InputEventKey and event.pressed and not event.echo and column==Bindings.KEYBOARD:
		_assign(event.physical_keycode)
	elif event is InputEventMouseButton and event.pressed and column==Bindings.KEYBOARD:
		_assign(-event.button_index)
	elif event is InputEventJoypadButton and event.pressed and column==Bindings.PAD:
		_assign(event.button_index+1)
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT] and event.axis_value>=0.76 and column==Bindings.PAD:
		_assign(-event.axis-1)
	elif event is InputEventMouseButton and not event.pressed:
		return false
	return true
