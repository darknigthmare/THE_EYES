extends Node3D
## A solid board wall becomes two piles of splinters. The animation uses
## absolute time so the collision and the noise never depend on the frame rate.

var footprint: Rect2
var closed := true
var body: StaticBody3D
var planks: MultiMesh
var rest: Array[Transform3D] = []
var nails: MultiMeshInstance3D
var fall := 0.0


func build(arena: EyesArena, rect: Rect2) -> void:
	footprint = rect
	position = Vector3(rect.get_center().x,0,0)
	body = StaticBody3D.new()
	body.collision_mask = 2
	var blocker := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(rect.size.x,2.52,rect.size.y)
	blocker.position.y = shape.size.y/2
	blocker.shape = shape
	body.add_child(blocker)
	add_child(body)
	var studs: Array[Transform3D] = []
	var radius := rect.size.x*0.5
	for i in 12:
		var y := 0.105+i*0.204
		var split := 0.16*sin(4.0*i)-0.07*cos(0.82*i)
		for edge: int in [-1,1]:
			var length := radius-edge*split
			var at := Vector3((edge*radius+split)*0.5,y,0.023*sin(i*0.5))
			var axes := Basis(Vector3.BACK,0.033*sin(2.42*i+edge))
			rest.append(Transform3D(axes.scaled_local(Vector3(length,0.188,0.078)),at))
			studs.append(Transform3D(Basis.from_scale(Vector3(0.036,0.034,0.126)),Vector3(edge*(radius-0.085),y,at.z)))
	for edge: int in [-1,1]:
		var brace := Basis(Vector3.BACK,edge*0.82)
		rest.append(Transform3D(brace.scaled_local(Vector3(2.96,0.15,0.075)),Vector3(edge*0.26,1.14,0.108*edge)))
	planks = arena._box_batch(Vector3.ONE,rest)
	var wood := ShaderMaterial.new()
	wood.shader = preload("res://assets/materials/boards.gdshader")
	wood.set_shader_parameter("bark",preload("res://assets/materials/oxide_base.png"))
	arena._place_batch(self,"SplitTimber",Vector3.ZERO,planks,wood)
	nails = arena._place_batch(self,"Studs",Vector3.ZERO,arena._box_batch(Vector3.ONE,studs),arena.mats.brass)
	set_process(false)


func collapse(reduced: bool) -> void:
	if not closed:
		return
	closed = false
	body.collision_layer = 0
	nails.hide()
	if reduced:
		_process(1.0)
	else:
		set_process(true)


func _process(delta: float) -> void:
	fall += delta
	for i in rest.size():
		var start := rest[i]
		var side := -1.0 if i%2 == 0 else 1.0
		var t := maxf(0.0,fall-fposmod(0.073*i,0.13))
		var floor_y := 0.042+0.009*(i%4)
		var y := maxf(floor_y,start.origin.y+0.55*t-5.8*t*t)
		var u := clampf(t/(0.05+sqrt(start.origin.y/5.8)),0,1)
		var finish := Vector3(1.07*side,0,0.45+1.23*sin(i*2.7))
		var p := start.origin.lerp(finish,u)
		p.y = y
		var axis := Basis(Vector3.UP,side*(1.14+0.67*sin(i*5.0)))*Basis(Vector3.RIGHT,PI/2)
		var rotation := start.basis.orthonormalized().slerp(axis,u)
		planks.set_instance_transform(i,Transform3D(rotation.scaled_local(start.basis.get_scale()),p))
	if fall >= 1.0:
		set_process(false)
