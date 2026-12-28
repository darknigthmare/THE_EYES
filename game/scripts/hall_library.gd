extends "res://scripts/casting_batch.gd"
## Keep code resident. Stream only the mesh resources for the active room
## and its immediate successor. No network or save value is a path.
const ASSEMBLIES := {
	"glass":preload("res://scripts/sound_gallery.gd"),
	"illusions":preload("res://scripts/weighbridge.gd"),
	"labyrinth":preload("res://scripts/index_gates.gd"),
	"mirrors":preload("res://scripts/glass_gallery.gd"),
	"masks":preload("res://scripts/mask_house.gd"),
	"threads":preload("res://scripts/sewing_table.gd"),
}
const NEXT := {"silent":"echoes","echoes":"relay"}
var pending := ""


func prime(id: String) -> void:
	if id==pending:
		return
	retire()
	if not ASSEMBLIES.has(id):
		return
	pending = id
	request(ASSEMBLIES[id].CASTINGS)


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
		result.append(fetch(model))
	pending = ""
	return result


func retire() -> void:
	super()
	pending = ""
