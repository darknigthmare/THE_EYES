extends "res://tests/test_inspection_hall.gd"
## No writes to the player's settings, records or notebook.


func _run() -> void:
	var path := "user://qa_settings_%d.cfg" % OS.get_process_id()
	var initial_limit := Engine.max_fps
	game = MAIN_SCENE.instantiate()
	game.settings_path = path
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture"
	game.qa_done = true
	game.mute_requested = true
	game.set_physics_process(false)
	game.start_match("eye","Keeper","standard",1,"carnival")
	game.director.step(8.0)
	_check(not game.menu_camera.get_cull_mask_value(2) and game.eye_camera.get_cull_mask_value(2),"in-world signs hidden only on title")
	var ui: EyesInterface = game.ui
	var view: Viewport = game.get_viewport()
	var beams := get_nodes_in_group("LightColumns")
	var lamps := get_nodes_in_group("ShadowLamp")
	var controls := ui.setting_controls
	cases += 1
	_check(ui.controls_label.get_combined_minimum_size().x <= ui.controls_label.size.x,"Eye controls fit in one line")
	_check(ui.controls_label.get_rect().end.y <= EyesInterface.DESIGN_SIZE.y and not ui.hunt_panel.get_rect().intersects(ui.controls_label.get_rect()),"controls stay clear of danger timer and window edge")
	_check(controls.size() == ui.settings.size(),"every setting has a control")
	_check(not controls.motion_blur.button_pressed and not game.picture.shutter.enabled,"camera blur is opt-in")
	_check(not controls.motion_blur.get_rect().intersects(controls.dynamic_lights.get_rect()),"both lighting choices fit")
	var forward := RenderingServer.get_current_rendering_method()=="forward_plus"
	_check(ui.settings.quality==2 and view.msaa_3d==(Viewport.MSAA_DISABLED if forward else Viewport.MSAA_2X),"high is default")
	_check((view.screen_space_aa==Viewport.SCREEN_SPACE_AA_SMAA)==forward,"High uses SMAA on Forward+")
	_check(not beams.is_empty() and lamps.size() == 1 and lamps[0].shadow_enabled,"room has shafts and a shadow caster")
	_check(game.picture.fixtures.size() > 5 and game.picture.lights.size() == 3,"practicals and bounded spill lights")
	_check(game.arena.environment.tonemap_mode == Environment.TONE_MAPPER_ACES,"ACES enabled")
	for control in controls.values():
		var parent: Control = control.get_parent()
		_check(Rect2(Vector2.ZERO,parent.size).encloses(control.get_rect()),control.name+" fits")
	cases += 1
	game._pause()
	controls.quality.item_selected.emit(0)
	_check(is_equal_approx(view.scaling_3d_scale,0.67) and controls.scale_3d.value == 67.0,"low selects 67 percent")
	_check(view.msaa_3d == Viewport.MSAA_DISABLED and view.screen_space_aa==Viewport.SCREEN_SPACE_AA_DISABLED and not game.arena.moon.shadow_enabled,"low cuts two major passes")
	_check(not beams[0].visible and not lamps[0].shadow_enabled and game.actors[0].detail_bias > 2.0,"low affects beams, local shadows and meshes")
	_check(game.arena.environment.fog_enabled and game.arena.environment.tonemap_mode == Environment.TONE_MAPPER_ACES,"low retains mood")
	controls.quality.item_selected.emit(3)
	_check(is_equal_approx(view.scaling_3d_scale,1.0) and view.msaa_3d == Viewport.MSAA_4X,"ultra selects native and 4x")
	_check(beams[0].visible and lamps[0].shadow_enabled and game.arena.moon.shadow_enabled,"shadows and beams restored")
	controls.quality.item_selected.emit(1)
	_check(is_equal_approx(view.scaling_3d_scale,0.83) and game.arena.moon.shadow_enabled,"balanced keeps moon shadows")
	controls.scale_3d.value = 76.0
	controls.mix.item_selected.emit(1)
	controls.effects.value = 82.0
	controls.ambience.value = 47.0
	controls.stats.button_pressed = true
	controls.motion_blur.button_pressed = true
	_check(game.picture.shutter.enabled,"blur toggled")
	controls.fov.value = 73.0
	controls.cap.item_selected.emit(2)
	_check(Engine.max_fps == 60 and is_equal_approx(view.scaling_3d_scale,0.76),"custom cap and resolution")
	_check(game.soundscape.profile == EyesSoundscape.HEADPHONES and not game.soundscape.enabled,"headphones respect mute")
	_check(is_equal_approx(game.player.camera.fov,73.0) and is_equal_approx(game.eye_camera.fov,85.0),"FOV does not alter Eye coverage")
	var saved := ui.settings.duplicate()
	ui.settings.scale_3d = 100.0
	ui.settings.mix = 2
	ui.settings.stats = false
	ui.settings.motion_blur = false
	game._load_settings()
	_check(ui.settings == saved and controls.mix.selected == 1 and controls.stats.button_pressed,"local settings round-trip")
	controls.cap.item_selected.emit(0)
	_check(Engine.max_fps == initial_limit,"restore the launch frame limit")
	game._resume()
	await process_frame
	_check(ui.stats_label.visible and "76%" in ui.stats_label.text,"visible stats")
	cases += 1
	game.traps[0].state = "warning"
	game.picture.step(game)
	var first: OmniLight3D = game.picture.lights[0]
	_check(first.visible and first.global_position.is_equal_approx(game.trap_points[0]+Vector3.UP*0.65),"plate spill follows the active map")
	controls.dynamic_lights.button_pressed = false
	_check(not first.visible and game.traps[0].state == "warning","disabling the light keeps the warning")
	controls.dynamic_lights.button_pressed = true
	controls.reduced_motion.button_pressed = true
	_check(controls.motion_blur.disabled and not game.picture.shutter.enabled,"reduced motion takes precedence")
	game.elapsed = 9.7
	game.picture.step(game)
	_check(first.visible and game.picture.failed_lamp == null,"reduced motion keeps cues steady")
	controls.reduced_motion.button_pressed = false
	_check(not controls.motion_blur.disabled and game.picture.shutter.enabled,"restore requested exposure")
	controls.motion_blur.button_pressed = false
	var lamp: OmniLight3D = game.picture.fixtures[0]
	var normal := lamp.light_energy
	game.eye_camera.global_position = lamp.global_position+Vector3.BACK*4.5
	game.eye_camera.look_at(lamp.global_position)
	game.picture.step(game)
	_check(game.picture.failed_lamp == lamp and lamp.light_energy < normal,"one nearby fixture dims")
	game.elapsed = 11.6
	game.picture.step(game)
	_check(is_equal_approx(lamp.light_energy,normal),"fixture returns to authored energy")
	game._return_to_menu()
	_check(not first.visible and game.picture.fixtures.is_empty(),"no stale light after leaving the room")
	game.start_match("survivor","Veil","story",1)
	var fixtures: Array = game.picture.fixtures
	_check(game.picture.lights[0] == first and fixtures.size() == 4 and fixtures.all(game.arena.is_ancestor_of),"reuse lights and rebuild only this room's references")
	_check(game.arena.get_node("LiftLamp") in fixtures and fixtures.filter(func(lamp): return lamp.is_in_group("BenchKey")).size()==3,"three bench keys plus the lift service lamp")
	cases += 1
	var config := ConfigFile.new()
	config.set_value("accessibility","sensitivity",0.7)
	config.set_value("accessibility","invert_y",true)
	config.save(path)
	game._load_settings()
	_check(is_equal_approx(game.player.mouse_sensitivity,0.7*0.0022) and game.player.invert_y,"read old keys")
	config.set_value("accessibility","cap",-9)
	config.set_value("accessibility","quality",95)
	config.set_value("accessibility","mix",-2)
	config.set_value("accessibility","scale_3d",12.0)
	config.set_value("accessibility","fov","bad")
	config.set_value("accessibility","ambience",-1.0)
	config.set_value("accessibility","effects",1000.0)
	config.save(path)
	game._load_settings()
	_check(ui.settings.cap == 0 and ui.settings.quality == 3 and ui.settings.mix == 0,"bound damaged enum values")
	_check(ui.settings.scale_3d == 60.0 and ui.settings.fov == 73.0,"reject type error and bound resolution")
	_check(ui.settings.effects == 100.0 and ui.settings.ambience == 0.0,"bound mix levels")
	_test_small_hud(ui)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Settings: %d cases, %d assertions, %d failures" % [cases,assertions,failures])
	quit(1 if failures or cases != 5 else 0)

