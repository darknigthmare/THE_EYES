extends "res://tests/test_inspection_hall.gd"
## Connected path proof, intervention admission, retreat, a real fall and
## a running cage, using sober inputs and the same scene as the campaign.
const S = preload("res://scripts/span_record.gd")
const Works = preload("res://scripts/weighbridge.gd")


func _proof() -> void:
	cases += 1
	var r := Rules.new()
	for seed_value in range(1,151):
		r.configure("illusions",seed_value)
		var s := r.span
		for row in 3:
			for k in range(3*row,3*row+3):
				_check(s.destination(k)<0,"active protected")
			if row<2:
				var next := 3*(row+1)+s.target[row+1]
				var other := s.destination(next)
				_check(other>=0 and s.order(next) and s.destination(next)<0,"one announced shift")
				s.age(S.CALL-.04)
				_check(s.correct(next) and s.wait>S.SWAP,"warning before movement")
				if seed_value%2:
					s.occupied = 1<<other
				s.age(.06)
				s.age(S.SWAP)
				_check(s.correct(other)==(seed_value%2==0) and s.correct(next)!=s.correct(other),"occupancy or valid exchange")
				_check(not s.order(other),"no repeat on this bank")
				s.occupied = 0
			var answer := -1
			var good := 0
			for i in 3:
				if r.hint().contains(r.stations()[i].label):
					good += 1
					answer = i
			_check(good==1,"one marked path")
			if answer<0:
				return
			var key := row*3+answer
			var at := S.centre(key)
			r.interact(answer)
			_check(s.state(key)==S.State.CERTIFIED,"tested is stable")
			r.step(.56,at,false,0.,false)
			r.hand_over()
			r.step(.54,at,false,0.,false)
			_check(s.known(key) and r.stage==row,"retain proof only")
			r.step(.48,at,false,0.,false)
			_check(s.state(key)==S.State.LOCKED and s.recorded[row]==answer,"permanent record")
		_check(r.completed and r.errors==0,"reachable path")
	r.configure("illusions",251)
	_check(not r.shift_span(-1) and not r.shift_span(9),"invalid tile request")
	var s := r.span
	_check(r.shift_span(3),"reserve future tile")
	var original := s.marks.duplicate()
	r.interact(s.target[0])
	r.step(1.05,S.centre(s.target[0]),false,0.,false)
	r.step(4.,Rules.SPAWN,false,0.,false)
	_check(s.swapping<0 and s.marks==original,"newly active bank cancels the order")
	r.step(S.WINDOW,Rules.SPAWN,false,0.,false)
	_check(r.stage==1 and r.errors==1 and s.left==S.WINDOW,"crossing bell retains lock")


func _physics() -> void:
	cases += 1
	await _start("illusions")
	var hall = game.hall
	var r: Rules = hall.rules
	var s := r.span
	var w: Works = hall.works
	var actor: EyesSurvivor = game.player
	var bad := (s.target[0]+1)%3
	var at := S.centre(bad)
	_check(w.beds.size()==9 and w.weights.size()==18 and w.planted.size()==18 and hall.fixtures.is_empty(),"real bed assemblies")
	_place(at)
	hall.interact()
	hall.advance(.27)
	_check(s.state(bad)==S.State.WARNING and r.errors==0,"warning before fracture")
	_check(w.weights[2*bad].position.y+.84<w.weights[2*bad+1].position.y,"late image")
	_check(w.veins.visible and w.veins.multimesh.visible_instance_count>0,"visible split")
	_place(at+Vector3.BACK*2.)
	hall.advance(.95)
	_check(r.errors==0 and s.warning<0 and s.fallen<0 and not w.veins.visible,"retreat cancels failure")
	_place(at+Vector3.BACK*.47)
	hall.advance(1.01)
	_check(s.state(bad)==S.State.COLLAPSED and r.errors==1 and w.low==bad,"only the faulty bed falls")
	_check(hall._nearest(actor)<0 and not r.turn_winch() and not r.probe(at),"no remote recovery")
	var bottom := 1.
	for i in 100:
		await physics_frame
		actor._physics_process(1./60.)
		hall.advance(1./60.)
		bottom = minf(bottom,hall.to_local(actor.global_position).y)
		if actor.is_on_floor() and s.at_shelf:
			break
	_check(absf(bottom+S.DROP)<.04 and s.at_shelf and hall._nearest(actor)==0,"walkable recovery shelf")
	hall.interact()
	_check(s.rising==0. and r.errors==1,"unmatched dial blocks winding")
	for i in 2:
		if s.wheel!=s.target[0]:
			hall.alternate(actor)
	_check(s.wheel==s.target[0] and hall.points[0].lit,"winch detents")
	hall.interact()
	_check(s.rising>0. and not r.turn_winch(),"one release")
	var previous := bottom
	var upward := true
	for i in 103:
		await physics_frame
		actor._physics_process(1./60.)
		hall.advance(1./60.)
		var y: float = hall.to_local(actor.global_position).y
		upward = upward and y>=previous-.03 and y<previous+.08
		previous = y
	_check(upward and absf(previous)<.05 and s.fallen<0 and r.errors==1,"continuous ride to deck")
	_check(actor.health==100 and r.stage==0 and not actor.eliminated,"no unannounced severe variant")
	_place(S.centre(s.target[0]))
	hall.interact()
	hall.advance(1.1)
	_check(hall.map_points().size()==4 and hall.points.size()==3 and hall.map_points()[-1].label=="LOCKED","route record is separate from controls")
	_check(r.stage==1 and w.notices[s.target[0]].text=="LOCKED","return to completed bank")
	game._return_to_menu()



