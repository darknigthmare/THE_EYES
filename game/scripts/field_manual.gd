extends RefCounted
## The printed index and the live reminders use the same public trial rules.
## All controls stay outside the scrolling region, including at large type.

const Cards = preload("res://scripts/trial_cards.gd")
const Gear = preload("res://scripts/field_kit.gd")
const Hazards = preload("res://scripts/hazard_array.gd")
const PAGES := ["How to play","Trial index","Threats & gear","Controls","Credits"]
const GUIDE := [
	["IN THE OBSERVATORY","Break three seals and go north",
	"Press Tab to read the floor plan. You can visit the three bays in any order. When the door opens, hold E at the northern threshold for 1.5 seconds. The escape timer replaces the hunt clock."],
	["FIRST STEPS","Learn the room without a clock",
	"The Trial Workshop opens all 25 trials individually. H hides or restores the guide. Try different survivors, slow the practice clock in Controls & Access or restart with the same seed. Slower practice runs leave your regular times untouched."],
	["BREATH & WORK","Save enough breath to leave",
	"Sprinting costs 18 per second. A jump costs 8. Rest from sprinting for one second to regain 15 per second, even while walking. If you run dry, you need 20 to sprint again. Watch the white notch. During a hold, the small dial shows accepted work. Keep holding until it clears."],
	["STUDY TOOLS","Measure reach and sight",
	"Quick Actions offers optional instruments during training. In the Workshop, dashed circles show interaction range. Blue rings mark places where a cell can recharge. During Eye lessons the aim trace ends at a visible target or solid cover. These guides do not change the rules."],
	["OBSERVANCES","Three families of apparatus",
	"The First asks for three motes in the northwest, a four-symbol memory in the northeast and a wheel in the south. The Second uses relics, fire and clock hands. The Third uses lamps, ropes and bells. Seeded Mix chooses one device for each bay."],
	["SILENT COUNTDOWN","Listen for the glass",
	"Take one numbered whisper with E. Bring it to the northwest basin and press E again. G puts it down. Tab marks loose glass. In Register and private matches the first pickup starts a two-minute bell. At 70 strain, stop or crouch. If you keep running, the Eye hears your sector. A bell can recall one dropped whisper. Every deposit is permanent."],
	["THE INSPECTION","Reach the next chamber",
	"One operator works through three trials in sequence. Follow the north plate, cross the loft or cellar and return via the south plate. Tab traces the way. After the first plate, E opens a noisy shortcut through loose boards. Changing operator costs the unfinished checkpoint."],
	["THE REGISTER","The Missing Names",
	"Follow the four witnesses through the Carnival, Archive, Dollhouse and Void. Look for side rooms off the return passage. Their records are optional. A squad escape can advance a chapter even if you were left behind."],
	["MOVEMENT","Stay out of sight",
	"Walk behind solid cover and crouch under low openings. Sprint for a short crossing and recover in shadow. A red gaze meter warns of exposure. Glass, open frames and the space above low rails can leave you visible."],
	["SURVIVAL","Bring someone back",
	"With rescue enabled, reach a fallen ally in 35 seconds. Stay still within 1.8 metres with a clear view and hold E for six seconds. A hit or movement interrupts the rescue. They return with 35 health and five seconds of protection. Their next fall is final."],
	["SQUAD","Give an order",
	"Work sends allies to the devices. Follow keeps them close. Hold leaves them in place. Immediate danger, a rescue or an open door takes priority. In the Inspection, Work hands the apparatus to an ally. Follow takes it back."],
	["THE EYE","Watch a crossing",
	"Change sockets with 1–4. Aim at a visible brass plate and use LMB for a delayed strike. Keep a survivor in sight and use RMB to mark them. R selects a hunter. Q summons one at a visible patch of floor. Check each cost and cooldown before committing.",true],
	["THE EYE","Use the blind spots",
	"G changes a visible idle plate. T cuts sector lighting. F plants a False Witness. Place it within 5 m of the Echoes to slip a crossed sign into one demonstration. Solid cover blocks this trick.",true],
	["PRIVATE ROOM","Play with people you trust",
	"Use a trusted local network. The host chooses the invitation and starts the First Observance. Join as a survivor or the Eye. Keep the invitation private. Reopen Private Room on the same client within 60 seconds to reclaim a disconnected seat. Only the host can order AI allies."],
	["TIME & PAUSE","Read in safety",
	"In local play, F1 pauses the match. Closing this book returns to Pause. Resume when ready. In a private room, play continues for everyone while you read or change settings."],
]
const THREATS := [
	["Hollow","Leave its ring or break sight before the lunge."],
	["Listener","Slow down and crouch. Footsteps give you away."],
	["Reflection","Keep its mask in view to dispel it."],
	["Seamstress","Duck under the filament or press E at a pin."],
	["Usher","Stand still or crouch inside its circle."],
	["False Witness","L reveals ash on the double. At the Echoes, skip its crossed stamp."],
	["Blackout","Leave the dimmed sector or use L to light your path."]
]
var ui
var page := 0
var trial := 0
var tabs: Array[Button] = []
var selector: OptionButton
var strip: Control
var body: VBoxContainer
var folio: Label
var entries := PracticeState.catalogue()
var from_credits := false


