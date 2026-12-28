extends "res://tests/test_inspection_hall.gd"
## Constraint, latch, rescue and hazard fixtures. A separate input-only
## run walks the whole crossing at the actual pace of two survivors.
const Line = preload("res://scripts/tow_line.gd")
const Table = preload("res://scripts/sewing_table.gd")
var works: Table
var r: Rules
var driver: EyesSurvivor


func _constraint() -> void:
	for rate in [20.,30.,60.,90.,120.,144.]:
		cases += 1
		var clock := 1./float(rate)
		var cord := Line.new()
		cord.set_course(1)
		cord.paired = true
		var t := 0.
		var code := Line.Code.OK
		while t<2. and code==Line.Code.OK:
			code = cord.follow(clock,cord.near+Vector3.RIGHT*4.3,false)
			t += clock
			_check(cord.drag>=.67 and cord.drag<1. and cord.meter>0. and cord.meter<=1.,"slow before strain")
		_check(code==Line.Code.STRAIN and t>=Line.LOAD_SECONDS-.0001 and t<Line.LOAD_SECONDS+clock+.001,"same exposure before damage")
		cord.reset()
		cord.paired = true
		_check(cord.follow(5.,cord.near+Vector3.RIGHT*4.3,false)==Line.Code.OK and cord.meter<.1,"time discontinuity harmless")
		cord.follow(.14,cord.near+Vector3.RIGHT*.84,true)
		_check(cord.meter==0. and cord.drag==1.,"standing together unloads the line")
		_check(cord.follow(.01,cord.far,false)==Line.Code.RELEASE,"large discontinuity")
		_check(not cord.winch(),"do not reel a teammate")
		cord.reset()
		_check(cord.winch() and not cord.winch(),"one mechanical recovery")
		cord.reset()
		_check(not cord.winch(),"no additional recovery on handover")
		var at := cord.near
		var dir := (cord.far-cord.near).normalized()
		for i in ceili(5.*float(rate)):
			at = at.move_toward(cord.far,2.25*clock)
			_check(cord.follow(clock,at,true)==Line.Code.OK and cord.reach<Line.TAUT,"steady pace holds slack")
			_check((at-cord.near).dot(dir)>=-.001,"no forced motion")
		_check(cord.ready(),"arrive within the normal catch radius")
		for low in [true,false]:
			cord.set_course(1)
			cord.paired = true
			cord.point = cord.middle()-dir
			cord.sweep_used = false
			_check(cord.mark(-1.) and not cord.mark(1.),"single shot")
			_check(not cord.sweep_tick(2.39) and cord.sweep_tick(.02),"shared warning")
			cord.sweep_tick(Line.SWEEP*.5-.01)
			cord.follow(.016,cord.middle(),low)
			_check(cord.nicked!=low and (cord.meter>0.)!=low,"low profile clears the reed")
			cord.nicked = false


func _setup(role: String) -> void:
	game.start_match(role,"Keeper","standard",Rules.IDS.find("threads")+1,"inspection")
	game.director.step(25.)
	game.socket_warning_left = 0.
	for ally in game.actors:
		ally.set_physics_process(false)
		ally.respawn_shield = 0.
	await physics_frame
	await physics_frame
	r = game.hall.rules
	works = game.hall.works
	driver = game.inspection.operator
	_check(works!=null and r.stage==0 and r.trial_id=="threads","fresh apparatus")
	driver.global_position = game.hall.to_global(r.tow.near)
	if game.squad_world!=null:
		game.squad_world.step(.01)


func _hook() -> EyesSurvivor:
	game.hall.alternate(driver)
	var mate := works.volunteer
	_check(mate!=null and works.waiting>0.,"one volunteer")
	mate.global_position = driver.global_position+Vector3.RIGHT*.82
	game.hall.advance(.01,driver)
	_check(r._active and r.tow.paired and not works.carriage.visible and works.lead.visible,"pair formed without duplicating carriage")
	return mate


func _strain() -> void:
	cases += 1
	await _setup("squad")
	var mate := _hook()
	mate.global_position = driver.global_position+Vector3.FORWARD*4.47
	game.hall.advance(.1,driver)
	_check(mate.tow_drag<1. and driver.tow_drag==1. and driver.health==100. and r.tow.meter>0.,"leader taxed, trailer free")
	for i in 16:
		game.hall.advance(.1,driver)
	_check(not r._active and r.errors==1 and not r.burned,"release once")
	_check(mate.health==100.-Line.BITE and driver.health==mate.health,"limited shared strain")
	_check(mate.tow_drag==1. and driver.tow_drag==1. and not works.lead.visible,"no residual penalties")
	game.hall.advance(.12,driver)
	_check(driver.health==100.-Line.BITE,"no duplicate injury")
	game._return_to_menu()


