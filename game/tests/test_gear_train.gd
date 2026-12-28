extends "res://tests/test_second_world.gd"
## Cross-check the solver against an independent model of each differential.
## All positions are relative to the target, so translation covers any seed.

const Gears = preload("res://scripts/gear_train.gd")
const Lobby = preload("res://scripts/observance_rules.gd")
var scenarios := 0


func _run() -> void:
	_reach()
	_cycle()
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	await _handles()
	await _powers()
	await _team()
	await _lesson()
	paused = false
	Input.action_release("interact")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Clock Room: %d cases, %d configurations, %d assertions, %d failures"%[cases,scenarios,assertions,failures])
	quit(1 if failures>0 else 0)


func _model(start: Vector3i, lever: int, step: int, held: int, reversed: int) -> Vector3i:
	var result := start
	var tooth := -step if lever==reversed else step
	for hand in [lever,(lever+1)%3]:
		var other: int = (lever+1)%3 if hand==lever else lever
		var axis: int = other if hand==held else hand
		result[axis] = posmod(result[axis]+tooth,6)
	return result


func _reach() -> void:
	cases += 1
	var rules := Rules.new()
	rules.configure(769,"second")
	rules.set_live(true)
	var target := Vector3i(rules.clock_target[0],rules.clock_target[1],rules.clock_target[2])
	for i in 216:
		var offset := Vector3i(i%6,floori(i/6.)%6,floori(i/36.))
		if posmod(offset.x+offset.y+offset.z,2)!=0:
			continue
		var start := Vector3i(posmod(target.x+offset.x,6),posmod(target.y+offset.y,6),posmod(target.z+offset.z,6))
		rules.clock_hands.assign([start.x,start.y,start.z])
		for pin in range(-1,3):
			if pin>=0 and offset[pin]!=0:
				continue
			rules.gears.pin = pin
			for reverse in range(-1,3):
				scenarios += 1
				rules.gears.reversed_lever = reverse
				var valid := true
				for lever in 3:
					var fwd := rules._clock_after(start,lever,1)
					if fwd!=_model(start,lever,1,pin,reverse) or rules._clock_after(fwd,lever,-1)!=start:
						valid = false
				_check(valid,"inverse and gear ratio at %s / %d / %d"%[offset,pin,reverse])
				var route := rules.clock_solution()
				var final := start
				for move: Vector2i in route:
					final = _model(final,move.x,move.y,pin,reverse)
				_check(final==target and route.size()<=4,"reachable %s / %d / %d"%[offset,pin,reverse])
	_check(scenarios==648,"108 unpinned + 3 x 18 pinned, each in four directions of transmission")


func _towards(rules: Rules) -> int:
	# Two optimal turns leave at least one hand on target for many starts.
	# Do not choose an arbitrary target or attach an answer to a held input.
	for i in 3:
		var move := rules.clock_solution()[0]
		_check(rules.turn_clock(move.x,move.y,1),"advance")
		rules.step(.25)
		if i>=1:
			for hand in 3:
				if rules.clock_hands[hand]==rules.clock_target[hand]:
					return hand
	return -1


