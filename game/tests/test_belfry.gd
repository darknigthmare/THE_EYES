extends "res://tests/test_third_world.gd"
## Chamber, Workshop, Register, physical Eye targets and two occupancy cases.

const Bells = preload("res://scripts/bell_service.gd")
const Lobby = preload("res://scripts/observance_rules.gd")
const Hunter = preload("res://scripts/hunter.gd")


func _run() -> void:
	_mechanics()
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	await _demonstration()
	await _warning()
	await _listener()
	await _lesson()
	await _powers()
	await _shift(true)
	await _shift(false)
	paused = false
	Input.action_release("interact")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Chimes of Doom: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)


func _mechanics() -> void:
	cases += 1
	var rules := ThirdTrials.new()
	rules.configure(81,{"relay":"chimes"})
	rules.bells.timed = true
	_check(not rules.mark_rail(1),"inactive")
	rules.set_live(true)
	_check(not rules.mark_rail(-1) and not rules.mark_rail(4),"index guards")
	_check(rules.bells.remaining==0. and rules.bells.preview<0,"idle clock")
	_check(rules.mark_rail(2) and not rules.mark_rail(3),"one movement")
	var first: int = rules.chimes_sequences[0][0]
	_check(rules.strike_bell(1,first),"first hit")
	_near(rules.bells.remaining,120.,"clock starts once")
	rules.step(120.54)
	_check(rules.chimes_index==0 and rules.bells.rest>0. and rules.bells.remaining==0.,"bounded catch")
	_near(rules.bells.rest,3.46,"overshoot")
	_check(not rules.strike_bell(1,first) and not rules.toggle_damper(1,first),"controls locked")
	rules.step(4.)
	_near(rules.bells.remaining,119.46,"fresh cycle")
	var order: Array = rules.chimes_sequences.duplicate(true)
	_bank(rules)
	_check(rules.bells.warning==Bells.WARNING and rules.chimes_phrase==1,"notice starts at checkpoint only")
	_check(not rules.strike_bell(1,rules.chimes_sequences[1][0]),"interval lock")
	_check(not rules.toggle_damper(2,1) and not rules.bells.request_preview(),"shared warning")
	var clock := rules.bells.remaining
	rules.step(1.)
	_near(rules.bells.remaining,clock,"budget pauses in motion")
	_check(rules.bells.advance(2.93,true)=="runner","roll")
	_check(rules.bells.advance(3.84,true)=="arrived","late arrival")
	_check(not rules.mark_rail(1) and not rules.bells.locked(),"second phrase stays put")
	_check(rules.strike_bell(2,rules.chimes_sequences[1][0]),"second starts")
	rules.step(120.)
	_check(rules.chimes_phrase==1 and rules.chimes_index==0 and rules.chimes_sequences==order,"second timeout preserves bank and identities")
	rules.configure(81,{"relay":"chimes"})
	_check(not rules.bells.timed and rules.bells.mark==-1 and rules.bells.travel==0.,"new session")


func _bank(rules: ThirdTrials) -> void:
	for id: int in rules.chimes_sequences[0]:
		_check(rules.strike_bell(game.player.get_instance_id() if game!=null else 1,id),"legal bank")
		rules.step(.5)


