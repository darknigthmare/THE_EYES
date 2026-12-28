extends RefCounted
## Low-rate occlusion approximation. Only architecture (mask 1) participates.
## A straight path costs one query. A blocked one costs at most six, including
## two candidate routes around the leading edge and one reciprocal ray.
enum Path { DIRECT, EDGE, WALL, DEEP }
const TURN := 1.36
const RAY_LIMIT := 6
var rays := 0


func _trace(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> Dictionary:
	rays += 1
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))


func classify(space: PhysicsDirectSpaceState3D, listener: Vector3, source: Vector3) -> Path:
	rays = 0
	var offset := source-listener
	if offset.length_squared()<0.02:
		return Path.DIRECT
	var wall := _trace(space,listener,source)
	if wall.is_empty():
		return Path.DIRECT
	var across: Vector3 = Vector3.UP.cross(wall.normal).normalized()
	if across.is_zero_approx():
		across = Vector3.RIGHT
	var bend: Vector3 = wall.position+wall.normal*0.04
	# A complete two-segment route is essential. An opening on just the
	# listener's side is not enough to leak sound through a second wall.
	for signum in [-1,1]:
		var edge: Vector3 = bend+across*TURN*signum
		if _trace(space,listener,edge).is_empty() and _trace(space,edge,source).is_empty():
			return Path.EDGE
	var back := _trace(space,source,listener)
	if not back.is_empty() and back.rid!=wall.rid and back.position.distance_to(wall.position)>0.42:
		return Path.DEEP
	return Path.WALL
