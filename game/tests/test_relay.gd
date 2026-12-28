extends "res://tests/test_direct_authority.gd"
## Real station controls, line of sight, interruptions and private projection.
const Levers = preload("res://scripts/relay_controls.gd")
const PUMP := Vector3(0,0,14)


func _near(got: float, expected: float, message: String) -> void:
	_check(absf(got-expected)<.0001,message+" (%f)"%got)


func _clutch() -> void:
	cases += 1
	var d := TrialDirector.new()
	d.configure("survivor","standard",32,1,"first")
	_check(not d.pull(0) and not d.pull(1),"no action in preparation")
	d.step(8.)
	_check(not d.pull(-1) and not d.pull(2),"registered levers only")
	d.charge_relay(6.,true)
	_check(d.can_rewind() and d.pull(0) and not d.pull(0),"one left pull until reset")
	_check(d.retained() and not d.fit_brace() and d.rewind_relay()==0.,"clutch and field brace do not stack")
	d.charge_relay(2.,false)
	_near(d.relay_progress,.5,"no decay under the clutch")
	d.step(6.)
	_check(not d.retained() and d.can_rewind() and not d.pull(0),"the exposed twelve second interval")
	_near(d.rewind_relay(),2.,"rewind still stops at the detent")
	d.charge_relay(2.,true)
	d.step(12.)
	_check(d.fit_brace() and not d.pull(0) and d.pull(1),"independent shade and portable brace")
	d.step(8.)
	_check(d.pull(0) and not d.pull(1),"independent resets")
	d.charge_relay(6.,true)
	_check(d.seals.relay and d.levers==Vector2.ZERO and not d.pull(0),"seal releases both handles")
	d.configure("survivor","standard",32,1,"second")
	d.step(8.)
	_check(not d.pull(0) and not d.pull(1),"the clock room cannot operate a hidden machine")
	_check(d.configure_practice("relay",32) and d.pull(1) and d.pull(0),"sequential in practice")
	d.step(4.)
	_near(d.lever_time(1),3.5,"practice clock")
	d.step(20.)
	_check(d.levers==Vector2.ZERO and d.pull(1),"timer can cross zero in one step")


func _geometry() -> void:
	cases += 1
	game.start_match("survivor","Keeper","standard",271126,"first")
	var d: TrialDirector = game.director
	var actor: EyesSurvivor = game.player
	var assembly = game.arena.workshop.levers
	actor.set_physics_process(false)
	d.step(8.)
	actor.global_position = PUMP+Vector3(-1.75,.05,1.)
	actor.respawn_shield = 0.
	await physics_frame
	_check(Levers.lever_at(game,actor)==0,"real left bearing")
	game._update_player_objectives(.01)
	_check("Lock loose" in game.active_hint,"clutch prompt")
	paused = true
	game._interact_player()
	_check(d.levers==Vector2.ZERO,"pause cannot trip a latch")
	paused = false
	Input.action_press("interact")
	game._interact_player()
	game._update_player_objectives(.5)
	_check(d.lever_time(0)==6. and d.relay_progress==0.,"a pull is never wheel work")
	Input.action_release("interact")
	actor.global_position = PUMP+Vector3(1.76,.05,.97)
	var barrier: Node3D = game.arena.box(PUMP+Vector3(1.4,1.3,.683),Vector3(.32,2.6,.41),game.arena.mats.iron,true)
	await physics_frame
	_check(Levers.lever_at(game,actor)<0,"a barrier obstructs the hinge")
	game._interact_player()
	_check(d.lever_time(1)==0.,"no shade through solid cover")
	barrier.queue_free()
	await process_frame
	await physics_frame
	_check(Levers.lever_at(game,actor)==1,"real right bearing")
	var target := PUMP+Vector3(0,1.54,2.21)
	var eyes := EyesArena.SOCKETS
	var before := []
	for eye in eyes:
		before.append(game.has_sight(eye,target))
	_check(before[2],"exposed from south")
	game._interact_player()
	_check(d.lever_time(1)==7.5,"right handle")
	d.step(.275)
	assembly.read(d,false)
	await physics_frame
	_near(assembly.length,2.25,"halfway travel")
	_check(assembly.curtain.multimesh.visible_instance_count==10 and assembly.roof.collision_layer==1,"one solid half blind")
	_near(assembly.box.size.z,assembly.length,"occlusion matches visible area")
	d.step(.34)
	assembly.read(d,true)
	await physics_frame
	_check(assembly.curtain.multimesh.visible_instance_count==20,"all twenty slats on one surface")
	for i in 4:
		var clear: bool = game.has_sight(eyes[i],target)
		_check(clear==(before[i] and i!=2),"shade sight ray "+str(i))
	_check(game.has_sight(PUMP+Vector3(0,3.54,.12),PUMP+Vector3(0,3.54,4.4)),"no invisible wall below the shade")
	actor.global_position = PUMP+Vector3(0,.05,2.1)
	Input.action_press("interact")
	_check(game._update_player_objectives(.7)>0.,"centre still operates")
	game._update_hud()
	_near(game.arena.relay_wheel.rotation.z,1.4,"absolute rotation")
	var locked := d.relay_progress
	_check(actor.damage(1.) and game._update_player_objectives(.3)==0.,"damage releases grip")
	actor.wheel_break = 0.
	_check(game._update_player_objectives(.3)==0. and d.relay_progress==locked,"no automatic reattach")
	Input.action_release("interact")
	game._update_player_objectives(.1)
	Input.action_press("interact")
	_check(game._update_player_objectives(.1)>0.,"deliberate re-grip")
	actor.global_position += Vector3.BACK*2
	_check(game._update_player_objectives(.1)==0.,"out of range")
	Input.action_release("interact")
	d.step(7.)
	assembly.read(d,false)
	await physics_frame
	_check(assembly.roof.collision_layer==0 and not assembly.curtain.visible and game.has_sight(eyes[2],target),"no stale cover")
	var prior := d.relay_progress
	d.rewind_relay()
	game._update_hud()
	_check(d.relay_progress<prior and is_zero_approx(game.arena.relay_wheel.rotation.z),"the wheel itself rewinds")
	d.step(16.)
	d.pull(1)
	d.step(.68)
	assembly.read(d,false)
	game.start_match("survivor","Keeper","standard",271126,"third")
	_check(assembly.roof.collision_layer==0 and not assembly.housing.is_visible_in_tree(),"new contract clears the collision and the casting")


