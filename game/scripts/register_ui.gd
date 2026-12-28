extends RefCounted
## The local register uses controller-friendly focusable native controls.
## The scene owns progression and command admission. This view only drafts.

signal requested(data: Dictionary, person: int)
signal finish_requested(index: int)

const Rules = preload("res://scripts/observance_rules.gd")
const Book = preload("res://scripts/chronicle.gd")
const Accounts = preload("res://scripts/witness_accounts.gd")
const TABS := ["campaign","classic","endless","custom","training","archive"]
const LESSONS := [
	["Closed shutters","Test a blocked mark. Change socket and mark the same witness from a legal line of sight."],
	["A sound behind stone","Hear the step. The sound is a lead, not permission to mark through cover."],
	["The operator","Find the exposed operator. Read the cost and mark them before they finish."],
	["Two ways out","Choose a socket covering the open approach. Arm the indicated floor mechanism."]
]
const COUNTS := [1,4,5,6,7]
const LEVELS := ["story","standard","ruthless"]
const RECOVERY := ["rescue","punishment","final"]
var host
var sheet: Control
var tabs: Dictionary = {}
var lobby := Rules.new()
var selection := "campaign"
var progress: Dictionary
var status: Label
var heading: Label
var caption: Label
var account: Label
var subhead: Label
var launch: Button
var person: OptionButton
var seed_field: SpinBox
var stage_field: OptionButton
var stage_note: Label
var passage: Label
var calls: Label
var advanced: Control
var extra: Control
var fixed: Control
var map: OptionButton
var count: OptionButton
var seat: OptionButton
var level: OptionButton
var clock: SpinBox
var recovery: OptionButton
var guide: CheckButton
var deals: CheckButton
var manual: CheckButton
var picks: Array[OptionButton] = []
var code: LineEdit
var archive: Control
var page: Label
var page_header: Label
var dye: OptionButton
var archive_field: OptionButton
var portrait: SubViewport
var subject: EyesSurvivor
var locked := false
var actions: Button
var return_button: Button


func _paragraph(parent: Control, at: Vector2, width: float, height: float, size: int, color: Color) -> Label:
	var field: Label = host.label(parent,"",at,Vector2(width,height),size,color)
	field.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	field.set_deferred("size",Vector2(width,height))
	return field


func _tag(parent: Control, at: Vector2, text: String, width := 265) -> Label:
	return host.label(parent,text,at,Vector2(width,23),12,host.GOLD,host.mono_font)


func _choice(parent: Control, at: Vector2, width: float, values: Array, tag: String) -> OptionButton:
	var strings: Array[String] = []
	strings.assign(values)
	_tag(parent,at,tag,int(width))
	var pick: OptionButton = host._option(parent,at+Vector2(0,29),width,strings)
	pick.fit_to_longest_item = false
	pick.clip_text = true
	pick.add_theme_font_size_override("font_size",16)
	pick.item_selected.connect(func(_value: int): _edited(pick))
	return pick


func _number(parent: Control, at: Vector2, width: float, tag: String, minimum: int, maximum: int, stride: int) -> SpinBox:
	_tag(parent,at,tag,int(width))
	var field := SpinBox.new()
	field.position = at+Vector2(0,29)
	field.size = Vector2(width,45)
	field.min_value = minimum
	field.max_value = maximum
	field.step = stride
	field.update_on_text_changed = true
	field.value_changed.connect(func(_value: float): _edited(field))
	parent.add_child(field)
	return field


func _check(parent: Control, at: Vector2, text: String) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.position = at
	toggle.size = Vector2(280,44)
	toggle.text = text
	toggle.toggled.connect(func(_checked: bool): _edited(toggle))
	parent.add_child(toggle)
	return toggle


