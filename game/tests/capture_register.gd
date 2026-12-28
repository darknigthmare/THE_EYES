extends "res://tests/capture_observatory.gd"
## Staged user-facing views at fixed times. No progression or profile writes.


func _prepare() -> bool:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].is_absolute_path() or DisplayServer.get_name() == "headless":
		push_error("Use a native renderer and an absolute capture directory.")
		quit(1)
		return false
	output = args[0]
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.ui.settings.reduced_motion = false
	game._apply_settings(game.ui.settings,false)
	game.set_physics_process(false)
	return true


func _run() -> void:
	if not await _prepare():
		return
	game.menu_elapsed = 2.5
	game.ui.role_select.select(7)
	game.ui.role_select.item_selected.emit(7)
	await _capture("title")
	game._open_register()
	await _capture("campaign")
	game.ui.register_view.select_tab("archive")
	await _capture("archive",4)
	game.ui.register_view.select_tab("custom")
	game.ui.register_view.map.select(3)
	game.ui.register_view.map.item_selected.emit(3)
	game.ui.register_view.manual.button_pressed = true
	game.ui.register_view.submit()
	await _capture("custom")
	game._return_to_menu()
	var lobby := preload("res://scripts/observance_rules.gd").preset("classic",271126)
	lobby.count = 7
	game.start_observance(lobby,"Runner",false)
	game.ui.toast("",0)
	await _capture("seven")
	game._return_to_menu()
	game.start_match("survivor","Keeper","standard",271126)
	game.player.set_physics_process(false)
	game.director.step(8.0)
	game.ui.toast("",0)
	game.player.respawn_shield = 0.0
	var initial: Vector3 = game.player.global_position
	game.player.global_position = game._mote_position(0)+Vector3.BACK
	game._pickup(game.player,0)
	game.player.global_position = initial
	game.gloves.show_cargo(game.trial_world.cargo_source(game.player))
	for fov in [65,79,100]:
		game.player.camera.fov = fov
		game.gloves.step(game.player,0.5,true,false,false)
		await _capture("carry-%d" % fov)
	game.player.camera.fov = 79
	game.trial_world.release(game.player)
	game.gloves.action_left = 0.7
	game.gloves.step(game.player,0.5,false,false,false)
	await _capture("use")
	game._return_to_menu()
	var seated := preload("res://scripts/observance_rules.gd").preset("custom",181)
	seated.eye = "human"
	seated.recovery = "final"
	game.start_observance(seated,"Keeper",false)
	game.director.step(25.0)
	# Presentation fixtures only. Advance the real time limit and drive
	# all three seal transitions below so both halves of each report agree.
	for i in 4:
		game.ledger.watch(i,150.0+20*i,i!=2)
		game.ledger.record_pressure(i,i,i==1)
	game.elapsed = 745.0
	game.director.step(720.0)
	await _capture("watch-report")
	game._return_to_menu()
	game.start_observance(preload("res://scripts/observance_rules.gd").preset("endless",181),"Keeper",true)
	game.director.step(25.0)
	game.elapsed = 148.0
	game.director.step(123)
	for slot in game.director.seals:
		game.director._complete_seal(slot)
	game.ledger.rescued[4] = true
	game.ledger.helped = true
	game.ledger.crossed = true
	game.director.register_escape()
	await _capture("regroup")
	await _finish()


func _finish() -> void:
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
