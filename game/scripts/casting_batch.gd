extends RefCounted
## Script-owned names, never a path from a player or network packet. Each
## request has one corresponding get even on a mid-load trip to the menu.
var _requests: Array[String] = []


static func path(model: String) -> String:
	return "res://assets/works/"+model+".res"


func request(models: Array) -> void:
	# The dummy renderer allocates mesh RIDs without locking. Headless
	# simulation creates them on the main thread at the same admission gate.
	if DisplayServer.get_name()=="headless":
		return
	for model: String in models:
		var file := path(model)
		if file not in _requests and ResourceLoader.load_threaded_request(file,"ArrayMesh")==OK:
			_requests.append(file)


func fetch(model: String) -> ArrayMesh:
	var file := path(model)
	var mesh: ArrayMesh
	if file in _requests:
		mesh = ResourceLoader.load_threaded_get(file)
		_requests.erase(file)
	if mesh==null:
		mesh = load(file)
	return mesh


func collect(models: Array) -> Dictionary[String,ArrayMesh]:
	var result: Dictionary[String,ArrayMesh] = {}
	for model: String in models:
		result[model] = fetch(model)
	return result


func retire() -> void:
	for file in _requests:
		ResourceLoader.load_threaded_get(file)
	_requests.clear()