func _test_small_hud(ui: EyesInterface) -> void:
	cases += 1
	# 1152 × 720 and 1280 × 720 share the same canvas scale. Check the
	# authored rectangles, since a Label can expand silently past its box.
	ui._fit_hud_readouts(0.8)
	_check(ui.controls_label.get_theme_font_size("font_size") == 16,"larger controls at 720p")
	ui.set_squad_enabled(true)
	for state in ["alive","downed","eliminated"]:
		var member := {"archetype":"Tinker","task":"light_pickup","health":100,"state":state}
		ui.update_squad({"leader_state":state,"members":[member]})
		_check_control_row(ui.controls_label,state)
		_check(ui.squad_status_label.get_combined_minimum_size().x <= 306,state+" squad status fits")
		var detail: Label = ui.squad_rows[0].detail
		_check(detail.get_line_count() == detail.get_visible_line_count(),state+" squad detail is visible")
	ui.show_game(true)
	_check_control_row(ui.controls_label,"Eye")
	for trial in ["echoes","glass"]:
		_check(game.start_practice(trial,"Keeper",1),"load "+trial+" in Workshop")
		_check_control_row(ui.controls_label,trial)
		_check(("SPACE" in ui.controls_label.text) == (trial == "glass"),"right key guide for "+trial)
	ui.show_game(false)
	for entry in EyesInterface.WorkshopState.catalogue():
		ui.set_trial_names({"silent":entry.trial_id},"inspection")
		var field: Label = ui.seal_labels.silent
		_check(field.get_combined_minimum_size().x <= 230 and field.get_rect().end.x <= ui.seal_status.silent.position.x,entry.trial_id+" leaves room for seal progress")
	ui.seal_status.silent.text = "BROKEN"
	_check(ui.seal_status.silent.get_combined_minimum_size().x <= 48,"seal state fits")
	ui._fit_hud_readouts(1.2)
	_check(ui.controls_label.get_theme_font_size("font_size") == 12 and ui.eye_label.get_theme_font_size("font_size") == 10,"1080p restores the original scale")
	ui._fit_hud_readouts(0.8)
	_check(ui.controls_label.get_theme_font_size("font_size") == 16,"resizing never accumulates scale")


func _check_control_row(field: Label, mode: String) -> void:
	var line := field.get_combined_minimum_size()
	_check(line.x <= 1368 and line.y <= 28 and field.get_line_count() == 1,mode+" controls fit one row")