func build(ui) -> void:
	host = ui
	sheet = host._full(host.root,Color(0.018,0.026,0.028,0.965))
	sheet.name = "Register"
	host.label(sheet,"The Register",Vector2(60,39),Vector2(660,69),56,host.PAPER,host.title_font)
	_tag(sheet,Vector2(65,118),"LOCAL RECORDS    /    NO ACCOUNT")
	account = host.label(sheet,"",Vector2(475,61),Vector2(895,36),15,host.GOLD,host.mono_font)
	account.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for i in TABS.size():
		var tab: String = TABS[i]
		var text: String = ["The Missing Names","Classic","Endless","Custom","Eye training","Witness archive"][i]
		var b: Button = host.button(sheet,"%02d     %s" % [i+1,text],Vector2(62,164+i*63),Vector2(278,54))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(select_tab.bind(tab))
		tabs[tab] = b
	var names: Array[String] = []
	for entry in Accounts.PEOPLE:
		names.append(entry.name)
	person = _choice(sheet,Vector2(64,575),276,names,"WITNESS")
	seed_field = _number(sheet,Vector2(64,676),276,"BASE SEED",1,999999,1)
	return_button = host.button(sheet,"ESC    /    BACK",Vector2(62,793),Vector2(278,58))
	return_button.pressed.connect(func(): host.menu_requested.emit())
	var paper: Panel = host.panel(sheet,Vector2(372,124),Vector2(1004,627),Color("101c1d"),Color("50574b"))
	heading = host.label(paper,"",Vector2(30,21),Vector2(938,53),36,host.PAPER,host.title_font)
	caption = _paragraph(paper,Vector2(32,79),938,54,17,host.MUTED)
	_build_fixed(paper)
	_build_settings(paper)
	_build_archive(paper)
	status = _paragraph(sheet,Vector2(378,779),690,95,16,host.MINT)
	launch = host.button(sheet,"REVIEW RULES",Vector2(1089,793),Vector2(288,58),true)
	launch.pressed.connect(submit)
	sheet.hide()


func _build_fixed(parent: Control) -> void:
	fixed = host._full(parent)
	fixed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_field = _choice(fixed,Vector2(32,146),554,[],"ENTRY")
	stage_note = _paragraph(fixed,Vector2(621,177),341,65,17,host.MINT)
	subhead = host.label(fixed,"",Vector2(32,253),Vector2(940,52),30,host.GOLD,host.title_font)
	passage = _paragraph(fixed,Vector2(32,325),925,124,23,host.PAPER)
	passage.add_theme_font_override("font",host.title_font)
	calls = _paragraph(fixed,Vector2(32,491),938,105,17,host.MUTED)


func _build_settings(parent: Control) -> void:
	advanced = host._full(parent)
	advanced.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map = _choice(advanced,Vector2(32,140),388,Rules.CARDS.values(),"MAP AND TRIAL POOL")
	count = _choice(advanced,Vector2(440,140),212,["One","Four","Five","Six","Seven"],"SURVIVORS")
	level = _choice(advanced,Vector2(670,140),301,["Story","Standard","Ruthless"],"PRESSURE")
	extra = host._full(advanced)
	extra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seat = _choice(extra,Vector2(32,233),268,["AI Eye","Take the Eye’s seat"],"CONTROLLER")
	clock = _number(extra,Vector2(320,233),235,"HUNT SECONDS",360,900,15)
	recovery = _choice(extra,Vector2(575,233),396,["One rescue per survivor","Punishment room · solo","Final fall · no recovery"],"RECOVERY")
	guide = _check(extra,Vector2(32,321),"Guided objectives")
	deals = _check(extra,Vector2(338,321),"Private offer")
	manual = _check(extra,Vector2(655,321),"Choose three trials")
	for i in 3:
		picks.append(_choice(extra,Vector2(32+i*319,378),302,[],"SEAL   /   %02d" % (i+1)))
	_tag(extra,Vector2(32,481),"RULE PRESET    /    JSON ONLY",660)
	code = LineEdit.new()
	code.position = Vector2(32,514)
	code.size = Vector2(631,47)
	code.placeholder_text = "Paste a Custom preset here"
	code.max_length = 2049
	extra.add_child(code)
	var read: Button = host.button(extra,"LOAD",Vector2(675,514),Vector2(136,47))
	var write: Button = host.button(extra,"EXPORT",Vector2(822,514),Vector2(148,47))
	read.pressed.connect(import_rules)
	write.pressed.connect(export_rules)
	_tag(extra,Vector2(34,573),"Export selects the text. Use Ctrl+C to copy it.",830)
	var rule: Label = _paragraph(advanced,Vector2(32,271),924,274,23,host.PAPER)
	rule.name = "Classic"
	rule.add_theme_font_override("font",host.title_font)
	rule.text = "You lead a local squad against one AI Eye.\n\n25 seconds to prepare. Twelve minutes to break three seals. The first living witness through the door wins for the team.\n\nThe door stays open for 90 seconds. You can be revived once. The second fall is final."


