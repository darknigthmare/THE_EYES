extends "res://tests/test_inspection_hall.gd"
## Director and physical room invariants. End-to-end play lives in test_inspection_contract.


func _run() -> void:
	_selection()
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture"
	game.qa_done = true
	game.ui.settings.audio = false
	game.set_physics_process(false)
	await _powers()
	await _delegation()
	await _recognition()
	game.start_practice("labyrinth","Keeper",42)
	game._update_hud()
	_check(game.ui.map_cover.size() == 8 and game.ui.map_plates.is_empty(),"practice shows six piers and both solid shutters without live plates")
	game._return_to_menu()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Inspection state: %d cases, %d assertions, %d failures" % [cases,assertions,failures])
	quit(1 if failures else 0)


func _selection() -> void:
	cases += 1
	for i in Rules.IDS.size():
		var director := TrialDirector.new()
		director.configure("survivor","story",i+1,1,"inspection")
		var other := TrialSet.new()
		other.configure(i+1,"inspection")
		var draw := other.slot_trials.values()
		_check(other.slot_trials == director.trial_set.slot_trials and draw[0] == Rules.IDS[i],"repeatable starting trial")
		_check(draw.size() == 3 and draw.all(func(id): return id in Rules.IDS and draw.count(id) == 1),"three different trials")
		_check(director.annex.trial_id == draw[0] and not director.is_practice(),"competitive authority")
		director.annex.completed = true
		director.settle_annex()
		director.register_escape()
		_check(director.phase == "preparation" and not true in director.seals.values(),"no seals or escape during grace")
		director.step(8.0)
		director.step(director.time_left)
		director.settle_annex()
		_check(director.winner == "eye" and not true in director.seals.values(),"timeout rejects late completion")


func _powers() -> void:
	cases += 1
	game.start_match("eye","Keeper","story",2,"inspection")
	await physics_frame
	await physics_frame
	var match_room = game.inspection
	var director: TrialDirector = game.director
	var bot: EyesSurvivor = match_room.operator
	_check(not game._activate_trap(6) and not game._mark(bot),"preparation excludes powers")
	director.step(8.0)
	_check(game._mark(bot) and not game._mark(bot),"sight and mark cooldown")
	_check(game._activate_trap(6) and game.traps[6].state == "warning","arm the southern plate")
	_check(not game._summon(Vector3.ZERO),"cannot summon in dormant arena")
	_check(game._summon(game.hall.to_global(Vector3(0,0,6))),"summon on visible inspection floor")
	_check(game._set_socket(1) and not game._set_socket(2),"blink and cooldown")
	_check(is_equal_approx(director.energy,2.0) and game.eye_camera.position.distance_to(game.socket_points[1]) < 3.0,"powers paid and camera transferred")
	bot.eliminated = true
	match_room.step(0.01)
	_check(match_room.operator != bot and not game.hall._admitted(bot),"elimination forces replacement")
	game._update_hud()
	_check(game.ui.map_cover.size()==12 and game.ui.map_plates.size()==8,"six partitions, six loom beds and eight plates mapped")
	for rect: Rect2 in game.hall.works.planted:
		_check(game.ui.map_cover.has(rect),"map agrees with loom footprint")
	var before := director.time_left
	director.annex.completed = true
	director.settle_annex()
	director.settle_annex()
	match_room.step(0.01)
	_check(director.seals.values().count(true) == 1 and game.hall.rules == director.annex,"repeated settlement advances exactly once")
	_check(game.shadows.is_empty() and game.traps[6].state == "idle","clear stale hazards")
	_check(director.time_left == before and director.energy == 2.0 and director.cooldowns.blink > 0.0 and bot.eliminated,"carry costs across layouts")
	match_room.open_exit()
	_check(not game.hall.occupies_floor(match_room.exit_point),"exit marker is an open gate")


func _delegation() -> void:
	cases += 1
	game.start_match("squad","Keeper","story",3,"inspection")
	await physics_frame
	game.director.step(8.0)
	var team: EyesSquadWorld = game.squad_world
	var room = game.inspection
	var hall = game.hall
	_check(hall._admitted(game.player),"leader starts in control")
	paused = true
	_check(not hall._admitted(game.player),"pause locks interaction")
	paused = false
	team.set_order("work")
	room.step(0.01)
	_check(room.operator.is_bot and hall._admitted(room.operator) and not hall._admitted(game.player),"only delegated actor can work")
	team.set_order("follow")
	room.step(0.01)
	_check(hall._admitted(game.player),"follow returns control")
	team.set_order("hold")
	game.player.downed = true
	room.step(0.01)
	_check(room.operator.is_bot and game.bots[0].task == "operate","a replacement leaves hold to operate")
	_check(game.bots[1].task == "hold","other allies stay on hold")


func _recognition() -> void:
	cases += 1
	game.start_match("survivor","Keeper","ruthless",Rules.IDS.find("masks")+1,"inspection")
	var a: EyesSurvivor = game.player
	a.set_physics_process(false)
	game.director.step(8.0)
	game._set_socket(2,true)
	a.respawn_shield = 0.
	await physics_frame
	_place(Vector3(0,0,6.))
	_check(game.hall.rules.trial_id=="masks" and game.inspection.operator==a and game.eye_sees(a.target_point()),"exposed operator")
	game._update_gaze(.5)
	var base := a.gaze
	_check(base>0.,"unprotected gain")
	game.hall.interact(a)
	game._update_gaze(.5)
	_check(game.hall.rules.wearing(1) and game.player_seen and is_equal_approx(a.gaze,base*(1.+Rules.HOLLOW_GAIN)),"partial recognition, visible under mask")
	var before := a.gaze
	game.hall.rules.hand_over()
	game._update_gaze(.5)
	_check(is_equal_approx(a.gaze-before,base),"hand over returns face to cradle")
