extends "res://tests/test_second_world.gd"
## Follow the actual words on each engraving, then exercise the two paid
## surface commands from a real socket. No timer advances on the presenter.

const V = preload("res://scripts/vigil.gd")
const Lobby = preload("res://scripts/observance_rules.gd")
var arrangements := {}


func _run() -> void:
	_inscriptions()
	_expiry()
	_penalty()
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	await _register()
	await _powers()
	await _workshop()
	paused = false
	Input.action_release("interact")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Ritual: %d cases, %d orders, %d assertions, %d failures"%[cases,arrangements.size(),assertions,failures])
	quit(1 if failures>0 else 0)


func _inscriptions() -> void:
	cases += 1
	var s := Rules.new()
	for seed_value in 2048:
		s.configure(seed_value,"second")
		var v := s.vigil
		var text := v.tablet(s.ritual_sequence)
		if arrangements.has(text):
			continue
		arrangements[text] = seed_value
		var links := {}
		for id in 5:
			links[v.inscription(s.ritual_sequence,id)] = id
		var clue := "BEGIN HERE"
		var reading: Array[int] = []
		for step in 5:
			if not links.has(clue):
				break
			var found: int = links[clue]
			reading.append(found)
			clue = "AFTER  "+v.label(found)
		_check(reading==s.ritual_sequence,"physical clues solve this tablet "+text)
		if arrangements.size()==120:
			break
	_check(arrangements.size()==120,"all five-factorial arrangements")


func _take(s: Rules, id: int = 1) -> void:
	_check(s.take_ember(id),"took ember")


func _next(s: Rules, actor: int = 1) -> int:
	var id := s.ritual_sequence[s.ritual_index]
	_check(s.light_vessel(actor,id),"lit vessel %d"%id)
	_check(not s.light_vessel(actor,id) and not s.light_vessel(actor+1,id),"no duplicate command")
	s.step(.35)
	return id


func _expiry() -> void:
	cases += 1
	var s := Rules.new()
	s.configure(702,"second")
	s.vigil.timed = true
	s.set_live(true)
	_check(s.vigil.left==0. and s.read_tablet(),"read first")
	s.step(9.)
	_check(s.vigil.left==0. and not s.warn_flame(-1),"reading never starts the cycle")
	_take(s)
	_near(s.vigil.left,120.,"Register duration")
	var one := _next(s)
	_check(s.warn_flame(one) and not s.warn_flame(one),"one target per warning")
	_next(s)
	s.extinguish(false)
	_check(s.ritual_index==2 and s.ritual_bank==2 and not s.warn_flame(one),"banked during warning")
	var third := _next(s)
	_check(s.warn_flame(third),"third exposed")
	s.release_actor(1)
	var remaining := s.vigil.left
	_take(s,2)
	_near(s.vigil.left,remaining,"handoff keeps time")
	_check(not s.light_vessel(2,s.ritual_sequence[4]) and s.ritual_index==2,"wrong step")
	_take(s)
	_next(s)
	s.extinguish(false)
	_check(s.ritual_index==3 and s.ember_owner==1,"a relit vessel cannot inherit a warning")
	s.step(s.vigil.left-.02)
	_check(s.ritual_index==3 and s.vigil.left>0.,"no early loss")
	s.step(.021)
	_check(s.ritual_index==2 and s.ritual_bank==2 and s.ember_owner==0 and s.vigil.left==0.,"expiry returns to locked pair")
	_take(s)
	_next(s)
	_next(s)
	var last := _next(s)
	s.step(393.)
	_check(s.ritual_index==5 and s.vigil.left==0. and s.warn_flame(last),"hold has its own clock")
	s.charge_ritual(7.99,true)
	s.extinguish(false)
	_check(s.ritual_index==4 and s.ritual_hold==0. and s.ritual_bank==4 and s.vigil.approach==0.,"fifth can be snuffed before the seal")
	_take(s)
	_next(s)
	_check(s.warn_flame(last),"final warning")
	s.charge_ritual(8.,true)
	s.extinguish(false)
	_check(s.completed.echoes and s.ritual_index==5 and s.vigil.threatened<0 and not s.warn_flame(last),"seal wins race")
	s.configure(702,"second")
	_check(s.vigil.left==0. and s.vigil.passage==0 and s.vigil.serial==0 and not s.vigil.timed,"no carryover")


