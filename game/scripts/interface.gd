class_name EyesInterface
extends CanvasLayer

var direct_sheet := preload("res://scripts/direct/room_sheet.gd").new()
var live_room := false
var squad_heading: Label
var pause_notice: Label
var pause_exit: Button
signal register_requested
signal continue_requested
signal start_requested(mode: String, archetype: String, difficulty: String, seed_value: int, contract: String)
signal resume_requested
signal menu_requested
signal echo_pressed(symbol: int)
signal echo_replay_requested
signal echo_close_requested
signal settings_changed(values: Dictionary)
signal practice_start_requested(trial_id: String, archetype: String, seed_value: int)
signal practice_restart_requested
signal practice_new_seed_requested
signal practice_next_requested
signal practice_catalog_requested
signal guide_requested

const PracticeView = preload("res://scripts/practice_ui.gd")
const WorkshopState = preload("res://scripts/practice_state.gd")

const INK = Color("0d191f")
const PAPER = Color("e9e2d1")
const MUTED = Color("98b0b1")
const GOLD = Color("d4b785")
const MINT = Color("89d8c5")
const ROSE = Color("e39382")

const DESIGN_SIZE := Vector2(1440,900)
var root: Control
var bleed: Array[Control] = []
var top_band: TextureRect
var readouts := {}
var stats_label: Label
var stats_left := 0.0
var menu: Control
var hud: Control
var pause_panel: Control
var echo_panel: Control
var result_panel: Control
var help_panel: Control
var title_font: Font = preload("res://assets/fonts/ObservanceSerif.ttf")
var text_font: Font = preload("res://assets/fonts/Interface.ttf")
var mono_font: Font = preload("res://assets/fonts/Readout.ttf")
var bindings := preload("res://scripts/controls.gd").new()
var binding_sheet := preload("res://scripts/control_sheet.gd").new()
var shortcuts := preload("res://scripts/quick_actions.gd").new()
var solo_button: Button
var settings_button: Button
var bindings_button: Button
var pause_manual_button: Button
var help_scroll: ScrollContainer
var manual_footer: Label
var echo_replay_button: Button
var echo_close_button: Button
var practice_pace := 1.0
var training_active := false
var register_view := preload("res://scripts/register_ui.gd").new()
var ledger_label: Label
var result_return: Button
var continue_button: Button
var role_select: OptionButton
var difficulty_select: OptionButton
var seed_select: SpinBox
const Realm = preload("res://scripts/realm_plan.gd")
var contract_ids: Array[String] = ["first","second","mix","third","inspection"]
var contract_select: OptionButton
var observance_label: Label
var timer_label: Label
var phase_label: Label
var health_bar: ProgressBar
var stamina_bar: ProgressBar
var breath_tick: ColorRect
var breath_label: Label
var work_dial := preload("res://scripts/work_dial.gd").new()
var gaze_bar: ProgressBar
var health_label: Label
var gaze_label: Label
var ability_label: Label
var objective_label: Label
var recovering := false
var kit_panel: Panel
var kit_label: Label
var subtitle_panel: Panel
var subtitle: Label
var guidance_panel: Panel
var guidance_label: Label
var objective_detail_panel: Panel
var whisper_meter := preload("res://scripts/whisper_meter.gd").new()
var hint_label: Label
var hint_back: ColorRect
var hint_size := 0
var notification: Label
var notification_panel: Panel
var controls_label: Label
var compass_label: Label
var eye_label: Label
var command_panel: Panel
var sector_label: Label
var command_rows: Dictionary = {}
var trap_alert_panel: Panel
var trap_alert_label: Label
var hunt_panel: Panel
var hunt_prompt: Label
var hunt_bar: ProgressBar
var seal_heading: Label
var seal_labels: Dictionary = {}
var seal_status: Dictionary = {}
var seal_bars: Dictionary = {}
var echo_text: Label
var echo_symbols: Array[Button] = []
const Stamp = preload("res://scripts/echo_stamp.gd")
var echo_stamps: Array[Stamp] = []
var echo_active := -1
var result_title: Label
var result_body: Label
var result_stats: Label
var overlay_material: ShaderMaterial
var flash_label: Label
var minimap: Control
var map_positions: Array[Vector3] = []
var map_route := PackedVector2Array()
var map_actor: Vector3 = Vector3.ZERO
var map_eye: int = 0
var map_annex := false
var map_width := 11
var record_view := {}
var map_stations: Array = []
var map_cover: Array = []
var map_plates: Array = []
var map_hazards: Array = []
var map_refuges := []
var map_whispers: Array = []
var is_eye_mode: bool = false
var squad_size := 5
var squad_enabled: bool = false
var squad_panel: Panel
var squad_order_label: Label
var squad_keys_label: Label
var squad_status_label: Label
var squad_rescue_label: Label
var squad_rows: Array[Dictionary] = []
var squad_leader_state: String = "alive"
const SCALE_DEFAULTS := [67.0,83.0,100.0,100.0]
const CAPS := [0,30,60,90,120,144]
var settings: Dictionary = {
	"audio":true,"captions":true,"reduced_motion":false,"invert_y":false,"sensitivity":1.0,"fov":79.0,
	"mix":0,"effects":100.0,"ambience":100.0,"quality":2,"scale_3d":100.0,
	"dynamic_lights":true,"motion_blur":false,"cap":0,"stats":false
}
var notification_left: float = 0.0
var setting_controls: Dictionary = {}
var practice_view: PracticeView
var practice_enabled: bool = false
var objective_box: Panel
var danger_panel: Panel
var pause_resume_button: Button
var pause_restart_button: Button
var pause_catalog_button: Button
var help_return_button: Button
var manual_menu_button: Button
var credits_button: Button
var book := preload("res://scripts/field_manual.gd").new()
var cards := preload("res://scripts/trial_cards.gd").new()
var review := preload("res://scripts/review_screen.gd").new()
var study := preload("res://scripts/study_overlay.gd").new()
var fov_note: Label
var trial_mapping: Dictionary = {"silent":"silent","echoes":"echoes","relay":"relay"}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.size = DESIGN_SIZE
	root.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	var theme = Theme.new()
	theme.default_font = text_font
	theme.default_font_size = 17
	root.theme = theme
	var veil = ColorRect.new()
	bleed.append(veil)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_material = ShaderMaterial.new()
	overlay_material.shader = load("res://assets/materials/screen.gdshader")
	overlay_material.set_shader_parameter("ice",preload("res://assets/materials/oxide_orm.png"))
	veil.material = overlay_material
	root.add_child(veil)
	_build_menu()
	register_view.build(self)
	_build_hud()
	cards.build(self)
	study.build(self)
	_build_pause()
	_build_echo()
	echo_panel.visibility_changed.connect(_sync_practice_visibility)
	_build_result()
	practice_view = PracticeView.new()
	practice_view.build(self)
	review.build(self)
	book.build(self)
	binding_sheet.build(self)
	shortcuts.build(self)
	bindings.changed.connect(_refresh_bindings)
	for surface in _surfaces():
		surface.visibility_changed.connect(_modal_focus)
	_refresh_bindings()
	pause_panel.visibility_changed.connect(_sync_practice_visibility)
	help_panel.visibility_changed.connect(_sync_practice_visibility)
	for view: Control in [menu, direct_sheet.layer, register_view.sheet, hud, pause_panel, echo_panel, result_panel, help_panel, practice_view.catalog_panel, practice_view.result_panel]:
		view.visibility_changed.connect(_refresh_visible_panel.bind(view))
	get_viewport().size_changed.connect(_fit_screen)
	_fit_screen()
	show_menu()


func _fit_screen() -> void:
	# The reticle and menus use the centred design area. The scene and
	# full-screen effects fill the display, including 16:9 and ultrawide.
	var logical := get_viewport().get_visible_rect().size
	var margin := (logical-DESIGN_SIZE)*0.5
	for control in bleed:
		control.position = -margin
		control.size = logical
	top_band.position = -margin
	top_band.size = Vector2(logical.x,142+margin.y)
	_fit_hud_readouts(get_viewport().get_final_transform().get_scale().x)


func _fit_hud_readouts(canvas_scale: float) -> void:
	# Keep the small print near 12 display pixels as the 1440 × 900 canvas
	# shrinks. The layout limits below leave room for the longest trial and
	# for both lines of a rescue. Changing 3D resolution never rescales type.
	var size := clampi(roundi(12.0/maxf(0.75,canvas_scale)),10,14)
	controls_label.add_theme_font_size_override("font_size",size+2)
	for field: Label in [ability_label,eye_label,squad_keys_label,squad_status_label]:
		field.add_theme_font_size_override("font_size",size)
	for field: Label in [health_label,seal_heading,compass_label,stats_label,squad_order_label]:
		field.add_theme_font_size_override("font_size",maxi(11,size))
	gaze_label.add_theme_font_size_override("font_size",maxi(12,size))
	for field: Label in seal_labels.values():
		field.add_theme_font_size_override("font_size",clampi(size,12,13))
	for row in squad_rows:
		row.state.add_theme_font_size_override("font_size",size)
		row.detail.add_theme_font_size_override("font_size",mini(12,size))
		row.detail.add_theme_constant_override("line_spacing",0 if size >= 12 else 3)


func _refresh_visible_panel(view: Control) -> void:
	if view.is_visible_in_tree():
		_refresh_controls.call_deferred(view)

func _refresh_controls(parent: Control) -> void:
	parent.update_minimum_size()
	parent.queue_redraw()
	for child in parent.get_children():
		if child is Control:
			_refresh_controls(child)

func style(bg: Color, border: Color = Color.TRANSPARENT, width: int = 1, radius: int = 3) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s

func panel(parent: Control, at: Vector2, size_value: Vector2, fill: Color, border: Color = Color.TRANSPARENT) -> Panel:
	var p = Panel.new()
	p.position = at
	p.size = size_value
	p.add_theme_stylebox_override("panel",style(fill,border))
	parent.add_child(p)
	return p

func label(parent: Control, value: String, at: Vector2, size_value: Vector2, font_size: int = 18, color: Color = PAPER, font: Font = null) -> Label:
	var l = Label.new()
	l.text = value
	l.position = at
	l.size = size_value
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	if font != null:
		l.add_theme_font_override("font",font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func button(parent: Control, value: String, at: Vector2, size_value: Vector2, primary: bool = false) -> Button:
	var b = Button.new()
	b.text = value
	b.position = at
	b.size = size_value
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",17)
	b.add_theme_stylebox_override("normal",style(GOLD if primary else Color("14272d"),GOLD if primary else Color("405357")))
	b.add_theme_stylebox_override("hover",style(Color("e8d1a7") if primary else Color("254249"),GOLD))
	b.add_theme_stylebox_override("pressed",style(Color("b39b72") if primary else Color("314d52"),MINT))
	b.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,MINT,2))
	b.add_theme_color_override("font_color",INK if primary else PAPER)
	b.add_theme_color_override("font_focus_color",INK if primary else PAPER)
	b.add_theme_color_override("font_hover_color",INK if primary else PAPER)
	b.add_theme_color_override("font_hover_pressed_color",INK if primary else PAPER)
	b.add_theme_color_override("font_pressed_color",INK if primary else PAPER)
	parent.add_child(b)
	return b

func _full(parent: Control, color: Color = Color.TRANSPARENT) -> ColorRect:
	var c = ColorRect.new()
	c.color = Color.TRANSPARENT
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(c)
	if color.a > 0.0:
		var backdrop := ColorRect.new()
		backdrop.color = color
		backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(backdrop)
		bleed.append(backdrop)
	return c