func _demonstration() -> void:
	cases += 1
	await _start()
	var w = game.trial_world
	var k = w.third.keeper
	var props: Props = game.apparatus.third
	var rules: ThirdTrials = k.state
	var b := rules.bells
	var order: Array = rules.chimes_sequences[0]
	var footprint := PhysicsShapeQueryParameters3D.new()
	footprint.collision_mask = 1
	var box := BoxShape3D.new()
	box.size = Vector3(Bells.RAIL+2.21,1.66,1.21)
	footprint.shape = box
	for i in 4:
		var mid := Bells.ORIGINS[i].lerp(Bells.end(i),.5)
		footprint.transform.origin = mid+Vector3.UP*.86
		_check(game.get_world_3d().direct_space_state.intersect_shape(footprint).is_empty(),"swept rail clears static cover %d"%i)
	_check("Read the score" in k.score() and props.bell_pivots.size()==4 and props.bell_shutters.size()==8,"only physical clues")
	_check(not w.perform(game.player,"chimes_read") and k.seen==-1,"desk has range")
	_place(game.player,Props.CHIMES_DESK,Vector3.BACK*2.)
	game.soundscape.captions.enabled = true
	_check(w.interact(game.player) and b.preview==0 and k.seen==0,"read from the desk")
	game._update_hud()
	_check(not game.ui.cards.panel.visible and game.ui.objective_detail_panel.size.x==312,"desk clears first key")
	_check(game.ui.cards.toggle(),"manual guide available")
	for i in 4:
		if i>0:
			_step(Bells.BEAT)
		props.refresh(.1)
		_check(b.preview==i and "REPLAY" in k.score() and "[ %d ]"%(order[i]+1) in k.score(),"visual frame %d"%i)
		var rack = props.belfry
		_check(rack.keys[i].mesh==rack.models[rack.KEYS[order[i]]] and rack.keys[i].mesh==rack.keys[4+i].mesh,"double-sided key %d"%i)
		_check(rack.keys[i].position.z>.38 and rack.keys[4+i].position.z<-.38,"moving key %d"%i)
		_check(game.soundscape.captions.key==k.note_key(order[i],true),"audio label %d"%i)
		_check(w.interact(game.player) and b.preview==i,"repeat cannot interrupt %d"%i)
	paused = true
	_step(Bells.BEAT)
	_check(b.preview==3,"pause")
	paused = false
	_step(Bells.BEAT)
	_check(b.preview<0 and rules.chimes_index==0 and game.noise_memory<=0.,"no score advance or alarm")
	game.soundscape.captions.clear()
	b.muted = 7.
	_check(w.interact(game.player) and b.preview==0,"visual replay")
	_step(Bells.BEAT)
	_check(game.soundscape.captions.key=="" and b.preview==1 and "SILENT" in k.score(),"cut audio preserves symbol")
	var bell: int = order[0]
	_place(game.player,b.position(bell))
	_check(w.interact(game.player) and b.preview<0,"strike stops stale cue")
	props.refresh(.138)
	_check(props.bell_pivots[bell].rotation.z!=0. and props.belfry.strikers[bell].rotation.z!=0.,"articulated bell")
	props.refresh(3.)
	_check(props.bell_pivots[bell].rotation.z==0. and props.belfry.strikers[bell].rotation.z==0.,"asleep")


func _warning() -> void:
	cases += 1
	var lobby := Lobby.preset("custom",286)
	lobby.contract = "third"
	lobby.eye = "ai"
	lobby.count = 5
	lobby.recovery = "final"
	_check(game.start_observance(lobby,"Veil",false)=="","real Register")
	game.set_physics_process(false)
	for actor: EyesSurvivor in game.actors:
		actor.active = false
	game.director.step(25.01)
	await physics_frame
	var state: ThirdTrials = game.director.trial_set.third
	var w = game.trial_world
	_place(game.player,Props.CHIMES_DESK,Vector3.BACK*2.)
	_check(w.interact(game.player) and state.bells.remaining==120.,"extended clock")
	_step(13.)
	w.interact(game.player)
	_near(state.bells.remaining,107.,"no refill on replay")
	var wrong: int = state.chimes_sequences[0][1]
	_place(game.player,Props.BELL_POSITIONS[wrong])
	w.interact(game.player)
	_check(game.shadows.size()==1,"register alarm")
	state.step(107.)
	_check(state.bells.rest==4. and "Retry" in w.hint(game.player),"refuge")
	game._update_shadows(.11)
	_check(game.shadows.size()==1 and game.shadows[0].node.state=="dissolve","release on timeout")