func _loss() -> void:
	cases += 1
	await _setup("squad")
	var hall = game.hall
	hall.alternate(driver)
	hall.advance(Line.SEEK+.01,driver)
	_check(works.volunteer==null and not r._active and "ended" in r.feedback,"invite expires with fallback")
	hall.alternate(driver)
	hall.interact(driver)
	_check(works.volunteer==null and r._active and "attached" in r.feedback,"E chooses the sled while waiting")
	r.hand_over()
	hall.advance(.01,driver)
	var mate := _hook()
	var last := r.tow.point
	mate.active = false
	hall.advance(.016,driver)
	_check(r._active and not r.tow.paired and works.volunteer==null and works.carriage.visible,"disconnected end changes to carriage")
	_check(last.distance_to(r.tow.point)<.05 and driver.tow_drag==1. and r.errors==0,"no warp, drag or damage")
	mate.active = true
	game._return_to_menu()


func _rescue() -> void:
	cases += 1
	await _setup("squad")
	var mate := _hook()
	var id := mate.get_instance_id()
	var patient: EyesSurvivor = game.actors[2] if game.actors[2]!=mate else game.actors[1]
	patient.global_position = mate.global_position+Vector3.RIGHT*.93
	var squad: EyesSquadWorld = game.squad_world
	squad.state.fall(patient.get_instance_id())
	squad.step(.06)
	_check(id in squad.assignments.values(),"partner nearest rescue")
	var last := r.tow.point
	game.hall.advance(.01,driver)
	_check(not r.tow.paired and r._active and works.carriage.visible and works.volunteer==null,"rescue releases only the mate")
	_check(last.distance_to(r.tow.point)<.04 and mate.tow_drag==1.,"in-place conversion")
	_check(not r.tow.wound and not r.burned,"no damage or winch use")
	game.hall.alternate(driver)
	_check(r.tow.wound and r.tow.ratchet==Line.HAUL,"manual winch")
	game._return_to_menu()


func _recover_tray() -> void:
	cases += 1
	await _setup("squad")
	var mate := _hook()
	var pit: Vector3 = game.hall.to_global(works.trays.pockets[1])
	driver.global_position = pit+Vector3.LEFT*1.93
	mate.global_position = pit+Vector3.DOWN*works.trays.DROP
	game.hall.advance(.01,driver)
	_check(r.tow.fall==Line.Fall.HELPER and not r.tow.lifting and "Wind" in game.hall.prompt(),"manual winch offered")
	game.hall.alternate(driver)
	_check(r.tow.lifting and r.tow.lift_left==Line.LIFT and not r.tow.ready(),"winch engaged")
	var data: Dictionary
	for slot in game.bots:
		if slot.actor==mate:
			data = slot
	for i in 168:
		if r.tow.fall==Line.Fall.CLEAR:
			break
		works.assist(data,1./60.)
		mate._physics_process(1./60.)
		game.hall.advance(1./60.,driver)
		await physics_frame
	_check(hall_height(mate)>-.035 and r.tow.fall==Line.Fall.CLEAR and r.tow.paired,"walk out on a real slope")
	driver.global_position = pit+Vector3.DOWN*works.trays.DROP
	game.hall.advance(.03,driver)
	_check(r.tow.fall==Line.Fall.DRIVER and r.tow.lifting,"partner operates return winch")
	driver.global_position = pit+Vector3.LEFT*1.93
	game.hall.advance(1.38,driver)
	game.hall.advance(.01,driver)
	_check(r.tow.fall==Line.Fall.CLEAR and r.tow.paired and r.errors==0,"reset after both return to deck")
	game.hall.alternate(driver)
	_check(not r.tow.paired and works.carriage.visible,"choose the mechanical end")
	driver.global_position = pit+Vector3.DOWN*works.trays.DROP
	game.hall.advance(.1,driver)
	_check(not r._active and r.errors==1 and driver.health==100. and r.sled_position()==r.tow.near,"solo return without injury")
	game._return_to_menu()


