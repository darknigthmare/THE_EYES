extends "res://tests/test_inspection_hall.gd"
## Prove that apparatus, gates and return routes agree with the physical room.
const Plan = preload("res://scripts/realm_plan.gd")
const Tracker = preload("res://scripts/eye_tracking.gd")


func _run() -> void:
	_selection()
	_prediction()
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture"
	game.qa_done = true
	game.ui.settings.audio = false
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	for id: String in Plan.NAMES:
		await _check_room(id)
		await _check_shortcuts(id)
	game.start_match("eye","Keeper","story",1,"dollhouse")
	game.director.step(8.0)
	game.director.annex.completed = true
	game.director.settle_annex()
	game.inspection.step(1.0/60)
	var hidden: EyesSurvivor = game.inspection.operator
	hidden.global_position = game.hall.to_global(Vector3(15,0,-2.5))
	await physics_frame
	game.ui.minimap.show()
	game._update_hud()
	var decay = game.hall.get_node("EnvironmentalDecay")
	hidden.global_position = game.hall.to_global(decay._pools[0])
	hidden.velocity = Vector3.DOWN*4
	hidden.move_and_slide()
	_check(hidden.is_on_floor(),"operator contacts water in Eye mode")
	game._ally_step(0.8,hidden)
	_check(decay._tracks._boots.is_empty() and not decay._tracks.visible,"no footprints reveal a survivor to the Eye")
	hidden.global_position = game.hall.to_global(Vector3(15,0,-2.5))
	_check(not game.hall.passage.arrow.visible,"Eye sees no route compass")
	_check(not game.eye_sees(hidden.target_point()),"east wing hides the carrier")
	_check(game.inspection.travelling and game.ui.map_route.is_empty(),"Eye cannot see the carrier's route")
	_check(not game.ui.map_positions.has(game.hall.to_local(hidden.global_position)),"hidden carrier stays off the map")
	game._return_to_menu()
	await process_frame
	game.start_match("eye","Veil","standard",1,"first")
	game._update_hud()
	_check(game.hall == null and game.inspection == null and game.ui.map_route.is_empty(),"no route in the wrong room")
	_check(game.navigation.region == Rect2i(-25,-22,51,45),"standard navigation restored")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Realms: %d cases, %d assertions, %d failures" % [cases,assertions,failures])
	quit(1 if failures else 0)


func _selection() -> void:
	cases += 1
	var catalogue := {}
	for id: String in Plan.NAMES:
		var pressure_trials := {}
		for n in range(1,17):
			var a := TrialSet.new()
			var b := TrialSet.new()
			a.configure(n,id)
			b.configure(n,id)
			var draw := a.slot_trials.values()
			_check(a.contract == id and a.slot_trials == b.slot_trials,"same draw for "+id)
			_check(draw.size() == 3 and draw.all(func(t): return Plan.POOLS[id].has(t) and draw.count(t) == 1),"unique local pool")
			_check(id != "void" or "whispers" in draw,"Void includes the listening trial")
			_check(Plan.signs(id,n)[0] == -Plan.signs(id,n+1)[0],"seed reverses crossing order")
			for trial in draw:
				catalogue[trial] = true
				# The live route suite runs seed 2 in reverse, plus the spiral in seed 4.
				if n in [1,2] or (id == "void" and n == 4):
					pressure_trials[trial] = true
		_check(Plan.POOLS[id].all(func(t): return pressure_trials.has(t)),"live routes cover the pool of "+id)
	_check(Rules.IDS.all(func(t): return catalogue.has(t)),"every hall mechanism is selectable")


func _prediction() -> void:
	cases += 1
	var tracker := Tracker.new()
	var plates: Array[Vector3] = [Vector3(10,0,0),Vector3(-4,0,0)]
	var states: Array[Dictionary] = [{"state":"idle"},{"state":"idle"}]
	for n in range(61):
		tracker.see(5,Vector3(n/15.0,0,0),1.0/60)
	_check(tracker.plate(plates,states) == 0,"sustained run predicts the plate at the end of the warning")
	states[0].state = "warning"
	_check(tracker.plate(plates,states) == -1,"ignore occupied plate")
	tracker.see(5,Vector3(3.92,0,0),1.0/60)
	_check(tracker.confidence == 0 and tracker.lead(1.0).is_zero_approx(),"reversal spoils the lead")
	tracker.see(7,Vector3(4,0,0),1.0/60)
	_check(tracker.confidence == 0 and tracker.subject == 7,"unrelated targets cannot share motion")
	tracker.clear()
	_check(tracker.position == Vector3.ZERO and tracker.subject == 0,"lost contact forgets movement")


