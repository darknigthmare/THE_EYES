extends "res://tests/test_inspection_hall.gd"
## Deterministic habits, forgotten clues, reaction windows and independent
## hunter senses. A networked or human Eye does not consume an AI memory.
const Lobby = preload("res://scripts/observance_rules.gd")
const Memory = preload("res://scripts/eye_memory.gd")
const Hunter = preload("res://scripts/hunter.gd")
const WHERE := Vector3(-2,0,7.75)


func _run() -> void:
	_habits()
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.set_physics_process(false)
	var rules := Lobby.preset("custom",1)
	rules.contract = "carnival"
	rules.count = 1
	rules.recovery = "final"
	_check(game.start_observance(rules,"Keeper",false).is_empty(),"local survivor admits the AI")
	game.player.set_physics_process(false)
	game.director.step(25.01)
	game._set_socket(2,true)
	game.player.respawn_shield = 0.0
	game.elapsed = 27.0
	await _attention()
	await _coordination()
	game._return_to_menu()
	_check(game.strategy==null,"no tactical data on return to menu")
	rules.eye = "human"
	rules.count = 6
	_check(game.start_observance(rules,"Keeper",false).is_empty() and game.strategy==null,"human Eye receives no AI clues")
	await _review()
	game._return_to_menu()
	game.start_practice("glass","Keeper",1)
	_check(game.strategy==null,"no pressure during practice")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Eye strategy: %d assertions, %d failures"%[assertions,failures])
	quit(1 if failures>0 else 0)


func _crossing(memory: Memory, direction: Vector3) -> void:
	memory.forget_contact()
	for i in 11:
		memory.tick(0.1)
		memory.observe(1,direction*i*0.4,0.1)
	memory.forget_contact()
	memory.tick(3)
	for i in 4:
		memory.tick(0.1)
		memory.observe(1,Vector3.ZERO,0.1)


func _habits() -> void:
	var m := Memory.new()
	_crossing(m,Vector3.RIGHT)
	_check(m.edges.size()==1 and m.likely_turn()==Vector3.ZERO,"one crossing cannot establish a habit")
	_crossing(m,Vector3.RIGHT)
	_check(m.likely_turn()==Vector3.RIGHT*Memory.CELL,"two observed passes teach a coarse turn")
	m.forget_contact()
	_check(m.likely_turn()==Vector3.ZERO,"no route without a contact")
	_crossing(m,Vector3.FORWARD)
	_crossing(m,Vector3.FORWARD)
	_check(m.likely_turn()==Vector3.ZERO,"conflicting routes defeat the prediction")
	_crossing(m,Vector3.FORWARD)
	_check(m.likely_turn()==Vector3.FORWARD*Memory.CELL,"changed behaviour wins with evidence")
	m.visit(2)
	_check(m.subject==0 and m.socket_score(2,8,true)<m.socket_score(1,8,true),"blink breaks contact and devalues the last socket")
	m.hear(Vector3(4.23,1.3,-1.62),6.0)
	_check(m.signal_area==Vector3(4,1,-2) and m.signal_until-m.clock<=4.001,"sound is a coarse, temporary area")
	m.setback(7,true)
	_check(m.resting(7) and m.resting(8),"wounding an actor buys a short collective respite")
	m.tick(3.0)
	_check(m.resting(7) and not m.resting(8),"recently hit actor retains more recovery time")
	m.tick(Memory.AGE)
	_check(m.edges.is_empty() and not m.resting(7) and m.signal_until<m.clock,"forget old habits and noise")
	for i in 100:
		m.observe(1,Vector3(1.95+(i%2)*0.1,0,0),0.05)
		m.tick(0.05)
	_check(m.edges.is_empty(),"shuffling on a boundary cannot teach the Eye")
	m.observe(2,Vector3(3.5,0,0),0.02)
	m.observe(2,Vector3(15,0,0),0.02)
	m.observe(2,Vector3.ZERO,1.0)
	_check(m.edges.is_empty() and m.subject==0,"a transfer, teleport or long frame cannot connect two samples")
	for i in range(Memory.MAX_EDGES+50):
		m._cross(Vector2i(i,0),Vector2i(i,1))
	_check(m.edges.size()==Memory.MAX_EDGES,"history remains bounded")