func _option(parent: Control, at: Vector2, w: float, values: Array[String]) -> OptionButton:
	var o = OptionButton.new()
	o.position = at
	o.size = Vector2(w,45)
	for value in values:
		o.add_item(value)
	o.add_theme_stylebox_override("normal",style(Color("15262d"),Color("42565a")))
	o.add_theme_stylebox_override("hover",style(Color("254049"),GOLD))
	o.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,MINT,2))
	parent.add_child(o)
	return o

func _build_menu() -> void:
	menu = _full(root)
	# Fade rather than cover the live 3D scene: this is the actual arena.
	var gradient = Gradient.new()
	gradient.set_color(0,Color(0.025,0.055,0.068,0.98))
	gradient.set_color(1,Color(0.025,0.055,0.068,0.0))
	var texture = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.25,0)
	texture.fill_to = Vector2(1,0)
	var fade = TextureRect.new()
	fade.texture = texture
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bleed.append(fade)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(fade)
	label(menu,"D A R K N I G T H M A R E    /    O R I G I N A L S",Vector2(64,38),Vector2(720,30),13,GOLD,mono_font)
	label(menu,"A S Y M M E T R I C A L   N I G H T M A R E",Vector2(66,144),Vector2(670,30),13,MINT,mono_font)
	label(menu,"THE EYES",Vector2(59,177),Vector2(780,116),102,PAPER,title_font)
	label(menu,"BENEATH THE SEALS",Vector2(68,300),Vector2(650,37),19,GOLD,mono_font)
	var description = label(menu,"It cannot follow you.\nIt only needs to see you.",Vector2(68,359),Vector2(610,84),29,PAPER,title_font)
	description.add_theme_constant_override("line_spacing",8)
	var talent := label(menu,EyesSurvivor.ABILITIES.Veil,Vector2(68,451),Vector2(675,32),16,MUTED)
	solo_button = button(menu,"PLAY SOLO AS A SURVIVOR     →",Vector2(68,488),Vector2(570,50))
	solo_button.pressed.connect(_start.bind("survivor"))
	button(menu,"LEAD A LOCAL SQUAD  ·  YOU + 4 AI    →",Vector2(68,550),Vector2(570,54),true).pressed.connect(_start.bind("squad"))
	button(menu,"TAKE THE EYE'S SEAT       →",Vector2(68,616),Vector2(570,50)).pressed.connect(_start.bind("eye"))
	label(menu,"SURVIVOR",Vector2(70,686),Vector2(180,24),11,MUTED,mono_font)
	label(menu,"DIFFICULTY",Vector2(289,686),Vector2(160,24),11,MUTED,mono_font)
	label(menu,"SEED",Vector2(480,686),Vector2(150,24),11,MUTED,mono_font)
	var people: Array[String] = []
	for alternate in [false,true]:
		for role: String in EyesSurvivor.ARCHETYPES:
			var survivor: String = EyesSurvivor.ALTERNATES[role] if alternate else EyesSurvivor.ARCHETYPES[role].name
			people.append(survivor.get_slice(" ",0)+" · "+role)
	role_select = _option(menu,Vector2(68,715),205,people)
	role_select.item_selected.connect(func(_i: int): talent.text = EyesSurvivor.ABILITIES[selected_role()])
	difficulty_select = _option(menu,Vector2(285,715),175,["Story","Standard","Ruthless"])
	difficulty_select.selected = 1
	seed_select = SpinBox.new()
	seed_select.position = Vector2(472,715)
	seed_select.size = Vector2(166,45)
	seed_select.min_value = 1
	seed_select.max_value = 999999
	seed_select.value = 271126
	menu.add_child(seed_select)
	manual_menu_button = button(menu,"F1  FIELD MANUAL",Vector2(68,787),Vector2(270,43))
	manual_menu_button.pressed.connect(func(): guide_requested.emit())
	credits_button = button(menu,"CREDITS",Vector2(500,787),Vector2(138,43))
	credits_button.pressed.connect(open_field_manual.bind(true))
	settings_button = button(menu,"SETTINGS",Vector2(350,787),Vector2(138,43))
	settings_button.pressed.connect(func(): pause_panel.show())
	label(menu,"PLAYABLE GODOT PROTOTYPE  /  0.8.0  /  ENGLISH",Vector2(68,853),Vector2(760,25),11,MUTED,mono_font)
	var workshop = panel(menu,Vector2(875,285),Vector2(502,235),Color(0.03,0.07,0.09,0.92),Color("658675"))
	label(workshop,"CAMPAIGN    /    CHALLENGES    /    ARCHIVE",Vector2(24,16),Vector2(454,24),12,MINT,mono_font)
	button(workshop,"OPEN THE REGISTER    →",Vector2(24,46),Vector2(454,50),true).pressed.connect(func(): register_requested.emit())
	button(workshop,"TRIAL WORKSHOP    /    ALL 25    →",Vector2(24,106),Vector2(454,48)).pressed.connect(func(): practice_catalog_requested.emit())
	direct_sheet.build(self,workshop)
	var contract_panel = panel(menu,Vector2(875,538),Vector2(502,282),Color(0.03,0.07,0.09,0.92),Color("54635c"))
	label(contract_panel,"CHOOSE YOUR OBSERVANCE",Vector2(24,20),Vector2(454,25),13,GOLD,mono_font)
	var titles: Array[String] = ["First Observance","Second Observance","Seeded Mix","Third Observance","The Inspection"]
	var descriptions: Array[String] = [
		"THE FIRST / Learn the chamber\nCarry whispers, remember the Echoes, and charge the Relay.",
		"THE SECOND / The Registrar's devices\nIdentify four relics, kindle the Ritual, and solve the coupled Clock.",
		"SEEDED MIX / Twenty-seven combinations\nOne of three trials in each bay. Your seed fixes this version's selection and puzzles.",
		"THE THIRD / Light, strings and chimes\nCarry light to the refuges, interpret the support ropes, and quiet the bells.",
		"THE INSPECTION / Three consecutive trials\nBreak three seals in the inspection hall. One operator at a time. In Squad, B delegates and F takes over."
	]
	for id: String in Realm.NAMES:
		contract_ids.append(id)
		titles.append(Realm.NAMES[id])
		descriptions.append("REALM  /  Three seals and two crossings\n"+Realm.DESCRIPTIONS[id])
	contract_select = _option(contract_panel,Vector2(24,61),454,titles)
	var contract_description = label(contract_panel,descriptions[0],Vector2(24,123),Vector2(454,105),17,PAPER)
	contract_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contract_description.set_deferred("size",Vector2(454,105))
	contract_select.item_selected.connect(func(index: int): contract_description.text = descriptions[index])
	label(contract_panel,"LOCAL: SOLO / YOU + 4 AI / THE EYE",Vector2(24,247),Vector2(454,20),10,MUTED,mono_font)

func selected_role() -> String:
	return EyesSurvivor.ARCHETYPES.keys()[role_select.selected%4]

func alternate_selected() -> bool:
	return role_select.selected >= 4

func _start(mode: String) -> void:
	var archetype = selected_role()
	var difficulty = ["story","standard","ruthless"][difficulty_select.selected]
	start_requested.emit(mode,archetype,difficulty,int(seed_select.value),contract_ids[contract_select.selected])

func _bar(parent: Control, at: Vector2, size_value: Vector2, color: Color) -> ProgressBar:
	var b = ProgressBar.new()
	b.position = at
	b.size = size_value
	b.max_value = 100
	b.show_percentage = false
	var background_style = style(Color("24383c"),Color.TRANSPARENT,0,0)
	var fill_style = style(color,Color.TRANSPARENT,0,0)
	for s in [background_style,fill_style]:
		s.content_margin_left = 0
		s.content_margin_right = 0
		s.content_margin_top = 0
		s.content_margin_bottom = 0
	b.add_theme_stylebox_override("background",background_style)
	b.add_theme_stylebox_override("fill",fill_style)
	parent.add_child(b)
	# Apply the requested height after replacing the theme's minimum-sized bars.
	b.size = size_value
	return b

