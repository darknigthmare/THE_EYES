extends RefCounted
## Private room screen. Credentials never become labels in the public roster.
const Link = preload("res://scripts/direct/link.gd")
signal open_requested
signal create_pressed(address: String, count: int, contract: String)
signal join_pressed(address: String, code: String, role: String)
signal go_pressed
signal rejoin_pressed
signal disconnect_pressed
signal back_pressed

var ui
var entry: Button
var layer: Control
var form: Control
var join_ip: LineEdit
var join_code: LineEdit
var role: OptionButton
var listen_ip: OptionButton
var count: OptionButton
var selection: OptionButton
var preview: Label
var create: Button
var join: Button
var status: Label
var back: Button
var summary: Control
var seats: Label
var record: Label
var secrets: LineEdit
var reveal: Button
var start: Button
var disconnect: Button
var retry: Button


func _line(parent: Control, hint: String, x: int, y: int, width: int, limit: int) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = hint
	field.max_length = limit
	field.position = Vector2(x,y)
	field.size = Vector2(width,48)
	field.add_theme_font_override("font",ui.mono_font)
	field.add_theme_font_size_override("font_size",18)
	field.add_theme_stylebox_override("normal",ui.style(Color("101d21"),Color("44615a")))
	field.add_theme_stylebox_override("focus",ui.style(Color("132020"),ui.MINT,2))
	parent.add_child(field)
	return field


func build(view, card: Control) -> void:
	ui = view
	entry = ui.button(card,"PRIVATE ROOM    /    LAN PLAYTEST    →",Vector2(24,166),Vector2(454,48))
	entry.pressed.connect(func(): open_requested.emit())
	layer = ui._full(ui.root,Color(0.01,0.02,0.025,0.93))
	var paper: Panel = ui.panel(layer,Vector2(151,86),Vector2(1138,728),ui.INK,Color("66776d"))
	ui.label(paper,"PRIVATE PLAYTEST     /     OBSERVATORY",Vector2(45,34),Vector2(725,26),14,ui.GOLD,ui.mono_font)
	ui.label(paper,"A place at the vigil",Vector2(42,65),Vector2(708,66),47,ui.PAPER,ui.title_font)
	ui.label(paper,"5–7 SURVIVORS    /    1 EYE",Vector2(740,88),Vector2(351,32),15,ui.MINT,ui.mono_font).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ui.panel(paper,Vector2(45,148),Vector2(1046,1),Color("405057"))
	var notice: Label = ui.label(paper,"Use a trusted local network. Traffic is unencrypted. Keep your invite private and do not forward ports.\nThe host leads the squad. AI fills empty seats. Closing the host ends play. No rewards or records.",Vector2(45,167),Vector2(1046,66),18,ui.PAPER)
	notice.add_theme_constant_override("line_spacing",5)
	form = Control.new()
	form.position = Vector2(45,247)
	form.size = Vector2(1046,335)
	paper.add_child(form)
	_build_form()
	summary = Control.new()
	summary.position = form.position
	summary.size = form.size
	paper.add_child(summary)
	_build_summary()
	ui.panel(paper,Vector2(45,598),Vector2(1046,1),Color("405057"))
	status = ui.label(paper,"",Vector2(45,626),Vector2(795,84),17,ui.MUTED)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	back = ui.button(paper,"BACK",Vector2(885,631),Vector2(206,52))
	back.pressed.connect(func(): back_pressed.emit())
	layer.hide()


func _build_form() -> void:
	ui.label(form,"01     /     HOST",Vector2.ZERO,Vector2(440,28),16,ui.GOLD,ui.mono_font)
	ui.label(form,"PRIVATE ADDRESS",Vector2(0,51),Vector2(288,25),13,ui.MINT,ui.mono_font)
	ui.label(form,"SQUAD SIZE",Vector2(309,51),Vector2(148,25),13,ui.MINT,ui.mono_font)
	var addresses: Array[String] = ["127.0.0.1"]
	var sizes: Array[String] = ["5","6","7"]
	var seats_available: Array[String] = ["Survivor","The Eye"]
	listen_ip = ui._option(form,Vector2(0,81),290,addresses)
	count = ui._option(form,Vector2(309,81),148,sizes)
	var names: Array[String] = []
	for id in Link.Room.CONTRACTS:
		names.append(Link.Room.Lobby.CARDS[id])
	selection = ui._option(form,Vector2(0,148),457,names)
	selection.tooltip_text = "Choose the three bays for every player."
	preview = ui.label(form,"",Vector2(1,201),Vector2(464,25),14,ui.MINT,ui.mono_font)
	selection.item_selected.connect(_preview)
	_preview(0)
	create = ui.button(form,"CREATE ROOM",Vector2(0,235),Vector2(457,50))
	create.pressed.connect(func(): create_pressed.emit(listen_ip.get_item_text(listen_ip.selected),5+count.selected,Link.Room.CONTRACTS[selection.selected]))
	ui.label(form,"127.0.0.1 works on this computer only.",Vector2(0,301),Vector2(499,28),16,ui.MUTED)
	ui.panel(form,Vector2(501,0),Vector2(1,317),Color("405057"))
	ui.label(form,"02     /     JOIN",Vector2(549,0),Vector2(483,28),16,ui.GOLD,ui.mono_font)
	ui.label(form,"Enter the address and invite from your host.",Vector2(549,44),Vector2(498,32),18,ui.MUTED)
	join_ip = _line(form,"Host IPv4",549,97,253,15)
	role = ui._option(form,Vector2(819,98),227,seats_available)
	join_code = _line(form,"16-character invite",549,163,497,16)
	join_code.secret = true
	join = ui.button(form,"JOIN ROOM",Vector2(549,235),Vector2(497,50))
	join.pressed.connect(_join)
	join_code.text_submitted.connect(func(_value: String): _join())


