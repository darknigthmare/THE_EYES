extends "res://tests/capture_register.gd"
## Staged views only. No listener or client is opened and no real invite appears.
const Fixture = preload("res://tests/direct_fixture.gd")


func _run() -> void:
	if not await _prepare():
		return
	game.menu_elapsed = 2.5
	await _capture("title")
	var sheet = game.ui.direct_sheet
	sheet.entry.pressed.emit()
	sheet.selection.select(1)
	sheet.selection.item_selected.emit(1)
	await _capture("room")
	var fixture := Fixture.new()
	var wire = game.direct.link
	sheet.back.pressed.emit()
	await fixture.stage(game)
	await process_frame
	sheet.entry.pressed.emit()
	wire.wire = ENetMultiplayerPeer.new()
	wire.host = true
	wire.address = "127.0.0.1"
	wire.invitation = "0000000000000000"
	wire.seat = {"slot":0,"count":7,"contract":"second"}
	wire.roster = fixture.room.roster()
	wire.roster.contract = "second"
	wire.roster.locked = false
	wire.roster.can_begin = true
	wire.status = "Send the address and invite privately. Start when everyone is ready."
	sheet.refresh(wire)
	sheet.start.grab_focus()
	await _capture("assembly")
	wire.wire = null
	wire.close()
	sheet.back.pressed.emit()
	wire.queue_free()
	game.direct.link = null
	for peer in [Fixture.BODY,Fixture.EYE]:
		var client := fixture.connect_view(game,peer)
		if not fixture.show(game,peer,1):
			failed = true
			break
		await _capture("partner" if peer==Fixture.BODY else "watcher",4)
		if peer==Fixture.BODY:
			fixture.show(game,peer,2)
			await _capture("answer")
			fixture.show(game,peer,5)
			await _capture("shared")
		game._return_to_menu()
		client.queue_free()
		game.direct.link = null
		await process_frame
	await _finish()
