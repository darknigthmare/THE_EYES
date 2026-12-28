extends RefCounted
## Keep code resident. Stream only the mesh resources for the active room
## and its immediate successor. No network or save value is a path.
const ASSEMBLIES := {
	"labyrinth":preload("res://scripts/index_gates.gd"),
	"mirrors":preload("res://scripts/glass_gallery.gd"),
	"masks":preload("res://scripts/mask_house.gd"),
	"threads":preload("res://scripts/sewing_table.gd"),
}
const NEXT := {"silent":"echoes","echoes":"relay"}
var pending := ""
var _requests: Array[String] = []


static func path(model: String) -> String:
	return "res://assets/works/"+model+".res"


func prime(id: String) -> void:
	if id==pending:
		return
	retire()
	if not ASSEMBLIES.has(id):
		return
	pending = id
	# The dummy renderer allocates mesh RIDs without locking. Headless
	# simulation creates them on the main thread at the same admission gate.
	if DisplayServer.get_name()=="headless":
		return
	for model: String in ASSEMBLIES[id].CASTINGS:
		var file := path(model)
		if ResourceLoader.load_threaded_request(file,"ArrayMesh")==OK:
			_requests.append(file)


func advance(director) -> void:
	if NEXT.has(director.inspection_slot):
		prime(director.trial_for_slot(NEXT[director.inspection_slot]))
	else:
		retire()


func take(id: String) -> Array[ArrayMesh]:
	var result: Array[ArrayMesh] = []
	if id!=pending:
		prime(id)
	if pending.is_empty():
		return result
	# This is the admission barrier. Never let a late load omit a live
	# wall or pressure plate. During play the request spans the prior leg.
	for model: String in ASSEMBLIES[id].CASTINGS:
		var file := path(model)
		var mesh: ArrayMesh
		if file in _requests:
			mesh = ResourceLoader.load_threaded_get(file)
		if mesh==null:
			mesh = load(file)
		result.append(mesh)
	_requests.clear()
	pending = ""
	return result


func retire() -> void:
	# Match every request with one get, even if a player left mid-load.
	for file in _requests:
		ResourceLoader.load_threaded_get(file)
	_requests.clear()
	pending = ""
