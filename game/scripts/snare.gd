extends Node3D
## A short lane hazard, never a physics wall. Both anchors can be cut.
## The two positions are committed before the warning and never track a player.

const HEIGHT := 0.98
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
	if not left.is_finite() or not right.is_finite():
		return false
	if left.slide(Vector3.UP).distance_to(right.slide(Vector3.UP)) < 1.15 or not game.has_sight(left,right):
		return false
	display(game,left,right)
	return true


func display(controller, a: Vector3, b: Vector3) -> void:
	game = controller
	top_level = true
	global_transform = Transform3D.IDENTITY
	left = a
	right = b
	var arena: EyesArena = game.arena
	for point in [left,right]:
		pins.append(arena.sphere(point,0.12,arena.mats.amber,self))
		arena.cylinder(point-Vector3.UP*(HEIGHT*0.5),0.035,HEIGHT,arena.mats.brass,self)
		arena.ring(point-Vector3.UP*(HEIGHT-0.04),0.22,0.26,arena.mats.amber,self)
	filament = arena.box((left+right)*0.5,Vector3(0.034,0.034,left.distance_to(right)),arena.mats.amber,false,self)
	filament.look_at(right)


func _end(at: Vector3, direction: Vector3) -> Vector3:
	# Leave a gap beside cover and never extend a filament into a wall.
	var query := PhysicsRayQueryParameters3D.create(at,at+direction*1.52,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var reach := 1.52
	if not hit.is_empty():
		reach = maxf(0.0,at.distance_to(hit.position)-0.25)
	# Seat each pin independently on a ramp or landing. Never hang a wire
	# over a drop or snap it up onto a wall when the target jumps.
	var pin := at+direction*reach
	var probe := PhysicsRayQueryParameters3D.create(pin,pin+Vector3.DOWN*2.7,1)
	var support := get_world_3d().direct_space_state.intersect_ray(probe)
	if support.is_empty() or support.normal.y < 0.74:
		return Vector3.INF
	return support.position+Vector3.UP*HEIGHT


func arm() -> void:
	armed = true
	filament.material_override = game.arena.mats.red
	for pin in pins:
		pin.material_override = game.arena.mats.red


func reachable_pin(actor: EyesSurvivor, reach := 1.53) -> Vector3:
	var origin := actor.target_point()
	var nearest := Vector3.INF
	var distance := clampf(reach,0.0,3.0)
	for pin: Vector3 in [left,right]:
		var d := origin.distance_to(pin)
		if d < distance and game.has_sight(origin,pin):
			nearest = pin
			distance = d
	return nearest


func closest_section(actor: EyesSurvivor) -> Vector3:
	return Geometry3D.get_closest_point_to_segment(actor.global_position+Vector3.UP*HEIGHT,left,right)


func touches(actor: EyesSurvivor) -> bool:
	if not armed or actor.crouching:
		return false
	var feet := actor.global_position
	var closest := closest_section(actor)
	return feet.y <= closest.y and feet.y+1.67 >= closest.y and (closest-feet).slide(Vector3.UP).length() < 0.39 and game.has_sight(actor.target_point(),closest)
