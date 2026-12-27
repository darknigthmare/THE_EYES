extends Node3D
## A short lane hazard, never a physics wall. Both anchors can be cut.
## The two positions are committed before the warning and never track a player.

var left: Vector3
var right: Vector3
var filament: MeshInstance3D
var pins: Array[MeshInstance3D] = []
var armed := false
var game


func place(controller, at: Vector3, across: Vector3) -> bool:
	game = controller
	top_level = true
	global_transform = Transform3D.IDENTITY
	left = _end(at,-across)
	right = _end(at,across)
	if left.distance_to(right) < 1.15:
		return false
	var arena: EyesArena = game.arena
	for point in [left,right]:
		pins.append(arena.sphere(point,0.12,arena.mats.amber,self))
		arena.cylinder(point-Vector3.UP*0.49,0.035,0.98,arena.mats.brass,self)
		arena.ring(point-Vector3.UP*0.94,0.22,0.26,arena.mats.amber,self)
	filament = arena.box((left+right)*0.5,Vector3(0.034,0.034,left.distance_to(right)),arena.mats.amber,false,self)
	filament.look_at(right)
	return true


func _end(at: Vector3, direction: Vector3) -> Vector3:
	# Leave a gap beside cover and never extend a filament into a wall.
	var query := PhysicsRayQueryParameters3D.create(at,at+direction*1.52,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var reach := 1.52
	if not hit.is_empty():
		reach = maxf(0.0,at.distance_to(hit.position)-0.25)
	return at+direction*reach


func arm() -> void:
	armed = true
	filament.material_override = game.arena.mats.red
	for pin in pins:
		pin.material_override = game.arena.mats.red


func in_reach(actor: EyesSurvivor) -> bool:
	for point in [left,right]:
		if actor.target_point().distance_to(point) < 1.53 and game.has_sight(actor.target_point(),point):
			return true
	return false


func touches(actor: EyesSurvivor) -> bool:
	if not armed or actor.crouching:
		return false
	var feet := actor.global_position
	var closest := Geometry3D.get_closest_point_to_segment(feet+Vector3.UP*0.98,left,right)
	return feet.y <= closest.y and feet.y+1.67 >= closest.y and (closest-feet).slide(Vector3.UP).length() < 0.39 and game.has_sight(actor.target_point(),closest)
