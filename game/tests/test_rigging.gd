extends "res://tests/test_third_world.gd"
## Real controls, paired evidence, a bounded clock and two paid interventions.

const Lobby = preload("res://scripts/observance_rules.gd")
const Rigging = preload("res://scripts/rigging.gd")


func _run() -> void:
	_clock()
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	await _cut()
	await _team()
	await _power()
	await _lesson()
	paused = false
	Input.action_release("interact")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Strings of Despair: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)


func _clock() -> void:
	cases += 1
	var rules := ThirdTrials.new()
	rules.configure(577,{"echoes":"strings"})
	rules.timed_descent = true
	_check(not rules.mark_rope(1,2) and not rules.rattle(),"preparation")
	rules.set_live(true)
	_check(not rules.mark_rope(-1,0) and not rules.mark_rope(1,-1) and not rules.mark_rope(1,4),"illegal marks")
	_check(rules.descent_left==0. and rules.chalk==-1,"unstarted")
	var first := rules.strings_answer()
	rules.mark_rope(1,first)
	_check(rules.descent_left==90.,"start on mark")
	rules.step(88.5)
	rules.update_strings_hold(2,first,1.4,true)
	rules.step(1.5)
	_near(rules.strings_cooldown,3.,"cycle catches")
	_check(rules.strings_holds.is_empty() and rules.chalk==first and rules.strings_answer()==first,"timeout retains evidence")
	rules.step(3.)
	_check(not rules.update_strings_hold(2,first,2.,true),"latched after timeout")
	rules.update_strings_hold(2,first,.1,false)
	_check(rules.update_strings_hold(2,first,2.,true),"released second operator")
	_near(rules.descent_left,107.,"one team extension")
	_check(rules.bonus_used and rules.chalk==-1,"chalk wiped at epoch")
	var next := rules.strings_answer()
	rules.mark_rope(3,next)
	_check(rules.update_strings_hold(4,next,2.,true),"second pair")
	_near(rules.descent_left,107.,"cannot farm")
	rules.step(108.)
	_check(rules.strings_stage==2 and rules.strings_cooldown==2. and rules.descent_left==89.,"late step keeps overshoot and stage")
	rules.step(2.)
	_check(rules.rattle(),"announce")
	_check(rules.update_strings_hold(6,rules.strings_answer(),2.,true),"finish inside notice")
	rules.step(20.)
	_check(rules.completed.echoes and rules.shake_warning==0. and rules.swing==0. and rules.descent_left==0.,"no late strike or timer")
	rules.configure(14,{"echoes":"strings"})
	rules.timed_descent = true
	rules.set_live(true)
	rules.mark_rope(1,rules.strings_answer())
	rules.update_strings_hold(1,rules.strings_answer(),2.,true)
	_check(not rules.bonus_used and rules.descent_left==90.,"solo cannot claim team bonus")
	rules.mark_rope(2,0)
	rules.release_actor(2)
	_check(rules.chalk==-1 and rules.chalk_actor==0,"departing marker clears chalk")


func _cut() -> void:
	cases += 1
	await _start()
	var state: ThirdTrials = game.director.trial_set.third
	var props: Props = game.apparatus.third
	var rig = props.rigging
	var actor: EyesSurvivor = game.player
	_check(rig.boxes.size()==3 and props.ropes.size()==4 and rig.jaws.size()==8,"three independent carriages and four cutters")
	_check(not game.trial_world.perform(actor,"strings_mark",0),"no distant marks")
	_place(actor,Props.STRINGS_DESK,Vector3.BACK*2.)
	_check(game.trial_world.perform(actor,"strings_read"),"read")
	var evidence: String = game.trial_world.third.evidence(actor)
	_check(evidence.contains(" or "),"carried evidence")
	for i in 4:
		_check(props.rope_tags[i].mesh==props.rigging.models[props.rigging.BADGES[state.strings_layout[i]]],"explainable shape")
		for face in rig.lettering[i]:
			_check(face.text==props.TAG_NAMES[state.strings_layout[i]],"same name front and back")
	_check(rig.marked.all(func(n: Node3D):return not n.visible),"fresh frame has no nomination")
	var rope := state.strings_answer()
	var anchor := Props.ROPE_POSITIONS[rope]
	_place(actor,anchor)
	var wall := _wall(anchor)
	await physics_frame
	_check(not game.trial_world.perform(actor,"strings_mark",rope),"no mark through a wall")
	wall.queue_free()
	await physics_frame
	_check(game.trial_world.interact(actor,-1) and state.chalk==rope,"secondary marks")
	props.refresh(0.)
	_check(rig.marked[rope].visible,"chalk board")
	_check(game.trial_world.interact(actor,-1) and state.chalk==-1,"secondary clears")
	Input.action_press("interact")
	_step(1.)
	props.refresh(.1)
	_near(rig.jaws[2*rope].position.x,.063,"half cut")
	Input.action_release("interact")
	_step(.05)
	props.refresh(.05)
	_near(rig.jaws[2*rope].position.x,.134,"release")
	Input.action_press("interact")
	_step(2.)
	Input.action_release("interact")
	props.refresh(.3)
	_check(rig.boxes[0].position.y<Rigging.HIGH and rig.boxes[0].position.y>Rigging.LOW,"working fall")
	_near(rig.boxes[1].position.y,Rigging.HIGH,"no second motion")
	_check(not game.trial_world.third.evidence(actor).contains(" or "),"forget obsolete clue")
	props.refresh(1.)
	_near(rig.boxes[0].position.y,Rigging.LOW,"first catch")
	game.arena.reduced_motion = true
	state.update_strings_hold(17,state.strings_answer(),2.,true)
	props.refresh(.01)
	_near(rig.boxes[1].position.y,Rigging.LOW,"reduced motion arrival")
	_near(rig.boxes[1].rotation.z,0.,"no tilt")
	_check(state.descent_left==0.,"quick play has no local clock")
	game.arena.reduced_motion = false