func _build_hud() -> void:
	hud = _full(root)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Keep the compass and timer readable against the light fittings.
	var shade := Gradient.new()
	shade.set_color(0,Color(0.008,0.015,0.017,0.94))
	shade.set_color(1,Color(0.008,0.015,0.017,0.0))
	var backing := GradientTexture2D.new()
	backing.gradient = shade
	backing.fill_to = Vector2(0,1)
	var band := TextureRect.new()
	top_band = band
	band.texture = backing
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.size = Vector2(1440,142)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(band)
	observance_label = label(hud,"THE FIRST OBSERVANCE",Vector2(38,24),Vector2(620,40),26,PAPER,title_font)
	phase_label = label(hud,"PREPARATION",Vector2(40,66),Vector2(650,25),12,GOLD,mono_font)
	timer_label = label(hud,"08:00",Vector2(1175,24),Vector2(222,46),35,PAPER,mono_font)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	compass_label = label(hud,"N  ·  THE UNSEEN DOOR",Vector2(470,32),Vector2(500,30),11,MUTED,mono_font)
	compass_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_label = label(hud,"",Vector2(470,70),Vector2(500,26),11,MINT,mono_font)
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_label.hide()
	objective_box = panel(hud,Vector2(36,117),Vector2(314,172),Color(0.025,0.06,0.075,0.85),Color("344a4e"))
	seal_heading = label(objective_box,"BREAK THE THREE SEALS",Vector2(16,13),Vector2(288,22),11,GOLD,mono_font)
	var names = {"silent":"I    SILENT COUNTDOWN","echoes":"II   TRIAL OF THE ECHOES","relay":"III  CLOCKWORK RELAY"}
	var i: int = 0
	for key in names:
		seal_labels[key] = label(objective_box,names[key],Vector2(16,45+i*37),Vector2(230,22),12,PAPER,mono_font)
		seal_status[key] = label(objective_box,"",Vector2(248,45+i*37),Vector2(48,22),12,MUTED,mono_font)
		seal_status[key].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		seal_bars[key] = _bar(objective_box,Vector2(16,72+i*37),Vector2(280,2),MINT)
		i += 1
	objective_detail_panel = panel(hud,Vector2(36,299),Vector2(488,98),Color(0.025,0.06,0.075,0.94),Color("344a4e"))
	objective_detail_panel.name = "ObjectiveDetails"
	objective_detail_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_label = label(objective_detail_panel,"",Vector2(16,12),Vector2(456,74),15,MUTED)
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.set_deferred("size",Vector2(456,74))
	whisper_meter.build(self)
	kit_panel = panel(hud,Vector2(36,673),Vector2(334,65),Color("0d1718e3"),Color("435650"))
	kit_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kit_label = label(kit_panel,"",Vector2(14,7),Vector2(308,52),12,MINT,mono_font)
	kit_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kit_panel.hide()
	guidance_panel = panel(hud,Vector2(36,407),Vector2(344,158),Color("0f1919ed"),Color("665b48"))
	guidance_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guidance_label = label(guidance_panel,"",Vector2(14,11),Vector2(316,135),15,GOLD)
	guidance_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guidance_label.set_deferred("size",Vector2(316,135))
	guidance_panel.hide()
	var bottom = panel(hud,Vector2(36,744),Vector2(334,116),Color(0.025,0.06,0.075,0.85),Color("344a4e"))
	health_label = label(bottom,"VITALITY  100",Vector2(16,12),Vector2(270,20),11,PAPER,mono_font)
	health_bar = _bar(bottom,Vector2(16,39),Vector2(300,5),MINT)
	stamina_bar = _bar(bottom,Vector2(16,50),Vector2(300,3),GOLD)
	breath_tick = ColorRect.new()
	breath_tick.size = Vector2(2,9)
	breath_tick.color = PAPER
	breath_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(breath_tick)
	breath_label = label(bottom,"",Vector2(16,55),Vector2(300,19),13,PAPER,mono_font)
	breath_tick.hide()
	breath_label.hide()
	ability_label = label(bottom,"Q  ·  QUIET STEP  /  READY",Vector2(16,72),Vector2(304,27),10,GOLD,mono_font)
	danger_panel = panel(hud,Vector2(1070,757),Vector2(334,103),Color(0.025,0.06,0.075,0.85),Color("344a4e"))
	gaze_label = label(danger_panel,"UNSEEN",Vector2(17,13),Vector2(300,22),12,MINT,mono_font)
	gaze_bar = _bar(danger_panel,Vector2(17,45),Vector2(300,5),ROSE)
	eye_label = label(danger_panel,"ACTIVE SOCKET  01  /  NORTH",Vector2(17,64),Vector2(300,24),10,MUTED,mono_font)
	var reticle = label(hud,"·",Vector2(703,425),Vector2(34,40),27,PAPER)
	work_dial.build(self)
	reticle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_panel = panel(hud,Vector2(470,572),Vector2(500,36),Color("0c1517e6"),Color("435650"))
	subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle = label(subtitle_panel,"",Vector2(6,1),Vector2(488,34),15,PAPER,mono_font)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	subtitle_panel.hide()
	hint_back = ColorRect.new()
	hint_back.color = Color("0a1011db")
	hint_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_back.hide()
	hud.add_child(hint_back)
	hint_label = label(hud,"",Vector2(390,616),Vector2(660,80),19,PAPER)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.set_deferred("size",Vector2(660,80))
	notification_panel = panel(hud,Vector2(380,140),Vector2(680,78),Color(0.025,0.06,0.075,0.94),Color("344a4e"))
	notification_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notification_panel.hide()
	notification = label(hud,"",Vector2(380,140),Vector2(680,78),23,GOLD,title_font)
	notification.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notification.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notification.set_deferred("size",Vector2(680,78))
	controls_label = label(hud,"",Vector2(36,864),Vector2(1368,28),12,PAPER,mono_font)
	controls_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# These two labels sit directly over the floor and warning lights.
	for overlay in [controls_label,hint_label]:
		overlay.add_theme_color_override("font_outline_color",Color("050a0c"))
		overlay.add_theme_constant_override("outline_size",4)
	flash_label = label(hud,"",Vector2(390,233),Vector2(660,30),14,ROSE,mono_font)
	flash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_build_commands()
	# Keep the danger cue separate from interactions, toast and mark messages.
	trap_alert_panel = panel(hud,Vector2(490,730),Vector2(460,54),Color("241a19"),ROSE)
	trap_alert_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trap_alert_label = label(trap_alert_panel,"",Vector2.ZERO,trap_alert_panel.size,16,GOLD,mono_font)
	trap_alert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	trap_alert_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	trap_alert_panel.hide()
	hunt_panel = panel(hud,Vector2(404,790),Vector2(632,53),Color("171b1b"),Color("856256"))
	hunt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hunt_prompt = label(hunt_panel,"",Vector2(5,3),Vector2(622,39),15,PAPER,mono_font)
	hunt_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hunt_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hunt_bar = _bar(hunt_panel,Vector2(17,43),Vector2(598,3),ROSE)
	hunt_panel.hide()
	minimap = Control.new()
	minimap.position = Vector2(1050,127)
	minimap.size = Vector2(344,350)
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.draw.connect(_draw_map)
	hud.add_child(minimap)
	minimap.hide()
	_build_squad()
	minimap.visibility_changed.connect(_sync_squad_visibility)
	minimap.visibility_changed.connect(_sync_practice_visibility)
	hud.visibility_changed.connect(_sync_squad_visibility)
	hud.visibility_changed.connect(_sync_practice_visibility)

func _build_commands() -> void:
	command_panel = panel(hud,Vector2(390,744),Vector2(660,116),Color(0.025,0.06,0.075,0.93),Color("344a4e"))
	command_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sector_label = label(hud,"",Vector2(388,96),Vector2(664,34),15,GOLD,mono_font)
	sector_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sector_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sector_label.add_theme_constant_override("outline_size",6)
	sector_label.add_theme_color_override("font_outline_color",Color("130f0a"))
	sector_label.hide()
	for power: String in ["trap","mark","summon","blink","witness","blackout"]:
		var x = 12 + command_rows.size()*107
		var size_value = Vector2(100,20)
		var cost = int(TrialDirector.POWER_SPECS[power].cost)
		var title := label(command_panel,power.to_upper(),Vector2(x,10),size_value,11,PAPER,mono_font)
		var price = label(command_panel,"%d ENERGY" % cost,Vector2(x,33),size_value,11,GOLD,mono_font)
		var target = label(command_panel,"",Vector2(x,55),size_value,11,MUTED,mono_font)
		var status = label(command_panel,"",Vector2(x,77),size_value,11,MINT,mono_font)
		var bar = _bar(command_panel,Vector2(x,101),Vector2(98,3),MINT)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		command_rows[power] = {"title":title,"cost":price, "target":target, "status":status, "bar":bar, "fill":bar.get_theme_stylebox("fill")}
	command_panel.hide()

func _update_commands(aim: Dictionary, energy: float) -> void:
	# Only display the sight-filtered preview from the controller. No actor lookup here.
	_power_title("summon",bindings.describe("ability"),str(aim.get("species","Hollow")))
	var targets = {
		"trap":{"idle":"IN SIGHT","warning":"ARMED","active":"SPIKES UP","cooling":"COOLING","safe":"ISOLATED"}.get(aim.trap,"AIM AT PLATE"),
		"mark":"IN SIGHT" if aim.mark else "AIM AT BODY",
		"summon":{"ready":"AIM OK","blocked":"BLOCKED","range":"OUT OF RANGE","limit":"LIMIT REACHED"}.get(aim.summon,"AIM AT FLOOR"),
		"blink":"SWITCH SOCKET",
	}
	var valid = {"trap":aim.trap == "idle","mark":aim.mark,"summon":aim.summon == "ready","blink":true}
	if aim.get("kind")=="rewind" and not aim.get("rewind",false):
		targets.trap = "NO LOOSE WORK"
		valid.trap = false
	elif aim.get("kind","")!="" and aim.kind!="needles" and aim.trap=="active":
		targets.trap = "LIVE"
	for key: String in ["witness","blackout"]:
		var state: String = aim.get(key,"floor")
		const Orders = preload("res://scripts/hall_orders.gd")
		if Orders.EFFECTS.has(state):
			targets[key] = Orders.EFFECTS[state][0]
			valid[key] = true
			continue
		valid[key] = state in ["ready","register","shake","shutter","rail","mute","invert","diagram","snuff","veil","aisle","forgery","early","crack","sweep","double","switch"]
		targets[key] = {"ready":"AIM OK","register":"FALSE ECHO","shake":"CAGE JOLT","shutter":"SHUT CLUE","rail":"ARM RAIL","mute":"MUTE SCORE","invert":"SHIFT LEVER","diagram":"SHUT RATIO","aisle":"HIDE NAME","forgery":"COPY ITEM","early":"EARLY SHIFT","crack":"CRACK MASK","double":"CAST DOUBLE","switch":"SWITCH SPAN","sweep":"SWEEP LOOM","snuff":"SNUFF FLAME","veil":"TURN VEIL","opening":"REOPENING","protected":"PROTECTED","blocked":"BLOCKED","range":"OUT OF RANGE","busy":"IN EFFECT"}.get(state,"AIM AT FLOOR")
	for power: String in command_rows:
		var row: Dictionary = command_rows[power]
		var spec: Dictionary = TrialDirector.POWER_SPECS[power]
		var left: float = maxf(aim.cooldowns[power],aim.get("recovery",0.0))
		var status = "READY"
		var color = MINT
		var charge = minf(1.0-left/float(spec.cooldown),energy/float(spec.cost))
		var lesson: int = aim.get("lesson",0)
		if lesson>0 and (power in ["witness","blackout","summon"] or (power=="trap" and lesson<4) or (power=="mark" and lesson==4)):
			status = "NOT IN LESSON"
			color = MUTED
			charge = 0.0
		elif aim.phase not in ["hunt","escape"]:
			status = "LOCKED"
			color = MUTED
			charge = 0.0
		elif left > TrialDirector.EPSILON:
			status = "%.1f s" % (ceilf(left*10.0)/10.0)
			color = GOLD
		elif energy + TrialDirector.EPSILON < float(spec.cost):
			status = "LOW ENERGY"
			color = ROSE
		elif not valid[power]:
			var busy = (power in ["witness","blackout"] and aim[power]=="busy") or (power == "trap" and aim.trap != "none") or (power == "summon" and aim.summon == "limit")
			status = "UNAVAILABLE" if busy else "AIM REQUIRED"
			color = MUTED
		row.target.text = targets[power]
		row.status.text = status
		row.bar.value = charge*100.0
		if row.fill.bg_color != color:
			row.fill.bg_color = color
			row.status.add_theme_color_override("font_color",color)

func _update_trap_alert(alert: Dictionary) -> void:
	trap_alert_panel.visible = not is_eye_mode and not practice_enabled and alert.get("state","") in ["warning","active"]
	if trap_alert_panel.visible:
		var armed: bool = alert.state == "warning"
		var seconds = ceilf(float(alert.left)*10.0)/10.0
		trap_alert_label.text = ("!  FLOOR TRAP IN %.1f s  /  LEAVE THE RING" if armed else "!  SPIKES UP  /  %.1f s LEFT  /  MOVE AWAY") % seconds
		if alert.has("title"):
			trap_alert_label.text = "%s   /   %s%.1fs\n%s"%[alert.title,"IN " if armed else "LIVE ",seconds,alert.escape]
			if alert.title=="RESONANCE" and alert.get("guard",false):
				trap_alert_label.text = "EARS SHIELDED   /   %.1fs\nHOLD THROUGH THE WAVE"%seconds
		trap_alert_label.add_theme_color_override("font_color",GOLD if armed else ROSE)

func _build_squad() -> void:
	squad_panel = panel(hud,Vector2(1066,117),Vector2(338,548),Color(0.025,0.06,0.075,0.93),Color("42595c"))
	squad_panel.name = "SquadRoster"
	squad_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	squad_heading = label(squad_panel,"LOCAL SQUAD",Vector2(16,12),Vector2(306,23),13,GOLD,mono_font)
	squad_order_label = label(squad_panel,"ORDER / WORK",Vector2(16,38),Vector2(306,23),11,PAPER,mono_font)
	squad_keys_label = label(squad_panel,"B  Work    F  Follow    V  Hold",Vector2(16,65),Vector2(306,20),10,MINT,mono_font)
	squad_status_label = label(squad_panel,"YOU + FOUR AI ALLIES",Vector2(16,89),Vector2(306,20),10,MUTED,mono_font)
	for index in range(7):
		var row_panel = panel(squad_panel,Vector2(12,118+index*72),Vector2(314,67),Color(0.065,0.115,0.135,0.8))
		row_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var name_text = label(row_panel,"",Vector2(10,3),Vector2(214,22),13,PAPER)
		name_text.clip_text = true
		var state_text = label(row_panel,"",Vector2(224,5),Vector2(80,18),10,MINT,mono_font)
		state_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		state_text.clip_text = true
		var progress = _bar(row_panel,Vector2(10,29),Vector2(294,3),MINT)
		progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var detail = label(row_panel,"",Vector2(10,35),Vector2(294,30),10,MUTED,mono_font)
		detail.clip_text = true
		squad_rows.append({"panel":row_panel,"name":name_text,"state":state_text,"bar":progress,"fill":progress.get_theme_stylebox("fill"),"detail":detail})
		row_panel.hide()
	squad_rescue_label = label(squad_panel,"Hold E near a downed ally to rescue.",Vector2(16,489),Vector2(306,44),12,GOLD)
	squad_rescue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	squad_rescue_label.set_deferred("size",Vector2(306,44))
	squad_panel.hide()

