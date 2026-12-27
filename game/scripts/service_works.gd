extends RefCounted
## High service pipes, sagging cables and wall lights. The three baked surfaces
## stay above the navigable space or against existing solid walls.

var iron := SurfaceTool.new()
var rubber := SurfaceTool.new()
var glass := SurfaceTool.new()
var unit_box := BoxMesh.new()
var tube := CylinderMesh.new()


static func build(arena, parent: Node3D, half_size: Vector2, portals := false) -> void:
	var works = new()
	works._assemble(arena,parent,half_size,portals)
	var decay := preload("res://scripts/environmental_decay.gd").new()
	decay.name = "EnvironmentalDecay"
	parent.add_child(decay)
	decay.build(arena,half_size,portals)


func _assemble(arena, parent: Node3D, half_size: Vector2, portals := false) -> void:
	tube.radial_segments = 8
	tube.rings = 0
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = 1.0
	for surface in [iron,rubber,glass]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var annex := half_size.x < 14.0
	for side: float in [-1.0,1.0]:
		var wall := side*(half_size.x-0.18)
		var span := half_size.y-0.55
		var height := 5.4 if annex else 6.3
		# Three trunk lines with collars and insulated return leads.
		for offset in range(3):
			var start := Vector3(wall,height+offset*0.36,-span)
			var radius := 0.145 if offset == 0 else 0.083
			_pipe(iron,start,start+Vector3.BACK*2*span,radius)
			for i in range(-3,4):
				var mid := Vector3(wall,start.y,signi(i)*12.25 if portals and abs(i)==2 else i*span/3.2)
				_pipe(rubber,mid-Vector3.BACK*0.12,mid+Vector3.BACK*0.12,radius*1.35)
		for index: int in [-1,1]:
			var z: float = index*(12.25 if portals else span*0.59)
			var foot := Vector3(wall,0,z)
			_pipe(iron,foot,foot+Vector3.UP*height,0.12)
			for y in [0.35,1.8,4.7]:
				_pipe(rubber,foot+Vector3.UP*y,foot+Vector3.UP*(y+0.12),0.17)
			var lamp := foot+Vector3(-side*0.16,3.8,0.52)
			_box(iron,lamp,Vector3(0.35,1.35,0.44))
			_box(glass,lamp-Vector3.RIGHT*side*0.19,Vector3(0.12,1,0.24))
			for j in range(-2,3):
				_box(rubber,lamp+Vector3(-side*0.25,j*0.22,0),Vector3(0.045,0.037,0.28))
			arena.light(lamp-Vector3.RIGHT*side*0.48,Color("d89461"),2.6,8.2,parent)
			# Bundles run high over the corners, clear of the Eye sockets.
			var start := Vector3(wall,height+0.8,z)
			var end := Vector3(side*half_size.x*0.33,height+1.85,index*span)
			_wire(start,end,1.1,0.055)
			_wire(start+Vector3.UP*0.31,end,2.1,0.038)
			_wire(start,end+Vector3.UP*0.25,2.5,0.027)
			if not annex:
				var duct := Vector3(index*9,3.2,side*22.9)
				_box(iron,duct,Vector3(3.0,2.35,0.32))
				_box(rubber,duct-Vector3.BACK*side*0.18,Vector3(2.7,2.05,0.09))
				for i in range(-4,5):
					_box(iron,duct+Vector3(0,i*0.21,-side*0.3),Vector3(2.76,0.082,0.18))
				var top := Vector3(index*2.7,7.05,side*2.7)
				_wire(top,Vector3(index*11,12.0,side*4.8),0.95,0.065)
				_wire(top,Vector3(index*11,12.0,side*4.8),1.55,0.034)
	if not annex:
		_trusses(arena,parent)
	_finish(parent,iron,arena.mats.iron,"Pipework")
	_finish(parent,rubber,arena.mats.black,"Cables")
	_finish(parent,glass,arena.material(Color("ebaf70"),0.35,0.08,1.8),"Filaments")


func _finish(parent: Node3D, surface: SurfaceTool, mat: Material, label: String) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = surface.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


func _box(surface: SurfaceTool, centre: Vector3, size: Vector3) -> void:
	surface.append_from(unit_box,0,Transform3D(Basis.from_scale(size),centre))


func _pipe(surface: SurfaceTool, a: Vector3, b: Vector3, radius: float) -> void:
	var rotation := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	var scale := Vector3(radius,a.distance_to(b),radius)
	surface.append_from(tube,0,Transform3D(rotation*Basis.from_scale(scale),(a+b)*0.5))


func _wire(a: Vector3, b: Vector3, sag: float, radius: float) -> void:
	var previous := a
	for i in range(1,13):
		var t := i/12.0
		var point := a.lerp(b,t)-Vector3.UP*4.0*t*(1.0-t)*sag
		_pipe(rubber,previous,point,radius)
		previous = point


# A broken steel canopy surrounds the open oculus. No geometry enters
# the walking paths or the four camera sweeps around the Eye sockets.
func _trusses(arena, parent: Node3D) -> void:
	var centre := Vector3.UP*13.9
	for i in 24:
		var axis := Vector3(sin(TAU*i/24),0,cos(TAU*i/24))
		var tangent := Vector3(axis.z,0,-axis.x)
		var radius := minf(26.0/maxf(0.01,absf(axis.x)),23.0/maxf(0.01,absf(axis.z)))
		var foot := Vector3.UP*9.4+axis*radius
		var rim := centre+axis*13.9
		var next := centre+axis.rotated(Vector3.UP,TAU/24)*13.9
		_pipe(iron,rim,next,0.24)
		_pipe(iron,foot,rim,0.24)
		_pipe(iron,foot+Vector3.UP*1.6,rim+Vector3.UP,0.165)
		for j in 6:
			var a := foot.lerp(rim,j/6.0)
			var b := foot.lerp(rim,(j+1)/6.0)
			_pipe(iron,a+Vector3.UP*(1.55-j*0.1 if j%2 else 0.0),b+Vector3.UP*(0.0 if j%2 else 1.45-j*0.1),0.068)
		if i%6 == 0:
			continue
		_pipe(iron,foot,foot+Vector3.DOWN*1.6,0.24)
		var anchor := rim.lerp(foot,0.56)
		var bottom := anchor-Vector3.UP*(3.25+1.23*sin(17.0*i))
		_pipe(rubber,anchor,bottom,0.045)
		_pipe(iron,bottom,bottom-Vector3.UP*0.42,0.1)
		if i%3 == 1:
			_box(glass,bottom-Vector3.UP*0.57,Vector3(0.19,0.3,0.19))
			_pipe(iron,bottom-Vector3.UP*0.36,bottom-Vector3.UP*0.44,0.4)
			arena.light(bottom-Vector3.UP*0.84,Color("d49663"),2.45,7.8,parent)
		else:
			_wire(bottom,bottom+tangent*0.33,0.29,0.042)