func _eye() -> void:
	cases += 1
	game.start_match("eye","Keeper","standard",Rules.IDS.find("illusions")+1,"inspection")
	game.director.step(20.)
	game.socket_warning_left = 0.
	for actor in game.actors:
		actor.set_physics_process(false)
	await physics_frame
	var hall = game.hall
	var p = game.powers
	var at := Vector3.INF
	for index in [2,1,3,0]:
		game._set_socket(index,true)
		for tile in range(3,9):
			var ray: Vector3 = hall.to_global(S.centre(tile))-game.socket_points[index]
			game.eye_yaw = atan2(-ray.x,-ray.z)
			game.eye_pitch = atan2(ray.y,Vector2(ray.x,ray.z).length())
			game._update_eye_rotation()
			var hit: Dictionary = game._aimed_floor()
			if not hit.is_empty() and p.preview("blackout",hit.position)=="switch":
				at = hit.position
				break
		if at.is_finite():
			break
	_check(at.is_finite(),"future plate through real camera")
	if at.is_finite():
		var energy: float = game.director.energy
		var id: int = p.tile_at(at)
		var s: S = hall.rules.span
		var rider: EyesSurvivor = game.inspection.operator
		var home := rider.global_position
		rider.global_position = at
		_check(p.tile_at(at)<0,"no announcement underfoot")
		rider.global_position = home
		_check(p.issue("blackout",at) and s.swapping==id and not p.issue("blackout",at),"one intervention")
		_check(game.director.energy==energy-30.,"one charge")
		hall.advance(2.94,rider)
		_check(s.wait>S.SWAP and hall.works.notices[id].text=="SWITCH","three seconds of notice")
		var before := s.marks.duplicate()
		rider.global_position = at
		hall.advance(.25,rider)
		_check(s.swapping<0 and s.marks==before,"occupation during alarm cancels")
	game._return_to_menu()


func _scout() -> void:
	cases += 1
	game.start_match("squad","Keeper","standard",Rules.IDS.find("illusions")+1,"inspection")
	game.director.step(20.)
	game.squad_world.step(.01)
	game.squad_world.set_order("follow")
	game.inspection._select_operator()
	for actor in game.actors:
		actor.set_physics_process(false)
	await physics_frame
	var hall = game.hall
	var w: Works = hall.works
	_place(S.centre(1)+Vector3.BACK*1.78)
	hall.alternate(game.player)
	_check(hall.map_points()[1].marked and not hall.points[1].has("marked"),"local map annotation")
	var mate := w.scout
	_check(mate!=null and w.span.chalk==1 and not w.span.known(1),"scout order")
	if mate!=null:
		var i: int = game.bots.find_custom(func(d): return d.actor==mate)
		var start := mate.global_position
		for j in 340:
			if w.scout==null:
				break
			game.squad_world.drive_bot(game.bots[i],i,1./60.)
			mate._physics_process(1./60.)
			hall.advance(1./60.,game.player)
			await physics_frame
		_check(mate.global_position.distance_to(start)>4. and hall._nearest(mate)==1,"scout walks")
		_check(w.span.known(1) and w.scout==null and hall.rules.stage==0 and hall.rules.errors==0,"report alone never banks or drops a tile")
		_check(hall.points[1].lit==w.span.correct(1),"honest scout")
	game._return_to_menu()


func _run() -> void:
	_proof()
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.qa_capture = "fixture"
	game.qa_done = true
	game.mute_requested = true
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	await _physics()
	await _scout()
	await _eye()
	game.queue_free()
	await process_frame
	await process_frame
	print("Bridge of Illusions: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)