func _build_archive(parent: Control) -> void:
	archive = host._full(parent)
	archive.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame: Panel = host.panel(archive,Vector2(32,142),Vector2(310,357),Color("0c1516"),Color("516058"))
	portrait = SubViewport.new()
	portrait.size = Vector2i(610,700)
	portrait.own_world_3d = true
	portrait.render_target_update_mode = SubViewport.UPDATE_DISABLED
	frame.add_child(portrait)
	var image := TextureRect.new()
	image.position = Vector2(3,3)
	image.size = Vector2(304,350)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.texture = portrait.get_texture()
	frame.add_child(image)
	var lens := Camera3D.new()
	portrait.add_child(lens)
	lens.current = true
	lens.environment = Environment.new()
	lens.environment.background_mode = Environment.BG_COLOR
	lens.environment.background_color = Color("101414")
	lens.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lens.environment.ambient_light_color = Color("8ba3ad")
	lens.environment.ambient_light_energy = 0.41
	lens.fov = 34.0
	lens.position = Vector3(0,1.56,-0.83)
	lens.look_at(Vector3(0,1.526,0))
	for side in [-1,1]:
		var lamp := DirectionalLight3D.new()
		portrait.add_child(lamp)
		lamp.position = Vector3(side*0.68,0.64,side)
		lamp.look_at(Vector3.ZERO)
		lamp.light_color = Color("ffdbc0") if side<0 else Color("98c5d6")
		lamp.light_energy = 1.15 if side<0 else 1.48
		lamp.shadow_enabled = true
		lamp.directional_shadow_max_distance = 1.5
		lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	dye = _choice(archive,Vector2(32,519),310,Book.FINISHES,"CLASP FINISH   /   COSMETIC")
	archive_field = _choice(archive,Vector2(376,135),590,
		["Arrival","Environmental notes","After a rescue","Field records","Trial mastery","Departures"],"READ")
	page_header = host.label(archive,"",Vector2(376,234),Vector2(590,42),26,host.GOLD,host.title_font)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(376,292)
	scroll.size = Vector2(596,303)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.focus_mode = Control.FOCUS_ALL
	archive.add_child(scroll)
	page = _paragraph(scroll,Vector2.ZERO,566,0,17,host.PAPER)
	page.custom_minimum_size.x = 566


func _preview() -> void:
	if not archive.visible or not sheet.visible:
		return
	if subject == null:
		subject = EyesSurvivor.new()
		portrait.add_child(subject)
		subject.set_physics_process(false)
		subject.set_process(false)
	if subject.rig == null or subject.rig.identity != person.selected:
		subject.reset_body(Vector3.ZERO,EyesSurvivor.ARCHETYPES.keys()[person.selected%4],true,person.selected>=4)
		subject.rotation.y = -0.37
		subject.tag.hide()
		subject.marker.hide()
		subject.rig.set_physics_process(false)
	subject.rig.expression.set_shader_parameter("finish",dye.selected)
	portrait.render_target_update_mode = SubViewport.UPDATE_ONCE


