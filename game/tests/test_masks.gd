extends "res://tests/test_inspection_hall.gd"
## Staged fitting and deposits. The inspection routes also walk all three
## choices and return through the middle stand using player inputs.
const House = preload("res://scripts/mask_house.gd")
const Marks = preload("res://scripts/face_cycle.gd")
var r: Rules
var house: House


func _timers() -> void:
	for seed_value in [1,2,7,9,10,101,271126,999999]:
		cases += 1
		var desk := Rules.new()
		desk.configure("masks",seed_value)
		var threats := {}
		for round_id in 3:
			var face := desk._threat()
			threats[face] = true
			_check(not desk.crack_face(-1) and not desk.crack_face(3),"unknown cradles")
			desk.interact(face)
			_check(not desk.crack_face(face),"carried mask is safe")
			desk.interact((face+1)%3)
			_check(desk.crack_face(face) and not desk.crack_face((face+2)%3),"single crack")
			desk.step(Marks.NOTICE-.01,Rules.SPAWN,false,0.,false)
			_check(desk.faces.warned==face and desk.faces.split<0 and "Splitting" in desk.hint(),"warning")
			if round_id==0:
				desk.interact(face)
				desk.step(.04,Rules.SPAWN,false,0.,false)
				_check(desk.faces.pending()==-1 and desk.wearing(face),"take during warning")
			else:
				desk.step(.13,Rules.SPAWN,false,0.,false)
				_check(desk.faces.split==face and is_equal_approx(desk.faces.left,Marks.FRACTURE-.12),"carry over excess time")
				_check(desk.stations().filter(func(point): return point.danger).size()==1,"only one listed")
				desk.interact(face)
				_check(not desk.wearing(face) and desk.errors==0 and "Cracked" in desk.hint(),"safe refusal")
				desk.hand_over()
				_check(desk.faces.split==face and not desk.crack_face(0),"no bypass during exchange")
				desk.step(Marks.FRACTURE,Rules.SPAWN,false,0.,false)
				_check(desk.faces.pending()<0 and not desk.crack_face(face),"expiry, no second purchase this round")
				desk.interact(face)
			desk.interact(3)
			desk.interact((face+2)%3)
			_check(desk.wearing(face) and desk._passed,"sealed mask cannot trade")
			desk.interact(4)
			_check(desk.stage==round_id+1 and not desk.wearing(face),"deposit releases face")
		_check(threats.size()==3 and desk.completed and not desk.crack_face(0),"each face once")
	var cycle := Marks.new()
	cycle.mark(1)
	_check(cycle.tick(9.)<0 and cycle.pending()==-1 and cycle.left==0.,"long step skips stale damage")


func _seat(role: String) -> void:
	game.start_match(role,"Keeper","standard",Rules.IDS.find("masks")+1,"inspection")
	game.director.step(24.)
	game.socket_warning_left = 0.
	for actor in game.actors:
		actor.set_physics_process(false)
	await physics_frame
	await physics_frame
	r = game.hall.rules
	house = game.hall.works
	_check(house!=null and r.trial_id=="masks","correct assembly")


func _use(index: int, actor: EyesSurvivor) -> void:
	actor.global_position = game.hall.to_global(r.stations()[index].position+Vector3.UP*.01)
	game.hall.interact(actor)


func _aisles(actor: EyesSurvivor) -> void:
	var shape := PhysicsShapeQueryParameters3D.new()
	shape.shape = actor.collider.shape
	shape.collision_mask = 1
	var space := actor.get_world_3d().direct_space_state
	for lane in 3:
		for lip: float in [0.,1.12,1.43,1.58]:
			var at := Vector3(0,0,-lip)
			var to := r._lane(lane,7.-lip)
			var end := Vector3(0,0,-8.+lip)
			for leg in [[at,to],[to,end]]:
				shape.transform = Transform3D(Basis.IDENTITY,game.hall.to_global(leg[0]+actor.collider.position+Vector3.UP*.025))
				shape.motion = leg[1]-leg[0]
				var range := space.cast_motion(shape)
				_check(range.size()==2 and range[0]>=.9999,"clear aisle from %s to %s"%leg)


func _protection() -> void:
	cases += 1
	await _seat("survivor")
	var actor: EyesSurvivor = game.player
	actor.respawn_shield = 0.
	_aisles(actor)
	_check(house.masks.size()==3 and house.seals.size()==3,"all racks and seals installed")
	for i in 3:
		_use(i,actor)
		_check(r.wearing(i) and actor.worn_face==i,"one wearer")
		_check(house.masks.filter(func(mask): return mask.visible).size()==2,"remove from case")
		_check(house.lamp.visible==(i==2) and house.path.visible==(i==2),"lantern only")
		_check(house.signs[i].visible and house.tags[i].text=="IN USE","case reports owner")
		game._update_hud()
		var shade: ShaderMaterial = game.ui.overlay_material
		_check(shade.get_shader_parameter("face")==float(i+1),"rim reaches player")
		game.ui.settings.reduced_motion = true
		game._update_hud()
		_check(shade.get_shader_parameter("face")==0.,"reduced motion disables rim")
		game.ui.settings.reduced_motion = false
	_use((r._threat()+1)%3,actor)
	_use(3,actor)
	_check(r.errors==1 and actor.health==100. and actor.worn_face<0,"safe demonstration")
	_use(r._threat(),actor)
	_use(3,actor)
	_use(4,actor)
	_check(house.seals[0].visible and not house.seals[1].visible and r.stage==1,"one physical deposit")
	_use((r._threat()+1)%3,actor)
	_use(3,actor)
	_check(r.errors==2 and actor.health==100.-Marks.BITE and r.stage==1 and actor.worn_face<0,"one bite and deposits safe")
	game._return_to_menu()


