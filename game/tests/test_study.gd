extends "res://tests/test_controls.gd"
## Optional teaching aids must not operate an apparatus, expose a hidden
## person, change the cost of a command or leak into a published match.

var tools


func _exercises() -> void:
	for id in PracticeState.TRIAL_IDS:
		cases += 1
		_check(game.start_practice(id,"Runner",271126),"admit "+id)
		game.player.set_physics_process(false)
		await physics_frame
		await physics_frame
		_check(not tools.enabled and not tools.panel.visible,id+" defaults off")
		_tap(_key(KEY_O))
		_check(tools.enabled and tools.panel.visible and not tools.state.is_empty(),id+" desktop toggle")
		_check(tools.marks.get_child_count()<=24 and tools.marks.get_child_count()==tools.state.rings.size(),id+" bounded pool")
		if game.hall!=null:
			game.player.global_position = game.hall.to_global(game.hall.points[0].position+Vector3.BACK*0.9)
			tools.step(game,0.2)
			_check(tools.state.inside==(game.hall._nearest(game.player)>=0),id+" shares real range and sight")
		elif id=="light":
			game.player.global_position = EyesThirdApparatus.BASE_REFUGE+Vector3.BACK*1.6
			tools.step(game,0.2)
			_check(tools.state.refuge and tools.state.refuge==game.trial_world.third.in_refuge(game.player),"refuge footprint")
		elif id=="relay":
			for distance in [3.1,2.95]:
				game.player.global_position = EyesArena.STATIONS.relay+Vector3.BACK*distance
				tools.step(game,0.2)
				_check(tools.state.inside==(distance<3.0),"relay limit")
		_check(game.director.seals.values().count(true)==0 and not game.director.practice.completed,id+" no outcome changed")
		for ring in tools.rings:
			_check(not ring is CollisionObject3D and not ring.material_override.no_depth_test,id+" no collision or wall bleed")
		_tap(_key(KEY_ESCAPE))
		_check(paused,"exercise pause")
		_tap(_key(KEY_O))
		_check(tools.enabled,"modal protects toggle")
		_tap(_key(KEY_ESCAPE))
		_tap(_button(JOY_BUTTON_RIGHT_STICK))
		var menu = game.ui.shortcuts
		_check(paused and menu.ids.has("study"),"pad entry")
		menu._choose(menu.ids.find("study"))
		_check(not paused and not tools.enabled and not tools.panel.visible,"quick action closes overlay")
		game._return_to_menu()
		await process_frame
		_check(tools.rings.is_empty() and not is_instance_valid(tools.marks),"instrument teardown")


func _lessons() -> void:
	for index in range(1,5):
		cases += 1
		game.start_observance(Ruleset.preset("training",34,index),"Runner",false)
		await physics_frame
		await physics_frame
		game.director.step(game.director.grace_left)
		var lesson = game.lesson
		var point: Vector3 = lesson.witness.target_point()
		lesson._look(point)
		var before: float = game.director.energy
		_tap(_key(KEY_O))
		_check(tools.enabled and tools.state.has("from") and tools.state.has("to"),"Eye trace active")
		if index<3:
			_check(tools.state.label=="Solid cover" and tools.state.from.distance_to(tools.state.to)<tools.state.from.distance_to(point),"occluded target hidden in lesson "+str(index))
			_check(not game.eye_sees(point) and not lesson.refused,"range preview cannot complete a denial")
			game._set_socket(2,true)
			lesson._look(point)
			tools.step(game,0.2)
			_check(tools.state.label=="Visible survivor" and tools.state.to.is_equal_approx(point),"legal socket acquires exposed witness")
		if index==3:
			_check("Wait" in tools.readout.text,"energy readiness")
		if index==4:
			game._set_socket(0,true)
			lesson._look(game.trap_points[lesson.goal_plate]+Vector3.UP*0.18)
			tools.step(game,0.2)
			_check(tools.state.label=="Visible plate" and "25 energy" in tools.readout.text,"plate cost and trace")
		_check(before==game.director.energy and not lesson.passed,"preview is read-only")
		game._return_to_menu()
		await process_frame
		_check(not tools.enabled and not tools.panel.visible,"lesson resets")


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
	tools = game.ui.study
	await _exercises()
	await _lessons()
	for mode in ["eye","survivor","squad"]:
		cases += 1
		game.start_match(mode,"Runner","standard",271126)
		game.director.step(8.0)
		_tap(_key(KEY_O))
		_check(not tools.enabled and not tools.panel.visible and not tools.toggle(game),"practice only "+mode)
		game._return_to_menu()
	paused = false
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	_clear_files()
	print("Study aids: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)
