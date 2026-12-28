extends "res://tests/test_inspection_hall.gd"
## Both plan variants, safety interlock, line of sight, map and release.
## The input-only proof for complete visits lives in test_record_routes.gd.
const Layout = preload("res://scripts/record_plan.gd")
const Wing = preload("res://scripts/record_wing.gd")


func _run() -> void:
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.set_physics_process(false)
	var answers := {}
	for realm: String in Layout.NAMES:
		for seed_code in [271126,271127]:
			game.start_match("survivor","Keeper","standard",seed_code,realm)
			game.director.step(8.1)
			game.player.set_physics_process(false)
			game.soundscape.set_enabled(false)
			await _sync()
			for room: Wing in game.hall.passage.rooms:
				cases += 1
				if seed_code==271126:
					_check_threshold(room)
					_check_detail(room)
				answers[room.plan.clue()] = true
				await _interlock(room)
				await _ownership(room)
			game._return_to_menu()
			await process_frame
			_check(game.ui.record_view.is_empty(),"record map clears between rounds")
	_check(cases==16 and answers.size()>=12,"two opposite variants and distinct clues")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Record wings: %d layouts, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)


func _sync() -> void:
	await physics_frame
	await physics_frame


func _at(room: Wing, pos: Vector2) -> Vector3:
	return room.to_global(room.plan.point(pos,0.01))


func _check_detail(room: Wing) -> void:
	var plan := room.plan
	var detail := room.works.furnishings
	var visible := 0
	var hidden := 0
	var leaked := 0
	var arch: Array[Vector3] = []
	for z in [-1.97,-0.75,0.0,0.75,1.97]:
		for h: float in [0.07,1.34,2.81]:
			arch.append(_at(room,Vector2(0.01,z))+Vector3.UP*h)
	# If the projection rejects an entrance, every actual ray to its
	# corners, edges and centre must hit architecture first.
	for depth: float in [-8.,0.,8.,12.8,14.,plan.outer-4.0,plan.outer+2.0]:
		for z in [-13.,-9.,-4.,0.,4.,9.,13.]:
			for y in [0.91,1.73,3.8,4.14]:
				var eye := room.to_global(Vector3(depth*plan.side,y,z))
				room.passage.update_visibility(eye)
				if detail.visible:
					visible += 1
				else:
					hidden += 1
					for goal in arch:
						if game.has_sight(eye,goal):
							leaked += 1
	_check(leaked==0 and visible>30 and hidden>45,plan.title+" only culls obstructed views (%d shown, %d hidden, %d leaks)"%[visible,hidden,leaked])
	room.passage.update_visibility(_at(room,Vector2(-3,0))+Vector3.UP*1.65)
	_check(detail.visible and room.visible and detail.get_child_count()==2,plan.title+" reveals the full dressing from its landing")


func _check_threshold(room: Wing) -> void:
	var p := room.plan
	var decay = game.hall.get_node("EnvironmentalDecay")
	for side: int in [-1,1]:
		var pool := _at(room,Vector2(8.15,side*12.68))
		_check(decay.contains_water(pool) and not decay.contains_water(pool+Vector3.UP*2.8),p.title+" wet floor at deck height")
	for offset in [-1.6,0.0,1.6]:
		for lift: float in [0.65,1.55,2.4]:
			var start := _at(room,Vector2(-1,offset))+Vector3.UP*lift
			var finish := _at(room,Vector2(1.75,offset))+Vector3.UP*lift
			_check(game.has_sight(start,finish),p.title+" physical doorway")
	# Raw decoration meshes have no bodies. Check their actual triangles so
	# a painted wall cannot make an otherwise traversable entry look sealed.
	for title in ["Hardware","Relief","Marquetry","Firmament"]:
		var panel := room.passage.get_node_or_null(title) as MeshInstance3D
		if panel == null:
			_check(title=="Firmament" and p.realm!="void",p.title+" expected panels")
			continue
		var faces := panel.mesh.generate_triangle_mesh()
		for offset in [-1.6,0.0,1.6]:
			for lift: float in [0.65,1.55,2.4]:
				var start := panel.to_local(_at(room,Vector2(-1,offset))+Vector3.UP*lift)
				var finish := panel.to_local(_at(room,Vector2(1.75,offset))+Vector3.UP*lift)
				_check(faces.intersect_segment(start,finish).is_empty(),p.title+" unobstructed view through "+title)