func build(host) -> void:
	ui = host
	var layer: Control = ui._full(ui.root,Color("0a1012"))
	ui.help_panel = layer
	ui.label(layer,"FIELD MANUAL",Vector2(76,31),Vector2(932,70),49,ui.PAPER,ui.title_font)
	folio = ui.label(layer,"",Vector2(820,54),Vector2(542,26),15,ui.GOLD,ui.mono_font)
	folio.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for i in PAGES.size():
		var tab: Button = ui.button(layer,PAGES[i].to_upper(),Vector2(78+259*i,111),Vector2(247,49))
		tab.pressed.connect(select.bind(i))
		tabs.append(tab)
	strip = ui.panel(layer,Vector2(78,180),Vector2(1284,61),Color("101c1f"),Color("384946"))
	ui.button(strip,"←   PREVIOUS",Vector2(8,7),Vector2(217,47)).pressed.connect(turn.bind(-1))
	var titles: Array[String] = []
	for i in entries.size():
		titles.append("%02d     /     %s"%[i+1,entries[i].title])
	selector = ui._option(strip,Vector2(239,7),806,titles)
	selector.item_selected.connect(show_trial)
	ui.button(strip,"NEXT   →",Vector2(1059,7),Vector2(217,47)).pressed.connect(turn.bind(1))
	var scroll := ScrollContainer.new()
	ui.help_scroll = scroll
	# Do not let a previous page's deferred text measurement widen the
	# viewport during a rapid change of text size, device or chapter.
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.follow_focus = true
	layer.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",17)
	scroll.add_child(body)
	ui.manual_footer = ui.label(layer,"",Vector2(80,745),Vector2(1280,34),15,ui.MUTED,ui.mono_font)
	ui.help_return_button = ui.button(layer,"BACK",Vector2(78,789),Vector2(1284,58),true)
	ui.help_return_button.pressed.connect(ui.close_field_manual)
	select(0)


func _text(parent: Control, value: String, size: int, color: Color, font: Font = null) -> Label:
	var field: Label = ui.label(parent,"",Vector2.ZERO,Vector2.ZERO,size+(3 if ui.bindings.options.large_text else 0),color,font)
	field.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	field.text = value
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return field


func _rule() -> void:
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0,1)
	line.color = Color("354340")
	body.add_child(line)


func _row(key: String, width := 310) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",28)
	body.add_child(row)
	var title := _text(row,key,16,ui.GOLD,ui.mono_font)
	title.size_flags_horizontal = Control.SIZE_FILL
	title.custom_minimum_size.x = width
	return row


func _paragraph(text: String, title: String, value: String, eye := false) -> void:
	var row := _row(text,265)
	var group := VBoxContainer.new()
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group.add_theme_constant_override("separation",7)
	row.add_child(group)
	_text(group,title,29,ui.PAPER,ui.title_font)
	_text(group,ui.bindings.prompt(value,eye),18,ui.PAPER)
	_rule()


func _index() -> void:
	var item: Dictionary = entries[trial]
	selector.select(trial)
	_text(body,item.summary,29,ui.PAPER,ui.title_font)
	var notes: Array = Cards.NOTES[item.trial_id]
	var group := HBoxContainer.new()
	group.add_theme_constant_override("separation",24)
	body.add_child(group)
	for i in notes.size():
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation",8)
		group.add_child(column)
		_text(column,Cards.LABELS[i],15,ui.ROSE if i==2 else ui.GOLD,ui.mono_font)
		_text(column,ui.bindings.prompt(notes[i]),18,ui.PAPER)
	_rule()
	for i in item.instructions.size():
		_text(_row("%02d"%(i+1),52),ui.bindings.prompt(item.instructions[i]),18,ui.PAPER)
	_rule()
	_text(_row("CHECKPOINT",165),item.checkpoints,17,ui.MINT)
	_text(_row("INPUTS",165),ui.bindings.prompt(item.controls),17,ui.PAPER)


func _survival() -> void:
	_text(body,"What follows you",31,ui.PAPER,ui.title_font)
	for hazard in THREATS:
		_text(_row(hazard[0]),ui.bindings.prompt(hazard[1]),18,ui.PAPER)
	_rule()
	_text(body,"Before the plate strikes",31,ui.PAPER,ui.title_font)
	for id in Hazards.ORDER:
		_text(_row(Hazards.NAMES[id]),ui.bindings.prompt(Hazards.ESCAPE[id]),18,ui.PAPER)
	_rule()
	_paragraph("FIELD KIT","One tool at a time","Use J by the brass rack near the entrance to change tools and top up your lamp. L gives 35 seconds of light. Earn dressings at seals. Free your hands and hold K still for three seconds to recover up to 24 health.")
	for id in Gear.TOOLS:
		_text(_row(Gear.TOOLS[id]),ui.bindings.prompt(Gear.DIRECTIONS[id]),18,ui.PAPER)


