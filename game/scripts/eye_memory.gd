extends RefCounted
## Match-local history of directed crossings. Inputs are observations, never
## actors or a level reference. Sound can redirect a search, not train a path.
const CELL := 4.0
const AGE := 52.0
const MAX_EDGES := 96
const REVISIT := 2.8
const MAX_SPEED := 10.6
var clock := 0.0
var edges: Array[Dictionary] = []
var last := Vector3.ZERO
var subject := 0
var cell := Vector2i.ZERO
var duration := 0.0
var recent := PackedFloat32Array([-30,-30,-30,-30])
var cooling := {}
var breathing_until := 0.0
var signal_until := 0.0
var signal_area := Vector3.ZERO
var next_prune := 1.0


func tick(delta: float) -> void:
	clock += delta
	if clock<next_prune:
		return
	next_prune = clock+1.0
	for i in range(edges.size()-1,-1,-1):
		if clock-edges[i].time>=AGE:
			edges.remove_at(i)
	for key in cooling.keys():
		if cooling[key]<=clock:
			cooling.erase(key)


func forget_contact() -> void:
	subject = 0
	last = Vector3.ZERO
	duration = 0.0


func interrupt() -> void:
	forget_contact()
	signal_until = 0.0


func hear(estimate: Vector3, seconds: float) -> void:
	if not estimate.is_finite() or seconds<=0:
		return
	# Acoustic evidence and signal pebbles share this interface. Quantising
	# the estimate keeps the Eye from aiming at an exact concealed body.
	signal_area = estimate.snapped(Vector3(2,1.0,2))
	signal_until = clock+minf(seconds,4.0)


func _cell(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x/CELL),roundi(at.z/CELL))


func _point(origin: Vector2i, level: float) -> Vector3:
	return Vector3(origin.x*CELL,level,origin.y*CELL)


func observe(identity: int, point: Vector3, delta: float) -> void:
	if identity<=0 or not point.is_finite() or delta<=0 or delta>0.25:
		forget_contact()
		return
	if identity!=subject or point.distance_to(last)>MAX_SPEED*delta+0.12:
		subject = identity
		cell = _cell(point)
		last = point
		duration = 0
		return
	duration += delta
	last = point
	var offset := (point-_point(cell,point.y)).abs()
	# Hysteresis prevents shuffling on a boundary from training the Eye.
	if maxf(offset.x,offset.z)<CELL*0.57:
		return
	var current := _cell(point)
	if duration>0.12:
		_cross(cell,current)
	cell = current


func _cross(origin: Vector2i, target: Vector2i) -> void:
	var oldest := 0
	for i in edges.size():
		var entry := edges[i]
		if entry.time<edges[oldest].time:
			oldest = i
		if entry.origin==origin and entry.target==target:
			var age: float = clock-entry.time
			if age>=REVISIT:
				entry.strength = 1.0+minf(2.5,_strength(entry))
				entry.time = clock
			return
	if edges.size()>=MAX_EDGES:
		edges.remove_at(oldest)
	edges.append({"origin":origin,"target":target,"time":clock,"strength":1.0})


func _strength(entry: Dictionary) -> float:
	return entry.strength*clampf(1.0-(clock-entry.time)/AGE,0,1)


## Returns a coarse turn, never a target. A disagreement or a single previous
## crossing is intentionally inadequate. Callers must still validate sight.
func likely_turn() -> Vector3:
	if subject==0 or duration<0.24:
		return Vector3.ZERO
	var best := 1.24
	var second := 0.0
	var direction := Vector3.ZERO
	for entry in edges:
		if entry.origin!=cell:
			continue
		var strength := _strength(entry)
		if strength>best:
			second = maxf(second,best if direction!=Vector3.ZERO else 0.0)
			best = strength
			direction = _point(entry.target,0)-_point(cell,0)
		else:
			second = maxf(second,strength)
	return direction.limit_length(CELL) if best-second>0.29 and best>second*1.28 else Vector3.ZERO


func setback(id: int, story: bool) -> void:
	# Observed interventions, never health readouts. Another actor may be
	# pressured after a short collective respite.
	cooling[id] = clock+(6.6 if story else 4.2)
	breathing_until = maxf(breathing_until,clock+(2.6 if story else 1.28))


func resting(id: int) -> bool:
	return clock<breathing_until or clock<cooling.get(id,0.0)


func visit(socket: int) -> void:
	recent[socket] = clock
	forget_contact()


func socket_score(socket: int, distance: float, covers: bool) -> float:
	var fatigue := 1.0-clampf((clock-recent[socket])/18.0,0.0,1.0)
	return (3.0-minf(1.9,distance*0.044) if covers else 0.0)-1.2*fatigue
