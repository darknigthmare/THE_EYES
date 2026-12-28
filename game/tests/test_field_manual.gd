extends "res://tests/test_controls.gd"
## Screen bounds, modal ownership and the real game state selecting a field note.

const Cards = preload("res://scripts/trial_cards.gd")
var ui: EyesInterface


func _layout() -> void:
	var book := ui.book
	_check(book.entries.size()==25 and Cards.NOTES.keys()==PracticeState.TRIAL_IDS,"index, HUD and Workshop have the same 25 entries")
	_check(book.selector.item_count==25 and book.tabs.size()==5,"index and sections are reachable")
	for large in [false,true]:
		ui.bindings.options.large_text = large
		ui.bindings.changed.emit()
		for n in book.entries.size():
			cases += 1
			var id: String = book.entries[n].trial_id
			_check(Cards.NOTES[id].size()==4 and not "" in Cards.NOTES[id],id+" has four parts")
			book.show_trial(n)
			ui.cards.last = id
			ui.cards.refresh()
			await process_frame
			await process_frame
			await process_frame
			_check(book.selector.selected==n and book.trial==n,id+" is selected")
			var frame := ui.help_scroll
			_check(frame.position.x+frame.size.x<=1363 and frame.position.y+frame.size.y<ui.manual_footer.position.y,id+" scroll bounds "+str(frame.size))
			_check(book.body.size.x<=1284,id+" article fits horizontally "+str(book.body.size))
			for field in book.body.find_children("*","Label",true,false):
				var right: float = field.global_position.x+field.size.x
				_check(right<=frame.global_position.x+1285,id+" index overflow "+field.text+" "+str(right))
			for field in [ui.cards.heading,ui.cards.dismiss]+ui.cards.lines:
				var right: float = field.position.x+field.get_minimum_size().x
				_check(right<=ui.cards.panel.size.x-12,id+" HUD width "+field.text+" "+str(right))
				_check(field.position.y+field.get_minimum_size().y<=ui.cards.panel.size.y-4,id+" HUD height "+field.text)
			_check(not ui.cards.panel.get_rect().intersects(ui.subtitle_panel.get_rect()) and not ui.cards.panel.get_rect().intersects(ui.hint_label.get_rect()),id+" card does not obscure warnings")
		for page in range(5):
			book.select(page)
			await process_frame
			await process_frame
			var frame := ui.help_scroll
			_check(frame.size.x<=1284 and book.body.size.x<=1284,"section %d fits"%page)
			_check(frame.scroll_vertical==0,"section %d starts at top"%page)
			if page!=1:
				_tap(_key(KEY_PAGEDOWN))
				_check(frame.scroll_vertical>0,"page scroll %d"%page)
	_check(ui.help_return_button.get_theme_color("font_focus_color")==ui.INK,"dark text on the primary focus state")


func _navigate() -> void:
	cases += 1
	ui.credits_button.pressed.emit()
	await process_frame
	_check(ui.help_panel.visible and ui.book.page==4,"credits open from the title")
	_check(ui.book.body.get_child(-1).text==Engine.get_license_text(),"license from running engine")
	_tap(_key(KEY_ESCAPE))
	await process_frame
	_check(ui.credits_button.has_focus() and not ui.help_panel.visible,"back to credits button")
	_tap(_key(KEY_F1))
	_tap(_key(KEY_RIGHT))
	_check(ui.book.page==1 and ui.book.strip.visible,"keyboard opens the index")
	ui.book.show_trial(24)
	_tap(_key(KEY_PERIOD))
	_check(ui.book.trial==0,"next wraps")
	_tap(_button(JOY_BUTTON_X))
	_check(ui.book.trial==24 and ui.bindings.pad,"previous with gamepad wraps")
	_tap(_button(JOY_BUTTON_RIGHT_SHOULDER))
	_check(ui.book.page==2 and not ui.book.strip.visible,"right shoulder switches to threats")
	_tap(_button(JOY_BUTTON_LEFT_SHOULDER))
	_check(ui.book.page==1 and ui.book.selector.selected==24,"return keeps trial")
	_tap(_key(KEY_COMMA))
	_check(ui.book.trial==23 and not ui.bindings.pad,"desktop and pad can alternate")


func _hud_cards() -> void:
	cases += 1
	ui.close_field_manual()
	game.start_match("survivor","Veil","standard",271126)
	game.player.set_physics_process(false)
	var card := ui.cards
	game.elapsed = 1.0
	game._update_hud()
	_check(card.panel.visible and card.last=="relay","first unsealed bay near spawn")
	_check(game.controls.propose("interact",KEYS,KEY_Z).get("ok",false),"rebind for live trial")
	_check("Hold Z" in card.lines[1].text,"remapped active action")
	game.controls.options.toggle_interact = true
	game.controls.changed.emit()
	_check("Tap Z" in card.lines[1].text,"interaction assist in card")
	var left := card.remaining
	for i in 3:
		game.player_seen = i==0
		ui.minimap.visible = i==1
		game.player.aiding = i==2
		game.elapsed += 0.1
		game._update_hud()
		_check(not card.panel.visible and card.remaining==left,"read time protected %d"%i)
	game.player.aiding = false
	game._update_hud()
	_tap(_key(KEY_H))
	game._update_hud()
	_check(not card.panel.visible and card.seen.has("relay"),"dismiss until recalled")
	_tap(_key(KEY_H))
	game._update_hud()
	_check(card.panel.visible and card.pinned,"reopen last bay")
	_tap(_key(KEY_F1))
	_tap(_key(KEY_RIGHT))
	_check(paused and ui.book.entries[ui.book.trial].trial_id=="relay","jump to the current rule while paused")
	_check("Tap Z" in ui.book.body.get_child(1).get_child(1).get_child(1).text,"index also uses remapped action")
	_tap(_key(KEY_ESCAPE))
	_tap(_key(KEY_ESCAPE))
	game.player.global_position = EyesArena.MOTE_POSITIONS[0]
	game._update_hud()
	_check(card.last=="silent" and card.panel.visible and not card.pinned,"motes help away from altar")
	for i in 41:
		game.elapsed += 0.25
		card.step(game)
	_check(not card.panel.visible,"automatic close")
	ui.bindings.options.quiet_hud = true
	game.player.global_position = EyesArena.STATIONS.echoes
	game._update_hud()
	_check(not card.panel.visible and card.last=="echoes","quiet HUD suppresses automatic reminders")
	_tap(_key(KEY_H))
	game._update_hud()
	_check(card.panel.visible,"quiet HUD still allows a requested card")
	game.director.seals.echoes = true
	game._update_hud()
	_check(not card.panel.visible,"sealed bay clears the card")
	game._return_to_menu()
	game.controls.restore()
	game.start_match("survivor","Keeper","standard",271126,"inspection")
	game._update_hud()
	_check(card.panel.visible and card.last==game.director.annex.trial_id and card.seen.size()==1,"fresh travelling trial")
	game._return_to_menu()
	game.start_match("eye","Keeper","story",271126)
	game._update_hud()
	_check(not card.available and not card.panel.visible,"no survivor cards disclose positions to the Eye")
	game._return_to_menu()


func _run() -> void:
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
	ui = game.ui
	await _navigate()
	await _layout()
	_hud_cards()
	paused = false
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	_clear_files()
	print("Field manual: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)