func open(data: Dictionary, storage_error: String, tab := "campaign") -> void:
	progress = data
	locked = true
	host.menu.hide()
	sheet.show()
	refresh_account(storage_error)
	person.select(host.role_select.selected)
	seed_field.value = host.seed_select.value
	locked = false
	select_tab(tab)
	tabs[selection].grab_focus.call_deferred()


func refresh_account(error: String) -> void:
	account.text = "MERIT  %04d      ACTS  %d/4      RESCUES  %d      BEST SET  %d" % [progress.merit,progress.acts,progress.rescues,progress.best_set]
	if not error.is_empty():
		account.text = "SESSION ONLY     /     "+error
		account.add_theme_color_override("font_color",host.ROSE)
	else:
		account.add_theme_color_override("font_color",host.GOLD)


func close() -> void:
	sheet.hide()
	if is_instance_valid(subject):
		subject.queue_free()
		subject = null


func select_tab(tab: String) -> void:
	if tab not in TABS:
		return
	locked = true
	selection = tab
	lobby.confirmed.clear()
	for key in tabs:
		tabs[key].add_theme_color_override("font_color",host.GOLD if tab==key else host.MUTED)
		tabs[key].add_theme_stylebox_override("normal",host.style(Color("28382f") if tab==key else Color("101819"),host.GOLD if tab==key else Color("304041")))
	fixed.visible = tab in ["campaign","endless","training"]
	advanced.visible = tab in ["classic","custom"]
	extra.visible = tab == "custom"
	advanced.get_node("Classic").visible = tab == "classic"
	archive.visible = tab == "archive"
	person.disabled = tab == "training"
	seed_field.editable = tab != "archive"
	heading.text = Rules.NAMES.get(tab,"The Witness Archive")
	stage_field.clear()
	match tab:
		"campaign":
			caption.text = "Four acts in order. New testimony becomes available after each escape."
			for i in 4:
				stage_field.add_item("Act %d   /   " % (i+1)+Rules.CARDS[Rules.CHAPTERS[i]]+("   ·   sealed" if i>progress.acts else ""))
				stage_field.set_item_disabled(i,i>progress.acts)
			stage_field.select(mini(3,progress.acts))
		"endless":
			caption.text = "Bank your score at every exit. Leave at regroup or take the next set."
			stage_field.add_item("Set 01   /   Seeded Mix")
		"training":
			caption.text = "Four local exercises with staged witnesses. No match score or loss."
			for i in 4:
				stage_field.add_item("%d   /   %s" % [i+1,LESSONS[i][0]]+("   ·   passed" if progress.lessons & (1<<i) else ""))
			stage_field.select(0)
		"classic","custom":
			caption.text = "Select a tested formation. The Eye is controlled locally." if tab=="classic" else "Prepare for 25s. Break three seals. First escape wins within 90s. Optional offers affect only you."
			var data := Rules.preset(tab,int(seed_field.value))
			data.contract = host.contract_ids[host.contract_select.selected]
			data.difficulty = LEVELS[host.difficulty_select.selected]
			_set_settings(data)
		"archive":
			caption.text = "Merit unlocks clasp finishes. No combat bonuses. Locked entries show how to recover them."
			archive_field.select(0)
			dye.select(progress.finish)
	locked = false
	_edited(null)


func _set_settings(data: Dictionary) -> void:
	seed_field.value = data.seed
	map.select(Rules.CARDS.keys().find(data.contract))
	for i in COUNTS.size():
		count.set_item_disabled(i,selection=="classic" and COUNTS[i]<5)
	count.select(COUNTS.find(data.count))
	level.select(LEVELS.find(data.difficulty))
	seat.select(int(data.eye=="human"))
	recovery.select(RECOVERY.find(data.recovery))
	clock.value = data.hunt
	guide.button_pressed = data.assist=="guide"
	deals.button_pressed = data.temptation
	manual.button_pressed = not data.trials.is_empty()
	_fill_picks(data.trials)