func _trade() -> void:
	cases += 1
	await _seat("squad")
	_check(game.squad_world.set_order("work"),"send operator from follow")
	game.inspection._select_operator()
	var ally: EyesSurvivor = game.inspection.operator
	_check(ally.is_bot and ally.rig!=null,"team starts with an operator")
	_use(0,ally)
	ally.move_target = ally.global_position+Vector3.BACK*3.
	ally._physics_process(.06)
	_check(is_equal_approx(ally.noise,.42*ally.params.noise*Marks.WALK_NOISE),"actual walking noise")
	ally.bot_sprint = true
	ally._physics_process(.06)
	_check(is_equal_approx(ally.noise,.95*ally.params.noise),"sprinting is audible")
	ally.bot_sprint = false
	ally.velocity = Vector3.ZERO
	game.hall.advance(.01,ally)
	var skull := ally.rig.skull
	_check(house.masks[0].global_position.distance_to(skull.global_position)<.02,"head fitted")
	ally.global_position += Vector3.RIGHT*.2
	game.hall.advance(.01,ally)
	_check(house.masks[0].global_position.distance_to(skull.global_position)<.02,"head follows operator")
	var actor: EyesSurvivor = game.player
	actor.global_position = ally.global_position+Vector3.RIGHT
	game.squad_world.set_order("follow")
	game.inspection._select_operator()
	_check(game.inspection.operator==actor and ally.worn_face<0 and actor.worn_face==0 and r.wearing(0),"close pass to survivor")
	game.squad_world.set_order("work")
	game.inspection._select_operator()
	_check(r.wearing(0) and actor.worn_face<0 and ally.worn_face==0,"return close pass")
	actor.global_position += Vector3.RIGHT*4.
	game.squad_world.set_order("hold")
	game.inspection._select_operator()
	_check(not r.wearing(0) and ally.worn_face<0 and actor.worn_face<0,"no teleported mask")
	_check(house.masks[0].position==House.OFFSET and house.masks[0].visible,"mask returned")
	_use(r._threat(),actor)
	_use(3,actor)
	ally.global_position = actor.global_position+Vector3.RIGHT
	game.squad_world.set_order("work")
	game.inspection._select_operator()
	_check(not r._passed and r._selected<0 and r.stage==0,"no seal passed")
	game._return_to_menu()


func _aim() -> Vector3:
	for socket in [2,3,1,0]:
		game._set_socket(socket,true)
		for dx in [-6.,0.,6.]:
			for dz in [1.,2.,-1.,-2.]:
				var point: Vector3 = game.hall.to_global(Vector3(dx,0,7.+dz))
				var ray: Vector3 = point-game.socket_points[socket]
				game.eye_yaw = atan2(-ray.x,-ray.z)
				game.eye_pitch = atan2(ray.y,Vector2(ray.x,ray.z).length())
				game._update_eye_rotation()
				var hit: Dictionary = game._aimed_floor()
				if not hit.is_empty() and game.powers.preview("blackout",hit.position)=="crack":
					return hit.position
	return Vector3.INF


func _eye() -> void:
	cases += 1
	await _seat("eye")
	var point := _aim()
	_check(point.is_finite(),"actual socket sees a visible cradle")
	if point.is_finite():
		var powers = game.powers
		var start: float = game.director.energy
		var id: int = powers.mask_at(point)
		_check(powers.issue("blackout",point) and r.faces.warned==id,"aimed warning")
		_check(not powers.issue("blackout",point) and powers.warned==r.faces.left and game.director.energy==start-30.,"one cost")
		var actor: EyesSurvivor = game.inspection.operator
		game.hall.advance(2.45,actor)
		_check(r.faces.split==id and house.masks[id].material_overlay==house.cracks,"visible crack")
		_use(id,actor)
		_check(actor.worn_face<0 and r.errors==0,"cracked admission blocked")
		game.hall.advance(5.1,actor)
		_use(id,actor)
		_check(house.masks[id].material_overlay==null and actor.worn_face==id,"available after expiry")
	game._return_to_menu()


func _run() -> void:
	_timers()
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.qa_capture = "fixture"
	game.qa_done = true
	game.mute_requested = true
	game.set_physics_process(false)
	await _protection()
	await _trade()
	await _eye()
	game.queue_free()
	await process_frame
	await process_frame
	print("Masks of Fear: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)
