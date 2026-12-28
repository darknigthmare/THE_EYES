extends RefCounted
## A debriefing tool, deliberately disconnected from the game clock.

const Track = preload("res://scripts/review_track.gd")
const Rates := [1,4,12]
const SOCKETS := ["North","East","South","West"]
const PAGESIZE := 7
var ui
var layer: Control
var plan: Panel
var plot: Control
var title: Label
var heading: Label
var stamp: Label
var warning: Label
var legend: Label
var origin: Button
var current: Button
var drill: Button
var archive: Button
var slider: HSlider
var play: Button
var speed: Button
var back: Button
var rows: Array[Button] = []
var track := {}
var saved := {}
var live := {}
var selected := -1
var start := -1
var cursor := 0
var rate := 0
var playing := false
var clock := 0.0
var length := 0
var eye := false
var gauge := PackedVector2Array()
var vitality := PackedVector2Array()
var names: Array[String] = []


func build(host) -> void:
	ui = host
	# These three entry points are children of their owning modal panels.
	current = ui.button(ui.result_title.get_parent(),"REVIEW MATCH",Vector2(631,23),Vector2(249,49))
	current.pressed.connect(_open.bind(current))
	drill = ui.button(ui.practice_view.result_content,"REVIEW DRILL",Vector2(609,21),Vector2(252,49))
	drill.pressed.connect(_open.bind(drill))
	archive = ui.button(ui.register_view.sheet,"LAST MATCH    →",Vector2(62,735),Vector2(278,48))
	archive.pressed.connect(_open.bind(archive))
	current.hide()
	drill.hide()
	archive.hide()
	layer = ui._full(ui.root,Color("080f11"))
	layer.hide()
	title = ui.label(layer,"",Vector2(61,30),Vector2(834,67),45,ui.PAPER,ui.title_font)
	heading = ui.label(layer,"",Vector2(64,97),Vector2(836,31),15,ui.GOLD,ui.mono_font)
	stamp = ui.label(layer,"",Vector2(887,48),Vector2(487,51),31,ui.MINT,ui.mono_font)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	plan = ui.panel(layer,Vector2(62,148),Vector2(757,456),Color("0d171a"),Color("394d4e"))
	plan.draw.connect(_map)
	var log_panel: Panel = ui.panel(layer,Vector2(837,148),Vector2(539,456),Color("101c1d"),Color("394d4e"))
	ui.label(log_panel,"EVENTS     /     SELECT TO SEEK",Vector2(24,18),Vector2(490,26),14,ui.GOLD,ui.mono_font)
	for i in PAGESIZE:
		var b: Button = ui.button(log_panel,"",Vector2(21,59+i*54),Vector2(496,47))
		b.pressed.connect(_row.bind(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		rows.append(b)
	legend = ui.label(layer,"",Vector2(64,621),Vector2(1300,31),15,ui.MUTED,ui.mono_font)
	plot = ui.panel(layer,Vector2(64,658),Vector2(1310,69),Color("0e1b1c"),Color("354546"))
	plot.draw.connect(_chart)
	plot.gui_input.connect(_pick)
	plot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	slider = HSlider.new()
	slider.position = Vector2(57,729)
	slider.size = Vector2(1324,35)
	slider.step = 1
	slider.value_changed.connect(_slide)
	layer.add_child(slider)
	ui.button(layer,"←    PREVIOUS",Vector2(62,779),Vector2(231,56)).pressed.connect(step_event.bind(-1))
	play = ui.button(layer,"PLAY",Vector2(309,779),Vector2(216,56),true)
	play.pressed.connect(toggle)
	ui.button(layer,"NEXT    →",Vector2(541,779),Vector2(231,56)).pressed.connect(step_event.bind(1))
	speed = ui.button(layer,"1× SPEED",Vector2(788,779),Vector2(219,56))
	speed.pressed.connect(_faster)
	back = ui.button(layer,"BACK TO RESULTS",Vector2(1023,779),Vector2(353,56))
	back.pressed.connect(close)
	warning = ui.label(layer,"",Vector2(63,853),Vector2(1314,26),14,ui.MUTED,ui.mono_font)


func attach(data: Dictionary, persistable: bool) -> void:
	live = data
	drill.visible = not live.is_empty() and not persistable
	current.visible = not live.is_empty() and persistable
	if current.visible:
		saved = live


func _open(source: Button) -> void:
	if not source.is_visible_in_tree() or layer.visible:
		return
	track = saved if source==archive else live
	if track.is_empty():
		return
	origin = source
	eye = track.role=="eye"
	length = int(track.frames[-1][0])
	slider.max_value = maxi(length,1)
	var context: String = "Trial Workshop" if origin==drill else Track.Rules.CARDS[track.contract]
	title.text = "Trial review" if origin==drill else "The Eye’s watch" if eye else "Your route"
	heading.text = "%s     /     SEED %d     /     %s"%[context.to_upper(),track.seed,track.role.to_upper()]
	if origin==drill:
		heading.text += "     /     %d%% PACE"%track.pace
	legend.text = "ROSE    Terror       MINT    Energy" if eye else "ROSE    Gaze       MINT    Vitality"
	legend.text += "       |    Seals       ↓    Selected time       /       Sampled map"
	back.text = "BACK TO THE REGISTER" if source==archive else "BACK TO THE WORKSHOP" if source==drill else "BACK TO RESULTS"
	var input := "D-pad ↑ ↓   Event     LB RB   5s" if ui.bindings.pad else "↑ ↓   Event      ← →   5s      Home / End"
	warning.text = input+"      /      "+("Long session, fewer samples" if track.get("condensed",false) else "Local observations only")+"      /      "+("Memory only" if origin==drill else "No live simulation")
	for row in rows:
		row.add_theme_font_size_override("font_size",19 if ui.bindings.options.large_text else 17)
	legend.add_theme_font_size_override("font_size",17 if ui.bindings.options.large_text else 15)
	gauge.clear()
	vitality.clear()
	for sample in track.frames:
		var x := _axis(sample[0])
		gauge.append(Vector2(x,62-sample[4]*0.55))
		vitality.append(Vector2(x,62-sample[3]*0.55))
	playing = false
	rate = 0
	names.clear()
	for area in track.areas:
		if area[0]!="observatory":
			names.append(ui.trial_name(area[0]))
		else:
			names.append(ui.trial_name(track.trial) if track.has("trial") else "OBSERVATORY")
	speed.text = "1× SPEED"
	start = -1
	selected = -1
	layer.show()
	seek(0,0)
	(back if play.disabled else play).grab_focus()


func close() -> void:
	playing = false
	layer.hide()
	track = {}
	if is_instance_valid(origin) and origin.is_visible_in_tree():
		origin.grab_focus.call_deferred()


func _time(ms: int) -> String:
	return "%02d:%02d"%[ms/60000,(ms/1000)%60]


func _axis(tick: int) -> float:
	return plot.size.x*float(tick)/maxi(1,length)


func _row(i: int) -> void:
	var target := i+start
	seek(track.events[target][0],target)
	rows[target-start].grab_focus()


func _slide(tick: float) -> void:
	seek(roundi(tick))


func _pick(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT) or (event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT):
		seek(roundi(length*event.position.x/plot.size.x))
		plot.accept_event()


func _faster() -> void:
	rate = (rate+1)%Rates.size()
	speed.text = "%d× SPEED"%Rates[rate]


func step_event(direction: int) -> void:
	if not layer.visible:
		return
	var i := clampi(selected+direction,0,track.events.size()-1)
	seek(track.events[i][0],i)


func toggle() -> void:
	if not layer.visible or length==0:
		return
	if clock>=length:
		seek(0,0)
	playing = not playing
	_caption()


func _caption() -> void:
	play.text = "PAUSE" if playing else "REPLAY" if clock>=length and length>0 else "PLAY"
	play.disabled = length==0


func tick(delta: float) -> void:
	if playing:
		clock = minf(length,clock+delta*1000*Rates[rate])
		if clock>=length:
			playing = false
			_caption()
		_display(roundi(clock),-1)


func seek(tick: int, specific := -1) -> void:
	playing = false
	clock = clampi(tick,0,length)
	_caption()
	_display(int(clock),specific)


func _find(items: Array, tick: int) -> int:
	# Return the last entry at or before this time, including duplicate
	# timestamps (e.g. the third seal and the opening of the north door).
	var low := 0
	var high := items.size()
	while low<high:
		var mid := (low+high)/2
		if items[mid][0]<=tick:
			low = mid+1
		else:
			high = mid
	return maxi(0,low-1)


func _display(tick: int, specific: int) -> void:
	stamp.text = _time(tick)+"    /    "+_time(length)
	slider.set_value_no_signal(tick)
	cursor = _find(track.frames,tick)
	var target := specific if specific>=0 else _find(track.events,tick)
	if selected!=target:
		selected = target
		start = clampi(selected-3,0,maxi(0,track.events.size()-PAGESIZE))
		for i in PAGESIZE:
			var row := rows[i]
			var n := start+i
			row.visible = n<track.events.size()
			if row.visible:
				var entry: Array = track.events[n]
				var ink: Color = ui.MINT if n==selected else ui.PAPER
				row.text = ("→   " if n==selected else "      ")+_time(entry[0])+"     "+Track.ACTIONS[entry[1]]
				row.add_theme_color_override("font_color",ink)
				row.add_theme_color_override("font_focus_color",ink)
	plan.queue_redraw()
	plot.queue_redraw()


func consume(event: InputEvent) -> bool:
	if not layer.visible:
		return false
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("ui_down",true) or event.is_action_pressed("ui_up",true):
		step_event(1 if event.is_action_pressed("ui_down",true) else -1)
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_HOME,KEY_END]:
		match event.keycode:
			KEY_HOME: seek(0,0)
			KEY_END: seek(length)
			KEY_LEFT: seek(roundi(clock)-5000)
			KEY_RIGHT: seek(roundi(clock)+5000)
	elif event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		seek(roundi(clock)+(5000 if event.button_index==JOY_BUTTON_RIGHT_SHOULDER else -5000))
	else:
		return false
	return true


func _chart() -> void:
	if track.is_empty():
		return
	for height in [7,34,62]:
		plot.draw_line(Vector2(0,height),Vector2(plot.size.x,height),Color("263a3c"))
	for event in track.events:
		if event[1].begins_with("seal_"):
			var x := _axis(event[0])
			plot.draw_line(Vector2(x,1),Vector2(x,68),ui.GOLD,3.0)
	if gauge.size()>=2:
		plot.draw_polyline(vitality,ui.MINT,2.0,true)
		plot.draw_polyline(gauge,ui.ROSE,2.0,true)
	var at := Vector2(_axis(roundi(clock)),0)
	plot.draw_line(at,at+Vector2.DOWN*69,ui.PAPER,2.0)
	plot.draw_colored_polygon(PackedVector2Array([at-Vector2(7,3),at+Vector2(7,-3),at+Vector2(0,9)]),ui.PAPER)


func _position(frame: Array, centre: Vector2, scale: float) -> Vector2:
	return centre+Vector2(frame[1],frame[2])*(scale/100.0)


func _map() -> void:
	if track.is_empty():
		return
	var f: Array = track.frames[cursor]
	var area: Array = track.areas[f[7]]
	var centre := Vector2(379,230)
	var scale := minf(341.0/area[1],157.0/area[2])
	var bounds := Vector2(area[1],area[2])*scale
	var observable: bool = area[0]=="observatory"
	var size := 17 if ui.bindings.options.large_text else 15
	var status: String = Track.PERCEPTION[f[6]]
	var header: String = "NORTH   ↑      "+Track.PHASES[f[9]].to_upper()
	plan.draw_string(ui.mono_font,Vector2(20,33),header,HORIZONTAL_ALIGNMENT_LEFT,320,size,ui.GOLD)
	plan.draw_string(ui.mono_font,Vector2(324,33),names[f[7]],HORIZONTAL_ALIGNMENT_RIGHT,413,size,ui.MUTED)
	plan.draw_rect(Rect2(centre-bounds,bounds*2.0),Color("425554"),false,1.5)
	for rect in area[3]:
		plan.draw_rect(Rect2(centre+Vector2(rect[0],rect[1])*(scale/100),Vector2(rect[2],rect[3])*(scale/100)),Color("34484a"))
	if observable:
		for slot in EyesArena.STATIONS:
			if track.has("trial") and Track.Rules.Trials.slot_for_trial(track.trial)!=slot:
				continue
			var station: Vector3 = EyesArena.STATIONS[slot]
			plan.draw_circle(centre+Vector2(station.x,station.z)*scale,5,ui.GOLD,false,2.0)
	var pos := _position(f,centre,scale)
	var alarm: Color = ui.ROSE if f[6]==1 else ui.MINT
	if not eye:
		# Do not draw teleport strokes through cover, between realms, or to
		# the recovery room. Only the recent portion of a route is visible.
		for i in range(maxi(1,cursor-144),cursor+1):
			var a: Array = track.frames[i-1]
			var b: Array = track.frames[i]
			if a[7]!=f[7] or b[7]!=f[7] or a[6] in [4,5] or b[6] in [4,5] or f[0]-b[0]>35000:
				continue
			var p := _position(a,centre,scale)
			var q := _position(b,centre,scale)
			if not p.is_equal_approx(q) and p.distance_to(q)<scale*6.0:
				plan.draw_line(p,q,ui.ROSE if b[6]==1 else ui.MINT,3.0,true)
	# A sight line is drawn only for an actual exposure, never inferred
	# from the top-down wall shapes or an opponent's hidden coordinates.
	if not eye and f[6]==1:
		var sockets: Array = EyesArena.SOCKETS if observable else preload("res://scripts/inspection_match.gd").SOCKETS
		var point: Vector3 = sockets[f[5]]
		var at := centre+Vector2(point.x,point.z)*scale
		plan.draw_rect(Rect2(at-Vector2(5,5),Vector2(10,10)),ui.ROSE)
		plan.draw_dashed_line(at,pos,Color("d69277ba"),2.0,6.0)
	if f[6]!=5:
		var forward := Vector2.UP.rotated(deg_to_rad(f[8]))
		plan.draw_circle(pos,9,alarm,false,2.0)
		plan.draw_circle(pos,4,ui.PAPER)
		plan.draw_line(pos+forward*11,pos+forward*20,ui.PAPER,3.0,true)
	if eye or f[6]==1:
		status = SOCKETS[f[5]]+"    /    "+status
	var gauges := ("ENERGY %d    TERROR %d" if eye else "VITALITY %d    GAZE %d")%[f[3],f[4]]
	plan.draw_string(ui.mono_font,Vector2(20,432),status,HORIZONTAL_ALIGNMENT_LEFT,385,size,alarm)
	plan.draw_string(ui.mono_font,Vector2(405,432),gauges,HORIZONTAL_ALIGNMENT_RIGHT,331,size,ui.PAPER)