func _check_stage_sight(hall) -> void:
	var standing: Vector3 = hall.to_global(Vector3(0,1.2,4.0))
	var ducked: Vector3 = hall.to_global(Vector3(0,0.65,7.0))
	var bow: Vector3 = hall.to_global(Vector3(0,0.65,4.0))
	for i in 4:
		var eye: Vector3 = game.socket_points[i]
		var open := i % 2 == 0
		_check(not game.has_sight(eye,bow),"bow below both playbills in the middle of the stage")
		var from_socket := eye+eye.direction_to(standing)*2.65
		_check(game.has_sight(from_socket,standing) == open,"projected view sees an actor stand")
		_check(not game.has_sight(from_socket,bow),"projected view loses an actor who bows")
		_check(game.has_sight(eye,standing) == open,"real cloth occludes the stage only from the sides")
		_check(game.has_sight(standing,eye) == open,"reverse ray sees the same silhouette")
		_check(game.has_sight(eye,ducked) == open,"the carousel has two exposed approaches")
		_check(game.has_sight(eye,hall.to_global(Vector3(0,1.2,-9.0))),"the northern aisle is exposed")
	_check(game.has_sight(hall.to_global(Vector3(-8,2.65,3)),hall.to_global(Vector3(8,2.65,3))),"jumping players clear both drops")
	var cue: Vector3 = hall.to_global(Vector3(-3.45,0,7.75))
	_check(game._summon_status(cue,false) == "blocked","the northern playbill hides a summon site")
	game._set_socket(2,true)
	_check(game._summon_status(cue,false) == "ready","the southern socket sees under the sign")
	# A sliver of each ramp can be seen through either doorway. Read the
	# actual camera hit for both grades, then reject positions above/below.
	for socket in [0,2]:
		game._set_socket(socket,true)
		for side in [-1,1]:
			var ramp: Vector3 = hall.to_global(Vector3(side*21.5,-side*0.442105,(socket-1)*6.25))
			var target: Vector3 = ramp-game.socket_points[socket]
			game.eye_yaw = atan2(-target.x,-target.z)
			game.eye_pitch = atan2(target.y,Vector2(target.x,target.z).length())
			game._update_eye_rotation()
			var hit: Dictionary = game._aimed_floor()
			_check(not hit.is_empty() and hit.position.distance_to(ramp) < 0.01,"the ramp surface is in sight")
			if not hit.is_empty():
				_check(game._summon_status(hit.position,true) == "ready" and game._summon_status(hit.position,false) == "ready","visible grade admits the same preview and command")
			_check(game._summon_status(ramp.slide(Vector3.UP),false) == "range","reject floating and buried summons on an incline")
	game._set_socket(0,true)


func _check_screens(hall) -> void:
	var centre: Vector3 = hall.to_global(Vector3.UP*1.2)
	for socket in 4:
		var origin: Vector3 = game.socket_points[socket]
		_check(game.has_sight(origin,centre),"the central aisle remains visible from every socket")
		for lane in [-1,1]:
			var target: Vector3 = centre+5.0*lane*(Vector3.RIGHT if socket%2 == 0 else Vector3.BACK)
			var alternate: Vector3 = game.socket_points[(1 if lane > 0 else 3) if socket%2 == 0 else (2 if lane > 0 else 0)]
			_check(not game.has_sight(origin+origin.direction_to(target)*2.65,target),"a screen interrupts the projected eye ray")
			_check(game.has_sight(alternate,target),"a perpendicular socket exposes the cover")
	for side in [-1,1]:
		var x: float = 6.28*side
		var z: float = 6.86*side
		for lane in [-1,1]:
			_check(game.has_sight(hall.to_global(Vector3(x-0.8,2.52,lane*2)),hall.to_global(Vector3(x+0.8,2.52,lane*2))),"clear under side covers")
			_check(game.has_sight(hall.to_global(Vector3(lane*3,2.52,z-0.8)),hall.to_global(Vector3(lane*3,2.52,z+0.8))),"clear under end covers")