func _cycle() -> void:
	cases += 1
	var rules := Rules.new()
	rules.configure(69,"second")
	rules.gears.timed = true
	_check(not rules.preview_clock() and not rules.latch_clock(1,0) and not rules.warn_clock(2),"preparation")
	rules.set_live(true)
	_check(not rules.latch_clock(-1,2) and not rules.latch_clock(1,3) and not rules.warn_clock(3),"indices")
	rules.step(72.)
	_check(rules.gears.left==0.,"no budget before first operation")
	var pos := _towards(rules)
	_check(pos>=0 and rules.latch_clock(1,pos),"first hold")
	var checkpoint: Array = rules.clock_hands.duplicate()
	_check(rules.gears.saved==checkpoint and rules.gears.grip==9.,"one bank")
	var duration := rules.gears.left
	_check(not rules.latch_clock(1,pos),"same command interval as turns")
	rules.step(.25)
	_check(rules.turn_clock(pos,1,1) and not rules.gears.assisted,"solo")
	rules.step(.25)
	_check(rules.turn_clock(pos,1,2) and rules.gears.assisted,"assist")
	_near(rules.gears.left,duration-.5+12.,"one extension")
	rules.step(.25)
	rules.turn_clock(pos,-1,3)
	_near(rules.gears.left,duration-.75+12.,"no farming")
	rules.step(8.25)
	_check(rules.gears.pin<0 and rules.gears.saved==checkpoint and rules.clock_hands!=checkpoint,"clutch expires, bank remains")
	rules.step(rules.gears.left+1.23)
	_near(rules.gears.left,148.77,"timeout keeps overshoot")
	_check(rules.clock_hands==checkpoint and rules.clock_moves==0 and rules.gears.saved==checkpoint,"recover relationship")
	rules.step(.25)
	_check(rules.latch_clock(1,pos),"reengage")
	rules.release_actor(1)
	_check(rules.gears.pin<0 and rules.gears.saved==checkpoint,"incapacitation")
	_check(rules.warn_clock(0) and not rules.warn_clock(1),"one notice")
	rules.step(2.)
	rules.reset_clock()
	_check(rules.gears.warned==0 and rules.gears.reversed_lever<0,"reset preserves paid warning")
	rules.step(2.)
	_near(rules.gears.remaining,8.4,"offset overshoot")
	_check(rules.gears.reversed_lever==0 and not rules.warn_clock(2),"one transmission")
	rules.step(8.41)
	_check(rules.gears.reversed_lever<0 and rules.clock_target!=rules.clock_start,"reverse expires")
	rules.configure(69,"second")
	_check(rules.gears.saved.is_empty() and rules.gears.left==0. and rules.clock_hands==rules.clock_start,"restart")


func _handles() -> void:
	cases += 1
	await _start_isolated()
	var rules: Rules = game.director.trial_set
	var w = game.trial_world
	_place(game.player,Props.CLOCK_LEVERS[0])
	_check(not w.perform(game.player,"clock_preview"),"no remote test")
	var before := rules.clock_hands.duplicate()
	var model = game.apparatus.regulator
	_check(model!=null and model.levers.size()==3 and model.indicators.size()==3,"all three physical controls")
	_place(game.player,Props.CLOCK_CENTER,Vector3.BACK*2.)
	for i in 6:
		_check(w.interact(game.player,-1) and rules.gears.example==i,"cycle %d"%i)
		var view := rules.clock_example()
		game.apparatus.refresh(.08)
		_check(game.apparatus.clock_readout.text==view and model.rear.text==view,"same test on both faces")
		var result := rules._clock_after(rules._clock_vector(before),i%3,1 if i<3 else -1)
		_check("%d  %d  %d"%[result.x,result.y,result.z] in view and view in w.clock_display(game.player),"preview matches next turn %d"%i)
		rules.step(.25)
	_check(rules.clock_hands==before and rules.clock_moves==0 and rules.gears.left==0.,"safe test")
	rules.step(5.)
	_check(rules.clock_example().is_empty(),"trial view ends")
	var pos := _towards(rules)
	_check(not w.perform(game.player,"clock_latch",pos),"only at lever")
	_place(game.player,Props.CLOCK_LEVERS[pos])
	_check(w.interact(game.player,1,true) and rules.gears.pin==pos and "Release" in w.hint(game.player),"ordinary pin")
	game.apparatus.refresh(.22)
	var g := rules.gears
	_check(model.ratios[pos].text==g.label(pos) and model.ratios[pos+3].text==g.label(pos),"ratio plate reflects the pin on both faces")
	var checkpoint := rules.clock_hands.duplicate()
	_check(g.label(pos)==Gears.LETTER[(pos+1)%3]+"+2","diagram redistributes both teeth")
	rules.step(.25)
	_check(w.interact(game.player) and rules.clock_hands[pos]==checkpoint[pos],"turn keeps match")
	game.apparatus.refresh(.17)
	_check(absf(model.levers[pos].rotation.x)>.59,"handle travels on a real stroke")
	game.apparatus.refresh(.41)
	_near(model.levers[pos].rotation.x,0.,"handle returns")
	for i in 3:
		var hand: Node3D = game.apparatus.clock_hands[i]
		var angle := -TAU*rules.clock_hands[i]/6.
		_near(angle_difference(hand.rotation.z,angle),0.,"front hand %d"%i)
		_near(angle_difference(model.reverse[i].rotation.z,angle),0.,"reverse hand %d"%i)
		_near(angle_difference(model.indicators[i].rotation.y,angle),0.,"inlaid hand %d"%i)
	_place(game.player,Props.CLOCK_CENTER,Vector3.BACK*1.6)
	rules.step(.25)
	_check(w.interact(game.player,1,true) and rules.clock_hands==checkpoint and g.pin<0,"restore bank at centre")
	_place(game.player,Props.CLOCK_LEVERS[pos])
	game.player.downed = true
	_check(not w.perform(game.player,"clock_latch",pos),"no downed input")