func _fill_picks(selected: Array) -> void:
	var contract: String = Rules.CARDS.keys()[map.selected]
	manual.disabled = Rules.options(contract,0).is_empty()
	if manual.disabled:
		manual.set_pressed_no_signal(false)
	for i in 3:
		picks[i].clear()
		var ids := Rules.options(contract,i)
		if ids.is_empty():
			picks[i].add_item("Fixed by pool")
			continue
		for id in ids:
			picks[i].add_item(PracticeState.entry(id).title)
		var choice := 0 if contract=="mix" else i
		if contract=="void" and i==1:
			choice = ids.find("whispers")
		picks[i].select(ids.find(selected[i]) if selected.size()==3 else choice)


func _read_settings() -> Dictionary:
	var data := Rules.preset(selection,int(seed_field.value),stage_field.selected+1 if fixed.visible else 1)
	if advanced.visible:
		data.contract = Rules.CARDS.keys()[map.selected]
		data.count = COUNTS[count.selected]
		data.difficulty = LEVELS[level.selected]
		if extra.visible:
			data.eye = "human" if seat.selected==1 else "ai"
			data.hunt = int(clock.value)
			data.recovery = RECOVERY[recovery.selected]
			data.assist = "guide" if guide.button_pressed else "normal"
			data.temptation = deals.button_pressed
			if manual.button_pressed:
				for i in 3:
					data.trials.append(Rules.options(data.contract,i)[picks[i].selected])
	return data


func _edited(field) -> void:
	if locked or not sheet.visible:
		return
	if field == map:
		_fill_picks([])
	if field == person:
		host.role_select.select(person.selected)
		host.role_select.item_selected.emit(person.selected)
	if field == seed_field:
		host.seed_select.value = seed_field.value
	for pick in picks:
		pick.disabled = not manual.button_pressed
	seat.disabled = selection != "custom"
	person.disabled = selection=="training" or selection=="custom" and seat.selected==1
	lobby.confirmed.clear()
	if selection == "archive":
		_read_archive()
		return
	var rules := _read_settings()
	lobby.revise(rules)
	if fixed.visible:
		_read_fixed(rules)
	var error := Rules.problem(rules)
	launch.text = "READY"
	launch.disabled = not error.is_empty()
	if launch.disabled:
		message(error,true)
	else:
		var team: String = "You control the Eye" if rules.eye=="human" else Accounts.PEOPLE[person.selected].name
		var clock_text := "%ds hunt   /   %s" % [rules.hunt,rules.recovery.capitalize()]
		message("%s   ·   %d survivors   ·   %s\n%s   /   Seed %d" % [team,rules.count,clock_text,Rules.CARDS[rules.contract],Rules.match_seed(rules)])
		if selection=="training":
			message("No time limit. Press Ready to review the exercise.")


func _read_fixed(data: Dictionary) -> void:
	var index: int = data.stage-1
	if selection=="campaign":
		var act: Dictionary = Accounts.ACTS[index]
		stage_note.text = "Recorded   /   Play again" if progress.acts>index else "The next missing page"
		subhead.text = act.name
		passage.text = act.before
		calls.text = "Lead four allies. Use B to delegate, F to take the lead. Look for two field records beyond the trial room. You can finish the act without them."
	elif selection=="endless":
		stage_note.text = "Best banked set   /   %02d" % progress.best_set
		subhead.text = "The institution keeps the lights on."
		passage.text = "A bell sounds after every third seal. The room at the end of the corridor has five chairs, water and a fresh ledger. The last entry is in your hand."
		calls.text = "Five survivors. Four pressure increases. Every new set has a fixed seed and a fresh tool allowance. A lost set ends the run. Banked scores stay yours."
	else:
		stage_note.text = "Passed" if progress.lessons & (1<<index) else "Unfinished"
		subhead.text = LESSONS[index][0]
		passage.text = LESSONS[index][1]
		calls.text = "1–4 changes socket. Aim with the mouse. Right button attempts a mark. Left button arms a floor trap. You can make mistakes and try again."