func _check_tracks(hall) -> void:
	var actor: EyesSurvivor = game.player
	var initial := actor.global_transform
	var decay = hall.get_node("EnvironmentalDecay")
	var tracks = decay._tracks
	var basin: Vector3 = hall.to_global(decay._pools[-6])
	actor.global_position = basin
	actor.velocity = Vector3.DOWN*4
	actor.move_and_slide()
	_check(actor.is_on_floor() and game.soundscape.wet_step(actor,0.8),"wet boot in upper gallery while muted")
	tracks.advance(6.1)
	_check(tracks._boots.has(actor) and not tracks.visible,"waiting in standing water keeps soles wet without stamping")
	# Walk from a level landing down the north ramp under real collisions.
	for tick in 103:
		actor.velocity = Vector3.FORWARD*3.0
		actor.move_and_slide()
		tracks.advance(1.0/60)
		if tick == 16:
			_check(not tracks.visible,"no dry contact yet")
		if tick == 45:
			_check(tracks.visible and tracks._next == 1,"first step out leaves a single wet sole")
	_check(tracks.visible and tracks._boots.is_empty() and tracks._next == 4,"a wet boot dries after four contacts")
	_check(tracks._ink[0].r < tracks._ink[3].r and tracks._ink[0].b > tracks._ink[3].b,"separate drying time and contact strength")
	tracks.advance(6.1)
	_check(not tracks.visible and tracks._next == 0,"marks fade and release the batch")
	actor.global_position = basin
	actor.velocity = Vector3.DOWN*4
	actor.move_and_slide()
	game.soundscape.wet_step(actor,0.8)
	for tick in 8:
		actor.velocity = Vector3(6,5,0)
		actor.move_and_slide()
		tracks.advance(1.0/60)
	_check(not actor.is_on_floor() and not tracks.visible,"airborne feet leave no marks")
	actor.global_transform = initial
	actor.velocity = Vector3.ZERO
	tracks.advance(1.0/60)
	_check(tracks._boots.is_empty(),"a teleport removes suspended tracks")
	for i in 25:
		tracks._stamp(initial,Vector3.UP,i%4)
	_check(tracks._next == 5 and tracks.multimesh.visible_instance_count == 20,"recycle oldest stamps in a full squad")
	game.arena.reduced_motion = true
	decay._physics_process(1.0/60)
	_check(not tracks.visible and tracks._boots.is_empty(),"reduced motion clears the batch")
	_check(decay.wet_step(basin,0.8,actor) and tracks._boots.is_empty(),"reduced motion retains the wet sound")
	game.arena.reduced_motion = false
	decay._physics_process(1.0/60)
	tracks.soak(actor)
	decay.activate(null)
	_check(not tracks.visible and tracks._boots.is_empty(),"changing rooms dries every boot")
	decay.activate(game.soundscape)


