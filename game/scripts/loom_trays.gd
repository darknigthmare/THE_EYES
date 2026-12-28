extends RefCounted
## Outside the uninterrupted centre crossing are six real pits. Slopes
## return to the deck at either end. No standing actor rides a closing lid.
const Line = preload("res://scripts/tow_line.gd")
const Fittings = preload("res://scripts/fittings.gd")
const INNER := 2.45
const OUTER := 4.65
const SPAN := OUTER-INNER
const HALF := 1.48
const FLAT := .58
const DROP := .36
const PERIOD := 9.
var beds: Array[Node3D] = []
var pockets: Array[Vector3] = []
var locks := PackedByteArray()
var offset := PackedFloat32Array()
var phase := 0.
var arena: EyesArena
var root: Node3D
var brass := Fittings.new()
var rivets := Fittings.new()


func build(room) -> void:
	arena = room.arena
	root = room.layout
	var half: float = room.floor_span*.5
	var south := 16.
	for i in 3:
		var mid := (Line.post(i)+Line.post(i+1))*.5
		var z := mid.z
		var end := z+HALF
		arena.box(Vector3(0,-.5,(end+south)*.5),Vector3(half*2.,1.,south-end),room.finish,true,root)
		south = z-HALF
		arena.box(mid+Vector3.DOWN*.5,Vector3(INNER*2.,1.,2.*HALF),room.finish,true,root)
		for edge: int in [-1,1]:
			var width := half-edge*mid.x-OUTER
			var x := mid.x+edge*(OUTER+width*.5)
			arena.box(Vector3(x,-.5,z),Vector3(width,1.,2.*HALF),room.finish,true,root)
			_pocket(mid+Vector3.RIGHT*edge*(INNER+SPAN*.5),edge)
	arena.box(Vector3(0,-.5,(south-16.)*.5),Vector3(half*2.,1.,16.+south),room.finish,true,root)
	brass.mount(arena,root,"CatchFrames",arena.mats.brass)
	rivets.mount(arena,root,"Sumps",arena.mats.iron)


func _pocket(at: Vector3, edge: int) -> void:
	var m := arena.mats
	arena.box(at+Vector3.DOWN*(DROP+.158),Vector3(SPAN,.316,HALF*2.),m.dark,true,root)
	# Top surface meets the floor at both limits, without a vertical step.
	for end: int in [-1,1]:
		var ramp := arena.box(Vector3.ZERO,Vector3(SPAN,.134,Vector2(HALF-FLAT,DROP).length()),m.iron,true,root)
		ramp.rotation.x = -end*atan2(DROP,HALF-FLAT)
		ramp.position = at+Vector3(0,-DROP*.5,end*(FLAT+HALF)*.5)-ramp.basis.y*.067
		for term in [-1,1]:
			brass.block(at+Vector3(.5*SPAN*end,.008,.712*term),Vector3(.071,.018,1.547))
			brass.block(at+Vector3(SPAN*.24*term,.01,end*HALF),Vector3(SPAN*.51,.021,.062))
	for j in 17:
		var x := (j-8.)*.121
		rivets.block(at+Vector3(x,.019-DROP,0),Vector3(.067,.041,1.136))
	for side: int in [-1,1]:
		brass.block(at+Vector3(0,.045-DROP,.456*side),Vector3(2.139,.021,.071))
	var lid := arena.box(at,Vector3(SPAN-.028,.059,2.*HALF-.044),m.iron,true,root)
	lid.name = "Tray%d"%beds.size()
	var teeth := Fittings.new()
	for i in 12:
		var z := (i-5.5)*.216
		teeth.block(Vector3(-edge*.924,.033,z),Vector3(.298,.014,.078),Basis(Vector3.UP,-edge*.43))
		teeth.block(Vector3(edge*.942,.033,z),Vector3(.118,.014,.088))
	teeth.mount(arena,lid,"Tape",m.brass)
	beds.append(lid)
	pockets.append(at)
	locks.append(0)
	var open := SPAN if edge>0 else 0.
	offset.append(open)
	lid.position = at+Vector3(edge*open,-.025,0)


func cycle(i: int) -> float:
	var p := fmod(phase+2.31*(i>>1)+(PERIOD*.5 if i%2 else 0.),PERIOD)
	var drive := smoothstep(.47,2.64,p)-smoothstep(4.97,7.14,p)
	return SPAN*drive


func advance(room, delta: float) -> void:
	if delta<=0.:
		return
	phase = fmod(phase+delta,PERIOD)
	var people := PackedVector3Array()
	for actor in room.game.actors:
		if actor.active and not actor.eliminated:
			people.append(room.to_local(actor.global_position))
	if room.rules._active and not room.rules.tow.paired:
		people.append(room.rules.tow.point)
	for i in beds.size():
		var at := pockets[i]
		var side := 1. if i%2 else -1.
		locks[i] = 0
		for person in people:
			var d := person-at
			if absf(d.z)<=HALF+.45 and absf(d.x)<=SPAN*.5+.45:
				locks[i] = 1
				break
		if locks[i]!=0:
			continue
		offset[i] = move_toward(offset[i],cycle(i),delta*1.613)
		beds[i].position.x = at.x+side*offset[i]