func _team() -> void:
	cases += 1
	var lobby := Lobby.preset("custom",286)
	lobby.contract = "third"
	lobby.eye = "ai"
	lobby.count = 5
	lobby.recovery = "final"
	_check(game.start_observance(lobby,"Veil",false)=="","third register")
	game.set_physics_process(false)
	for actor: EyesSurvivor in game.actors:
		actor.active = false
	game.director.step(25.01)
	await physics_frame
	var state: ThirdTrials = game.director.trial_set.third
	var data: Dictionary = game.bots[0]
	var actor: EyesSurvivor = data.actor
	var desk := Props.STRINGS_DESK
	_place(game.player,desk,Vector3.BACK*2.)
	game.trial_world.perform(game.player,"strings_read")
	_near(state.descent_left,90.,"registered read starts timer")
	state.clue_cover = 6.
	_check(not game.trial_world.perform(game.player,"strings_read"),"no hidden front read")
	_check(game.trial_world.assign_slot(data,"echoes") and data.target.z<desk.z,"agent targets safe copy")
	_place(actor,desk,Vector3.BACK*2.)
	data.action_time = 3.
	game.trial_world.bot_arrived(data,.1)
	_check(not data.has("strings_seen_stage"),"front gives no evidence")
	_place(actor,desk,Vector3.FORWARD*2.)
	_check(game.trial_world.perform(actor,"strings_read"),"protected rear copy")
	data.action_time = 2.
	game.trial_world.bot_arrived(data,.1)
	_check(data.get("strings_seen_stage",-1)==0,"agent reads copy in person")
	_check(game.trial_world.assign_slot(data,"echoes"),"operate")
	var choice := state.strings_answer()
	var anchor := Props.ROPE_POSITIONS[choice]
	_place(game.player,anchor,Vector3(.58,0,.81))
	_place(actor,anchor,Vector3(-.69,0,.83))
	_check(game.trial_world.interact(game.player,-1),"player nominates")
	_step(2.)
	_check(state.bonus_used and state.strings_stage==1 and state.descent_left==108.,"shared bank")
	_check(state.chalk==-1 and state.chalk_actor==0,"fresh clue")


func _target() -> Vector3:
	for x in [17,19,21,15,13]:
		for z in [-10,-9,-11,-15]:
			var ray: Vector3 = Vector3(x,0,z)-game.socket_points[game.director.eye_socket]
			game.eye_yaw = atan2(-ray.x,-ray.z)
			game.eye_pitch = clampf(atan2(ray.y,Vector2(ray.x,ray.z).length()),-1.4,.35)
			game._update_eye_rotation()
			var hit: Dictionary = game._aimed_floor()
			if not hit.is_empty() and game.powers.preview("witness",hit.position)=="shake":
				return hit.position
	return Vector3.INF


func _power() -> void:
	cases += 1
	await _start("third","eye")
	game._set_socket(1,true)
	await physics_frame
	var p = game.powers
	var props: Props = game.apparatus.third
	var state: ThirdTrials = props.state
	var at := _target()
	_check(at.is_finite(),"legal sightline to the rigging")
	if not at.is_finite():
		return
	_check(p.preview("blackout",at)=="shutter","both commands preview")
	var answer := state.strings_answer()
	var energy: float = game.director.energy
	_check(p.issue("witness",at),"pay for figure")
	_near(game.director.energy,energy-TrialDirector.POWER_SPECS.witness.cost,"usual price")
	_near(state.shake_warning,2.4,"honest notice")
	game.director.step(1.)
	state.update_strings_hold(18,answer,1.,true)
	game.director.step(1.41)
	_check(state.strings_holds.is_empty() and state.swing>0. and state.strings_stage==0,"interrupt after warning")
	game.director.step(.78)
	_check(not state.update_strings_hold(18,answer,2.,true),"latched through jolt")
	_check(state.strings_answer()==answer,"identity fixed")
	_check(p.issue("blackout",at),"paid covered face")
	p.step(2.)
	props.refresh(.1)
	_check(not props.rigging.shutter.visible,"open during warning")
	p.step(.4)
	props.refresh(.1)
	_check(props.rigging.shutter.visible and state.clue_cover==6.,"six second cover")
	_check(props.rigging.rear.text==state.strings_clue(),"second plate never changes")
	paused = true
	p.step(56.)
	paused = false
	_near(state.clue_cover,6.,"halted")
	game.director.step(6.)
	props.refresh(.1)
	_check(not props.rigging.shutter.visible and state.strings_answer()==answer,"restored")


func _lesson() -> void:
	cases += 1
	game.start_match("practice","Keeper","story",286,"third","strings")
	game.set_physics_process(false)
	await physics_frame
	var state: ThirdTrials = game.director.trial_set.third
	_place(game.player,Props.ROPE_POSITIONS[0])
	_check(game.trial_world.interact(game.player,-1) and state.chalk==0,"practice marker")
	state.step(240.)
	_check(state.descent_left==0. and state.chalk==0,"untimed")
	_check(game.powers==null and state.shake_warning==0.,"no Eye")
