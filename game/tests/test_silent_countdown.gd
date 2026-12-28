extends "res://tests/test_world.gd"
## Verify the production clock at the world boundary, including the
## nonverbal HUD, actual progression and authority-owned object states.
const Clock = preload("res://scripts/whisper_clock.gd")
const Route = preload("res://scripts/whisper_route.gd")
const Room = preload("res://scripts/direct/room.gd")
const LOCATION := Vector3(-23.09,0.07,-5.22)
var dial: Clock


func _cadence() -> void:
	for role in EyesSurvivor.ARCHETYPES:
		cases += 1
		var clock := Clock.new()
		clock.remaining = Clock.CYCLE
		var stats: Dictionary = EyesSurvivor.ARCHETYPES[role]
		var struck := false
		for i in 40:
			clock.footstep(0,stats.noise*0.42)
			if clock.advance(2./stats.speed)!=Clock.NONE:
				struck = true
		_check(not struck and clock.strain[0]<0.15,role+" can walk the entire aisle")
		var warning := -1
		var ring := -1
		var stride: float = 2./stats.sprint
		for i in 36:
			if clock.footstep(0,stats.noise*0.95):
				warning = i
			if clock.advance(stride)==0:
				ring = i
				break
		_check(warning>=1 and ring>warning,role+" gets physical warning before the strike")
		_check((ring-warning+1)*stride>=Clock.GRACE and (ring-warning)*stride<Clock.GRACE,role+" complete grace")
		_check(clock.strain[1]==0. and clock.strain[2]==0.,role+" never charges someone else's gauge")
		clock.strike(Vector3.ZERO)
		clock.remaining = 0.1
		_check(clock.advance(0.2)==Clock.NONE and clock.remaining==Clock.CYCLE,"no simultaneous deadline and pressure toll")
		for dt in [1./30.,1./60.,1./120.,1.4]:
			clock.reset()
			clock.remaining = Clock.CYCLE
			for i in 3:
				clock.footstep(2,0.95)
			var time := 0.
			var silent := true
			while time<1.6:
				silent = silent and clock.advance(dt)==Clock.NONE
				time += dt
			_check(silent and clock.strain[2]==0. and clock.grace[2]==0.,role+" stops in time at dt "+str(dt))


func _stage() -> void:
	_check(game.start_observance(Room.rules(5,17492),"Runner",false).is_empty(),"compact custom contract")
	for actor in game.actors:
		actor.set_physics_process(false)
	game.soundscape.set_enabled(false)
	await physics_frame
	await physics_frame
	dial = game.whispers.clock
	game.whispers.step(game,3.)
	_check(dial.remaining==0. and dial.view(0).is_empty(),"no preparation timer")
	game.director.step(25.)
	game.squad_world.state.set_live(true)
	game.whispers.step(game,19.)
	_check(dial.remaining==0.,"hunt starts without a clock until the first pickup")
	for i in 3:
		var actor: EyesSurvivor = game.actors[i]
		actor.global_position = Arena.MOTE_POSITIONS[i]+Vector3.BACK
		_check(game._pickup(actor,i),"parallel pickup "+str(i))
		var time := Clock.CYCLE-2*i
		_near(dial.remaining,time,"only the first pickup starts the bell")
		game.whispers.step(game,2.)
		actor.global_position = LOCATION
	_check(dial.view(0)[0]==dial.view(1)[0],"one common clock")
	game.actors[2].global_position = Arena.STATIONS.silent+Vector3.BACK*2.
	_check(game._deliver(game.actors[2]),"bank one before making noise")
	game._drop_mote(game.actors[1])
	_check(game.motes_state==[1,0,2],"one held, one loose, one banked")


func _feedback() -> void:
	cases += 1
	var actor: EyesSurvivor = game.player
	var ui: EyesInterface = game.ui
	var display := ui.whisper_meter
	ui.settings.captions = false
	ui.settings.reduced_motion = true
	game.controls.options.large_text = true
	ui.minimap.show()
	game._update_hud()
	_check(ui.map_whispers.size()==1 and ui.map_whispers[0][0]==1 and ui.map_whispers[0][2],"only the dropped glass is charted")
	_check(ui.map_whispers[0][1]==game._mote_position(1),"chart follows the current ground point")
	ui.minimap.hide()
	actor.crouching = true
	for i in 10:
		game._report_step(actor,0.12)
	actor.crouching = false
	_check(dial.strain[0]==0.,"crouched footfalls stay quiet")
	game._update_hud()
	_check(ui.map_whispers.is_empty(),"closed map discards its points")
	_check(display.visible and not ui.objective_label.visible and display.static_needle,"reduced-motion dial uses the existing panel")
	_check("QUIET" in display.condition.text and "2 LEFT" in display.heading.text and ui.seal_status.silent.text=="1/3","sound-independent totals")
	_check("01:54" in ui.seal_labels.silent.text and "01:54" in display.heading.text,"two views of the same timer")
	for i in 3:
		game._report_step(actor,0.95)
		game.whispers.step(game,0.23)
	game._update_hud()
	_check(display.high and "STOP" in display.condition.text and "Crouch" in display.instruction.text,"grace has an explicit instruction")
	_check(not ui.subtitle_panel.visible and "70" in display.reading.text,"reading survives mute and disabled captions")
	for control in [display.instruction,display.condition,display.heading,display.reading]:
		_check(control.get_minimum_size().x<=control.size.x and control.position.x+control.size.x<=display.size.x,"large print stays within panel")
	var before := dial.view(0)
	paused = true
	game.whispers.step(game,6.)
	game._report_step(actor,0.91)
	paused = false
	_check(before==dial.view(0),"no warning or needle change during pause")
	game.whispers.step(game,0.58)
	_check(dial.serial==0 and dial.grace[0]==0. and game.motes_state[1]==Route.AVAILABLE,"standing still avoids recall")