func _controls() -> void:
	_text(body,"Current bindings     /     Settings → Controls & Access to change",26,ui.PAPER,ui.title_font)
	var actions: Dictionary = ui.bindings.PAGES.duplicate(true)
	actions.Reference.append("pause")
	for section in actions:
		var head := _row(section.to_upper(),510)
		_text(head,"KEYBOARD & MOUSE",15,ui.MINT,ui.mono_font)
		_text(head,"CONTROLLER",15,ui.MINT,ui.mono_font)
		for id in actions[section]:
			var caption: String = ui.bindings.ACTIONS[id][0]
			if ui.bindings.options.get("toggle_"+id,false):
				caption += "   /   Toggle"
			var row := _row(caption,510)
			for device in [ui.bindings.KEYBOARD,ui.bindings.PAD]:
				_text(row,ui.bindings.describe(id,device),18,ui.PAPER)
		_rule()


func _credits() -> void:
	_paragraph("ORIGINAL GAME","THE EYES     /     Darknigthmare","Original concept, writing, spaces and procedural sound for THE EYES. This playable edition runs in Godot Engine.")
	_paragraph("CHARACTER SOURCES","MakeHuman     /     CC0 1.0","The survivor heads and cast masks adapt the MakeHuman mesh by Manuel Bastioni and Data Collection AB, with contributions by Joel Palmius and Jonas Hauquier. The project adds proportions, skin, eyes, hair, expressions and levels of detail.")
	_paragraph("TYPEFACES","Liberation Serif   ·   Open Sans   ·   DejaVu Sans Mono","Liberation Serif uses the SIL Open Font License 1.1. Open Sans uses Apache 2.0. DejaVu Sans Mono uses the Bitstream Vera terms with public-domain DejaVu changes. See THIRD_PARTY_NOTICES.md and the licenses directory for full credits and notices.")
	_text(_row("GODOT ENGINE"),Engine.get_version_info().string,18,ui.MINT)
	_text(body,Engine.get_license_text(),16,ui.PAPER)


func select(index: int, reset_scroll := true) -> void:
	page = posmod(index,PAGES.size())
	for i in tabs.size():
		var button := tabs[i]
		var ink: Color = ui.MINT if page==i else ui.PAPER
		button.add_theme_color_override("font_color",ink)
		button.add_theme_color_override("font_focus_color",ink)
		button.add_theme_stylebox_override("normal",ui.style(Color("1d3534") if page==i else Color("101e22"),ui.MINT if page==i else Color("384946")))
		button.text = ("•   " if page==i else "")+PAGES[i].to_upper()
	folio.text = "THE EYES      /      %02d   OF   %02d"%[page+1,PAGES.size()]
	strip.visible = page==1
	ui.help_scroll.position = Vector2(78,260 if page==1 else 190)
	ui.help_scroll.size = Vector2(1284,463 if page==1 else 533)
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	match page:
		0:
			for section in GUIDE:
				_paragraph(section[0],section[1],section[2],section.size()==4)
		1: _index()
		2: _survival()
		3: _controls()
		4: _credits()
	if reset_scroll:
		ui.help_scroll.scroll_vertical = 0
	var foot := "LB  RB   Sections      D-pad   Scroll" if ui.bindings.pad else "←  →   Sections      ↑  ↓   Scroll"
	if page==1:
		foot += "      X  Y   Trials" if ui.bindings.pad else "      ,  .   Trials"
	ui.manual_footer.text = foot+"      "+ui.bindings.describe("pause")+"   Back"


func show_trial(index: int) -> void:
	trial = posmod(index,entries.size())
	select(1)


func turn(direction: int) -> void:
	show_trial(trial+direction)


func open(credit := false) -> void:
	from_credits = credit
	var id: String = ui.cards.last
	if ui.practice_view.catalog_panel.visible:
		id = ui.practice_view.selected_trial
	elif ui.practice_enabled:
		id = ui.practice_view.current_snapshot.get("trial_id","")
	if PracticeState.TRIAL_IDS.has(id):
		trial = PracticeState.TRIAL_IDS.find(id)
	select(4 if credit else 0)


func consume(event: InputEvent) -> bool:
	if selector.get_popup().visible:
		return false
	if event.is_action_pressed("ui_down",true) or event.is_action_pressed("ui_up",true):
		ui.help_scroll.scroll_vertical += 68 if event.is_action_pressed("ui_down",true) else -68
	elif event.is_action_pressed("ui_page_down",true) or event.is_action_pressed("ui_page_up",true):
		ui.help_scroll.scroll_vertical += 442 if event.is_action_pressed("ui_page_down",true) else -442
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_LEFT,KEY_RIGHT]:
		select(page+(1 if event.keycode==KEY_RIGHT else -1))
	elif event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		select(page+(1 if event.button_index==JOY_BUTTON_RIGHT_SHOULDER else -1))
	elif page==1 and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_COMMA,KEY_PERIOD]:
		turn(1 if event.keycode==KEY_PERIOD else -1)
	elif page==1 and event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_X,JOY_BUTTON_Y]:
		turn(1 if event.button_index==JOY_BUTTON_Y else -1)
	else:
		return false
	return true
