extends SceneTree
## Recovery is a physical transaction. Progress is interrupted cleanly,
## movement cannot bypass a sealed landing and re-entry must be safe.

const Lobby = preload("res://scripts/observance_rules.gd")
var checks := 0
var failures := 0
var game
var actor: EyesSurvivor


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.set_physics_process(false)
	actor = game.player
	await _rescue()
	for i in 3:
		await _solo(i)
	game._return_to_menu()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Recovery: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)


func _rescue() -> void:
	_check(game.start_observance(Lobby.preset("classic",13),"Keeper",false)=="","start six-person rescue")
	game.director.step(25.1)
	var rescue = game.squad_world
	rescue.state.set_live(true)
	actor.respawn_shield = 0.0
	actor.ability_left = 4.0
	actor.mask_left = 4.0
	game.marked_until[actor.get_instance_id()] = 5.0
	game._hurt(actor,101.0,"test")
	_check(actor.downed and actor.can_crawl and actor.health==0,"collapse with crawl enabled")
	_check(actor.mask_left==0 and actor.ability_left==0 and game.marked_until.is_empty(),"temporary effects released")
	var before := actor.global_position
	Input.action_press("move_back")
	Input.action_press("sprint")
	Input.action_press("jump")
	for i in 34:
		await physics_frame
	var travel := actor.global_position-before
	_check(travel.z>0.32 and travel.z<0.58 and absf(travel.y)<0.12,"restricted ground movement")
	var helper: EyesSurvivor = game.bots[0].actor
	helper.global_position = actor.global_position+Vector3.RIGHT
	helper.velocity = Vector3.ZERO
	helper.move_target = helper.global_position
	_check(not rescue._hold_rescue(helper,actor,1.0),"moving subject must stop")
	Input.action_release("jump")
	Input.action_release("sprint")
	Input.action_release("move_back")
	await physics_frame
	await physics_frame
	game.gloves.step(actor,0.2,false,false,false)
	_check(game.gloves.visible and game.gloves.display_pose=="crawl","low hands")
	var roof = game.arena.box(actor.global_position+Vector3.UP*1.1,Vector3(0.7,0.08,0.7),game.arena.mats.iron,true)
	await physics_frame
	_check(not actor.can_stand(actor.global_position) and not rescue._hold_rescue(helper,actor,1.),"low ceiling blocks rescue")
	roof.queue_free()
	await physics_frame
	await physics_frame
	_check(rescue._hold_rescue(helper,actor,1.) and actor.under_care and helper.aiding,"rescue binds gestures")
	helper.rig.pose(helper,0.25)
	_check(helper.rig.care>0.94 and helper.rig.duck>0.94,"rescuer kneels")
	rescue.interrupt_actor(helper)
	_check(not actor.under_care and not helper.aiding,"release gestures on hit")
	_check(not rescue._hold_rescue(helper,actor,1.),"interrupted rescuer cannot resume immediately")
	rescue.step(0.5)
	_check(rescue._hold_rescue(helper,actor,5.9) and actor.downed,"fresh hold after loss of progress")
	_check(rescue._hold_rescue(helper,actor,0.11) and not actor.downed and not helper.aiding,"full rescue")
	_check(actor.health==35 and actor.respawn_shield==5 and actor.rescued_left>0,"safe rise")
	game.gloves.step(actor,0.2,false,false,false)
	_check(game.gloves.display_pose=="rise","rise hands")
	game._return_to_menu()
	await process_frame


func _solo(i: int) -> void:
	var rules := Lobby.preset("custom",123+i)
	rules.count = 1
	rules.recovery = "punishment"
	rules.contract = "carnival" if i==2 else "first"
	_check(game.start_observance(rules,"Runner",false)=="","solo preset")
	_check(not actor.can_crawl,"crawl cleared")
	await physics_frame
	game.director.step(25.1)
	var spawn: Vector3 = game.hall.to_global(TrialSet.Annex.SPAWN) if game.hall!=null else EyesArena.SPAWN
	actor.respawn_shield = 0.0
	actor.ability_left = 4
	game._hurt(actor,101.0,"test")
	var room = game.recovery_room
	_check(game.punishment and room.kind==i,"exercise selected %d"%i)
	game._update_punishment(0.1)
	var time: float = game.punishment_left
	game._punishment_input()
	_check(game.punishment_hits==0 and is_equal_approx(game.punishment_left,time-2.0),"miss penalty %d"%i)
	_check(game.active_hint.contains(room.NAMES[i]),"readable instructions")
	game._update_hud()
	_check(game.ui.gaze_label.text == room.NAMES[i] and game.ui.controls_label.text.contains("Confirm"),"exercise HUD matches %d"%i)
	var obstacle: Node3D
	if i==1:
		obstacle = game.arena.box(spawn+Vector3.UP*0.52,Vector3(0.8,1.04,0.8),game.arena.mats.iron,true)
	if i==2:
		game.trap_points = game.trap_points.duplicate()
		game.trap_points[0] = spawn
		game.traps[0].state = "warning"
	for j in 3:
		if i==0:
			game._update_punishment(1.34)
		else:
			var point: Vector3 = room.marks[room.sequence[j]]
			if i==2:
				point += Vector3.BACK*0.96
			actor.global_position = point+Vector3.UP*0.18
			actor.velocity = Vector3.ZERO
			for tick in 15:
				await physics_frame
			game._update_punishment(0.25)
		game._punishment_input()
		_check(game.punishment_hits==j+1,"step %d exercise %d"%[j,i])
	_check(not game.punishment and game.recovery_room==null and game.punishment_room==null,"physical chamber released")
	_check(actor.health==50 and actor.respawn_shield>4.9 and actor.ability_left==0 and actor.velocity==Vector3.ZERO,"clean return state")
	_check(actor.can_stand(actor.global_position,true),"clear headroom")
	if i==0:
		_check(actor.global_position.distance_to(spawn)<0.1,"primary anchor when safe")
	elif i==1:
		_check(actor.global_position.distance_to(spawn)>1.5,"occupied anchor bypassed")
		obstacle.queue_free()
	else:
		_check(actor.global_position.distance_to(spawn)>3.4,"active hazard avoided")
	game._hurt(actor,101.0,"test")
	_check(not actor.eliminated and actor.health==50,"return protection")
	actor.invulnerability = 0
	actor.respawn_shield = 0
	game._hurt(actor,101.0,"test")
	_check(actor.eliminated and not game.punishment,"one chance only")
	game._return_to_menu()
	await process_frame
