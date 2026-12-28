extends "res://tests/test_inspection_hall.gd"
## Resource lifetime and real room transitions, including a view cut. No
## trial geometry is preloaded by this fixture.
const Stock = preload("res://scripts/hall_library.gd")
const Wing = preload("res://scripts/record_wing.gd")
var native := DisplayServer.get_name()!="headless"


func _count() -> int:
	var total := 0
	for script in Stock.ASSEMBLIES.values():
		for model in script.CASTINGS:
			total += int(ResourceLoader.has_cached(Stock.path(model)))
	return total


func _loads() -> void:
	cases += 1
	_check(_count()==0,"no annex meshes during menu")
	var stock := Stock.new()
	var count := 0
	for id in Stock.ASSEMBLIES:
		var pieces: Array = Stock.ASSEMBLIES[id].CASTINGS
		stock.prime(id)
		stock.prime(id)
		_check(stock.pending==id and stock._requests.size()==(pieces.size() if native else 0),"one request per mesh")
		_check(Stock.ASSEMBLIES[id].get_base_script()==preload("res://scripts/hall_works.gd"),"common room interface")
		var data := stock.take(id)
		_check(data.size()==pieces.size() and pieces.size()>0,"delivered "+id)
		for j in pieces.size():
			_check(data[j]!=null and data[j].get_surface_count()==1 and data[j].resource_path==Stock.path(pieces[j]),id+" ordered casting "+pieces[j])
			count += 1
		_check(_count()==pieces.size(),"resident current only "+id)
		data.clear()
		_check(stock.pending=="" and stock._requests.is_empty(),"consumed")
	for id in Stock.ASSEMBLIES:
		stock.prime(id)
	stock.retire()
	stock.retire()
	stock.prime("../../scripts/main")
	_check(stock.pending=="" and stock._requests.is_empty(),"closed path registry")
	print("Casting readback: ",count," meshes, native threaded request ",native)


func _residency(active: Array) -> void:
	for id in EyesTrialApparatus.PARTS:
		for model in EyesTrialApparatus.PARTS[id]:
			_check(ResourceLoader.has_cached(Stock.path(model))==(id in active),"residency "+model+" in "+str(active))


func _station_sets() -> void:
	cases += 1
	_residency([])
	var count := 0
	for group in EyesTrialApparatus.PARTS.values():
		count += group.size()
	for contract in ["second","third","mix","first"]:
		game.start_match("survivor","Keeper","standard",271126,contract)
		game.player.set_physics_process(false)
		_residency(game.director.trial_set.slot_trials.values())
		game._return_to_menu()
		await process_frame
		await process_frame
		_residency([])
		_check(game.apparatus.get_child_count()==0 and game.apparatus.state==null,"retired "+contract)
	print("Optional station castings: ",count)


func _detail(room: Wing) -> void:
	cases += 1
	var home := Vector3(0,1.58,0)
	var near := room.plan.point(Vector2(-4.,0.),1.58)
	var work := room.works
	var details := work.furnishings
	var wall: MeshInstance3D = work.gates[room.opened]
	var state := room.map_view(game.player)
	work.stream(home,8.)
	_check(not details.visible and details.get_child_count()==0,"cold room")
	work.stream(near,0.)
	_check(details.visible and details.get_child_count()==2,"fully present at cut")
	var prior: WeakRef = weakref(details.get_child(0))
	var fingerprint := hash(details.get_child(0).mesh.surface_get_arrays(0))
	work.stream(home,5.75)
	_check(not details.visible and details.get_child_count()==2,"warm when backing away")
	work.stream(near,.1)
	_check(prior.get_ref()==details.get_child(0),"no thrashing")
	work.stream(home,6.1)
	_check(not details.visible and details.get_child_count()==0,"release hidden meshes")
	work.stream(near,.1)
	_check(details.get_child_count()==2 and hash(details.get_child(0).mesh.surface_get_arrays(0))==fingerprint,"deterministic relief after release")
	_check(work.gates[room.opened]==wall and is_instance_valid(wall) and state==room.map_view(game.player),"no collision, state or map replacement")


func _run() -> void:
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture"
	game.qa_done = true
	game.ui.settings.audio = false
	game.set_physics_process(false)
	game.set_process(false)
	_loads()
	await _station_sets()
	await process_frame
	_check(_count()==0,"all resources released after interrupted requests")
	for realm in ["archive","dollhouse","carnival","void"]:
		game.start_match("survivor","Keeper","standard",271126,realm)
		game.player.set_physics_process(false)
		var hall = game.hall
		var second: String = game.director.trial_for_slot("echoes")
		_check(hall.stock.pending==(second if Stock.ASSEMBLIES.has(second) else ""),"next leg only")
		for room in hall.passage.rooms:
			_detail(room)
		# Leave with a job still outstanding.
		var work = hall.passage.rooms[0].works
		work.stream(Vector3(0,1.6,0),7.)
		work.stream(work.plan.point(Vector2(-15.89,0.),1.6),.017)
		_check(work._task>=0 or work.furnishings.get_child_count()>0,"approach dispatched")
		game._return_to_menu()
		await process_frame
		await process_frame
		_check(work._task<0 and work._batch==null,"join on exit")
		_check(_count()==0,"release complete layout after "+realm)
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Streaming: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)
