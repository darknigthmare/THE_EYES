extends RefCounted
## Room-local assemblies have the same lifetime as the working layout.
## Place all art, lettering, solids and lights under that layout.
const Rules = preload("res://scripts/annex_trials.gd")
const Fittings = preload("res://scripts/fittings.gd")
const PAPER := Color("efdeb5")
const INK := Color("151815")
const READY := Color("cfe9d2")
const STOP := Color("dc9d73")
var hall
var game
var arena: EyesArena
var root: Node3D
var rules: Rules
var models: Array[ArrayMesh] = []
var planted: Array[Rect2] = []


func _init(room) -> void:
	hall = room
	game = hall.game
	arena = hall.arena
	root = hall.layout
	rules = hall.rules


func mount(model: ArrayMesh, id: String, at: Vector3, parent: Node3D = null) -> MeshInstance3D:
	return arena.workshop.mount(root if parent==null else parent,model,id,at)


func stamp(parent: Node3D, message: String, at: Vector3, height: float, tint := PAPER) -> Label3D:
	var text := arena.inscription(message,at,tint,42,parent)
	text.font = preload("res://assets/fonts/Interface.ttf")
	text.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	text.pixel_size = height/31.
	text.outline_size = 1
	text.double_sided = false
	text.visibility_range_end = 24.
	return text


func solid(parent: Node3D, at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 2
	body.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	parent.add_child(body)
	return body


# Keep the hand point clear of the cabinet. A compact, upright proxy
# shares one footprint with the map, the path grid and contact shading.
func cabinet(centre: Vector3, size: Vector3) -> StaticBody3D:
	var proxy := solid(root,centre+Vector3.UP*size.y*.5,size)
	var span := Vector2(size.x,size.z)
	var bounds := Rect2(Vector2(centre.x,centre.z)-span*.5,span)
	planted.append(bounds)
	hall.cover.append(bounds)
	return proxy


func link_grid(value: AStarGrid2D) -> void:
	var o := root.global_position
	for box in planted:
		var padded := box.grow(.36)
		for x in range(ceili(padded.position.x),floori(padded.end.x)+1):
			for z in range(ceili(padded.position.y),floori(padded.end.y)+1):
				var cell := Vector2i(roundi(o.x)+x,roundi(o.z)+z)
				if value.is_in_boundsv(cell):
					value.set_point_solid(cell)


func configure() -> void:
	pass


func lay_deck() -> bool:
	return false


func sync(_delta: float) -> void:
	pass


# Replace only the named generic fixtures. The authoritative point array
# remains available for interaction, guidance, maps and operators.
func replaces(_kind: String) -> bool:
	return false


# Optional room controls. The hall validates role, state, reach and sight
# before delivering a station index. -1 denotes no reachable station.
func hint(_index: int) -> String:
	return ""


func alternate(_actor: EyesSurvivor, _index: int) -> bool:
	return false


func sample(_actor: EyesSurvivor, _delta: float) -> void:
	pass


func resolve(_actor: EyesSurvivor) -> void:
	pass


func _eligible(actor: EyesSurvivor) -> bool:
	var squad: EyesSquadWorld = game.squad_world
	return squad!=null and is_instance_valid(actor) and actor.is_bot and actor.active and squad.eligible(actor) and (
		not squad.assignments.values().has(actor.get_instance_id()))


func partner(near: Vector3) -> EyesSurvivor:
	var best := INF
	var at: Vector3 = hall.to_global(near)
	var volunteer: EyesSurvivor
	for data in game.bots:
		var mate: EyesSurvivor = data.actor
		if _eligible(mate):
			var distance := mate.global_position.distance_squared_to(at)
			if distance<best:
				best = distance
				volunteer = mate
	return volunteer


func assist(_data: Dictionary, _delta: float) -> bool:
	return false



# Optional effects of a paid Witness or Blackout. Then an independent clock
# for one room whenever guard duty or a rescue suspends operator control.
func target(_power: String, _local: Vector3) -> String:
	return ""


func order(_choice: String, _local: Vector3) -> void:
	pass


func unattended(_delta: float) -> void:
	pass