func set_squad_enabled(enabled: bool) -> void:
	squad_enabled = enabled
	squad_leader_state = "alive"
	if is_instance_valid(squad_panel):
		for row in squad_rows:
			row.panel.hide()
		squad_order_label.text = "ORDER / WORK"
		squad_status_label.text = "YOU + FOUR AI ALLIES"
		squad_status_label.add_theme_color_override("font_color",MUTED)
		squad_rescue_label.text = "Hold E near a downed ally to rescue."
		_sync_squad_visibility()
	_refresh_mode_controls()

func _sync_squad_visibility() -> void:
	if is_instance_valid(squad_panel):
		squad_panel.visible = squad_enabled and not is_eye_mode and hud.visible and not minimap.visible

# The reverse drawing order defines which overlay owns focus. Underlying
# screens remain visible but cannot receive a click or directional focus.
func _surfaces() -> Array[Control]:
	return [binding_sheet.layer,shortcuts.layer,help_panel,review.layer,practice_view.result_panel,practice_view.catalog_panel,result_panel,echo_panel,pause_panel,direct_sheet.layer,register_view.sheet,menu]


func _modal_focus() -> void:
	var top: Control
	for surface in _surfaces():
		var available := top==null
		surface.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if available else Control.FOCUS_BEHAVIOR_DISABLED
		surface.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED if available else Control.MOUSE_BEHAVIOR_DISABLED
		if available and surface.visible:
			top = surface
	if top==pause_panel:
		pause_resume_button.text = "BACK" if menu.visible else "RESUME"
		pause_resume_button.grab_focus()
	elif top==menu:
		settings_button.grab_focus()
	elif top==result_panel:
		result_return.grab_focus()
	_sync_practice_visibility()


func _exit_overlays() -> void:
	review.layer.hide()
	review.attach({},false)
	if binding_sheet.layer.visible:
		if binding_sheet.shade.visible:
			binding_sheet._finish_dialog()
		binding_sheet.close()
	shortcuts.layer.hide()
	training_active = false


func _input(event: InputEvent) -> void:
	bindings.observe(event)
	if binding_sheet.consume(event) or shortcuts.consume(event):
		get_viewport().set_input_as_handled()
	elif help_panel.visible and book.consume(event):
		get_viewport().set_input_as_handled()
	elif review.consume(event):
		get_viewport().set_input_as_handled()


func _power_title(power: String, key: String, name: String) -> void:
	var field: Label = command_rows[power].title
	var title := key+"  "+name.to_upper()
	if field.text==title:
		return
	field.text = title
	field.clip_text = true
	field.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	field.add_theme_font_size_override("font_size",10 if title.length()>14 else 11)


func _refresh_bindings() -> void:
	var manual := "FIELD MANUAL" if bindings.pad else bindings.describe("field_manual")+"  FIELD MANUAL"
	manual_menu_button.text = manual
	pause_manual_button.text = manual
	cards.refresh()
	if help_panel.visible:
		book.select(book.page,false)
	for b in [pause_manual_button,manual_menu_button]:
		b.clip_text = true
	for i in 4:
		var code: String = bindings.describe("choice_%d"%(i+1))
		echo_symbols[i].text = "%s    [ %s ]"%[["I","II","III","IV"][i],code]
		echo_symbols[i].add_theme_font_size_override("font_size",clampi(211/echo_symbols[i].text.length(),11,17))
		echo_symbols[i].clip_text = true
	echo_replay_button.text = bindings.describe("reverse")+"   REPLAY"
	echo_close_button.text = bindings.describe("interact")+" / "+bindings.describe("pause")+"   STEP AWAY"
	squad_keys_label.text = bindings.describe("shortcuts")+"  Orders & signals" if bindings.pad else "%s  Work    %s  Follow    %s  Hold"%[bindings.describe("squad_work"),bindings.describe("squad_follow"),bindings.describe("squad_hold")]
	for power in ["trap","mark","summon","witness","blackout"]:
		var action: String = {"trap":"eye_plate","mark":"eye_focus","summon":"ability"}.get(power,power)
		_power_title(power,bindings.describe(action),power)
	var sockets := bindings.selection(4)
	_power_title("blink",sockets if sockets.length()<9 else bindings.describe("view_next"),"blink")
	controls_label.visible = not bindings.options.quiet_hud
	var larger: bool = bindings.options.large_text
	for row in [[hint_label,19,23],[subtitle,15,18],[objective_label,15,18],[practice_view.guide_text,17,19],[kit_label,12,14],[echo_text,16,19],[trap_alert_label,16,19]]:
		row[0].add_theme_font_size_override("font_size",row[2 if larger else 1])
	practice_view.refresh_keys()
	_refresh_mode_controls()


func _refresh_mode_controls() -> void:
	if not is_instance_valid(controls_label):
		return
	var row := ""
	var keys := bindings.movement()+"  Move    "
	var look := "R STICK" if bindings.pad else "MOUSE"
	if recovering:
		row = keys+look+"  Look    "+bindings.prompt("E  Confirm    ESC  Pause")
	elif practice_enabled:
		var annex: bool = practice_view.current_snapshot.get("slot_id","")=="annex"
		row = keys+bindings.prompt("SHIFT  Sprint    CTRL  Crouch    SPACE  Jump    E  Use" if annex else "E  Use    Q  Ability    G  Drop    R  Reverse")
		if not bindings.pad:
			row += bindings.prompt("    H  Guide")
	elif is_eye_mode:
		row = bindings.selection(4)+"  Socket    "+look+"  Aim    "+bindings.prompt("LMB  Trap    RMB  Mark",true)
		if not training_active:
			row += bindings.prompt("    R  Cycle    Q  Summon",true)
	elif squad_enabled and squad_leader_state=="eliminated":
		row = "SPECTATING    /    "+bindings.selection(squad_size-1)+"    or    "+bindings.describe("view_next")+"  Watch an ally"
	elif squad_enabled and squad_leader_state=="downed":
		row = "DOWNED    /    A standing ally can rescue you before bleedout"
	else:
		row = keys+bindings.prompt("SHIFT  Sprint    CTRL  Crouch    SPACE  Jump    E  Use    Q  Ability    G  Drop")
	if not recovering:
		if (practice_enabled or training_active) and not bindings.pad:
			row += "    "+bindings.describe("study")+"  Study"
		row += bindings.prompt("    TAB  Map    ")+bindings.describe("shortcuts")+"  Actions"
		if not bindings.pad:
			row += bindings.prompt("    F1  Manual")
		row += bindings.prompt("    ESC  Pause")
	if row.length()>126:
		row = row.replace("    ","  ")
	if row.length()>131:
		row = bindings.describe("shortcuts")+"  Quick actions    "+bindings.describe("map")+"  Floor plan    "+bindings.describe("pause")+"  Pause / controls"
	controls_label.text = row.replace("Pause","Settings") if live_room else row


func _squad_task_text(task: String) -> String:
	var names = {
		"pickup":"Collecting a mote", "deliver":"Delivering a mote", "echoes":"Solving the Echoes",
		"relay":"Charging the Relay", "hide":"Seeking cover", "evade":"Evading a shadow", "escape":"Heading to the exit",
		"follow":"Following you", "hold":"Holding position", "work":"Working on trials",
		"rescue":"Rescuing an ally", "revive":"Rescuing an ally", "squad_rescue":"Rescuing an ally",
		"vault_observe":"Reading relic order", "vault_read":"Reading relic order", "vault_pickup":"Collecting a relic",
		"vault_deposit":"Banking a relic", "ember_pickup":"Taking the ember", "ritual_pickup":"Taking the ember",
		"ritual_light":"Lighting a vessel", "ritual_hold":"Holding the ritual", "clock_turn":"Turning the Clock",
		"clock_confirm":"Sealing the Clock", "trial_wait":"Waiting for a trial", "your_survivor":"Your survivor",
		"light_pickup":"Collecting a light cell", "light_align":"Aligning a refuge", "light_recharge":"Recharging the lamp",
		"strings_read":"Inspecting rope clues", "strings_observe":"Inspecting rope clues", "strings_cut":"Releasing a cage",
		"chimes_read":"Reading the score", "chimes_observe":"Reading the score", "chimes_strike":"Ringing a bell",
		"chimes_damp":"Damping a bell",
		"wait":"Waiting", "":"Ready", "ai":"AI survivor","partner":"Guest", "host":"Host"
	}
	var key: String = task.strip_edges().to_lower().replace(" ","_")
	return str(names.get(key,task.replace("_"," ").capitalize()))

func update_squad(data: Dictionary) -> void:
	if not is_instance_valid(squad_panel):
		return
	var members: Array = data.get("members",[])
	squad_size = clampi(members.size(),5,7)
	var order: String = str(data.get("order","work")).to_lower()
	var orders = {"work":"WORK / Advance trials", "follow":"FOLLOW / Stay near you", "hold":"HOLD / Keep position"}
	squad_order_label.text = str(orders.get(order,orders.work))
	squad_leader_state = str(data.get("leader_state","alive")).to_lower()
	if squad_leader_state == "downed":
		squad_status_label.text = "YOU ARE DOWNED / RESCUE NEEDED"
		squad_status_label.add_theme_color_override("font_color",ROSE)
	elif squad_leader_state == "eliminated":
		squad_status_label.text = "SPECTATING / THE TEAM CAN STILL WIN"
		squad_status_label.add_theme_color_override("font_color",GOLD)
	else:
		squad_status_label.text = "YOU + FOUR AI ALLIES"
		squad_status_label.add_theme_color_override("font_color",MUTED)
	if squad_size > 5 and squad_leader_state not in ["downed","eliminated"]:
		squad_status_label.text = "YOU + %d AI ALLIES" % (squad_size-1)
	for index in range(squad_rows.size()):
		var row: Dictionary = squad_rows[index]
		if index >= members.size() or not (members[index] is Dictionary):
			row.panel.hide()
			continue
		var compact := squad_size > 5
		row.panel.position.y = 118+index*(52 if compact else 72)
		row.panel.size.y = 49 if compact else 67
		row.bar.position.y = 24 if compact else 29
		row.detail.position.y = 27 if compact else 35
		row.detail.size.y = 21 if compact else 30
		var member: Dictionary = members[index]
		var state: String = str(member.get("state","alive")).to_lower()
		var archetype: String = str(member.get("archetype","Survivor"))
		var is_player: bool = bool(member.get("is_player",false))
		var health: float = clampf(float(member.get("health",0.0)),0.0,100.0)
		var progress: float = clampf(float(member.get("revive_progress",0.0)),0.0,1.0)
		var bleed: int = maxi(0,ceili(float(member.get("bleed_left",0.0))))
		row.name.text = ("YOU · " if is_player else "")+str(member.get("name",archetype))
		row.panel.show()
		var color: Color = MINT
		if state == "downed":
			color = GOLD
			row.state.text = "DOWNED"
			row.bar.value = progress*100.0
			row.detail.text = ("%s · %ds · HELP %d%%" if compact else "%s · %ds LEFT\nRESCUE %d%%") % [archetype,bleed,roundi(progress*100.0)]
		elif state == "eliminated":
			color = MUTED
			row.state.text = "OUT"
			row.bar.value = 0.0
			row.detail.text = "%s · Eliminated" % archetype
		elif state == "escaped":
			color = MINT
			row.state.text = "SAFE"
			row.bar.value = 100.0
			row.detail.text = "%s · Escaped" % archetype
		else:
			row.state.text = "ALIVE"
			row.bar.value = health
			var task := _squad_task_text(str(member.get("task","")))
			row.detail.text = ("%d HP · %s" % [roundi(health),task]) if compact else ("%s · %d HP\n%s" % [archetype,roundi(health),task])
		row.state.add_theme_color_override("font_color",color)
		row.fill.bg_color = color
	var rescue_text: String = str(data.get("rescue_text",""))
	if rescue_text.is_empty():
		if squad_leader_state == "downed":
			rescue_text = "A standing ally can rescue you before bleedout."
		elif squad_leader_state == "eliminated":
			rescue_text = "1–4 or mouse wheel: watch an ally. Their escape still wins."
		else:
			rescue_text = "Hold E near a downed ally to rescue."
	squad_rescue_label.text = bindings.prompt(rescue_text)
	_refresh_mode_controls()
	_sync_squad_visibility()