func _listener() -> void:
	cases += 1
	await _start()
	var w = game.trial_world
	var k = w.third.keeper
	var state: ThirdTrials = k.state
	var wrong: int = state.chimes_sequences[0][1]
	var at := state.bells.position(wrong)
	_place(game.player,at)
	var before: float = game.director.energy
	_check(w.interact(game.player,-1) and state.damper==wrong,"manual damper")
	_check(not w.perform(game.player,"chimes_strike",wrong),"expected error")
	_check(game.shadows.size()==1,"attract once")
	if game.shadows.is_empty():
		return
	var echo: Hunter = game.shadows[0].node
	_check(echo.kind=="Listener" and echo.called_by_bell and echo.state=="arrive" and echo.arrival.visible,"warned alarm")
	_near(game.director.energy,before,"no Eye command")
	_near(game.noise_memory,10.,"wrong remains loud")
	_check(game.metrics.shadows_called==0 and echo.warmup==2. and echo.hearing==2.5,"no paid summon credited")
	_check(echo.evidence==at+Vector3.UP*1.86 and echo.locked==null,"origin with no subject")
	var origin := echo.global_position
	_check(origin.distance_to(at)>=5.8,"arrival routed away from player")
	_place(game.player,at,Vector3(1.,.04,1.))
	game.player.active = true
	game._update_shadows(.4)
	_check(echo.warmup>1.5 and echo.evidence==at+Vector3.UP*1.86 and game.player.health==100.,"no tracking or instant wound")
	game._update_shadows(1.61)
	_check(echo.state=="listen" and echo.locked==null,"listens to sample")
	game.player.active = false
	state.bells.alarm_left = 0.
	state.step(.55)
	w.interact(game.player)
	_check(game.shadows.size()==1,"no duplicate Listener")
	echo.hearing = 0.
	var old := echo.evidence
	state.step(.55)
	var first: int = state.chimes_sequences[0][0]
	_place(game.player,state.bells.position(first))
	w.interact(game.player,-1)
	w.interact(game.player)
	_check(echo.hearing==0. and echo.evidence==old,"correct damped avoids patrol")
	state.step(.55)
	_place(game.player,at)
	_check(w.interact(game.player) and echo.hearing>0. and echo.evidence==at+Vector3.UP*1.86,"undamped samples actual source")
	echo.advance(6.)
	_check(echo.memory<=0. and echo.hearing<=0. and echo.locked==null,"sample expires")
	await _start()
	game._place_hunter(Vector3(0,0,9),"Hollow")
	game._place_hunter(Vector3(2,0,9),"Reflection")
	state = game.director.trial_set.third
	var bad: int = state.chimes_sequences[0][1]
	_place(game.player,state.bells.position(bad))
	game.trial_world.interact(game.player)
	_check(game.shadows.size()==2 and state.bells.alarm_left==0.,"population cap includes all species")


func _lesson() -> void:
	cases += 1
	game.start_match("practice","Keeper","story",286,"third","chimes")
	game.set_physics_process(false)
	await physics_frame
	var w = game.trial_world
	var k = w.third.keeper
	var s: ThirdTrials = k.state
	_check(s.bells.automatic and not s.bells.timed and game.powers==null,"workshop shutters")
	var first: int = s.chimes_sequences[0][0]
	_place(game.player,s.bells.position(first))
	_check(w.interact(game.player) and s.damper==first and game.noise_memory==1.,"auto follows valid choice")
	s.step(.5)
	w.interact(game.player,-1)
	_check(not s.bells.automatic and s.damper==-1,"manual takeover")
	s.step(.5)
	_place(game.player,Props.CHIMES_DESK,Vector3.BACK*2.)
	_check(w.interact(game.player,-1) and s.bells.automatic,"restore at desk")
	s.step(.5)
	_place(game.player,s.bells.position(first))
	w.interact(game.player)
	_check(s.chimes_index==0 and game.noise_memory==10.,"auto cannot correct an answer")
	_check(k.lesson!=null and game.shadows.is_empty() and game.metrics.shadows_called==0,"lesson separate")
	if k.lesson==null:
		return
	var pupil: Hunter = k.lesson
	var p := pupil.global_position
	for i in 245:
		k.step(1./60.)
	_check(pupil.global_position.distance_to(p)>.6 and pupil.velocity.slide(Vector3.UP).length()<2.,"slower pursuit")
	game.player.global_position = pupil.global_position
	game.player.noise = 1.
	game._report_noise(game.player.target_point(),1.)
	_check(pupil._perceive()==null and pupil.evidence==game.player.target_point(),"responds to sound without a target")
	for i in 1340:
		k.step(1./60.)
	_check(k.lesson==null and game.player.health==100. and game.shadows.is_empty(),"no harm or lingering creature")
	await _start()
	_check(not game.director.trial_set.third.bells.automatic and game.trial_world.third.keeper.seen==-1,"lesson cleared")