func _check_room(id: String) -> void:
	cases += 1
	game.start_match("survivor","Keeper","standard",1,id)
	await physics_frame
	await physics_frame
	var hall = game.hall
	var route = hall.passage
	var director: TrialDirector = game.director
	var sample := {"carnival":0,"archive":1,"dollhouse":2,"void":3}
	_check(route.flooring.get_shader_parameter("pattern") == sample[id],id+" floor pattern")
	var panels := 0
	for panel in hall.find_children("*","MeshInstance3D",true,false):
		if panel.material_override == route.flooring:
			panels += 1
	# Each tray leaves three strips above the sump. Four full-width
	# sections join those strips and the galleries contribute ten panels.
	# A weighbridge has four cross aisles and four strips on each of
	# three banks. All nine lifts replace an equal cut-out in the stone.
	var centre: int = {"threads":13,"illusions":16}.get(hall.rules.trial_id,1)
	if hall.rules.span!=null:
		var area := .0
		for panel in hall.layout.get_children():
			if panel is MeshInstance3D and panel.material_override==route.flooring:
				var footprint: Vector3 = panel.mesh.size
				area += footprint.x*footprint.z
				_check(is_zero_approx(panel.position.y+footprint.y*.5),"slab level with bridge")
		var lift_area := Rules.Span.HALF.x*Rules.Span.HALF.y*4.
		_check(is_equal_approx(area+9.*lift_area,hall.floor_span*32.),"nine pits exactly fill the gaps in the deck")
	_check(panels==10+centre,id+" shares one aligned finish across the main floor and both galleries")
	_check(game.ui.contract_ids.has(id) and route.id == id,id+" is available from the menu")
	_check(game.ui.observance_label.text == str(Plan.NAMES[id]).to_upper(),"room title")
	_check(game.navigation.region.size.x == 2*route.width-1,id+" navigation spans both wings")
	_check(game.navigation.region.size.y == 31,id+" complete north-south area")
	if id == "carnival":
		_check_stage_sight(hall)
		_check_tracks(hall)
	if id == "dollhouse":
		var casts := route.get_node("Porcelain") as MultiMeshInstance3D
		_check(casts != null and casts.multimesh.instance_count == 14,"four cabinets and ten hanging casts share one batch")
		_check(casts.multimesh.mesh.get_surface_count() == 1,"one porcelain surface")
		var point: Vector3 = route.casts[0].origin
		var inward := Vector3.FORWARD*signf(point.z)
		route.update_visibility(route.to_global(point+inward*9.5))
		var low := casts.multimesh.mesh
		route.update_visibility(route.to_global(point+inward*5.2))
		var high := casts.multimesh.mesh
		_check(high.surface_get_array_index_len(0)>2*low.surface_get_array_index_len(0),"walk-up doubles detail in the shared batch")
		route.update_visibility(route.to_global(point+inward*8.15))
		_check(casts.multimesh.mesh==high,"casts retain near detail on retreat")
		route.update_visibility(route.to_global(point+inward*9.12))
		_check(casts.multimesh.mesh==low and casts.multimesh.instance_count==14,"all casts use the lighter mould across the hall")
		var camera := Camera3D.new()
		route.add_child(camera)
		camera.fov = 48.0
		camera.position = point+inward*4.2
		camera.look_at(route.to_global(point))
		route.update_visibility(camera.global_position,camera)
		var showing := casts.multimesh.visible_instance_count
		_check(showing>=1 and showing<14 and route.near_casts,"inspect a cabinet with off-screen instances withheld")
		_check(bool(route._cast_mask&1),"first cabinet is included")
		if DisplayServer.get_name()!="headless":
			_check(casts.multimesh.get_instance_transform(0).origin.is_equal_approx(point),"first cabinet retains its mounting")
		camera.rotate_y(PI)
		route.update_visibility(camera.global_position,camera)
		_check(not route.near_casts and casts.multimesh.mesh==low,"a cabinet behind the camera cannot force high detail")
		_check((route._cast_mask&1)==0,"the unseen cabinet is absent from the submitted instances")
		for i in route.casts.size():
			var target: Vector3 = route.casts[i].origin
			camera.look_at(route.to_global(target))
			route.update_visibility(camera.global_position,camera)
			_check(bool(route._cast_mask & (1<<i)),"cast %d survives centering in the view"%i)
		route.update_visibility(camera.global_position)
		_check(casts.multimesh.visible_instance_count==14,"unfiltered view restores every mount")
		_check(route._cast_mask==0x3fff,"all fourteen original positions are active")
		if DisplayServer.get_name()!="headless":
			for i in 14:
				_check(casts.multimesh.get_instance_transform(i).is_equal_approx(route.casts[i]),"restored cast %d"%i)
		camera.queue_free()
	var pos: Vector3 = game.player.global_position
	for side in [-1,1]:
		for z in [-Plan.APERTURE,Plan.APERTURE]:
			var a := Vector3(side*9.5,1.3,z)
			var b := Vector3(side*13.0,1.3,z)
			_check(game.has_sight(hall.to_global(a),hall.to_global(b)),id+" clear portal")
			_check(not game.has_sight(hall.to_global(a+Vector3.UP*2.6),hall.to_global(b+Vector3.UP*2.6)),id+" opaque lintel")
		_check(not game.has_sight(hall.to_global(Vector3(side*8.0,1.3,0)),hall.to_global(Vector3(side*13.5,1.3,0))),"divider occludes")
		for target in Plan.route(id,side):
			var destination: Vector3 = hall.to_global(target)
			var path: PackedVector2Array = game._path(pos,destination)
			_check(path.size() > 2 and path[-1].distance_to(Vector2(destination.x,destination.z)) < 1.0,id+" reaches contact")
			pos = destination
	director.step(8.0)
	director.annex.completed = true
	director.settle_annex()
	game.inspection.step(1.0/60)
	_check(game.inspection.travelling and route.index == 0 and not hall._admitted(game.player),"no remote operation while carrying a seal")
	game.ui.minimap.show()
	game._update_hud()
	_check(game.ui.map_route.size() > 4 and game.ui.map_width == route.width,"map displays local route")
	_check(hall.points.size() == 1 and hall.points[0].position == route.station.position,"mapped plate is the physical target")
	_check(not hall.occupies_floor(hall.to_global(route.station.position)),"route plate is clear of tall fixtures")
	_place(route.targets[1])
	game.inspection.step(1.0/60)
	_check(route.index == 0,"second contact cannot skip the first")
	_place(route.targets[0])
	paused = true
	_check(not route.arrive(game.player) and route.index == 0,"no crossing while paused")
	paused = false
	var tread: MeshInstance3D = route.station.get_node("Tread")
	_check(tread.mesh.get_surface_count() == 1 and tread.get_aabb().end.y < 0.1,id+" single relief below the feet")
	var audio: EyesSoundscape = game.soundscape
	var sound: String = audio.PLATE_FINISH[id]
	audio._load_palette() # The headless driver skips this during startup.
	audio.set_enabled(true)
	for i in Plan.CONTACTS:
		var before: Vector3 = route.station.global_position
		if i == 3:
			_check(not route.arrow.visible,id+" no onward arrow on the return")
		else:
			var heading: Vector3 = -route.arrow.global_basis.z
			var desired: Vector3 = Vector3.RIGHT*route.side if i == 0 else (Vector3.BACK if i == 1 else Vector3.LEFT*route.side)
			_check(route.arrow.visible and heading.dot(desired) > 0.55,id+" arrow follows the corridor at "+str(i))
		_place(route.targets[i])
		game.inspection.step(1.0/60)
		if i == 0:
			var voices: Array = audio._voices.get(sound+"_world",[])
			_check(not voices.is_empty() and voices[0].stream == audio.sounds[sound] and voices[0].global_position == before,id+" sound stays at the pressed contact")
	audio.set_enabled(false)
	_check(not game.inspection.travelling and route.crossings == 1 and hall.rules == director.annex,"handoff starts exactly one new layout")
	_check(game.ui.map_positions.is_empty() and not route.station.visible,"no stale route marker")
	game._return_to_menu()
	await process_frame

