extends "res://tests/test_inspection_hall.gd"
## Match time, not UI time. Exercise a few different physics step sizes.
var actor: EyesSurvivor
var dial


func _breath() -> void:
	for role in EyesSurvivor.ARCHETYPES:
		for hz: int in [10,30,60,120]:
			cases += 1
			var dt := 1.0/hz
			actor.reset_body(Vector3.ZERO,role,false)
			var full: float = actor.params.stamina
			for i in hz*2:
				actor.take_stride(true,dt)
			_check(absf(actor.stamina-full+36.)<.00001,"two seconds at "+role)
			for i in hz:
				actor.take_stride(false,dt)
			_check(absf(actor.stamina-full+36.)<.00001,"one second without any recovery")
			for i in hz:
				actor.take_stride(false,dt)
			_check(absf(actor.stamina-full+21.)<.00001,"15 recovered")
			actor.take_stride(false,8.)
			_check(actor.stamina==full,"cap at personal maximum")
			actor.take_stride(true,full/18.)
			_check(actor.winded and actor.stamina==0.,"empty bar latches a lock")
			for i in hz*2:
				_check(not actor.take_stride(true,dt),"no stutter when sprint stays held")
			_check(actor.winded and is_equal_approx(actor.stamina,15.),"a held key still allows rest")
			_check(not actor.take_stride(true,1./3.) and not actor.winded,"20 clears lock at the end of the step")
			_check(actor.take_stride(true,dt),"sprint resumes on the next step")
			actor.take_stride(false,.91)
			var before := actor.stamina
			actor.take_stride(false,.24)
			_check(is_equal_approx(actor.stamina,before+2.25),"straddle delay")
			actor.take_stride(true,.001)
			actor.take_stride(false,.999)
			_check(actor.rest_left>0. and actor.stamina<before+2.25,"a short sprint restarts the delay")
			actor.stamina = EyesSurvivor.JUMP_COST
			actor._spend(EyesSurvivor.JUMP_COST)
			_check(actor.winded,"jumping can also empty the reserve")
			actor.restore_stamina()
			_check(not actor.winded and actor.rest_left==0. and actor.stamina==full,"restore and clear the delay")


func _bench() -> void:
	cases += 1
	game.start_match("survivor","Tinker","standard",271126)
	game.director.step(8.)
	game.ui.settings.reduced_motion = false
	actor.global_position = Vector3(0.,0.,16.41)
	actor.respawn_shield = 0.
	await physics_frame
	actor.take_stride(true,6.)
	actor.take_stride(false,1.64)
	Input.action_press("interact")
	game._update_player_objectives(4.4)
	game._update_hud()
	_check(dial.visible and dial.title=="WHEEL" and dial.percent==51,"Tinker effort after integration")
	_check("%" not in game.ui.hint_label.text and not game.ui.cards.panel.visible and not game.ui.objective_detail_panel.visible,"one figure and clear sight")
	_check(game.ui.hint_back.visible and game.ui.hint_back.size.x>150. and game.ui.hint_back.size.x<380.,"backing fits action")
	_check(game.ui.breath_tick.visible and game.ui.breath_tick.position.x==75 and "09 OF 20" in game.ui.breath_label.text,"visible 20 point threshold")
	game.ui.settings.reduced_motion = true
	dial.step(game)
	_check(dial.percent==50 and dial.still,"five percent steps without moving pin")
	game.ui.minimap.show()
	dial.step(game)
	_check(not dial.visible,"map covers the dial")
	game.ui.minimap.hide()
	actor.take_stride(false,1.)
	game._update_hud()
	_check(dial.visible and not game.ui.breath_tick.visible and not game.ui.breath_label.visible,"resume")
	Input.action_release("interact")
	game._update_player_objectives(.01)
	dial.step(game)
	_check(not dial.visible and game.director.relay_progress>.5,"passive balance is not held work")
	game.ui.settings.reduced_motion = false
	actor.health = 60.
	game.kit.bandages = 1
	_check(game.kit._start_dressing(),"dressing")
	game.kit.advance_dressing(.75,true,false)
	dial.step(game)
	_check(dial.visible and dial.percent==25 and dial.title=="DRESS","remaining seconds inverted")
	game.kit.advance_dressing(.05,true,true)
	dial.step(game)
	_check(not dial.visible,"movement hides interrupted work")
	game.director.phase = "escape"
	actor.global_position = EyesArena.EXIT_POSITION
	Input.action_press("interact")
	game._player_work(.75)
	dial.step(game)
	_check(dial.visible and dial.title=="EXIT" and dial.percent==50,"exit time")
	Input.action_release("interact")
	game._player_work(.01)
	dial.step(game)
	_check(not dial.visible,"release at the threshold")
	game._return_to_menu()


func _team() -> void:
	cases += 1
	game.start_match("squad","Runner","standard",271126)
	game.director.step(8.)
	var squad = game.squad_world
	var patient: EyesSurvivor = game.bots[0].actor
	var a := actor.get_instance_id()
	var b := patient.get_instance_id()
	actor.take_stride(true,10.)
	game._update_hud()
	_check(is_equal_approx(game.ui.breath_tick.position.x,15.+300.*20./135.),"Runner's longer bar")
	squad.state.fall(b)
	squad.state.begin_revive(a,b)
	squad.state.advance_revive(a,b,1.5)
	squad.player_rescuing = true
	dial.step(game)
	_check(dial.visible and dial.title=="RESCUE" and dial.percent==25,"own accepted rescue")
	squad.state.cancel_revive(a)
	dial.step(game)
	_check(not dial.visible,"cancelled rescue")
	squad.player_rescuing = false
	squad.state.fall(a)
	var c: int = game.bots[1].actor.get_instance_id()
	squad.state.begin_revive(c,a)
	squad.state.advance_revive(c,a,3.)
	dial.step(game)
	_check(dial.visible and dial.title=="AID" and dial.percent==50,"helper known to downed seat")
	game._return_to_menu()


func _annex() -> void:
	cases += 1
	await _start("illusions")
	var r: Rules = game.hall.rules
	r.interact(1)
	r.step(.44,r._lane(1,r._z()),false,0.,false)
	dial.step(game)
	_check(dial.visible and dial.title=="STAND" and dial.percent==44,"workshop standing still")
	r.step(.10,r._lane(1,r._z()),false,.5,false)
	dial.step(game)
	_check(not dial.visible,"standing interrupted")
	game._return_to_menu()
	await _start("time")
	game.hall.rules._hold = .5
	dial.step(game)
	_check(not dial.visible,"a tool cooldown is not a hold")
	game._return_to_menu()


func _run() -> void:
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.qa_capture = "test-only-no-file"
	game.qa_done = true
	game.set_physics_process(false)
	game.ui.settings.audio = false
	actor = game.player
	actor.set_physics_process(false)
	dial = game.ui.work_dial
	_breath()
	await _bench()
	_team()
	await _annex()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Effort and recovery: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)
