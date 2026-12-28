extends "res://tests/test_inspection_hall.gd"
## Reading, a commitment and the threshold are three separate actions.
## Exercise every orientation, answer lane and wrong answer in every bank.
const G = preload("res://scripts/glass_record.gd")
const House = preload("res://scripts/glass_gallery.gd")


func _threshold(g: G, door: Vector3) -> void:
	_check(not g.cross(door+Vector3.BACK*.73,true),"early entry is ignored")
	g.tick(G.TRAVEL+.1)
	_check(not g.cross(door+Vector3.FORWARD*.65,true),"no credit for starting behind")
	g.cross(door+Vector3.BACK*.36,true)
	_check(not g.cross(door+Vector3.FORWARD*.68,false),"no aerial credit")
	g.cross(door+Vector3.BACK*.51,true)
	_check(not g.cross(door+Vector3(1.,0,-.55),true),"jamb excluded")
	g.cross(door+Vector3.BACK*.45,true)
	g.cross(Vector3.INF,true)
	_check(not g.cross(door+Vector3.FORWARD*.68,true),"discontinuity cancels crossing")
	g.cross(door+Vector3.BACK*.45,true)
	_check(g.cross(door+Vector3.FORWARD*.49,true),"crossing registered")


func _sheets() -> void:
	for code in 216:
		cases += 1
		var pattern: Array[int] = []
		var value := code
		for i in 3:
			pattern.append_array([value%3,value/3%2,0])
			value /= 6
		var g := G.new(pattern)
		for bank in 3:
			var genuine := -1
			for i in 3:
				if g.evidence(i)==G.TURN[g.source[bank]]+" / scratch":
					_check(genuine<0,"one genuine")
					genuine = i
			_check(genuine>=0 and g.row==bank,"a genuine answer")
			var false_lane := (genuine+1+code%2)%3
			_check(not g.pin(3) and not g.open(3) and not g.mark(-1),"invalid lane refused")
			_check(g.pin(false_lane) and not g.open(false_lane) and g.chalk<0,"a bad reading clears chalk")
			g.tick(G.WARNING-.001)
			_check(g.active()<0 and g.mistake==false_lane and not g.open(genuine),"first a knock")
			_check(g.tick(.012)==false_lane and g.tick(.1)<0 and not g.mark(0),"only one release")
			g.tick(G.RELEASE+G.LINGER)
			_check(g.active()<0 and g.pin(genuine) and g.mark(genuine) and not g.mark(false_lane),"one deception")
			g.tick(NAN)
			_check(g.delay==G.CALL+G.DECOY and g.tick(G.CALL-.05)<0,"call holds")
			_check(g.tick(.08)==genuine and g.evidence(genuine).ends_with("scratch"),"false witness leaves the mark")
			g.unmark(genuine)
			_check(g.active()<0 and g.open(genuine) and not g.open(false_lane),"one committed answer")
			_threshold(g,G.frame(bank,genuine))
			_check(g.chalk<0 and g.height(bank)>G.CLEARANCE,"completed row stays clear")
		_check(not g.open(0) and not g.pin(0) and not g.mark(0) and g.tick(1.)<0,"retired")
	var r := Rules.new()
	r.configure("mirrors",271126)
	r.interact(1)
	r.gallery.pin(1)
	r.step(G.WINDOW+.05,Rules.SPAWN,false,0.,false)
	_check(r._selected<0 and r.errors==1 and r.gallery.chalk<0 and r.gallery.left==G.WINDOW,"reading deadline")
	var lane := r.gallery.truth[0]
	r.interact(lane)
	_check(not r.false_witness(lane),"inspected plate protected")
	r.interact(lane)
	r.hand_over()
	r.step(G.WINDOW+.05,Rules.SPAWN,false,0.,false)
	_check(r.errors==1 and r.gallery.locked[0]==lane and not r.false_witness(1),"handover and deadline preserve commitment")
	_check(r.stations()[lane].label=="OPEN","a replacement sees the open gate")


func _ray(row: int,lane: int) -> bool:
	var point: Vector3 = game.hall.to_global(G.frame(row,lane))+Vector3.UP*1.1
	return game.has_sight(point+Vector3.BACK,point+Vector3.FORWARD)


func _act(lane: int, actor: EyesSurvivor) -> void:
	actor.global_position = game.hall.to_global(game.hall.points[lane].position+Vector3.UP*.01)
	game.hall.interact(actor)