func _penalty() -> void:
	cases += 1
	for escape in [false,true]:
		var d := TrialDirector.new()
		d.configure("eye","story",285,3,"second")
		d.step(8.)
		if escape:
			d.extended = true
			d.pressure_tier = 2
			d._complete_seal("silent")
			d._complete_seal("relay")
		var s: Rules = d.trial_set
		_take(s)
		for i in 5:
			_next(s)
		s.charge_ritual(8.,true)
		_near(d.mourning,12.,"12s for a real seal")
		d.energy = 0.
		var regen := 4.+.25*d.pressure_tier+(1. if d.rage else 0.)
		d.step(11.25)
		_near(d.energy,regen*5.625,"halve actual regen, incl. pressure and rage")
		d.step(2.)
		_near(d.energy,regen*7.25,"integrate across the last partial tick")
		d._complete_seal("echoes")
		_near(d.mourning,0.,"no reapplication")


func _register() -> void:
	cases += 1
	var lobby := Lobby.preset("custom",286)
	lobby.contract = "second"
	lobby.eye = "ai"
	lobby.count = 5
	lobby.recovery = "final"
	_check(game.start_observance(lobby,"Runner",false)=="","real Register")
	game.set_physics_process(false)
	for actor: EyesSurvivor in game.actors:
		actor.active = false
	game.director.step(25.01)
	await physics_frame
	var s: Rules = game.director.trial_set
	var w = game.trial_world
	var runner: EyesSurvivor = game.bots[0].actor
	var first := s.ritual_sequence[0]
	var front := Props.RITUAL_CENTER+Vector3(0,1.56,1.77)
	_check(not game.has_sight(front,front+Vector3.FORWARD*3.5),"both tablet faces shelter the reader")
	_check(game.has_sight(front+Vector3.RIGHT*1.25,front+Vector3(1.25,0,-3.5)),"no invisible lateral cover")
	_place(game.player,Props.RITUAL_CENTER,Vector3.BACK*1.72)
	_check(w.interact(game.player) and s.vigil.read_left>9.9,"read locally")
	game.ui.settings.large_text = true
	game._apply_settings(game.ui.settings,false)
	game._update_hud()
	await process_frame
	var detail: Label = game.ui.objective_label
	_check("›" in detail.text and detail.get_line_count()==detail.get_visible_line_count(),"all five numbers in large type")
	game.ui.settings.large_text = false
	game._apply_settings(game.ui.settings,false)
	var display = game.apparatus.candles
	for i in 5:
		for side in 2:
			_check(display.castings[i*2+side].text==s.vigil.inscription(s.ritual_sequence,i),"the engraved clue at %d"%i)
	_check(not w.perform(game.player,"ritual_mark",first),"cannot tag distant bowl")
	_place(runner,Props.EMBER_POSITION)
	_check(w.interact(runner) and s.vigil.left==120.,"other carrier starts the watch")
	_place(game.player,Props.VESSEL_POSITIONS[first])
	_check(w.interact(game.player,-1) and s.vigil.marked==first and s.ritual_index==0,"separate reader suggests a vessel")
	_check("TAG" in w.vigil_display(runner),"shared tag in the hands")
	_place(runner,Props.VESSEL_POSITIONS[first])
	_check(w.interact(runner) and s.vigil.marked<0 and s.ritual_index==1,"kindle clears tag")
	runner.global_position.y = -4.
	w.step(.15)
	_check(s.ember_owner==0 and s.ritual_index==1,"out-of-world ember recovered")
	_place(game.player,Props.EMBER_POSITION)
	_check(w.interact(game.player),"recovered at physical cradle")
	var a: EyesSurvivor = game.player
	var id := first
	_place(a,Props.VESSEL_POSITIONS[id])
	_check(s.warn_flame(id),"lamp drill")
	_check(not w.flame_guard(id),"unlit lamp")
	if a.lamp!=null:
		a.lamp.show()
		a.lamp.look_at(Props.VESSEL_POSITIONS[id]+Vector3.UP*1.53)
		_check(w.flame_guard(id),"physical beam protection")
		s.extinguish(w.flame_guard(id))
		_check(s.ritual_index==1 and s.vigil.threatened<0,"keep exposed flame by light")
		a.lamp.rotate_y(PI)
		_check(not w.flame_guard(id),"misdirected lamp")
	else:
		_check(false,"lamp available")
	game.player.downed = true
	w.step(.13)
	_check(s.ember_owner==0,"downed cannot retain it")