func hall_height(body: EyesSurvivor) -> float:
	return game.hall.to_local(body.global_position).y


func _walls() -> void:
	cases += 1
	await _setup("survivor")
	var h = game.hall
	h.interact(driver)
	var wall := works.solid(h.layout,r.tow.near+Vector3(0,.325,-1.34),Vector3(3.,.65,.18))
	await physics_frame
	driver.global_position += Vector3.FORWARD*2.15
	h.advance(.03,driver)
	_check(not r._active and r.errors==1 and not works.lead.visible and driver.health==100.,"low wall catches sag and releases without recoil")
	wall.queue_free()
	game._return_to_menu()


func _trays() -> void:
	cases += 1
	await _setup("survivor")
	var h = game.hall
	var trays := works.trays
	_check(trays.pockets.size()==6 and trays.beds.size()==6,"six table cuts")
	var space := h.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	for i in 6:
		var centre: Vector3 = h.to_global(trays.pockets[i])
		var ray := PhysicsRayQueryParameters3D.create(centre+Vector3.UP,centre+Vector3.DOWN,1)
		var hit := space.intersect_ray(ray)
		_check(not hit.is_empty() and absf(hit.position.y-(-trays.DROP if i%2 else .0045))<.005,"physical tray %d"%i)
		var start := trays.beds[i].position
		driver.global_position = centre
		for j in 35:
			trays.advance(h,.18)
		_check(trays.locks[i] and trays.beds[i].position==start,"stop before sliding underfoot")
		driver.global_position = h.to_global(r.tow.near)
		# Put the next case back at its recorded starting phase.
		trays.phase = 0.
		for j in 6:
			trays.offset[j] = trays.SPAN if j%2 else 0.
			trays.beds[j].position.x = trays.pockets[j].x+trays.offset[j]
		await physics_frame
	var swept := 0.
	for frame in 540:
		trays.advance(h,1./60.)
		swept = maxf(swept,trays.offset[0])
		_check(trays.offset[0]>=0. and trays.offset[0]<=trays.SPAN+.00001,"bounded travel")
	_check(swept>2.18 and trays.offset[0]<.02,"full cycle")
	game._return_to_menu()


func _aim() -> Vector3:
	for socket in [2,3,1,0]:
		game._set_socket(socket,true)
		for dx in [-4.,4.,0.]:
			var point: Vector3 = game.hall.to_global(r.tow.middle()+Vector3.RIGHT*dx)
			var ray: Vector3 = point-game.socket_points[socket]
			game.eye_yaw = atan2(-ray.x,-ray.z)
			game.eye_pitch = atan2(ray.y,Vector2(ray.x,ray.z).length())
			game._update_eye_rotation()
			var floor_hit: Dictionary = game._aimed_floor()
			if not floor_hit.is_empty() and game.powers.preview("blackout",floor_hit.position)=="sweep":
				return floor_hit.position
	return Vector3.INF


func _eye() -> void:
	cases += 1
	await _setup("eye")
	var p = game.powers
	var at := _aim()
	_check(at.is_finite(),"shuttle in sight")
	if at.is_finite():
		var energy: float = game.director.energy
		_check(p.issue("blackout",at) and not p.issue("blackout",at),"one command")
		_check(game.director.energy==energy-30. and r.tow.until==Line.NOTICE+Line.SWEEP,"one cost and shared notice")
		game.hall.advance(2.38,driver)
		var arm := works.reed.position
		_check(works.guide.visible and is_equal_approx(absf(arm.x),Line.HALF) and r.tow.until>Line.SWEEP,"no early movement")
		game.hall.advance(.75,driver)
		_check(works.reed.position.distance_to(arm)>1. and works.guide.visible,"real movement")
		r.hand_over()
		_check(not r.warn_sweep(1.) and not p.near_shuttle(at),"new operator cannot refund the sweep")
		game.hall.advance(6.,driver)
		_check(not works.guide.visible and not works.reed.visible,"retires")
	game._return_to_menu()


func _run() -> void:
	_constraint()
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.qa_capture = "fixture"
	game.qa_done = true
	game.mute_requested = true
	game.set_physics_process(false)
	await _trays()
	await _recover_tray()
	await _walls()
	await _eye()
	await _strain()
	await _rescue()
	await _loss()
	game.queue_free()
	await process_frame
	await process_frame
	print("Tow line: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)