func _build_pause() -> void:
	pause_panel = _full(root,Color(0.01,0.025,0.035,0.88))
	var p := panel(pause_panel,Vector2(194,59),Vector2(1052,782),INK,Color("526265"))
	label(p,"A MOMENT UNSEEN",Vector2(34,24),Vector2(660,55),38,PAPER,title_font)
	pause_notice = label(p,"PAUSED   /   SETTINGS SAVED LOCALLY",Vector2(608,41),Vector2(410,32),12,MUTED,mono_font)
	pause_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var hairline := Color("394b4c")
	panel(p,Vector2(34,92),Vector2(984,1),hairline)
	panel(p,Vector2(525,122),Vector2(1,438),hairline)
	label(p,"01   /   CONTROLS",Vector2(34,113),Vector2(455,24),13,GOLD,mono_font)
	_toggle(p,"reduced_motion","Reduce motion & vignette",31,149)
	_toggle(p,"invert_y","Invert vertical look",31,194)
	_slider(p,"sensitivity","LOOK SENSITIVITY",34,254,0.3,2.5,0.1)
	_slider(p,"fov","SURVIVOR / SPECTATOR FOV",34,331,65,100,1)
	fov_note = label(p,"The Eye's view stays fixed at 85°.",Vector2(34,397),Vector2(460,29),12,MUTED)
	label(p,"02   /   SOUND",Vector2(34,446),Vector2(250,24),13,GOLD,mono_font)
	_toggle(p,"audio","Enable audio",256,437,226)
	_menu_option(p,"mix",34,488,["Speakers","Headphones   /   Binaural","Night   /   Compressed"])
	_slider(p,"effects","EFFECTS",34,551,0,100,1)
	_slider(p,"ambience","ATMOSPHERE",34,618,0,100,1)
	label(p,"03   /   PICTURE",Vector2(562,113),Vector2(455,24),13,GOLD,mono_font)
	_menu_option(p,"quality",562,151,["Low","Balanced","High","Ultra"])
	_slider(p,"scale_3d","3D RESOLUTION",562,217,60,100,1)
	label(p,"Only the scene is scaled. Text stays sharp.",Vector2(562,278),Vector2(456,27),13,MUTED)
	_toggle(p,"dynamic_lights","Reactive lighting",559,318,212)
	_toggle(p,"motion_blur","Motion blur",772,318,249)
	setting_controls.motion_blur.tooltip_text = "Camera movement only. Reduce motion overrides this setting."
	_toggle(p,"stats","Frame stats",559,363,212)
	_toggle(p,"captions","Sound captions",772,363,249)
	label(p,"FRAME LIMIT",Vector2(562,422),Vector2(455,24),11,GOLD,mono_font)
	_menu_option(p,"cap",562,458,["Display default","30 FPS","60 FPS","90 FPS","120 FPS","144 FPS"])
	pause_manual_button = button(p,"FIELD MANUAL",Vector2(562,548),Vector2(222,47))
	pause_manual_button.pressed.connect(func(): guide_requested.emit())
	bindings_button = button(p,"CONTROLS & ACCESS",Vector2(796,548),Vector2(222,47))
	bindings_button.pressed.connect(binding_sheet.open)
	pause_restart_button = button(p,"RESTART SAME SEED",Vector2(562,610),Vector2(222,50))
	pause_restart_button.pressed.connect(func(): practice_restart_requested.emit())
	pause_catalog_button = button(p,"CHOOSE A TRIAL",Vector2(796,610),Vector2(222,50))
	pause_catalog_button.pressed.connect(func(): practice_catalog_requested.emit())
	pause_resume_button = button(p,"RESUME",Vector2(562,698),Vector2(456,54),true)
	pause_resume_button.pressed.connect(func(): pause_panel.hide(); resume_requested.emit())
	pause_exit = button(p,"MAIN MENU",Vector2(34,698),Vector2(456,54))
	pause_exit.pressed.connect(func(): pause_panel.hide(); menu_requested.emit())
	pause_restart_button.hide()
	pause_catalog_button.hide()


func _toggle(parent: Control, key: String, title: String, x: float, y: float, width := 459.0) -> void:
	var toggle := CheckButton.new()
	toggle.text = title
	toggle.position = Vector2(x,y)
	toggle.size = Vector2(width,40)
	toggle.button_pressed = settings[key]
	toggle.toggled.connect(_setting_bool.bind(key))
	setting_controls[key] = toggle
	parent.add_child(toggle)


func _menu_option(parent: Control, key: String, x: float, y: float, choices: Array[String]) -> void:
	var selector := _option(parent,Vector2(x,y),456,choices)
	selector.select(settings[key])
	selector.item_selected.connect(_setting_choice.bind(key))
	setting_controls[key] = selector


func _slider(parent: Control, key: String, title: String, x: float, y: float, low: float, high: float, step: float) -> void:
	label(parent,title,Vector2(x,y),Vector2(326,22),11,PAPER,mono_font)
	var number := label(parent,"",Vector2(x+338,y),Vector2(118,22),12,MINT,mono_font)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readouts[key] = number
	var slider := HSlider.new()
	slider.position = Vector2(x,y+24)
	slider.size = Vector2(456,27)
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = settings[key]
	slider.value_changed.connect(_setting_number.bind(key))
	setting_controls[key] = slider
	parent.add_child(slider)
	_readout(key)


func _readout(key: String) -> void:
	match key:
		"sensitivity": readouts[key].text = "%.1f×" % settings[key]
		"fov": readouts[key].text = "%d°" % settings[key]
		_: readouts[key].text = "%d%%" % settings[key]


func _setting_choice(value: int, key: String) -> void:
	settings[key] = value
	if key == "quality":
		settings.scale_3d = SCALE_DEFAULTS[value]
		setting_controls.scale_3d.set_value_no_signal(settings.scale_3d)
		_readout("scale_3d")
	settings_changed.emit(settings)


func _setting_bool(value: bool, key: String) -> void:
	settings[key] = value
	if key=="reduced_motion":
		setting_controls.motion_blur.disabled = value
	settings_changed.emit(settings)

func _setting_number(value: float, key: String) -> void:
	settings[key] = value
	_readout(key)
	settings_changed.emit(settings)

func sync_settings_controls() -> void:
	setting_controls.motion_blur.disabled = settings.reduced_motion
	for key in setting_controls:
		if setting_controls[key] is OptionButton:
			setting_controls[key].select(settings[key])
		elif setting_controls[key] is BaseButton:
			setting_controls[key].set_pressed_no_signal(settings[key])
		else:
			setting_controls[key].set_value_no_signal(settings[key])
			_readout(key)

func _unhandled_input(event: InputEvent) -> void:
	if review.layer.visible:
		return
	if direct_sheet.layer.visible:
		if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			direct_sheet.back_pressed.emit()
			get_viewport().set_input_as_handled()
		return
	if binding_sheet.layer.visible or shortcuts.layer.visible:
		return
	if InputMap.has_action("practice_guide") and event.is_action_pressed("practice_guide"):
		if practice_enabled and hud.visible and not get_tree().paused and not pause_panel.visible and not help_panel.visible and not echo_panel.visible and not minimap.visible and not practice_view.result_panel.visible and not bool(practice_view.current_snapshot.get("completed",false)):
			set_practice_guide_collapsed(not practice_view.guide_collapsed)
			get_viewport().set_input_as_handled()
		elif not practice_enabled and hud.visible and not get_tree().paused and not pause_panel.visible and not help_panel.visible and not echo_panel.visible and not minimap.visible and cards.toggle():
			get_viewport().set_input_as_handled()
		return
	if InputMap.has_action("field_manual") and event.is_action_pressed("field_manual"):
		if help_panel.visible:
			close_field_manual()
		else:
			guide_requested.emit()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if help_panel.visible:
			close_field_manual()
			get_viewport().set_input_as_handled()
		elif pause_panel.visible:
			pause_panel.hide()
			resume_requested.emit()
			get_viewport().set_input_as_handled()
		elif practice_view.catalog_panel.visible or register_view.sheet.visible:
			menu_requested.emit()
			get_viewport().set_input_as_handled()

func _build_echo() -> void:
	echo_panel = panel(root,Vector2(352,241),Vector2(736,418),Color("121614fa"),Color("aa8d64"))
	label(echo_panel,"TRIAL OF THE ECHOES",Vector2(32,23),Vector2(545,54),36,PAPER,title_font)
	var ticket := label(echo_panel,"T  05    /    04",Vector2(535,37),Vector2(166,28),16,GOLD,mono_font)
	ticket.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	echo_text = label(echo_panel,"Watch the four signs.",Vector2(34,84),Vector2(668,60),20,PAPER)
	echo_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	echo_text.set_deferred("size",Vector2(668,60))
	for i in 4:
		var b := button(echo_panel,"",Vector2(32+i*171,156),Vector2(159,151))
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font",mono_font)
		b.pressed.connect(func(): echo_pressed.emit(i))
		var stamp := Stamp.new()
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stamp.size = Vector2(90,90)
		stamp.position = Vector2(34.5,10)
		stamp.sign_id = i
		b.add_child(stamp)
		echo_symbols.append(b)
		echo_stamps.append(stamp)
	echo_replay_button = button(echo_panel,"REPLAY",Vector2(32,335),Vector2(330,51))
	echo_close_button = button(echo_panel,"STEP AWAY",Vector2(374,335),Vector2(330,51))
	echo_replay_button.focus_mode = Control.FOCUS_NONE
	echo_close_button.focus_mode = Control.FOCUS_NONE
	echo_replay_button.pressed.connect(func(): echo_replay_requested.emit())
	echo_close_button.pressed.connect(func(): echo_close_requested.emit())

