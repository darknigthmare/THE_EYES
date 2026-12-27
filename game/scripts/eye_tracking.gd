extends RefCounted
## Infer a straight run only from consecutive visible samples. No reference
## to an actor survives a sight loss, a socket transfer or a room change.
const LIMIT := 8.5
var subject := 0
var position := Vector3.ZERO
var motion := Vector3.ZERO
var confidence := 0.0


func clear() -> void:
	subject = 0
	position = Vector3.ZERO
	motion = Vector3.ZERO
	confidence = 0.0


func see(actor_id: int, sample: Vector3, delta: float) -> void:
	if actor_id != subject or delta <= 0.0 or delta > 0.25 or sample.distance_to(position) > LIMIT*delta+0.12:
		clear()
		subject = actor_id
		position = sample
		return
	var observed := (sample-position).slide(Vector3.UP)/delta
	position = sample
	if observed.length() < 1.4 or observed.dot(motion) < 0:
		confidence = 0.0
		motion = Vector3.ZERO
		return
	if motion.length_squared() > 0.1 and observed.normalized().dot(motion.normalized()) < 0.8:
		confidence *= 0.25
	motion = motion.lerp(observed.limit_length(LIMIT),1.0-exp(-9.0*delta))
	confidence = minf(1.0,confidence+delta*1.35)


func lead(seconds: float) -> Vector3:
	return (motion*seconds*confidence).limit_length(6.5)


func plate(points: Array[Vector3], states: Array[Dictionary]) -> int:
	if confidence < 0.55:
		return -1
	var predicted := position + lead(EyesArena.TRAP_WARNING)
	var best := -1
	var error := EyesArena.TRAP_RADIUS
	for i in points.size():
		if states[i].state != "idle":
			continue
		var distance := (points[i]-predicted).slide(Vector3.UP).length()
		if distance < error and motion.dot(points[i]-position) > 0:
			error = distance
			best = i
	return best
