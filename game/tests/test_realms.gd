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
	game.start_match("eye","Keeper","story",1,"dollhouse")
	game.director.step(8.0)
	game.director.annex.completed = true
	game.director.settle_annex()
	game.inspection.step(1.0/60)
	var hidden: EyesSurvivor = game.inspection.operator
	hidden.global_position = game.hall.to_global(Vector3(15,0,0))
	await physics_frame
	game.ui.minimap.show()
	game._update_hud()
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


func _check_room(id: String) -> void:
	cases += 1
	game.start_match("survivor","Keeper","standard",1,id)
	await physics_frame
	await physics_frame
	var hall = game.hall
	var route = hall.passage
	var director: TrialDirector = game.director
	_check(game.ui.contract_ids.has(id) and route.id == id,id+" is available from the menu")
	_check(game.ui.observance_label.text == str(Plan.NAMES[id]).to_upper(),"room title")
	_check(game.navigation.region.size.x == 2*route.width-1,id+" navigation spans both wings")
	_check(game.navigation.region.size.y == 31,id+" complete north-south area")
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
	_place(route.targets[1])
	game.inspection.step(1.0/60)
	_check(route.index == 0,"second contact cannot skip the first")
	_place(route.targets[0])
	paused = true
	_check(not route.arrive(game.player) and route.index == 0,"no crossing while paused")
	paused = false
	for i in 3:
		_place(route.targets[i])
		game.inspection.step(1.0/60)
	_check(not game.inspection.travelling and route.crossings == 1 and hall.rules == director.annex,"handoff starts exactly one new layout")
	_check(game.ui.map_positions.is_empty() and not route.station.visible,"no stale route marker")
	game._return_to_menu()
	await process_frame