func show_echo_step(index: int, text_value: String, interactive: bool, fake := false) -> void:
	echo_active = index
	echo_text.text = bindings.prompt(text_value)
	echo_text.add_theme_color_override("font_color",Color("ffb49a") if fake else PAPER)
	for i in 4:
		var b: Button = echo_symbols[i]
		b.disabled = not interactive
		var active := i==index
		var fill := Color("1f2421")
		var rim := Color("59594b")
		if active:
			fill = Color("552a22") if fake else Color("544426")
			rim = Color("efa890") if fake else GOLD
		var plate := style(fill,rim,3 if active else 1,2)
		var raised := style(Color("3e3a2f"),GOLD,2,2)
		for state: StyleBoxFlat in [plate,raised]:
			state.content_margin_left = 4
			state.content_margin_right = 4
			state.content_margin_top = 92
			state.content_margin_bottom = 4
		b.add_theme_stylebox_override("hover",raised)
		b.add_theme_stylebox_override("pressed",raised)
		b.add_theme_stylebox_override("normal",plate)
		b.add_theme_stylebox_override("disabled",plate)
		b.add_theme_color_override("font_disabled_color",PAPER if active else Color("bfbbad"))
		echo_stamps[i].display(active,fake)


func _build_result() -> void:
	result_panel = _full(root,Color(0.015,0.035,0.045,0.9))
	var p = panel(result_panel,Vector2(256,67),Vector2(928,766),INK,Color("667064"))
	label(p,"THE OBSERVANCE IS COMPLETE",Vector2(48,34),Vector2(724,26),12,GOLD,mono_font)
	result_title = label(p,"YOU WERE UNSEEN",Vector2(44,90),Vector2(730,77),53,PAPER,title_font)
	result_body = label(p,"",Vector2(48,190),Vector2(722,90),19,MUTED)
	result_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_body.set_deferred("size",Vector2(722,90))
	result_stats = label(p,"",Vector2(48,302),Vector2(722,74),13,GOLD,mono_font)
	ledger_label = label(p,"",Vector2(48,383),Vector2(832,248),17,PAPER)
	ledger_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ledger_label.set_deferred("size",Vector2(832,248))
	result_return = button(p,"ANOTHER OBSERVANCE",Vector2(48,653),Vector2(391,63))
	result_return.pressed.connect(func(): menu_requested.emit())
	continue_button = button(p,"CONTINUE",Vector2(465,653),Vector2(415,63),true)
	continue_button.pressed.connect(func(): continue_requested.emit())
	continue_button.hide()

func show_ledger(report: Dictionary) -> void:
	if report.is_empty():
		return
	var sources := PackedStringArray()
	for key in report.sources:
		sources.append("%s +%d" % [key,report.sources[key]])
	var value := "MERIT   /   +%d     %s\n\n" % [report.total,"   ·   ".join(sources)]
	value += preload("res://scripts/witness_accounts.gd").reaction(report)
	if not report.eye:
		value += "\nUnder the gaze   /   %ds" % report.gaze_seconds
		if report.has("tactics"):
			value += "     ·     Searches by sound   %d     ·     Predicted turns   %d"%[report.tactics.noise_searches,report.tactics.learned_turns]
	elif report.has("vision"):
		var view: Dictionary = report.vision
		value += "\n\nTime on watch    /    North %ds     East %ds     South %ds     West %ds"%view.dwell
		value += "\nPressure   %ds     ·     Trials contested   %d/3     ·     Plates avoided   %d     ·     Disarmed   %d"%[view.pressure,view.contested,view.evaded,view.disarmed]
		value += "\nBlocked plate angles   %d     ·     No target   %d"%[view.no_angle,view.no_subject]
	if report.deal != "none":
		value += "\nPrivate offer   /   "+report.deal.capitalize()
	var advance: bool = report.won and (report.kind=="endless" or report.kind=="campaign" and report.stage<4)
	if report.kind == "endless":
		value += "\n\nSET %d     /     BANKED %d" % [report.stage,report.bank]
		if advance:
			var next := preload("res://scripts/observance_rules.gd").preset("endless",report.seed,report.stage+1)
			value += "\nNext   /   %s   ·   %ds   ·   seed %d   ·   tier %d" % [register_view.Rules.CARDS[next.contract],next.hunt,register_view.Rules.match_seed(next),register_view.Rules.tier(next)]
	elif report.kind == "campaign" and report.won:
		value += "\n\n"+register_view.Accounts.ACTS[report.stage-1].after
	if not report.storage_error.is_empty():
		value += "\nSession only   /   "+report.storage_error
	ledger_label.text = value
	result_return.text = "EXTRACT   /   MAIN MENU" if report.kind=="endless" and report.won else "MAIN MENU"
	continue_button.visible = advance
	continue_button.text = "CONTINUE   /   NEXT SET" if report.kind=="endless" else "READ THE NEXT ACT    →"
	(continue_button if advance else result_return).grab_focus()

func open_field_manual(credits := false) -> void:
	book.open(credits)
	if pause_panel.visible:
		help_return_button.text = "BACK TO SETTINGS    /    TIME CONTINUES" if live_room else "BACK TO SETTINGS" if menu.visible else "BACK TO PAUSE / STAY PAUSED"
	else:
		help_return_button.text = "BACK TO THE WORKSHOP" if practice_view.catalog_panel.visible else "BACK"
	help_scroll.scroll_vertical = 0
	help_panel.show()
	help_return_button.grab_focus.call_deferred()

func close_field_manual() -> void:
	help_panel.hide()
	if pause_panel.visible:
		pause_manual_button.grab_focus.call_deferred()
	elif practice_view.catalog_panel.visible and practice_view.catalog_cards.has(practice_view.selected_trial):
		practice_view.catalog_cards[practice_view.selected_trial].button.grab_focus.call_deferred()
	elif register_view.sheet.visible:
		register_view.tabs[register_view.selection].grab_focus.call_deferred()
	elif practice_view.result_panel.visible:
		practice_view.retry_button.grab_focus.call_deferred()
	elif result_panel.visible:
		result_return.grab_focus.call_deferred()
	elif menu.visible:
		var source := credits_button if book.from_credits else manual_menu_button
		source.grab_focus.call_deferred()

func show_menu() -> void:
	direct_sheet.close()
	live_room = false
	squad_heading.text = "LOCAL SQUAD"
	pause_notice.text = "PAUSED   /   SETTINGS SAVED LOCALLY"
	pause_exit.text = "MAIN MENU"
	_exit_overlays()
	record_view.clear()
	map_route.clear()
	register_view.close()
	overlay_material.set_shader_parameter("blink",0.0)
	overlay_material.set_shader_parameter("outage",0.0)
	overlay_material.set_shader_parameter("frost",0.0)
	overlay_material.set_shader_parameter("face",0.)
	is_eye_mode = false
	_set_practice_enabled(false)
	practice_view.hide_all()
	set_squad_enabled(false)
	menu.show()
	hud.hide()
	pause_panel.hide()
	echo_panel.hide()
	result_panel.hide()
	help_panel.hide()
	overlay_material.set_shader_parameter("danger",0.0)
	solo_button.grab_focus()

func show_game(eye_mode: bool) -> void:
	direct_sheet.close()
	_exit_overlays()
	register_view.close()
	overlay_material.set_shader_parameter("blink",0.0)
	overlay_material.set_shader_parameter("outage",0.0)
	overlay_material.set_shader_parameter("frost",0.0)
	overlay_material.set_shader_parameter("face",0.)
	record_view.clear()
	map_route = PackedVector2Array()
	_set_practice_enabled(false)
	practice_view.hide_all()
	menu.hide()
	hud.show()
	result_panel.hide()
	pause_panel.hide()
	help_panel.hide()
	is_eye_mode = eye_mode
	seal_heading.text = "GUARD THE THREE SEALS" if eye_mode else "BREAK THE THREE SEALS"
	stamina_bar.visible = not eye_mode
	command_panel.hide()
	trap_alert_panel.hide()
	if is_instance_valid(hunt_panel):
		hunt_panel.hide()
	if eye_mode:
		set_squad_enabled(false)
	_refresh_mode_controls()
	minimap.visible = eye_mode
	_sync_squad_visibility()
	_refresh_fov_scope()

func _refresh_fov_scope() -> void:
	if setting_controls.has("fov"):
		setting_controls.fov.editable = not is_eye_mode
		fov_note.text = "The Eye's view is fixed at 85°. This slider is for survivors / spectators." if is_eye_mode else "The Eye's view stays fixed at 85°."

func _set_practice_enabled(enabled: bool) -> void:
	recovering = false
	practice_enabled = enabled
	objective_box.visible = not enabled
	danger_panel.visible = not enabled
	pause_restart_button.visible = enabled
	pause_catalog_button.visible = enabled
	timer_label.add_theme_font_size_override("font_size",14 if enabled else 35)
	# Keep workshop toasts clear of the persistent guide at the right.
	for control: Control in [notification_panel,notification]:
		control.position.x = 400 if enabled else 380
		control.size.x = 580 if enabled else 680
	_refresh_mode_controls()
	_refresh_fov_scope()

func _sync_practice_visibility() -> void:
	if practice_view != null and is_instance_valid(practice_view.guide_panel):
		practice_view.sync_guide_visibility()

func set_practice_guide_collapsed(collapsed: bool) -> void:
	if practice_enabled:
		practice_view.set_guide_collapsed(collapsed)

func show_practice_catalog(items: Array, records: Dictionary, archetype: String = "", seed_value: int = 0) -> void:
	_exit_overlays()
	_set_practice_enabled(false)
	menu.hide()
	hud.hide()
	pause_panel.hide()
	echo_panel.hide()
	result_panel.hide()
	help_panel.hide()
	is_eye_mode = false
	set_squad_enabled(false)
	_refresh_fov_scope()
	var chosen_role: String = archetype if not archetype.is_empty() else selected_role()
	var chosen_seed: int = seed_value if seed_value > 0 else int(seed_select.value)
	practice_view.show_catalog(items,records,chosen_role,chosen_seed)
	overlay_material.set_shader_parameter("danger",0.0)

func show_practice_game(snapshot: Dictionary) -> void:
	if practice_view.catalogue.is_empty():
		practice_view.catalogue = WorkshopState.catalogue()
	show_game(false)
	set_squad_enabled(false)
	_set_practice_enabled(true)
	observance_label.text = "THE TRIAL WORKSHOP"
	phase_label.text = "ONE TRIAL / NO EYE / YOUR OWN PACE"
	timer_label.text = "NO TIME LIMIT"
	practice_view.show_drill(snapshot)
	_refresh_mode_controls()

func update_practice(snapshot: Dictionary) -> void:
	if practice_enabled:
		practice_view.update_drill(snapshot)
		_sync_practice_visibility()

func show_practice_result(snapshot: Dictionary) -> void:
	echo_panel.hide()
	pause_panel.hide()
	help_panel.hide()
	result_panel.hide()
	hud.hide()
	study.reset()
	practice_view.show_completion(snapshot)

func trial_name(trial_id: String) -> String:
	if trial_id in TrialSet.Annex.IDS:
		return str(WorkshopState.entry(trial_id).title).to_upper()
	return str(EyesTrialApparatus.TRIAL_NAMES.get(trial_id,trial_id))


func set_trial_names(mapping: Dictionary, contract_id: String) -> void:
	cards.reset()
	trial_mapping = mapping.duplicate(true)
	observance_label.text = {"first":"THE FIRST OBSERVANCE","second":"THE SECOND OBSERVANCE","mix":"THE SEEDED OBSERVANCE","third":"THE THIRD OBSERVANCE","inspection":"THE INSPECTION"}.get(contract_id,str(Realm.NAMES.get(contract_id,"THE OBSERVANCE")).to_upper())
	var index = 0
	for slot in ["silent","echoes","relay"]:
		var trial_id: String = str(mapping.get(slot,""))
		seal_labels[slot].visible = not trial_id.is_empty()
		seal_status[slot].visible = not trial_id.is_empty()
		seal_bars[slot].visible = not trial_id.is_empty()
		seal_labels[slot].text = "" if trial_id.is_empty() else "%s  %s" % [["I  ","II ","III"][index],trial_name(trial_id)]
		index += 1

