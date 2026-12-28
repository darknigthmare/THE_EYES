extends "res://tests/test_eye_powers.gd"
## Counterfeit impressions exercise both the authority clock and a real floor.
const Reel = preload("res://scripts/echo_reel.gd")


func _clock() -> void:
	var real: Array[int] = [3,0,2,1]
	var reel := Reel.new()
	reel.begin(0.)
	_check(is_equal_approx(reel.duration(),4.25),"ordinary rhythm")
	for i in 4:
		_check(reel.sample(real,.9*i)==Vector2i(real[i],i),"four full strikes")
		_check(reel.sample(real,.9*i+.70)==Vector2i(-1,i),"dark between strikes")
	_check(reel.sample(real,-.05)==Vector2i(-1,-1) and reel.sample(real,NAN)==Vector2i(-1,-1),"no preview")
	reel.plant(3.9,10,3)
	_check(reel.sample(real,3.6)==Vector2i(-1,4),"late placement cannot retract controls")
	reel.begin(5)
	_check(reel.sample(real,1.8)==Vector2i(3,-2),"queued cut between second and third")
	_check(reel.sample(real,2.50)==Vector2i(-1,-2),"same blank interval at a false impression")
	_check(is_equal_approx(reel.duration(),5.15),"one additional beat")
	for i in 4:
		_check(reel.sample(real,.9*(i+int(i>=2)))==Vector2i(real[i],i),"every true sign remains in order")
	reel.begin(6.)
	_check(reel.counterfeit<0 and reel.sample(real,1.8)==Vector2i(2,2),"one intervention per paid cast")
	reel.stop()
	reel.plant(8.,10.,1)
	reel.begin(18.)
	_check(reel.counterfeit<0,"charge expires with the cast")
	reel.plant(18.9,10.,0)
	_check(reel.sample(real,1.8)==Vector2i(0,-2),"in-flight cast before the cut")
	_check(real==[3,0,2,1],"immutable sequence")


func _choose_floor() -> Vector3:
	for socket in [1,0,2,3]:
		game._set_socket(socket,true)
		for offset in [Vector3(2,0,2),Vector3(-2,0,2),Vector3(3,0,-1),Vector3(-2,0,-3),Vector3(0,0,3)]:
			var at: Vector3 = EyesArena.STATIONS.echoes+offset
			_look(at)
			if game.powers.status("witness",at)=="ready" and game.powers.near_register(at):
				return at
	return Vector3.INF


func _run() -> void:
	_clock()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.ui.settings.captions = true
	game.ui.settings.reduced_motion = true
	game.ui.settings.quality = 0
	game.set_physics_process(false)
	game.start_match("survivor","Veil","standard",271126,"first")
	game.player.set_physics_process(false)
	game.director.step(8.0)
	game.player.global_position = EyesArena.STATIONS.echoes+Vector3(.1,.1,1.9)
	await physics_frame
	var at := _choose_floor()
	_check(at.is_finite(),"register accessible from an actual Eye")
	_check(not game.powers.near_register(EyesArena.STATIONS.echoes+Vector3.LEFT*5.1),"bounded placement")
	_check(game.powers.preview("witness",at)=="register","both command panels can preview the additional effect")
	_check(game.powers.issue("witness",at) and game.director.energy==82.,"ordinary paid cast")
	var initial: Array = game.director.echo_sequence.duplicate()
	game._interact_player()
	_check(game.echo_open and game.echo_showing and game.recital.counterfeit>=0,"operator starts a marked attempt")
	game._update_echo(Reel.LEAD+.13)
	_check(game.ui.echo_active==initial[0] and game.arena.workshop.lit==initial[0],"physical key and screen concur")
	game._update_echo(Reel.BEAT)
	_check(game.ui.echo_active==initial[1],"second real demonstration")
	game._update_echo(Reel.BEAT)
	var lit: int = game.ui.echo_active
	_check(lit>=0 and game.ui.echo_stamps[lit].crossed and "Ignore" in game.ui.echo_text.text,"forgery marked without colour")
	_check(game.arena.workshop.lit<0 and game.soundscape.captions.key=="counterfeit","no genuine treadle, caption while muted")
	game._echo_input(initial[0])
	_check(game.director.echo_index==0 and game.director.echo_errors==0,"forgery has no input")
	game._update_echo(Reel.BEAT)
	_check(game.ui.echo_active==initial[2] and not game.ui.echo_stamps[initial[2]].crossed,"third sign restored")
	game._update_echo(Reel.BEAT)
	_check(game.ui.echo_active==initial[3] and game.ui.echo_symbols[0].disabled,"fourth sign fully shown")
	game._update_echo(Reel.BEAT)
	_check(not game.echo_showing and not game.ui.echo_symbols[0].disabled,"operator now accepts input")
	game._echo_input(-1)
	_check(game.director.echo_index==0 and game.player.gaze==0.,"invalid input cannot trigger a penalty")
	game._echo_input(initial[0])
	game._replay_echo()
	_check(game.recital.counterfeit<0 and game.director.echo_index==1,"clean replay keeps accepted prefix")
	game._update_echo(4.26)
	_check(not game.echo_showing and game.director.echo_sequence==initial,"unchanged sequence, original timing")
	for i in range(1,4):
		game.ui.echo_symbols[initial[i]].pressed.emit()
	_check(game.director.seals.echoes and not game.echo_open and not game.ui.echo_panel.visible,"complete and regain control")
	_check(not game.powers.near_register(at),"paid seal immune")
	game.start_match("squad","Runner","standard",271126,"first")
	game.director.step(8.0)
	var first: int = game.bots[0].actor.get_instance_id()
	var second: int = game.bots[1].actor.get_instance_id()
	var reel = game.recital
	reel.plant(game.elapsed,10.,3)
	for tick in 32:
		game.elapsed += .1
		reel.listen(game,first)
		reel.listen(game,second)
	_check(reel.listener==first and reel.heard.slice(0,2)==initial.slice(0,2) and reel.heard[2]<0,"one listener repeats only what was visible")
	game.player.global_position = EyesArena.STATIONS.echoes+Vector3(.1,.1,1.9)
	game._interact_player()
	_check(game.echo_open and reel.listener==0,"human takes precedence")
	for tick in 65:
		game.elapsed += .1
		reel.listen(game,first)
	_check(game.director.echo_index==0 and reel.listener==0,"bots cannot answer during a human attempt")
	game._close_echo()
	for tick in 15:
		game.elapsed += .1
		reel.listen(game,first)
	game.elapsed += .6
	reel.listen(game,second)
	_check(reel.listener==second and reel.heard==[-1,-1,-1,-1],"replacement listens from scratch")
	for tick in 94:
		game.elapsed += .1
		reel.listen(game,second)
	_check(game.director.seals.echoes and reel.listener==0,"replacement completes the demonstration and enters the four keys")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Echoes: %d checks, %d failures"%[checks,failures])
	quit(1 if failures>0 else 0)