func _physical() -> void:
	cases += 1
	game.start_match("survivor","Keeper","standard",Rules.IDS.find("mirrors")+1,"inspection")
	game.director.step(20.)
	var hall = game.hall
	var house: House = hall.works
	var r: Rules = hall.rules
	var g := r.gallery
	var actor: EyesSurvivor = game.player
	actor.set_physics_process(false)
	await physics_frame
	_check(house!=null and house.plates.size()==9 and hall.fixtures.is_empty(),"nine actual plates")
	_check(house.grid==game.navigation,"shared grid")
	for row in 3:
		for i in 3:
			_check(not _ray(row,i),"solid sash")
			var pane := house.plates[row*3+i]
			_check(pane.is_in_group("Silver") and pane.get_parent()==house.leaves[row*3+i],"front follows lift")
		var lane := g.truth[row]
		var point := G.frame(row,lane)
		var bad := (lane+1)%3
		_act(bad,actor)
		hall.alternate(actor)
		_check(g.chalk==bad and house.chalk.visible and "MARK" in house.notices[(row*3+bad)*2].text,"chalk visible")
		_act(bad,actor)
		hall.advance(G.WARNING-.02,actor)
		_check(house.phantom==null and g.mistake==bad,"warning before release")
		hall.advance(.12,actor)
		_check(house.phantom!=null and house.phantom.puppet.costume!=null and game.actors.size()==1,"double has no authority")
		hall.advance(2.2,actor)
		_check(house.phantom==null and r.stage==row and r.errors==row+1,"error resets only reading")
		_act(lane,actor)
		_act(lane,actor)
		_check(g.locked[row]==lane and r.stage==row,"commit without checkpoint")
		hall.advance(.43,actor)
		await physics_frame
		_check(not _ray(row,lane),"still in contact")
		hall.advance(.69,actor)
		await physics_frame
		_check(_ray(row,lane) and not _ray(row,bad),"only one aperture")
		var origin: Vector3 = hall.to_global(point)
		for z in [floori(origin.z),ceili(origin.z)]:
			var cell := Vector2i(roundi(origin.x),z)
			_check(not house.grid.is_point_solid(cell),"open grid")
		_check(not hall.cover.has(house._footprint(row,lane)) and hall.cover.has(house._footprint(row,bad)),"open map")
		for depth in [.77,.04,-.54]:
			actor.global_position = hall.to_global(point+Vector3(.0,.01,depth))
			hall.advance(1./60.,actor)
		_check(r.stage==row+1,"banked after crossing")
	_check(r.completed and r.stage==3 and actor.health==100.,"complete without phantom damage")
	game._return_to_menu()
	await process_frame


func _eye() -> void:
	cases += 1
	game.start_match("eye","Keeper","standard",Rules.IDS.find("mirrors")+1,"inspection")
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
		var point: Vector3 = hall.to_global(Vector3(0,0,8.05))
		var ray: Vector3 = point-game.socket_points[index]
		game.eye_yaw = atan2(-ray.x,-ray.z)
		game.eye_pitch = atan2(ray.y,Vector2(ray.x,ray.z).length())
		game._update_eye_rotation()
		var hit: Dictionary = game._aimed_floor()
		if not hit.is_empty() and p.preview("blackout",hit.position)=="double":
			at = hit.position
			break
	_check(at.is_finite(),"aimed at a reachable plate")
	if at.is_finite():
		var cost: float = game.director.energy
		var actor: EyesSurvivor = game.inspection.operator
		var id: int = p.frame_at(at)
		_check(p.issue("blackout",at) and hall.rules.gallery.false_frame==id,"aim sets an imitation")
		_check(not p.issue("blackout",at) and game.director.energy==cost-30.,"one charge")
		hall.advance(G.CALL-.05,actor)
		_check(hall.works.phantom==null and hall.rules.gallery.active()<0,"advance warning")
		hall.advance(.23,actor)
		_check(hall.works.phantom!=null and hall.rules.gallery.active()==id,"paid release")
		_act(id,actor)
		_check(hall.works.phantom==null and p.frame_at(at)<0 and hall.rules._selected==id,"inspection dispels without refund")
	game._return_to_menu()


func _reader() -> void:
	cases += 1
	game.start_match("squad","Keeper","standard",Rules.IDS.find("mirrors")+1,"inspection")
	game.director.step(20.)
	game.squad_world.step(.01)
	game.squad_world.set_order("follow")
	game.inspection._select_operator()
	for actor in game.actors:
		actor.set_physics_process(false)
	await physics_frame
	var hall = game.hall
	var house: House = hall.works
	_place(hall.points[1].position)
	hall.alternate(game.player)
	var ally := house.reader
	_check(ally!=null and hall.rules._selected<0 and hall.rules.gallery.chalk==1,"report requested")
	if ally!=null:
		var idx: int = game.bots.find_custom(func(d): return d.actor==ally)
		var data: Dictionary = game.bots[idx]
		var start := ally.global_position
		for i in 300:
			if house.reader==null:
				break
			game.squad_world.drive_bot(data,idx,1./60.)
			ally._physics_process(1./60.)
			hall.advance(1./60.,game.player)
			await physics_frame
		_check(start.distance_to(ally.global_position)>4. and hall._nearest(ally)==1,"reader walks to the plate")
		_check(house.reader==null and hall.rules._selected<0 and hall.rules.stage==0,"report alone never opens")
		_check("Frame 2 has" in hall.rules.feedback and ("scratch" in hall.rules.feedback)==house.books.scratched(0,1),"accurate tactile report")
		hall.alternate(game.player)
		_check(house.books.chalk<0,"remove mark")
		hall.alternate(game.player)
		var other: EyesSurvivor = game.actors[2] if game.actors[2]!=ally else game.actors[1]
		other.global_position = ally.global_position+Vector3.RIGHT*.93
		game.squad_world.state.fall(other.get_instance_id())
		game.squad_world.step(.06)
		_check(ally.get_instance_id() in game.squad_world.assignments.values(),"nearest reader assigned to rescue")
		hall.advance(.01,game.player)
		_check(house.reader==null and house.books.chalk==1,"rescue releases the reader but retains the mark")
	game._return_to_menu()


func _run() -> void:
	_sheets()
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.qa_capture = "fixture"
	game.qa_done = true
	game.mute_requested = true
	game.set_physics_process(false)
	await _physical()
	await _reader()
	await _eye()
	game.queue_free()
	await process_frame
	await process_frame
	print("Mirrors: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)