func toast(value: String, duration: float = 4.0) -> void:
	notification.text = bindings.prompt(value,is_eye_mode)
	notification_left = duration
	notification.modulate.a = 1.0
	notification_panel.modulate.a = 1.0
	notification_panel.visible = duration > 0.0 and not value.is_empty()

func _process(delta: float) -> void:
	if review.layer.visible:
		review.tick(delta)
		return
	if help_panel.visible and bindings.pad:
		var stick := Input.get_axis("ui_up","ui_down")
		if absf(stick)>0.5:
			help_scroll.scroll_vertical += roundi(stick*minf(delta,0.12)*430)
	if get_tree().paused:
		return
	notification_left = maxf(0.0,notification_left-delta)
	notification.modulate.a = minf(1.0,notification_left)
	notification_panel.modulate.a = notification.modulate.a
	notification_panel.visible = notification_left > 0.0 and not notification.text.is_empty()

# Surface glare and coloured warning lights can sit immediately behind the
# hands. Fit the backing to the actual bound text, including large type.
func _set_hint(message: String) -> void:
	var type_size := hint_label.get_theme_font_size("font_size")
	if message==hint_label.text and type_size==hint_size:
		return
	hint_size = type_size
	hint_label.text = message
	hint_back.visible = not message.is_empty()
	if hint_back.visible:
		var font := hint_label.get_theme_font("font")
		var extent := font.get_multiline_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,660.,type_size)
		hint_back.size = Vector2(minf(extent.x,660.)+32.,minf(extent.y+14.,80.))
		hint_back.position = (Vector2(720,656)-hint_back.size*.5).round()


func update_hud(info: Dictionary) -> void:
	stats_label.visible = settings.stats
	if stats_label.visible and Time.get_ticks_msec() >= stats_left:
		stats_left = Time.get_ticks_msec()+360
		stats_label.text = "%d FPS   /   %d DRAWS   /   3D %d%%" % [Engine.get_frames_per_second(),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),settings.scale_3d]
	var seconds = maxi(0,ceili(info.time))
	var training: bool = info.get("training",false)
	if training_active!=training:
		training_active = training
		_refresh_mode_controls()
	if training:
		timer_label.add_theme_font_size_override("font_size",15)
	if recovering != info.get("recovery",false):
		recovering = not recovering
		_refresh_mode_controls()
	objective_box.visible = not training and not practice_enabled and not recovering
	timer_label.text = "NO TIME LIMIT" if practice_enabled or training else "%02d:%02d" % [seconds/60,seconds%60]
	phase_label.text = "ONE TRIAL / NO EYE / YOUR OWN PACE" if practice_enabled else info.phase
	if practice_enabled and practice_pace<1.0:
		phase_label.text = "ASSISTED   /   %d%% PACE   /   NO NOTEBOOK RECORD"%roundi(practice_pace*100)
	health_label.text = info.health_text
	health_bar.value = info.health
	stamina_bar.value = info.stamina
	breath_label.visible = info.get("winded",false)
	breath_tick.visible = breath_label.visible
	if breath_label.visible:
		breath_tick.position = Vector2(15+300*EyesSurvivor.SPRINT_RESUME/info.capacity,47)
		breath_label.text = "WINDED   /   %02d OF %d FOR SPRINT"%[floori(info.reserve),EyesSurvivor.SPRINT_RESUME]
	gaze_bar.value = info.gaze
	gaze_label.text = info.gaze_text
	gaze_label.add_theme_color_override("font_color",ROSE if info.gaze > 40 else MINT)
	ability_label.text = bindings.prompt(info.ability,is_eye_mode)
	command_panel.visible = is_eye_mode and not info.get("eye_commands",{}).is_empty()
	if command_panel.visible:
		_update_commands(info.eye_commands,info.health)
	var anomaly: Dictionary = info.get("anomaly",{})
	sector_label.text = bindings.prompt(anomaly.get("notice",""),is_eye_mode)
	sector_label.visible = not sector_label.text.is_empty()
	overlay_material.set_shader_parameter("outage",float(anomaly.get("fade",0.0))*(0.62 if settings.reduced_motion else 1.0))
	_update_trap_alert(info.get("trap_alert",{}))
	var attack: Dictionary = info.get("hunter_alert",{})
	hunt_panel.visible = not is_eye_mode and not practice_enabled and not attack.is_empty()
	if hunt_panel.visible:
		hunt_prompt.text = bindings.prompt(attack.text,is_eye_mode)
		hunt_bar.value = attack.amount*100.0
	subtitle.text = info.get("caption","")
	subtitle_panel.visible = settings.captions and not subtitle.text.is_empty() and not (trap_alert_panel.visible or hunt_panel.visible or recovering)
	kit_label.text = bindings.prompt(info.get("kit",""),is_eye_mode)
	kit_panel.visible = not kit_label.text.is_empty() and not minimap.visible
	guidance_label.text = bindings.prompt(info.get("guidance",""),is_eye_mode)
	guidance_panel.visible = not guidance_label.text.is_empty() and not minimap.visible
	var detail_width := 312. if info.get("score",false) else 488.
	if objective_detail_panel.size.x!=detail_width:
		objective_detail_panel.size.x = detail_width
		objective_label.size.x = detail_width-32.
	objective_label.text = bindings.prompt(info.objective,is_eye_mode)
	_set_hint(bindings.prompt(info.hint,is_eye_mode))
	var charged: bool = info.get("charged",false) and not recovering
	eye_label.text = ("SURGE  /  %02d  /  %s" if charged else "ACTIVE SOCKET  %02d  /  %s") % [info.socket+1,["NORTH","EAST","SOUTH","WEST"][info.socket]]
	eye_label.add_theme_color_override("font_color",GOLD if charged else MUTED)
	if recovering:
		gaze_bar.value = info.stamps*(100.0/3.0)
		eye_label.text = "CONFIRMED    /    %d OF 3" % info.stamps
	compass_label.text = info.compass
	for key in seal_labels:
		seal_labels[key].add_theme_color_override("font_color",MINT if info.seals[key] else PAPER)
		seal_status[key].text = "BROKEN" if info.seals[key] else "%d%%" % mini(99,floori(info.progress[key]*100.0))
		seal_status[key].add_theme_color_override("font_color",MINT if info.seals[key] else MUTED)
		seal_bars[key].value = info.progress[key]*100.0
	var meter: Array = info.get("meter",[])
	var lantern: Dictionary = info.get("lantern",{})
	if lantern.is_empty():
		whisper_meter.apply(self,meter,info.get("cargo",-1),info.get("banked",0))
	else:
		whisper_meter.charge(self,lantern)
	overlay_material.set_shader_parameter("face",0. if settings.reduced_motion else float(info.get("worn",-1)+1))
	overlay_material.set_shader_parameter("frost",0. if settings.reduced_motion else float(lantern.get("cold",0.)))
	if trial_mapping.get("silent")=="silent":
		if meter.is_empty():
			seal_labels.silent.text = "I    "+trial_name("silent")
		else:
			var left := ceili(meter[0])
			seal_labels.silent.text = "I    WHISPERS    %02d:%02d"%[left/60,left%60]
			seal_status.silent.text = "%d/3"%info.banked
	overlay_material.set_shader_parameter("danger",info.gaze/100.0)
	overlay_material.set_shader_parameter("strength",0.12 if settings.reduced_motion else 0.7)
	var blink := 0.0
	if is_eye_mode and not settings.reduced_motion:
		blink = smoothstep(0.55,0.82,info.get("socket_warning",0.0))
	overlay_material.set_shader_parameter("blink",blink)
	map_annex = info.get("annex",false)
	record_view = info.get("record_view",{})
	map_width = info.get("map_width",11)
	map_stations = info.get("stations",[])
	map_cover = info.get("cover",[])
	map_plates = info.get("plates",[])
	map_hazards = info.get("hazards",[])
	map_whispers = info.get("loose",[])
	map_refuges = info.get("refuges",[])
	map_actor = info.position
	map_positions = info.bots
	map_eye = info.socket
	minimap.queue_redraw()

