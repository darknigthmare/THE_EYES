extends Node
## Opt-in adapter between the menu, a single host simulation and player views.
## No ENet peer exists until a user explicitly hosts or joins.
const Link = preload("res://scripts/direct/link.gd")
const Sheet = preload("res://scripts/direct/room_sheet.gd")
const Replica = preload("res://scripts/direct/replica.gd")
var game
var panel: Sheet
var link: Link
var replica: Replica
var active := false
var finished := false
var overlay := false
var endpoint := Link.Room.PORT


func configure(controller) -> void:
	game = controller
	panel = game.ui.direct_sheet
	panel.open_requested.connect(open)
	panel.create_pressed.connect(create)
	panel.join_pressed.connect(join)
	panel.go_pressed.connect(go)
	panel.back_pressed.connect(back)
	panel.disconnect_pressed.connect(change_room)
	panel.rejoin_pressed.connect(rejoin)
	set_process(false)
	set_physics_process(false)


func open() -> void:
	if game.mode!="menu":
		return
	if link==null:
		link = Link.new()
		link.name = "Direct"
		add_child(link)
		link.changed.connect(_refresh)
		link.begin_view.connect(_begin)
		link.view_started.connect(_started)
		link.frame_received.connect(_frame)
		link.response.connect(_reply)
		link.closed.connect(_lost)
	panel.open(link)
	set_process(panel.retry.visible)
	if panel.retry.visible:
		_process(0.0)


func _process(_delta: float) -> void:
	if not panel.layer.visible or not panel.retry.visible or link.wire!=null:
		set_process(false)
		return
	var seconds := link.return_seconds()
	if seconds<=0:
		change_room()
		panel.message("The return window has elapsed. Ask the host for another room.",true)
		return
	panel.retry.text = "RETURN TO MY SEAT     /     ~%ds"%seconds


func _refresh() -> void:
	panel.refresh(link)


func create(ip: String, size: int, contract := "first") -> void:
	var reason := link.listen(ip,size,endpoint,contract)
	if not reason.is_empty():
		panel.message(reason,true)
	else:
		panel.disconnect.grab_focus()


func join(ip: String, invite: String, role: String) -> void:
	var reason := link.join(ip,invite,role,endpoint)
	if not reason.is_empty():
		panel.message(reason,true)
	else:
		panel.disconnect.grab_focus()


func rejoin() -> void:
	var reason := link.rejoin()
	if not reason.is_empty():
		panel.message(reason,true)
	else:
		panel.disconnect.grab_focus()


func change_room() -> void:
	set_process(false)
	link.close()
	panel.open(link)


func back() -> void:
	if link.wire!=null:
		link.close()
	panel.close()
	panel.entry.grab_focus()


func go() -> void:
	if not panel.layer.visible or link.wire==null or link.roster.is_empty():
		return
	if not link.host:
		var slot: int = link.seat.get("slot",Link.Room.ABSENT)
		if slot>=Link.Room.EYE and slot+1<link.roster.entries.size():
			link.ready_up(link.roster.entries[slot+1]!="ready")
		return
	if not link.room.can_begin():
		panel.message("Wait until all guests are ready.",true)
		return
	var rules := Link.Room.rules(link.room.count,randi_range(1,999999),link.room.contract)
	var problem: String = game.start_observance(rules,game.ui.selected_role(),game.ui.alternate_selected())
	if not problem.is_empty():
		panel.message(problem,true)
		return
	if not link.launch(game):
		game._return_to_menu()
		open()
		panel.message("A seat changed. Please recreate the room.",true)
		return
	_enter()
	set_physics_process(true)


func _begin(identities: PackedByteArray) -> void:
	replica = Replica.new()
	if not replica.configure(game,link,identities):
		link.close()
		replica = null
		_lost("Incompatible playtest. Use the same build as the host.")
		return
	_enter()


func _enter() -> void:
	game.track = null
	active = true
	finished = false
	overlay = false
	game.ui.live_room = true
	game.ui.squad_heading.text = "PRIVATE SQUAD"
	game.ui._refresh_mode_controls()
	game.ui.pause_notice.text = "PRIVATE ROOM    /    TIME CONTINUES"
	game.ui.pause_exit.text = "END ROOM FOR EVERYONE" if link.host else "LEAVE ROOM    /    RESERVE SEAT"
	if link.loading:
		game.player.controls_locked = true
		game.ui.toast("Waiting for the other seats to load. Preparation has not started.",Link.LOAD_SECONDS)
	else:
		_started()


func waiting() -> bool:
	return active and link.loading


func _started() -> void:
	if not active:
		return
	game.player.controls_locked = overlay or game.echo_open
	game.controls.clear()
	game.ui.toast("%s    /    Private room. Time continues in menus."%Link.Room.Lobby.CARDS[game.contract],5.5)


func _frame(data: Dictionary) -> void:
	if active and replica!=null and not finished:
		if not replica.apply(data):
			link.close()
			_lost("Incompatible room data. Update both builds and try again.")


func _reply(action: String, reason: String, id: int) -> void:
	if active and replica!=null and not finished:
		replica.reply(action,reason,id)


func _lost(reason: String) -> void:
	if finished:
		return
	if active:
		game._return_to_menu()
	open()
	panel.message(reason,true)


func stop() -> void:
	set_process(false)
	set_physics_process(false)
	if replica!=null:
		replica.close()
		replica = null
	if link!=null and link.wire!=null:
		link.close(active and not finished and not link.host)
	active = false
	finished = false
	overlay = false


func toggle_menu(value: bool) -> void:
	if not active:
		return
	overlay = value
	game.player.controls_locked = value or game.echo_open or waiting()
	if not value:
		return
	game.escape_hold = 0.0
	if replica!=null:
		replica.release()
	elif game.squad_world!=null:
		game.squad_world.interrupt_actor(game.player)


func human_eye() -> bool:
	return active and link.host and link.room.online(Link.Room.EYE)


func owns_echo() -> bool:
	return active and link.host and link.referee.echo_slot>0


func _physics_process(delta: float) -> void:
	# Sibling ordering puts the completed authority step before transmission.
	if active and not finished and link.host:
		link.publish_frames(delta)


func finish(won: bool, description: String) -> void:
	if finished:
		return
	finished = true
	set_physics_process(false)
	if link.host:
		link.publish_frames(0.0,true)
	overlay = false
	var ui = game.ui
	ui._exit_overlays()
	ui.pause_panel.hide()
	ui.help_panel.hide()
	ui.minimap.hide()
	game.soundscape.play("victory" if won else "defeat")
	ui.show_result(won,description,"PRIVATE ROOM    ·    NO REWARDS OR RECORDS\nTIME  %02d:%02d    SEALS  %d/3"%[
		int(game.elapsed)/60,int(game.elapsed)%60,game.director.seals.values().count(true)])