func _check_shortcuts(id: String) -> void:
	cases += 1
	# Test occlusion in the open archive, before installing a maze with
	# independent floor-to-ceiling blockers across the same sight lines.
	game.start_match("survivor","Keeper","standard",2 if id == "archive" else 1,id)
	await physics_frame
	await physics_frame
	var hall = game.hall
	if id != "carnival":
		_check_screens(hall)
	var route = hall.passage
	var director: TrialDirector = game.director
	director.step(8.0)
	var space: PhysicsDirectSpaceState3D = hall.get_world_3d().direct_space_state
	for leg in 2:
		director.annex.completed = true
		director.settle_annex()
		game.inspection.step(1.0/60)
		var deck: Vector3 = route.targets[1]
		var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			hall.to_global(deck+Vector3.UP*2.0),hall.to_global(deck-Vector3.UP*0.5),1))
		_check(not floor_hit.is_empty() and absf(floor_hit.position.y-deck.y) < 0.02,id+" collider follows deck")
		_check(is_equal_approx(deck.y,-route.side*Plan.HEIGHT),id+" projected floor")
		var barrier = route.gates[route.side]
		var at: Vector3 = barrier.position
		var cell := Vector2i(roundi(barrier.global_position.x),roundi(barrier.global_position.z))
		var a: Vector3 = barrier.global_position+Vector3(0,1.15,-2.3)
		var b: Vector3 = barrier.global_position+Vector3(0,1.15,2.3)
		_check(game.navigation.is_point_solid(cell) and not game.has_sight(a,b),id+" intact boards block route and vision")
		_place(at+Vector3.FORWARD)
		game._interact_player()
		_check(barrier.closed and route.index == 0,id+" must first claim north contact")
		_place(route.targets[0])
		game.inspection.step(1.0/60)
		game._interact_player()
		_check(barrier.closed and route.index == 1,id+" no remote breach")
		_place(at+Vector3.FORWARD)
		paused = true
		game._interact_player()
		paused = false
		_check(barrier.closed and route.can_break(game.player),id+" paused input ignored")
		game.ui.map_route = game._path(a,b)
		var detour: int = game.ui.map_route.size()
		game.arena.reduced_motion = leg == 1
		game._interact_player()
		_check(route.shortcut and not barrier.closed and route.station.position == at,id+" breach moves the second contact")
		_check(route.arrow.visible and -route.arrow.global_basis.z.z > 0.8,id+" breach points south")
		_check(game.noise_memory >= 6.0 and game.last_noise.distance_to(barrier.global_position) < 1.5,id+" breach alerts hunting creatures")
		_check(game.ui.map_route.is_empty() and not hall.cover.has(barrier.footprint),id+" invalidates old map")
		_check(not game.navigation.is_point_solid(cell) and game._path(a,b).size() < detour,id+" shorter path through breach")
		_check(barrier.is_processing() != game.arena.reduced_motion,id+" reduced motion skips falling planks")
		barrier._process(1.0)
		await physics_frame
		_check(game.has_sight(a,b) and not route.break_boards(game.player),id+" open sightline and single use")
		for i in range(1,Plan.CONTACTS):
			_place(route.targets[i])
			game.inspection.step(1.0/60)
		_check(route.crossings == leg+1 and not game.navigation.is_point_solid(cell),id+" opening persists on new layout")
	game.arena.reduced_motion = false
	game._return_to_menu()
	await process_frame