func _interlock(room: Wing) -> void:
	var p := room.plan
	var before := room.opened
	var entrance := _at(room,Vector2(1,0))
	game.player.global_position = entrance
	room.step(0.01)
	game.ui.minimap.show()
	game._update_hud()
	_check(game.ui.record_view.get("title","")==p.title,p.title+" opens the local map")
	_check(not game.ui.record_view.has("answer") and game.ui.record_view.items.size()==2,p.title+" does not give the solution")
	_check(room.in_area(entrance) and not room.in_area(entrance+Vector3.UP*5),p.title+" identifies the correct elevation")
	await _check_geometry(room)
	paused = true
	var time := room.timer
	room.step(60)
	_check(room.timer==time and not room.eligible(game.player),p.title+" pauses all movement and actions")
	paused = false
	room.step(time+0.01)
	_check(room.state=="warning" and room.timer>=3,p.title+" warns before a change")
	room.step(Wing.WARN)
	room.step(Wing.LIFT)
	_check(room.state=="clear",p.title+" opens the alternate door first")
	for k in [-1,1]:
		_check(not room.passage.obstacles.has(p.footprint(p.gate(k))),p.title+" open corridors on map")
	var centre := _at(room,p.gate(before).get_center())
	game.player.global_position = centre
	game.player.downed = true
	room.step(3)
	_check(room.state=="clear",p.title+" waits for a crawling survivor")
	game.player.downed = false
	game.player.global_position = entrance
	room.step(1.0)
	room.step(0.68)
	_check(room.state=="closing" and room.travel<0.7,p.title+" clear tracks allow descent")
	game.player.global_position = centre+Vector3.RIGHT*1.14
	room.step(0.01)
	_check(room.state=="reversing",p.title+" late movement reverses the descending gate")
	room.step(Wing.LIFT)
	_check(room.state=="clear" and room.reversals==1,p.title+" reopens fully")
	game.player.global_position = entrance
	room.step(1.5)
	room.step(Wing.LIFT)
	_check(room.state=="rest" and room.opened==-before and room.changed==1,p.title+" swaps north and south safely")
	await _check_geometry(room)


func _check_geometry(room: Wing) -> void:
	var p := room.plan
	await _sync()
	var start := _at(room,Vector2(-1,0))
	for k in [-1,1]:
		var threshold := _at(room,p.gate(k).get_center())
		var cell := Vector2i(roundi(threshold.x),roundi(threshold.z))
		var ray := threshold+Vector3.UP*1.26
		var shut: bool = room.opened!=k
		_check(game.navigation.is_point_solid(cell)==shut,p.title+" gate collision and grid agree")
		_check(game.hall.cover.has(p.footprint(p.gate(k)))==shut,p.title+" correct map cover")
		_check(game.has_sight(ray-Vector3.RIGHT*1.11,ray+Vector3.RIGHT*1.11)!=shut,p.title+" actual sight follows the moving geometry")
	for shelf in p.shelves:
		var goal := _at(room,shelf-Vector2(1.28,0))
		_check(not game._path(start,goal).is_empty() and not game._path(goal,start).is_empty(),p.title+" keeps a route to both supports")
	var centre := _at(room,p.pit().get_center())
	_check(game.navigation.is_point_solid(Vector2i(roundi(centre.x),roundi(centre.z))),p.title+" closed until repaired")


func _ownership(room: Wing) -> void:
	var p := room.plan
	var actor: EyesSurvivor = game.player
	actor.global_position = _at(room,p.shelves[0]-Vector2(1.28,0))
	actor.guarding = true
	_check(not room.interact(actor),p.title+" occupied hands cannot take the support")
	actor.guarding = false
	actor.carrying = 0
	_check(not room.interact(actor),p.title+" no double carry")
	actor.carrying = -1
	_check(room.interact(actor),p.title+" reachable at the correct height")
	actor.global_position = _at(room,p.gate(room.opened).get_center())
	_check(room.release(actor) and not room.dropped[0],p.title+" tracks recall dropped cargo")
	actor.global_position = _at(room,p.shelves[0]-Vector2(1.28,0))
	_check(room.interact(actor),p.title+" can reclaim after unsafe drop")
	actor.global_position = _at(room,Vector2(-1,0))
	room.step(0.01)
	_check(room.held<0 and room.works.bars[0].position==room.works.home[0],p.title+" support returns after leaving")
	actor.global_position = _at(room,p.shelves[1]-Vector2(1.28,0))
	_check(room.interact(actor),p.title+" lift the second support")
	game.trial_world.release(actor)
	_check(room.held<0 and not game.trial_world.has_cargo(actor),p.title+" release on loss")