func _target() -> Vector3:
	for x in [-4,4,-3,3]:
		for z in [15.,14.5,16.,16.8,17.]:
			var ray: Vector3 = Vector3(x,0,z)-game.socket_points[game.director.eye_socket]
			game.eye_yaw = atan2(-ray.x,-ray.z)
			game.eye_pitch = clampf(atan2(ray.y,Vector2(ray.x,ray.z).length()),-1.4,.35)
			game._update_eye_rotation()
			var hit: Dictionary = game._aimed_floor()
			if not hit.is_empty() and game.powers.preview("witness",hit.position)=="invert" and game.powers.preview("blackout",hit.position)=="diagram":
				return hit.position
	return Vector3.INF


func _powers() -> void:
	cases += 1
	await _start_isolated("second","eye")
	var w = game.trial_world
	var s: Rules = game.director.trial_set
	var p = game.powers
	game._set_socket(2,true)
	await physics_frame
	for lever in 3:
		var point := Props.CLOCK_LEVERS[lever]+Vector3.FORWARD*(2.61 if lever==1 else 1.17)
		var ray: Vector3 = point-game.socket_points[2]
		game.eye_yaw = atan2(-ray.x,-ray.z)
		game.eye_pitch = atan2(ray.y,Vector2(ray.x,ray.z).length())
		game._update_eye_rotation()
		var hit: Dictionary = game._aimed_floor()
		_check(not hit.is_empty() and p.preview("witness",hit.position)=="invert" and p.clock_lever(hit.position)==lever,"real floor for lever %d outside spawn"%lever)
	var at := _target()
	_check(at.is_finite(),"both commands from a real socket")
	if not at.is_finite():
		return
	var before: float = game.director.energy
	var i: int = p.clock_lever(at)
	var data: Dictionary = game.bots[0]
	w.assign_slot(data,"relay")
	_place(data.actor,data.target)
	var initial := s.clock_hands.duplicate()
	var target := s.clock_target.duplicate()
	_check(p.issue("witness",at) and s.gears.warned==i,"paid shift")
	_near(game.director.energy,before-TrialDirector.POWER_SPECS.witness.cost,"usual price")
	s.step(2.)
	_check(s.gears.reversed_lever<0 and s.gears.warned==i,"forewarning")
	s.step(.41)
	_check(s.gears.reversed_lever==i and s.gears.teeth(i)==-Gears.EFFECTS[i] and s.clock_target==target,"only controls change")
	data.action_time = .57
	w.bot_arrived(data,.05)
	_check(s.clock_hands==initial and data.think==0. and data.action_time==0.,"stale route cannot execute")
	_check(p.issue("blackout",at) and not s.gears.covered,"announce cover")
	p.step(2.4)
	game.apparatus.refresh(.06)
	var model = game.apparatus.regulator
	_check(s.gears.covered and model.obscurer.visible,"sector lowered")
	_check(model.ratios[i+3].text==s.gears.label(i) and "-" in model.ratios[i+3].text,"back still readable during offset and cover")
	paused = true
	p.step(8.)
	_check(s.gears.covered,"paused")
	paused = false
	p.step(7.5)
	_check(not s.gears.covered and s.clock_target==target,"clear cover")
	var plate := 2
	var aim: Vector3 = game.trap_points[plate]-game.socket_points[2]
	game.eye_yaw = atan2(-aim.x,-aim.z)
	game.eye_pitch = atan2(aim.y,Vector2(aim.x,aim.z).length())
	game._update_eye_rotation()
	_check(game.hazards.select(plate,"press") and game._activate_trap(plate),"physical southern sector")
	_check(game.traps[plate].state=="warning" and game.hazards.rigs.has(plate),"live warning")
	for move: Vector2i in s.clock_solution():
		_check(s.turn_clock(move.x,move.y),"solver in current transmission")
		s.step(.25)
	_check(s.confirm_clock() and game.director.seals.relay,"seal")
	for n in Gears.SECTORS:
		_check(game.hazards.isolated(n) and not game.hazards.rigs.has(n) and game.traps[n].state=="idle","short safe route %d"%n)
		_check(not game._activate_trap(n) and not game.hazards.select(n,"arm") and not game.hazards.cycle(n,false),"cannot reactivate")
	_check(not game.hazards.isolated(1) and not s.warn_clock(1),"other plates unaffected")
	await _start_isolated("second","eye")
	_check(not game.hazards.isolated(plate) and not game.arena.trap_ticks[plate].visible,"restart reconnects")