func _target() -> Vector3:
	for x in [-4,4,-5,5,-3,3]:
		for z in [13,15,12,16,14]:
			var ray: Vector3 = Vector3(x,0,z)-game.socket_points[game.director.eye_socket]
			game.eye_yaw = atan2(-ray.x,-ray.z)
			game.eye_pitch = clampf(atan2(ray.y,Vector2(ray.x,ray.z).length()),-1.4,.35)
			game._update_eye_rotation()
			var hit: Dictionary = game._aimed_floor()
			if not hit.is_empty() and game.powers.preview("witness",hit.position)=="rail" and game.powers.preview("blackout",hit.position)=="mute":
				return hit.position
	return Vector3.INF


func _powers() -> void:
	cases += 1
	await _start("third","eye")
	game._set_socket(2,true)
	await physics_frame
	var powers = game.powers
	var at := _target()
	_check(at.is_finite(),"both commands previewed from visible floor")
	if not at.is_finite():
		return
	var s: ThirdTrials = game.director.trial_set.third
	var id: int = powers.bell_rail(at)
	var energy: float = game.director.energy
	_check(powers.issue("witness",at) and s.bells.mark==id and id>=0,"plant by the carriage")
	_near(game.director.energy,energy-TrialDirector.POWER_SPECS.witness.cost,"usual price")
	_check(powers.bell_rail(at)==-1 and s.bells.travel==0.,"once and only between phrases")
	_check(powers.issue("blackout",at),"interrupt demo")
	powers.step(2.)
	_check(s.bells.muted==0.,"warning precedes silence")
	powers.step(.4)
	_check(s.bells.muted==7.,"preview alone muted")
	paused = true
	powers.step(9.)
	paused = false
	_check(s.bells.muted==7.,"outage freezes")
	powers.step(7.01)
	_check(powers.dark_left<=0. and s.bells.muted==0.,"sound restored")


func _shift(obstruct: bool) -> void:
	cases += 1
	await _start("third","squad")
	var w = game.trial_world
	var k = w.third.keeper
	var s: ThirdTrials = k.state
	var props: Props = game.apparatus.third
	var marker: int = s.chimes_sequences[1][0]
	var start := s.bells.position(marker)
	var finish := Bells.end(marker)
	var agent: Dictionary = game.bots[0]
	for actor: EyesSurvivor in game.actors:
		_place(actor,Props.CHIMES_DESK,Vector3.BACK*2.)
	_check(s.mark_rail(marker),"arm")
	_bank(s)
	props.refresh(.1)
	_check("STEP BACK"==props.belfry.legends[marker*2].text,"marked plate")
	paused = true
	w.step(6.)
	paused = false
	_check(s.bells.warning==Bells.WARNING and s.bells.travel==0.,"hold")
	if obstruct:
		agent.actor.downed = true
		_place(agent.actor,finish)
		w.step(3.)
		_check(s.bells.travel==0. and not s.bells.locked(),"downed actor at far stop")
		return
	w.step(3.)
	props.refresh(.08)
	var middle := s.bells.position(marker)
	_check(middle!=start and middle!=finish and props.belfry.trucks[marker].position==middle,"coincident carriage")
	_check(not s.strike_bell(2,marker),"in transit")
	w.step(1.)
	props.refresh(.22)
	_check(s.bells.position(marker)==finish and props.belfry.trucks[marker].position==finish,"real stop")
	_check(props.belfry.legends[marker*2].text=="OPEN" and props.bell_pivots[marker].mesh==props.belfry.models[props.belfry.CASTINGS[marker]],"identity")
	_check(w.third.event_position({"bell":marker})==finish,"new acoustic anchor")
	agent.chimes_seen_phrase = 1
	_check(w.assign_slot(agent,"relay") and agent.target.distance_to(finish)<1.,"informed bot replans")
	_place(game.player,start)
	_check(not w.perform(game.player,"chimes_strike",marker),"old range invalid")
	_place(game.player,finish)
	_check(w.nearest(game.player).index==marker and w.interact(game.player) and s.chimes_index==1 and game.last_noise==finish,"strike at moved bell")
	_check(not w.perform(game.player,"chimes_auto"),"team never auto")
	# Entry after motion started catches the wheel at its current position.
	await _start()
	s = game.director.trial_set.third
	s.mark_rail(0)
	_bank(s)
	w = game.trial_world
	w.step(2.84)
	var brake := s.bells.travel
	_place(game.player,Bells.end(0))
	w.step(2.)
	_check(brake>0. and brake<Bells.RAIL and s.bells.travel==brake and not s.bells.locked(),"mid-slide entry")