func _read_archive() -> void:
	page.get_parent().scroll_vertical = 0
	var record: Dictionary = Accounts.PEOPLE[person.selected]
	heading.text = record.name+"   /   "+record.trade
	match archive_field.selected:
		0:
			page_header.text = "Arrival statement"
			page.text = "“"+record.arrival+"”\n\n"+EyesSurvivor.ABILITIES[host.selected_role()]+"\n\nFamiliarity   /   %d points" % progress.familiarity[person.selected]
		1:
			page_header.text = "Voices from the rooms"
			page.text = ""
			for i in 3:
				var entry: String = record.talk[i] if progress.acts > i else "Complete Act %d" % (i+1)
				page.text += Rules.CARDS[Rules.CHAPTERS[i]].to_upper()+"\n"+entry+"\n\n"
		2:
			page_header.text = "A second pair of hands"
			page.text = record.reveal if progress.rescues > 0 else "Complete a rescue yourself to recover these accounts."
		3:
			page_header.text = "Field records"
			page.text = ""
			for i in 8:
				if progress.discoveries & (1<<i):
					page.text += "%02d  ·  %s\n%s\n\n" % [i+1,Accounts.RECORDS[i][0],Accounts.RECORDS[i][1]]
				else:
					page.text += "%02d  ·  Missing in %s\n" % [i+1,Rules.CARDS[Rules.CHAPTERS[int(i/2)]]]
		4:
			page_header.text = "Clean seals    /    %d of 25" % progress.mastery.size()
			page.text = "Complete without errors or dropping a whisper.\n\n"
			var mastered := PackedStringArray()
			for id in progress.mastery:
				mastered.append(PracticeState.entry(id).title)
			page.text += "   ·   ".join(mastered)
		5:
			page_header.text = "Departures"
			page.text = ""
			for i in 4:
				if progress.acts>i:
					page.text += "%02d  ·  %s\n\n" % [i+1,Accounts.ACTS[i].after]
				else:
					page.text += "%02d  ·  Sealed\n" % (i+1)
	launch.disabled = Book.COSTS[dye.selected]>progress.merit or dye.selected==progress.finish
	launch.text = "EQUIPPED" if dye.selected==progress.finish else "EQUIP FINISH"
	message("%s   /   %d merit required\nThe preview changes only the clasp." % [Book.FINISHES[dye.selected],Book.COSTS[dye.selected]])
	_preview()


func message(value: String, error := false) -> void:
	status.text = value
	status.add_theme_color_override("font_color",host.ROSE if error else host.MINT)


func submit() -> void:
	if launch.disabled or not sheet.visible:
		return
	if selection=="archive":
		finish_requested.emit(dye.selected)
		return
	var data := _read_settings()
	lobby.revise(data)
	if lobby.accepted().is_empty():
		var error := lobby.ready_up()
		if not error.is_empty():
			message(error,true)
			return
		launch.text = "BEGIN   →"
		if selection=="training":
			message("Ready   /   "+LESSONS[data.stage-1][1])
		else:
			var preview := TrialSet.new()
			preview.configure(Rules.match_seed(data),data.contract,data.trials)
			var names := PackedStringArray()
			for id in preview.slot_trials.values():
				names.append(PracticeState.entry(id).title)
			message("READY   /   %s\n%s" % [Rules.CARDS[data.contract],"  ·  ".join(names)])
		return
	requested.emit(lobby.accepted(),person.selected)


func export_rules() -> void:
	var data := _read_settings()
	var error := Rules.problem(data)
	if not error.is_empty():
		message(error,true)
		return
	code.text = JSON.stringify(data)
	code.grab_focus()
	code.select_all()
	message("Rules selected. Copy them with Ctrl+C.")


func import_rules() -> void:
	var result := Rules.decode(code.text)
	if not result.error.is_empty():
		message(result.error,true)
		return
	locked = true
	_set_settings(result.data)
	locked = false
	_edited(seed_field)
