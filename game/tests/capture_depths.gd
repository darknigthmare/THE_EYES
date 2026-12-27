extends "res://tests/capture_observatory.gd"
## Eight landings, four pressure plates and the bypass. Capture in
## engine with the same materials, exposure and lighting as the match.
const Plan = preload("res://scripts/realm_plan.gd")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].is_absolute_path() or DisplayServer.get_name() == "headless":
		push_error("Use a native renderer and an absolute capture directory.")
		quit(1)
		return
	output = args[0]
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture"
	game.qa_done = true
	game.ui.settings.audio = false
	game.ui.settings.reduced_motion = false
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	var cam: Camera3D = game.menu_camera
	cam.fov = 69
	for id: String in Plan.NAMES:
		game.start_match("survivor","Keeper","story",1,id)
		game.director.step(8.0)
		game.ui.root.hide()
		cam.current = true
		var hall = game.hall
		var route = hall.passage
		var decay = hall.get_node("EnvironmentalDecay")
		decay.set_physics_process(false)
		for side: int in [-1,1]:
			var deck := Plan.landing(id,side)
			cam.position = hall.to_global(deck+Vector3(-1.72*side,1.58,-2.16))
			cam.look_at(hall.to_global(deck+Vector3(side*1.6,1.5,0.42)))
			await _capture(id+("-loft" if side < 0 else "-cellar"))
		if id == "dollhouse":
			cam.global_position = hall.to_global(Vector3(4.91,1.63,-9.6))
			cam.look_at(hall.to_global(Vector3(6.18,3.0,-15.08)))
			await _capture("cabinet")
		if id == "carnival":
			cam.global_position = hall.to_global(Vector3(-0.26,1.81,3.8))
			cam.look_at(hall.to_global(Vector3(0,1.10,-7.5)))
			await _capture("playbills")
		game.director.annex.completed = true
		game.director.settle_annex()
		game.inspection.step(1.0/60)
		var pin: Vector3 = route.station.global_position
		cam.global_position = pin+Vector3.UP*2.08+route.arrow.global_basis.z*1.36
		cam.look_at(pin)
		await _capture(id+"-plate")
		if id == "carnival":
			game.player.global_position = route.station.global_position
			game.inspection.step(1.0/60)
			var gate = route.gates[route.side]
			cam.global_position = gate.global_position+Vector3(-0.74,1.68,-3.3)
			cam.look_at(gate.global_position+Vector3.UP*1.15)
			await _capture("boards")
			game.player.global_position = gate.global_position+Vector3.FORWARD*1.31
			game._interact_player()
			if gate.closed:
				push_error("Could not open the service passage.")
				failed = true
			gate._process(1.0)
			await _capture("breach")
			var up := Plan.landing(id,-1)
			cam.global_position = hall.to_global(Vector3(up.x,1.65,-9.6))
			cam.look_at(route.to_global(up+Vector3.UP*0.9))
			await _capture("ascent")
			var down := Plan.landing(id,1)
			cam.global_position = hall.to_global(Vector3(down.x,1.46,9.43))
			cam.look_at(hall.to_global(down+Vector3.UP*1.0))
			await _capture("descent")
			var pool: Vector3 = decay._pools[-1]
			var point: Vector3 = hall.to_global(pool)
			cam.global_position = point+Vector3(0.82,0.37,1.19)
			cam.look_at(point)
			decay.wet_step(point,0.98)
			decay._splash(0.164)
			await _capture("splash")
			await _track_shot(cam,decay)
	game.start_match("survivor","Keeper","story",2,"carnival")
	game.director.step(8.0)
	game.ui.root.hide()
	game.player.set_physics_process(false)
	cam.current = true
	var deployed := false
	for fixture in game.hall.points:
		if fixture.label == "SHIELD":
			game.player.global_position = game.hall.to_global(fixture.position)
			game._interact_player()
			deployed = game.hall.points.any(func(point): return point.lit)
			break
	if not deployed:
		push_error("No deployed sound shield")
		failed = true
	else:
		cam.global_position = game.hall.to_global(Vector3(0,1.98,14.67))
		cam.look_at(game.hall.to_global(Vector3(0,1.15,6.45)))
		await _capture("shields")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)


# Walk from a puddle onto the incline using the live collision shape.
func _track_shot(cam: Camera3D, decay) -> void:
	var actor: EyesSurvivor = game.player
	var basin: Vector3 = decay.to_global(decay._pools[-6])
	actor.global_transform = Transform3D(Basis.IDENTITY,basin)
	actor.velocity = Vector3.DOWN*4
	await physics_frame
	actor.move_and_slide()
	game.soundscape.wet_step(actor,0.8)
	for tick in 103:
		actor.velocity = Vector3.FORWARD*3.0
		actor.move_and_slide()
		decay._tracks.advance(1.0/60)
	if decay._tracks._next != 4:
		push_error("Missing contacts on the upper landing")
		failed = true
		return
	var original_fov := cam.fov
	cam.fov = 49
	cam.global_position = basin+Vector3(-0.81,1.32,-1.62)
	cam.look_at(basin+Vector3(0,-0.23,-2.66))
	await _capture("tracks")
	cam.fov = original_fov