func _team() -> void:
	cases += 1
	game.start_match("squad","Keeper","standard",271126,"first")
	game.director.step(8.)
	game._set_socket(2,true)
	for actor in game.actors:
		actor.set_physics_process(false)
	var data: Dictionary = game.bots[2]
	var ally: EyesSurvivor = data.actor
	game.player.global_position = PUMP+Vector3(0,.1,2.1)
	ally.global_position = PUMP+Vector3(1.7,.1,1.88)
	await physics_frame
	game.player_seen = true
	game._choose_bot_goal(data,2)
	_check(data.task=="lever" and data.get("lever")==1,"spare operator draws the screen under a visible southern gaze")
	game.bots[1].actor.global_position = ally.global_position
	_check(not Levers.support(game,game.bots[1]),"no duplicate assignment")
	ally.global_position = data.target+Vector3.UP*.1
	game._update_bots(.016,false)
	_check(game.director.lever_time(1)>0.,"helper operates the real handle")
	game.director.charge_relay(5.3,true)
	game.traps[2].kind = "rewind"
	game.traps[2].state = "warning"
	game._choose_bot_goal(data,2)
	_check(data.task=="lever" and data.get("lever")==0,"visible reversal warning takes priority")
	ally.global_position = data.target+Vector3.UP*.1
	game._update_bots(.016,false)
	_check(game.director.retained() and game.director.rewind_relay()==0.,"ally trips the anti-reverse dog")


func _remote() -> void:
	cases += 1
	await _authority()
	var d: TrialDirector = game.director
	d.step(30.)
	_advance(1.)
	for i in 2:
		body.global_position = Levers.centre(i)+Vector3((2*i-1)*.86,.05,.64)
		_check(_send(BODY,"use")==Referee.SUCCESS,"the guest uses the same side lever "+str(i))
		_check(not referee.leases.has(1) and d.lever_time(i)>0.,"single command without a wheel lease")
		_check(_send(BODY,"use")!=Referee.SUCCESS,"cannot repeat before reset")
		_check(views.for_peer(BODY).levers==d.levers and views.for_peer(EYE).levers==d.levers,"both roles know the same shade")
		_advance(.5)
	body.global_position = PUMP+Vector3(0,.1,2.)
	_check(_send(BODY,"use")==Referee.SUCCESS and referee.leases.has(1),"centre still grants a lease")
	body.global_position = Levers.centre(0)+Vector3(-.72,.1,.34)
	_pulse(.2,false)
	_check(not referee.leases.has(1) and d.relay_progress==0.,"a continuous hold cannot slip onto the left lead")


func _run() -> void:
	_clutch()
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.set_physics_process(false)
	await _geometry()
	await _team()
	await _remote()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Relay: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)