func _attention() -> void:
	var actor: EyesSurvivor = game.player
	var seen := Vector3(0,0,1)
	actor.global_position = game.hall.to_global(seen)
	actor.gaze = 55.0
	game.ai_decision_left = 0.0
	game.eye_switch_left = 15.0
	await physics_frame
	await physics_frame
	_check(game.eye_sees(actor.target_point()),"initial sightline")
	for i in 7:
		game._update_eye_ai(0.1)
	_check(game.director.energy==100 and game.strategy.decisions==0,"the Eye cannot respond on first contact")
	for i in 4:
		game._update_eye_ai(0.1)
	_check(game.director.energy<100 and game.strategy.decisions==1,"one costed decision after reaction")
	_check(not game.strategy.last_decision.is_empty(),"the decision includes a bounded reason")
	var wall: Node3D = game.arena.box(seen+Vector3(0,2.4,2.6),Vector3(8,4.8,0.19),game.arena.mats.stone,true,game.hall)
	await physics_frame
	await physics_frame
	var last: Vector3 = game.last_seen
	var budget: float = game.director.energy
	actor.global_position += Vector3.RIGHT
	game.ai_decision_left = 0.0
	_check(not game.eye_sees(actor.target_point()),"real wall blocks the survivor")
	for i in 20:
		game._update_eye_ai(0.1)
	_check(game.strategy.memory.subject==0 and game.tracking.subject==0,"covered actor is not tracked")
	_check(game.last_seen==last and game.director.energy==budget,"no hidden sample or action through cover")
	game.sight_memory = 0
	game.last_noise = game.hall.to_global(Vector3(6.32,1,0))
	game.noise_memory = 3.2
	game._update_eye_ai(0.1)
	_check(game.strategy.diversions==1 and game.strategy.memory.subject==0,"noise without sight redirects a search only")
	game.strategy.clear_contact(game)
	_check(game.noise_memory<=0 and game.strategy.memory.signal_until<=0,"laying out the next trial clears transient clues")
	wall.queue_free()
	for i in 24:
		game.strategy._note("Test "+str(i))
	_check(game.strategy.reasons.size()==12 and game.strategy.reasons[0]=="Test 12","diagnostics keep only twelve decisions")
	await physics_frame


func _body(offset: Vector3) -> Hunter:
	var hunter := Hunter.new()
	game.add_child(hunter)
	hunter.setup(game,game.hall.to_global(WHERE+offset),"Hollow")
	game.shadows.append({"node":hunter,"anchor":hunter.anchor,"arrival":hunter.arrival,"warmup":0})
	hunter._enter("watch")
	return hunter


func _coordination() -> void:
	game.hazards.reset()
	for i in game.traps.size():
		game.traps[i].state = "idle"
	var actor: EyesSurvivor = game.player
	var start: Vector3 = game.hall.to_global(WHERE)
	actor.global_position = start+Vector3.BACK*1.1
	var leader := _body(Vector3.ZERO)
	var second := _body(Vector3.RIGHT*0.72)
	await physics_frame
	leader._plan()
	second._plan()
	_check(leader.state=="windup" and second.state!="windup" and second.handed_off>0,"two simultaneous tells cannot lock the same actor")
	leader._enter("recover",2.0)
	leader.rotation.y = 0.0
	leader._enter("watch")
	actor.global_position = start-Vector3.BACK*5.7
	leader._plan()
	second._plan()
	_check(leader.state=="stalk" and second.state=="stalk" and second.flanking,"an independent sighting permits a second approach")
	var previous := second.evidence
	var wall: Node3D = game.arena.box(WHERE-Vector3(0,-1.45,3),Vector3(7,3,0.2),game.arena.mats.stone,true,game.hall)
	await physics_frame
	await physics_frame
	actor.global_position += Vector3.LEFT*1.22
	leader.evidence = actor.global_position
	second._plan()
	_check(second.observed==0 and second.evidence==previous,"a second hunter cannot inherit unseen coordinates")
	var before := second.global_position
	second._check_progress(3.2)
	_check(second.state=="dissolve" and second.global_position==before,"blocked hunters expire in place")
	wall.queue_free()



func _review() -> void:
	for actor in game.actors:
		actor.set_physics_process(false)
		actor.respawn_shield = 0.0
	game.director.step(25.0)
	var contact: EyesSurvivor = game.actors[0]
	game.inspection.operator = contact
	contact.global_position = game.hall.to_global(Vector3(0,0,-1))
	await physics_frame
	await physics_frame
	game._update_gaze(1.0)
	_check(game.ledger.dwell[0]==1.0 and game.ledger.under_pressure==1.0,"watch reports live sight once per tick")
	var target: Vector3 = game.trap_points[2]+Vector3.UP*0.2
	var ray: Vector3 = target-game.socket_points[0]
	game.eye_yaw = atan2(-ray.x,-ray.z)
	game.eye_pitch = atan2(ray.y,Vector2(ray.x,ray.z).length())
	game._update_eye_rotation()
	var wall: Node3D = game.arena.box(Vector3(-2,3,-7),Vector3(7,6,0.2),game.arena.mats.stone,true,game.hall)
	await physics_frame
	await physics_frame
	game._eye_trap_input()
	_check(game.ledger.no_angle==1 and game.director.energy==100,"blocked public plate has no charge")
	wall.queue_free()
	await physics_frame
	await physics_frame
	game._eye_trap_input()
	_check(game.traps[2].state=="warning","clear commands remain legal")
	game._update_traps(1.51)
	game._update_traps(2.0)
	_check(game.ledger.evaded==1,"one empty plate expires")
	game.director._finish("eye","hunt_timeout")
	_check(game.report.vision.dwell[0]==1 and game.report.vision.no_angle==1 and game.report.vision.evaded==1,"reported values persist on the result screen")
	_check("Time on watch" in game.ui.ledger_label.text,"visible seated Eye analysis")
	var view: Dictionary = game.ledger.review()
	game.ledger.watch(1,2.0,true)
	_check(game.ledger.review()==view,"settlement freezes dwell and pressure")