func _preview(index: int) -> void:
	preview.text = ["WHISPERS     /     ECHOES     /     RELAY","VAULT      /      VIGIL      /      CLOCK",
		"LAMPS      /      CAGES      /      BELLS","THREE DRAWN FROM NINE    /    27 LAYOUTS"][index]


func _join() -> void:
	if form.visible and layer.visible:
		join_pressed.emit(join_ip.text.strip_edges(),join_code.text.strip_edges().to_lower(),"survivor" if role.selected==0 else "eye")


func _build_summary() -> void:
	record = ui.label(summary,"",Vector2.ZERO,Vector2(634,76),20,ui.PAPER)
	record.add_theme_constant_override("line_spacing",7)
	secrets = _line(summary,"",0,89,320,16)
	secrets.editable = false
	reveal = ui.button(summary,"SHOW INVITE",Vector2(335,89),Vector2(206,48))
	reveal.pressed.connect(_reveal)
	start = ui.button(summary,"READY",Vector2(0,171),Vector2(541,52),true)
	start.pressed.connect(func(): go_pressed.emit())
	retry = ui.button(summary,"RETURN TO MY SEAT",Vector2(0,171),Vector2(541,52),true)
	retry.pressed.connect(func(): rejoin_pressed.emit())
	disconnect = ui.button(summary,"LEAVE ROOM",Vector2(0,241),Vector2(541,49))
	disconnect.pressed.connect(func(): disconnect_pressed.emit())
	ui.panel(summary,Vector2(618,0),Vector2(1,317),Color("405057"))
	ui.label(summary,"SEATS     /     STATUS",Vector2(671,0),Vector2(372,28),16,ui.GOLD,ui.mono_font)
	seats = ui.label(summary,"",Vector2(671,45),Vector2(373,273),17,ui.MINT,ui.mono_font)
	seats.add_theme_constant_override("line_spacing",9)


func _reveal() -> void:
	secrets.secret = not secrets.secret
	reveal.text = "SHOW INVITE" if secrets.secret else "HIDE INVITE"


func open(link: Link) -> void:
	listen_ip.clear()
	for ip in Link.endpoints():
		listen_ip.add_item(ip)
	_mask()
	layer.show()
	refresh(link)
	if retry.is_visible_in_tree():
		retry.grab_focus()
	elif form.visible:
		listen_ip.grab_focus()
	else:
		disconnect.grab_focus()


func _mask() -> void:
	secrets.clear()
	secrets.secret = true
	reveal.text = "SHOW INVITE"
	join_code.clear()


func close() -> void:
	_mask()
	layer.hide()


func message(value: String, error := false) -> void:
	status.text = value
	status.add_theme_color_override("font_color",Color("edb4a1") if error else ui.MUTED)


func refresh(link: Link) -> void:
	if not layer.visible:
		return
	var reserved := link.wire==null and link.seat.has("ticket")
	var waiting := link.wire!=null
	summary.visible = reserved or waiting
	# Local visibility also drives the session countdown while the summary
	# is hidden. Clear it on the very first visit and after forgetting a seat.
	retry.visible = reserved
	start.visible = waiting
	form.visible = not summary.visible
	back.text = "CLOSE ROOM" if link.host else "LEAVE ROOM" if waiting else "BACK"
	if form.visible:
		_mask()
		message("Port %d UDP    /    Use the same build on all devices."%Link.Room.PORT)
		return
	join_code.clear()
	secrets.visible = link.host
	reveal.visible = link.host
	secrets.text = link.invitation if link.host else ""
	disconnect.text = "FORGET MY SEAT" if reserved else "CHANGE ROOM" if not link.host else "CLOSE AND CHANGE ROOM"
	var slot: int = link.seat.get("slot",Link.Room.ABSENT)
	var title := "Listening on" if link.host else "Your host"
	var detail := "Awaiting admission…"
	if slot>=0:
		detail = "Survivor %02d    /    %d in squad"%[slot+1,link.seat.count]
	elif slot==Link.Room.EYE:
		detail = "The Eye    /    One seat"
	if link.seat.get("contract") in Link.Room.CONTRACTS:
		detail += "    /    "+Link.Room.Lobby.CARDS[link.seat.contract]
	record.text = "%s   %s      ·      UDP %d\n%s"%[title,link.address,link.port,detail]
	seats.text = "Awaiting roster…"
	start.disabled = true
	start.text = "WAITING FOR HOST"
	if not link.roster.is_empty():
		var lines := PackedStringArray()
		for i in link.roster.entries.size():
			var who := "Eye        " if i==0 else "Survivor %02d"%i
			var state: String = link.roster.entries[i]
			lines.append("%s    %s%s"%[who,state.to_upper(),"   ‹ YOU" if slot==i-1 else ""])
		seats.text = "\n".join(lines)
		if link.host:
			start.text = "BEGIN OBSERVANCE" if link.roster.can_begin else "WAITING FOR GUESTS"
			start.disabled = not link.roster.can_begin
		elif slot>=Link.Room.EYE and slot+1<link.roster.entries.size():
			var ready: bool = link.roster.entries[slot+1]=="ready"
			start.text = "WITHDRAW READY" if ready else "READY UP"
			start.disabled = false
	if reserved:
		seats.text = "Your old seat is reserved\nfor up to 60 seconds.\n\nAI plays in your absence.\nInjuries, supplies and\nprogress remain in play."
	message(link.status)