func _team() -> void:
	cases += 1
	var lobby := Lobby.preset("custom",286)
	lobby.contract = "second"
	lobby.eye = "ai"
	lobby.count = 5
	lobby.recovery = "final"
	_check(game.start_observance(lobby,"Tinker",false)=="","real Register")
	game.set_physics_process(false)
	for actor: EyesSurvivor in game.actors:
		actor.active = false
	game.director.step(25.01)
	await physics_frame
	var w = game.trial_world
	var s: Rules = game.director.trial_set
	var lever := _towards(s)
	var old: float = s.gears.left
	var partner: int = (lever+2)%3
	_place(game.player,Props.CLOCK_LEVERS[lever])
	_place(game.bots[0].actor,Props.CLOCK_LEVERS[partner])
	_check(old>149. and w.interact(game.player,1,true),"clock runs and player holds a clutch")
	game.player.ability_left = 4.
	game.ui.settings.large_text = true
	game._apply_settings(game.ui.settings,false)
	game._update_hud()
	await process_frame
	var detail: Label = game.ui.objective_label
	_check("OVERCLOCK" in detail.text and detail.get_line_count()==detail.get_visible_line_count(),"all advice visible with enlarged text")
	game.ui.settings.large_text = false
	game._apply_settings(game.ui.settings,false)
	s.step(.25)
	_check(w.interact(game.bots[0].actor) and s.gears.assisted,"another hand turns the coupled gear")
	_near(s.gears.left,old+11.75,"team time")
	var advice: String = w.clock_hint()
	s.step(9.)
	var current := s.clock_solution()
	if not current.is_empty():
		var pair := current[0]
		_check("Next lever %s / %s"%[Gears.LETTER[pair.x],"E" if pair.y>0 else "R"] in w.clock_hint(),"updates advice after release")
	_check(not advice.is_empty() and s.gears.pin<0,"held briefly")
	s.step(164.)
	_check(s.clock_hands==s.gears.saved,"expiry at bank")


func _lesson() -> void:
	cases += 1
	game.start_match("practice","Keeper","story",286,"second","clock")
	game.set_physics_process(false)
	await physics_frame
	var w = game.trial_world
	var s: Rules = game.director.trial_set
	var lever := _towards(s)
	_place(game.player,Props.CLOCK_LEVERS[lever])
	_check(w.interact(game.player,1,true) and s.gears.pin==lever,"workshop latch")
	s.step(290.)
	_check(s.gears.pin==lever and s.gears.left==0.,"no time limit")
	for move: Vector2i in s.clock_solution():
		_place(game.player,Props.CLOCK_LEVERS[move.x])
		_check(w.interact(game.player,move.y),"using held pair")
		s.step(.26)
	_place(game.player,Props.CLOCK_CENTER)
	_check(w.interact(game.player) and game.director.practice.completed,"central press")