func _pressure() -> void:
	cases += 1
	var actor: EyesSurvivor = game.player
	var health := actor.health
	var gaze := actor.gaze
	var energy: float = game.director.energy
	for i in 9:
		game._report_step(actor,0.95)
		game.whispers.step(game,0.23)
	_check(dial.serial==1 and dial.ringing>0.0 and game.noise_memory>0.0,"continued running produces one acoustic clue")
	_check(dial.source.is_equal_approx(Vector3(-24,1.2,-6)) and dial.source!=actor.target_point(),"only a six-metre sector is heard")
	_check(actor.health==health and actor.gaze==gaze and game.director.energy==energy,"no free damage, mark or energy change")
	_check(game.motes_state==[1,3,2] and dial.recalled==1,"only the dropped ID returns")
	game._update_hud()
	_check("RANG" in game.ui.whisper_meter.condition.text and "02" in game.ui.notification.text,"team knows which item is returning")
	game.whispers.step(game,2.1)
	_check(game.motes_state==[1,0,2] and game._mote_position(1)==Arena.MOTE_POSITIONS[1],"safe return to the correct cradle")
	game.ui.minimap.show()
	game._update_hud()
	_check(game.ui.map_whispers==[[1,Arena.MOTE_POSITIONS[1],false]],"map tracks a newly returned object")
	game.ui.minimap.hide()
	game.whispers.step(game,dial.remaining-8.5)
	game._update_hud()
	_check("BELL IN 9" in game.ui.whisper_meter.condition.text and "00:09" in game.ui.seal_labels.silent.text,"final seconds legible")
	game.whispers.step(game,8.5)
	_check(dial.serial==2 and dial.remaining==Clock.CYCLE and dial.recalled==-1,"expiry starts another recoverable cycle")
	_check(dial.source.is_equal_approx(Arena.STATIONS.silent+Vector3.UP*1.6),"scheduled toll at the basin, no carrier reveal")
	_check(game.director.motes_delivered==1 and actor.carrying==0 and game.motes_state==[1,0,2],"progress and held cargo survive timeout")
	var ally: EyesSurvivor = game.actors[1]
	ally.global_position = game.whispers.approach[1]
	_check(game._pickup(ally,1),"recover after scheduled strike")
	game.whispers.step(game,Clock.RING)
	for i in 9:
		for body in [actor,ally]:
			game._report_step(body,0.95)
		game.whispers.step(game,0.23)
	_check(dial.serial==3 and dial.recalled==-1 and dial.grace[0]==0. and dial.grace[1]==0.,"simultaneous overflows produce one strike")
	for body in [actor,ally]:
		body.global_position = Arena.STATIONS.silent+Vector3.BACK*2.
		_check(game._deliver(body),"remaining deposit accepted")
	game._update_hud()
	_check(dial.view(-1).is_empty() and dial.pulse().is_empty() and game.director.seals.silent,"final delivery disarms the clock")
	_check(not game.ui.whisper_meter.visible and game.ui.objective_label.visible and game.ui.seal_status.silent.text=="BROKEN","HUD restores objective text")
	game.whispers.step(game,200.)
	_check(game.director.motes_delivered==3 and game.motes_state==[2,2,2],"no late loss after completion")


func _compatibility() -> void:
	cases += 1
	for role in EyesSurvivor.ARCHETYPES:
		game.start_match("survivor",role,"story",31891)
		game.player.set_physics_process(false)
		game.director.step(8.)
		for i in 3:
			game.player.global_position = Arena.MOTE_POSITIONS[i]+Vector3.BACK
			_check(game._pickup(game.player,i),role+" picks up "+str(i))
			game.whispers.step(game,5.)
			_check(dial.remaining==0.,role+" quick route has no dedicated clock")
			game.player.global_position = Arena.STATIONS.silent+Vector3.BACK*2
			_check(game._deliver(game.player),role+" delivers "+str(i))
		_check(game.director.seals.silent,role+" banks all three")


func _run() -> void:
	_cadence()
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.qa_capture = "silent-test"
	game.qa_done = true
	game.set_physics_process(false)
	await _stage()
	_feedback()
	_pressure()
	_compatibility()
	game._return_to_menu()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Resonance: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)