func _draw_map() -> void:
	minimap.draw_rect(Rect2(0,0,344,350),Color(0.025,0.06,0.075,0.92))
	minimap.draw_rect(Rect2(0,0,344,350),Color("526568"),false,1)
	if map_annex and not is_eye_mode and not record_view.is_empty():
		_draw_record()
		return
	minimap.draw_string(mono_font,Vector2(20,29),"CHAMBER / YOUR TRIAL" if practice_enabled else "CHAMBER / SIGHTLINES",HORIZONTAL_ALIGNMENT_LEFT,-1,12,GOLD)
	if is_eye_mode:
		minimap.draw_circle(Vector2(193,25),4,MINT)
		minimap.draw_string(mono_font,Vector2(204,29),"SURVIVOR",HORIZONTAL_ALIGNMENT_LEFT,-1,10,PAPER)
		minimap.draw_rect(Rect2(269,20,10,10),GOLD,false,2)
		minimap.draw_string(mono_font,Vector2(286,29),"TRIAL",HORIZONTAL_ALIGNMENT_LEFT,-1,10,PAPER)
	if map_annex:
		var centre := Vector2(172,182)
		var zoom := minf(9.0,158.0/map_width)
		var bounds := Vector2(map_width,15.0)*zoom
		minimap.draw_rect(Rect2(centre-bounds,bounds*2.0),Color("526568"),false,1.75)
		for wall: Rect2 in map_cover:
			minimap.draw_rect(Rect2(centre+wall.position*zoom,wall.size*zoom),Color("647779"))
		if map_width>30 and not is_eye_mode:
			for k in [-1,1]:
				var doorway := centre+Vector2(k*(map_width-18)*zoom,0)
				minimap.draw_arc(doorway,5,0,TAU,12,MINT,1.5)
			minimap.draw_string(mono_font,Vector2(18,70),"○   OPTIONAL RECORDS    /    WEST AND EAST",HORIZONTAL_ALIGNMENT_LEFT,-1,11,MINT)
		for i in map_plates.size():
			var plate: Vector3 = map_plates[i]
			var armed: bool = map_hazards[i].state in ["warning","active"]
			var centre_plate := centre+Vector2(plate.x,plate.z)*zoom
			minimap.draw_circle(centre_plate,EyesArena.TRAP_RADIUS*zoom,ROSE if armed else Color("705746"),false,2 if armed else 1)
		if not is_eye_mode and map_route.size() >= 2:
			var route := PackedVector2Array()
			for cell in map_route:
				route.append(centre+cell*zoom)
			minimap.draw_polyline(route,GOLD,2.0,true)
		for point in map_stations:
			var station: Vector3 = point.position
			var at := centre + Vector2(station.x,station.z)*zoom
			minimap.draw_rect(Rect2(at-Vector2(4,4),Vector2(8,8)),ROSE if point.danger else GOLD,point.lit,-1 if point.lit else 2)
			if point.get("marked",false):
				minimap.draw_arc(at,9,0,TAU,16,PAPER,1.75,true)
		for actor: Vector3 in map_positions:
			minimap.draw_circle(centre+Vector2(actor.x,actor.z)*zoom,4,MINT)
		study.draw_map(minimap,centre,zoom,EyesSoundscape.HALL_CENTER)
		minimap.draw_circle(centre+Vector2(map_actor.x,map_actor.z)*zoom,5,ROSE if is_eye_mode else PAPER)
		minimap.draw_string(mono_font,Vector2(20,336),"NORTH ↑   ○ TRAP   □ STATION   ● YOU   "+bindings.describe("map")+" Hide" if not map_plates.is_empty() else "NORTH ↑    □ STATION    ● YOU    "+bindings.describe("map")+"  Hide",HORIZONTAL_ALIGNMENT_LEFT,-1,11,MUTED)
		return
	var origin = Vector2(172,191)
	var sc := 5.2
	minimap.draw_rect(Rect2(origin+Vector2(-27,-24)*sc,Vector2(54,48)*sc),Color("40545b"),false,1)
	minimap.draw_rect(Rect2(origin+Vector2(-2.65,-2.65)*sc,Vector2(5.3,5.3)*sc),Color("7c8e8e"))
	for x in [-9,9]:
		for z in [-6.5,6.5]:
			minimap.draw_rect(Rect2(origin+Vector2(x-3.6,z-0.4)*sc,Vector2(7.2,0.8)*sc),Color("7c8e8e"))
	for cover: Vector3 in EyesArena.Ward.LOW:
		var footprint := Vector2(2.5,1.3)*sc
		minimap.draw_rect(Rect2(origin+Vector2(cover.x,cover.z)*sc-footprint*0.5,footprint),Color("5c7370"))
	for key in EyesArena.STATIONS:
		if practice_enabled and str(trial_mapping.get(key,"")).is_empty():
			continue
		var p: Vector3 = EyesArena.STATIONS[key]
		var station = origin+Vector2(p.x,p.z)*sc
		if is_eye_mode:
			minimap.draw_rect(Rect2(station-Vector2(5,5),Vector2(10,10)),GOLD,false,2)
		else:
			minimap.draw_circle(station,5,MINT)
	# The north aperture and socket are only a metre apart. Mark the door on the wall.
	if not practice_enabled:
		minimap.draw_line(origin+Vector2(-3,-24)*sc,origin+Vector2(3,-24)*sc,GOLD,3)
	if is_eye_mode:
		for i in range(EyesArena.SOCKETS.size()):
			var socket = EyesArena.SOCKETS[i]
			var offset = Vector2(socket.x,socket.z)*sc
			var number = origin+offset+offset.normalized()*30+Vector2(-10,4)
			var color = ROSE if i == map_eye else MUTED
			minimap.draw_circle(origin+offset,6,color,i == map_eye)
			minimap.draw_string(mono_font,number,str(i+1),HORIZONTAL_ALIGNMENT_CENTER,20,13,color)
	elif not practice_enabled:
		if map_route.size() >= 2:
			var route := PackedVector2Array()
			for point in map_route:
				route.append(origin+point*sc)
			minimap.draw_polyline(route,GOLD,2.0,true)
		if not map_route.is_empty():
			minimap.draw_string(mono_font,Vector2(origin.x-30,54),"EXIT",HORIZONTAL_ALIGNMENT_CENTER,60,12,GOLD)
		var ep: Vector3 = EyesArena.SOCKETS[map_eye]
		minimap.draw_circle(origin+Vector2(ep.x,ep.z)*sc,6,ROSE)
	if not is_eye_mode and not map_whispers.is_empty():
		_draw_whispers(origin,sc)
	if not is_eye_mode and map_refuges.size()==3:
		_draw_refuges(origin,sc)
	study.draw_map(minimap,origin,sc)
	if not is_eye_mode:
		minimap.draw_circle(origin+Vector2(map_actor.x,map_actor.z)*sc,5,PAPER)
	for p in map_positions:
		minimap.draw_circle(origin+Vector2(p.x,p.z)*sc,4,MINT)
	minimap.draw_string(mono_font,Vector2(20,329),"NORTH ↑    "+bindings.describe("map")+"  Hide",HORIZONTAL_ALIGNMENT_LEFT,-1,10,MUTED)

func _draw_refuges(origin: Vector2, factor: float) -> void:
	var home := EyesThirdApparatus.BASE_REFUGE
	minimap.draw_circle(origin+Vector2(home.x,home.z)*factor,3.*factor,MINT,false,1.,true)
	for i in 3:
		var row: Array = map_refuges[i]
		var point := EyesThirdApparatus.LAMP_POSITIONS[i]
		var at := origin+Vector2(point.x,point.z)*factor
		var tint := MINT if row[1] else (PAPER if row[2] else GOLD)
		if row[1]:
			minimap.draw_arc(at,3.*factor,0.,TAU,36,MINT,1.,true)
		minimap.draw_circle(at,8,Color("0d1a19"))
		minimap.draw_circle(at,8,tint,false,2. if row[2] else 1.,true)
		minimap.draw_string(mono_font,at+Vector2(-7,4),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,14,12,tint)
		if row[0]:
			point = EyesThirdApparatus.CELL_POSITIONS[i]
			at = origin+Vector2(point.x,point.z)*factor
			var rect := Rect2(at-Vector2(7,7),Vector2(14,14))
			minimap.draw_rect(rect,Color("0d1a19"))
			minimap.draw_rect(rect,GOLD,false,1.3)
			minimap.draw_string(mono_font,at+Vector2(-7,4),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,14,12,PAPER)
	minimap.draw_rect(Rect2(183,22,8,8),GOLD,false,1.3)
	minimap.draw_string(mono_font,Vector2(197,30),"CELL",HORIZONTAL_ALIGNMENT_LEFT,-1,12,GOLD)
	minimap.draw_circle(Vector2(245,26),5,MINT,false,1.4)
	minimap.draw_string(mono_font,Vector2(255,30),"REFUGE",HORIZONTAL_ALIGNMENT_LEFT,-1,12,MINT)
	minimap.draw_string(mono_font,Vector2(181,329),"OUTER RING = LIT",HORIZONTAL_ALIGNMENT_LEFT,-1,12,MINT)


func _draw_whispers(origin: Vector2, scale_value: float) -> void:
	var placed: Array[Vector2] = []
	var dropped := false
	for row in map_whispers:
		var base: Vector3 = row[1]
		var point := origin+Vector2(base.x,base.z)*scale_value
		var ink: Color = GOLD if row[2] else MINT
		dropped = dropped or row[2]
		var centre := point
		# Labels can share a cell with a body or another drop. Keep the
		# actual point fixed and move only the number on a short leader.
		for shift: Vector2 in [Vector2(0,-17),Vector2(17,0),Vector2(-17,0),Vector2(0,17),Vector2(14,14),Vector2(-14,14)]:
			centre = point+shift
			if placed.all(func(p: Vector2): return p.distance_squared_to(centre)>21*21):
				break
		placed.append(centre)
		minimap.draw_line(point,centre,ink,1.4,true)
		minimap.draw_circle(point,3,ink)
		minimap.draw_circle(centre,10,Color("141c1b"))
		if row[2]:
			minimap.draw_rect(Rect2(centre-Vector2(9,9),Vector2(18,18)),ink,false,1.5)
		else:
			minimap.draw_circle(centre,10,ink,false,1.5,true)
		minimap.draw_string(mono_font,centre+Vector2(-9,4),str(row[0]+1),HORIZONTAL_ALIGNMENT_CENTER,18,13,PAPER)
	minimap.draw_string(mono_font,Vector2(191,29),"WHISPERS",HORIZONTAL_ALIGNMENT_LEFT,-1,12,MINT)
	if dropped:
		minimap.draw_rect(Rect2(177,321,9,9),GOLD,false,1.5)
		minimap.draw_string(mono_font,Vector2(194,330),"ON THE FLOOR",HORIZONTAL_ALIGNMENT_LEFT,-1,11,GOLD)


func show_result(won: bool, text_value: String, stats: String) -> void:
	study.reset()
	practice_view.hide_all()
	echo_panel.hide()
	result_panel.show()
	ledger_label.text = ""
	continue_button.hide()
	result_title.text = ("THE GAZE PREVAILS" if is_eye_mode else "YOU WERE UNSEEN") if won else ("THEY BROKE YOUR GAZE" if is_eye_mode else "THE EYE REMEMBERS")
	if squad_enabled and not is_eye_mode:
		result_title.text = "YOUR SQUAD ESCAPED" if won else "THE SQUAD HAS FALLEN"
	result_body.text = text_value
	result_stats.text = stats



func _draw_record() -> void:
	const SCALE := 8.15
	var v := record_view
	var unit := Vector2(v.side,1)*SCALE
	var base := Vector2(214,176)-unit*Vector2(9,0)
	var legend := ["SUPPORT", "BRIDGE", "READER", "YOU"]
	var tints := [GOLD, MINT, ROSE, PAPER]
	minimap.draw_string(mono_font,Vector2(18,28),v.title.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,13,GOLD)
	minimap.draw_string(mono_font,Vector2(272,28),"NORTH ↑",HORIZONTAL_ALIGNMENT_LEFT,-1,11,MUTED)
	for area: Rect2 in v.walls:
		minimap.draw_rect(Rect2(base+area.position*unit,area.size*unit).abs(),Color("62787b"))
	for i in 4:
		var dot := Vector2(22,76+i*26)
		_map_symbol(i,dot,tints[i])
		minimap.draw_string(mono_font,dot+Vector2(13,4),legend[i],HORIZONTAL_ALIGNMENT_LEFT,-1,11,tints[i])
	for item: Vector2 in v.items:
		_map_symbol(0,base+item*unit,GOLD)
	_map_symbol(1,base+v.bridge*unit,MINT)
	_map_symbol(2,base+v.desk*unit,ROSE)
	for dir in [-1,1]:
		var unlocked: bool = v.open.has(dir)
		var track: Vector2 = base+v.track*Vector2(1,dir)*unit
		var tint := MINT if unlocked else ROSE
		var delta := Vector2.UP*SCALE*1.93
		if unlocked:
			for side in [-1,1]:
				minimap.draw_line(track+delta*side,track+delta*side*0.68,tint,4)
		else:
			minimap.draw_line(track-delta,track+delta,tint,4)
		var text := ("N   " if dir<0 else "S   ")+("OPEN" if unlocked else "SHUT")
		minimap.draw_string(mono_font,Vector2(18,208+dir*11),text,HORIZONTAL_ALIGNMENT_LEFT,-1,11,tint)
	for actor: Vector3 in map_positions:
		var pos := Vector2(actor.x*v.side-v.origin,actor.z)
		if pos.x>0 and pos.x<18:
			minimap.draw_circle(base+pos*unit,3,MINT)
	var you: Vector2 = base+v.you*unit
	minimap.draw_line(you,you+Vector2.UP.rotated(-v.facing)*14.0,PAPER,2.0)
	_map_symbol(3,you,PAPER)
	minimap.draw_string(mono_font,base+Vector2(10 if v.side<0 else -25,4),"OUT",HORIZONTAL_ALIGNMENT_LEFT,-1,10,MINT)
	var message := "STAND CLEAR" if v.phase!="rest" else "SIDE RECORD"
	minimap.draw_string(mono_font,Vector2(18,333),message+"   /   CLOCK RUNNING    "+bindings.describe("map")+"  Hide",HORIZONTAL_ALIGNMENT_LEFT,-1,11,MUTED)


func _map_symbol(id: int, pos: Vector2, color: Color) -> void:
	match id:
		0:
			minimap.draw_rect(Rect2(pos-Vector2(5,3),Vector2(10,6)),color)
		1:
			for side in [-3,3]:
				minimap.draw_line(pos+Vector2(-5,side),pos+Vector2(5,side),color,2.0)
		2:
			minimap.draw_arc(pos,5,0,TAU,16,color,2)
		3:
			minimap.draw_circle(pos,4.4,color)