func _target(id: int) -> Vector3:
	for socket in [0,1,3,2]:
		game._set_socket(socket,true)
		for j in 10:
			var point := Props.VESSEL_POSITIONS[id]+Vector3.BACK.rotated(Vector3.UP,j*TAU/10.)*1.32
			var ray: Vector3 = point-game.socket_points[socket]
			game.eye_yaw = atan2(-ray.x,-ray.z)
			game.eye_pitch = atan2(ray.y,Vector2(ray.x,ray.z).length())
			game._update_eye_rotation()
			var hit: Dictionary = game._aimed_floor()
			if not hit.is_empty() and game.powers.preview("blackout",hit.position)=="snuff":
				return hit.position
	return Vector3.INF


func _powers() -> void:
	cases += 1
	await _start_isolated("second","eye")
	var p = game.powers
	var s: Rules = game.director.trial_set
	var w = game.trial_world
	var a: EyesSurvivor = game.bots[0].actor
	var actor := a.get_instance_id()
	_take(s,actor)
	var id := _next(s,actor)
	var at := _target(id)
	_check(at.is_finite(),"floor command from real Eye camera")
	if not at.is_finite():
		return
	var before: float = game.director.energy
	_check(p.issue("blackout",at) and s.vigil.threatened==id,"real snuff targets provisional flame")
	_near(game.director.energy,before-30.,"spend usual cost")
	p.step(2.39)
	_check(s.ritual_index==1 and s.vigil.threatened==id,"2.4s warning")
	paused = true
	p.step(5.)
	_check(s.ritual_index==1,"pause")
	paused = false
	p.step(.011)
	_check(s.ritual_index==0 and s.ember_owner==0,"rollback and return ember")
	_check(p.preview("witness",at)=="veil","paid veil preview")
	_check(p.issue("witness",at) and s.vigil.opening>2.39,"warn screen")
	s.step(2.32)
	_check(s.vigil.turning==0.,"no occultation in warning")
	s.step(.081)
	var ray := Vector3.BACK.rotated(Vector3.UP,s.vigil.heading())
	var origin := Props.RITUAL_CENTER+Vector3.UP*1.73
	var edge := origin+ray*4.3
	_check(not game.has_sight(origin,edge) and not game.has_sight(edge,origin),"two-way sight loss")
	s.step(4.)
	_check(game.has_sight(origin,edge) and not game.has_sight(origin,origin-ray*4.52),"screen rotates on the true radius")
	s.step(4.)
	_check(game.has_sight(origin,origin-ray*4.52),"sight restored")


func _workshop() -> void:
	cases += 1
	game.start_match("practice","Keeper","story",286,"second","ritual")
	game.set_physics_process(false)
	await physics_frame
	var w = game.trial_world
	var s: Rules = game.director.trial_set
	var a: EyesSurvivor = game.player
	_place(a,Props.EMBER_POSITION)
	_check(w.interact(a),"practice pickup")
	game.apparatus.refresh(.2)
	w.step(.2)
	var model = game.apparatus.candles
	_check(not game.apparatus.ember.visible and model.bounce.visible and model.bounce.global_position.distance_to(a.target_point())<.59,"light follows the holder")
	game.gloves.show_cargo(w.cargo_source(a))
	_check(game.gloves.cargo.get_child_count()==2 and game.gloves.bounce.x>.6,"ember and flame in the hand")
	s.step(250.)
	_check(s.vigil.left==0. and s.ember_owner!=0,"unlimited lesson")
	var id := s.ritual_sequence[0]
	_place(a,Props.VESSEL_POSITIONS[id])
	_check(w.interact(a),"first offering")
	for i in range(1,5):
		s.step(.36)
		_place(a,Props.VESSEL_POSITIONS[s.ritual_sequence[i]])
		_check(w.interact(a),"kindle #%d"%i)
	_place(a,Props.RITUAL_CENTER,Vector3.BACK*2.)
	s.step(1.)
	w.step(.01)
	_check(model.walkers.is_empty(),"announced approach")
	s.step(1.)
	w.step(.01)
	_check(model.walkers.size()==1,"one west lane")
	var pos: Vector3 = model.walkers[0].global_position
	s.step(.52)
	w.step(.5)
	_check(model.walkers[0].global_position.x>pos.x and model.walkers[0].sample.active,"real animated stride")
	_check(w.interact(a) and s.vigil.approach==0.,"one-key dismissal at tablet")
	w.step(.01)
	_check(model.walkers.is_empty() and s.ritual_hold>.51,"safe lane and uninterrupted hold")
	w.step(8.)
	_check(game.director.seals.echoes and game.director.mourning==0.,"safe workshop")
