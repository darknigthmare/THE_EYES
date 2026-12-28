extends SceneTree
## Drive the public lobby controls and stage terminal events to isolate
## settlement. Live routes separately validate physical completion.

const Lobby = preload("res://scripts/observance_rules.gd")
const Book = preload("res://scripts/chronicle.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _choose(pick: OptionButton, i: int) -> void:
	pick.select(i)
	pick.item_selected.emit(i)


func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.set_physics_process(false)
	var view = game.ui.register_view
	game.chronicle = Book.new("user://fixture-register-%d.json" % Time.get_ticks_usec())
	game.chronicle.load_records()
	game.ui.register_requested.emit()
	_check(view.sheet.visible and not game.ui.menu.visible and view.selection=="campaign","opens from title")
	_check(view.stage_field.is_item_disabled(1),"Act II is sealed")
	_choose(view.person,6)
	_check(game.ui.alternate_selected() and game.ui.selected_role()=="Runner","identity synchronized")
	view.tabs.archive.pressed.emit()
	await process_frame
	_check(view.subject.rig.identity==6 and view.page.text.contains("rope"),"live dossier")
	_choose(view.dye,3)
	_check(view.launch.disabled,"preview cannot equip locked finish")
	for index in 6:
		_choose(view.archive_field,index)
		_check(not view.page.text.is_empty(),"archive page "+str(index))
	view.tabs.custom.pressed.emit()
	_check(view.selection=="custom" and view.extra.visible,"custom fields")
	_choose(view.map,3)
	view.manual.button_pressed = true
	_choose(view.picks[0],2)
	_choose(view.picks[1],1)
	_choose(view.picks[2],2)
	view.deals.button_pressed = true
	view.submit()
	_check(view.lobby.accepted().trials==["light","ritual","chimes"],"preflight preview")
	view.clock.value = 615
	_check(view.lobby.accepted().is_empty(),"changed duration cancels ready")
	view.export_rules()
	var text: String = view.code.text
	_check(Lobby.decode(text).data.hunt==615,"copyable preset")
	view.code.text = "123"
	view.import_rules()
	_check(view.status.text.contains("JSON") and view.clock.value==615,"bad import preserves draft")
	_choose(view.count,0)
	_check(view.launch.disabled,"solo cannot rescue")
	view.code.text = text
	view.import_rules()
	_check(not view.launch.disabled and view.clock.value==615 and view.deals.button_pressed,"import restores rules")
	view.submit()
	view.submit()
	_check(game.mode=="survivor" and not view.sheet.visible and game.player.display_name=="Elias Rook","draft launches")
	_check(game.session_rules.temptation and game.director.trial_set.slot_trials.values()==["light","ritual","chimes"],"approved trials match actual devices")
	game.director.step(25.0)
	game.elapsed = 45.0
	game.player.stamina = 12.0
	var seals: Dictionary = game.director.seals.duplicate()
	game.guidance.step(2.0)
	_check(game.guidance.text().contains("PRIVATE OFFER") and game.guidance.offer_left>0.0,"limited private choice")
	var consent := InputEventKey.new()
	consent.pressed = true
	consent.physical_keycode = KEY_Y
	game._unhandled_input(consent)
	_check(game.player.stamina==135.0 and game.ledger.deal=="accepted","consented restoration")
	game.guidance.step(0.1)
	_check(game.last_noise==game.player.target_point() and game.noise_memory>0.0,"only consenting actor reported")
	_check(not game.guidance.answer(true) and game.director.seals==seals,"one-time cost, no stolen seal")
	game.guidance.step(8.0)
	_check(game.guidance.trail==0.0,"shared route expires")
	for decline in [true,false]:
		game.start_observance(Lobby.decode(text).data,"Runner",false)
		game.director.step(25.0)
		game.elapsed = 45.0
		game.player.stamina = 12.0
		game.guidance.step(2.0)
		if decline:
			_check(game.guidance.answer(false),"explicit refusal")
		else:
			game.guidance.step(14.1)
		_check(game.guidance.trail==0.0 and game.player.stamina==12.0 and game.ledger.deal==("declined" if decline else "expired"),"refusal or timeout")
	game._return_to_menu()
	_check(game.chronicle.snapshot().matches==0,"abort gives no reward")
	game._open_register()
	for i in 4:
		_check(view.stage_field.selected==i and not view.stage_field.is_item_disabled(i),"next act available")
		view.submit()
		view.submit()
		_check(game.contract == Lobby.CHAPTERS[i] and game.inspection!=null,"chapter map")
		game.director.step(25.0)
		game.guidance.step(1.)
		_check(game.guidance.text().contains("GUIDED"),"published guidance for realm")
		game.director._finish("survivors","first_escape")
		_check(game.chronicle.snapshot().acts==i+1 and game.ui.result_panel.visible,"chapter settled")
		_check(game.ui.ledger_label.text.contains("MERIT") and game.ui.continue_button.visible==(i<3),"epilogue and continuation")
		if i<3:
			game.ui.continue_button.pressed.emit()
		await process_frame
	game._return_to_menu()
	game._open_register("endless")
	view.submit()
	view.submit()
	var original_seed: int = game.seed_value
	game.director.step(25.0)
	game.director._finish("survivors","first_escape")
	_check(game.ui.continue_button.visible and game.run_score==12 and game.report.bank==12,"endless bank and regroup")
	game.ui.continue_button.pressed.emit()
	_check(game.seed_value!=original_seed and game.contract=="carnival" and game.run_score==12,"carry bank only into next set")
	game.director.step(25.0)
	game.director.energy = 0.0
	game.director.step(1.0)
	_check(is_equal_approx(game.director.energy,4.25) and is_equal_approx(EyesArena.TRAP_WARNING,1.5),"pressure tier without shorter warnings")
	game.director._finish("eye","hunt_timeout")
	_check(not game.ui.continue_button.visible and game.report.bank==12 and game.chronicle.snapshot().best_set==1,"lost set preserves previous bank")
	game._return_to_menu()
	game._open_register("archive")
	_choose(view.dye,1)
	view.submit()
	_check(game.chronicle.snapshot().finish==1,"earned cosmetic equipped")
	_check(not FileAccess.file_exists(game.chronicle._path),"QA session never writes a profile")
	game._return_to_menu()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Register: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)
