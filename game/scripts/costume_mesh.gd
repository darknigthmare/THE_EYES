extends RefCounted
## Assemble the costume once in skeleton rest space. Rigid details get one
## influence, loose cloth blends between two hinges on the same surface.

const RINGS := [24,12,8]
const SHADER = preload("res://assets/materials/costume.gdshader")

var joints: Array[Node3D]
var surface := SurfaceTool.new()
var cube: Array
var sphere: Array
var count := 0
var detail: int

func _init(bones: Array[Node3D], level: int) -> void:
	detail = level
	joints = bones
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	cube = BoxMesh.new().get_mesh_arrays()
	var unit := SphereMesh.new()
	unit.radius = 1.0
	unit.height = 2.0
	unit.radial_segments = [12,8,6][detail]
	unit.rings = [6,4,2][detail]
	sphere = unit.get_mesh_arrays()

func finish() -> ArrayMesh:
	surface.generate_tangents()
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("wear",preload("res://assets/materials/concrete_base.png"))
	material.set_shader_parameter("relief",preload("res://assets/materials/concrete_normal.png"))
	surface.set_material(material)
	return surface.commit()

func _bind(joint: Node3D, mat: StandardMaterial3D, other: Node3D = null) -> Transform3D:
	var frame := joint.transform
	var ancestor := joint.get_parent() as Node3D
	while ancestor != joints[0].get_parent():
		frame = ancestor.transform * frame
		ancestor = ancestor.get_parent()
	surface.set_bones(PackedInt32Array([joints.find(joint),joints.find(other) if other else 0,0,0]))
	surface.set_weights(PackedFloat32Array([1.0,0.0,0.0,0.0]))
	surface.set_color(mat.albedo_color)
	surface.set_uv2(Vector2(mat.roughness,mat.metallic))
	return frame

func piece(joint: Node3D, shape: Array, at: Vector3, size: Vector3, mat: StandardMaterial3D, angles: Vector3) -> void:
	# Drop subpixel rivets and individual fingers before building the buffer.
	if size[size.max_axis_index()] < [0.0,0.017,0.039][detail]:
		return
	var local := Transform3D(Basis.from_euler(angles) * Basis.from_scale(size),at)
	var frame := _bind(joint,mat) * local
	var normals := frame.basis.inverse().transposed()
	var vertices: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
	var unit_normals: PackedVector3Array = shape[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = shape[Mesh.ARRAY_TEX_UV]
	var tiling := Vector2(size.x+size.z,size.y)*3.0
	for i in vertices.size():
		surface.set_normal((normals*unit_normals[i]).normalized())
		surface.set_uv(uv[i]*tiling)
		surface.add_vertex(frame*vertices[i])
	for index in shape[Mesh.ARRAY_INDEX]:
		surface.add_index(count+index)
	count += vertices.size()

# Cross sections are [height, lateral radius, depth radius, optional depth
# offset]. Duplicate the final column so the textile has a continuous seam.
func sew(joint: Node3D, profile: Array, mat: StandardMaterial3D, fold: float,
		hem: Node3D = null, legs: Array[Node3D] = []) -> void:
	var segments: int = RINGS[detail]
	var frame := _bind(joint,mat,hem)
	if hem:
		surface.set_bones(PackedInt32Array([joints.find(joint),joints.find(hem),joints.find(hem.get_child(0)),0]))
	elif not legs.is_empty():
		surface.set_bones(PackedInt32Array([joints.find(joint),joints.find(legs[0]),joints.find(legs[1]),0]))
	var normals := frame.basis.inverse().transposed()
	for row in profile.size():
		if detail == 2 and profile.size() > 5 and row%2 == 1 and row < profile.size()-1:
			continue
		var ring: Array = profile[row]
		var lo: Array = profile[maxi(row-1,0)]
		var hi: Array = profile[mini(row+1,profile.size()-1)]
		var slope: float = (hi[1]+hi[2]-lo[1]-lo[2]) / (2.0*(hi[0]-lo[0]))
		var offset: float = ring[3] if ring.size() > 3 else 0.0
		if hem:
			var fraction: float = ring[0]/profile[0][0]
			var weight := smoothstep(0.0,0.49,fraction)
			var tip := smoothstep(0.49,1.0,fraction)
			surface.set_weights(PackedFloat32Array([1.0-weight,weight-tip,tip,0.0]))
		for col in segments+1:
			var u := float(col)/segments
			var a := u*TAU
			var groove := sin(7*a + ring[0]*9)
			var wave := 1.0 + fold*groove
			var depth: float = sin(a)*ring[2]*wave + offset
			if hem:
				depth += 0.009*sin(cos(a)*8.0+ring[0]*3.0)
			elif not legs.is_empty():
				# The short jacket follows both thighs below the belt.
				var low := smoothstep(0.0,0.077,-ring[0])
				var right := smoothstep(-0.31,0.31,cos(a))
				surface.set_weights(PackedFloat32Array([1-low,low*(1-right),low*right,0]))
			var normal := Vector3(cos(a),-slope,sin(a)*ring[1]/ring[2])
			surface.set_normal((normals*normal).normalized())
			surface.set_uv(Vector2(u*TAU*profile[1][1],ring[0])*1.5)
			surface.add_vertex(frame*Vector3(cos(a)*ring[1]*wave,ring[0],depth))
			if row > 0 and col > 0:
				var p := count-segments-2
				for index in [p,p+1,count-1,p+1,count,count-1]:
					surface.add_index(index)
			count += 1

# Follow the shoulders continuously so leather stays flush at each bend.
func strap(joint: Node3D, path: Array, mat: StandardMaterial3D) -> void:
	var frame := _bind(joint,mat)
	var normals := frame.basis.inverse().transposed()
	var distance := 0.0
	for i in path.size():
		var along: Vector3 = (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		var outward := along.cross(Vector3.RIGHT).normalized()
		var across := outward.cross(along)
		if i > 0:
			distance += path[i].distance_to(path[i-1])
		for side in [-1,1]:
			surface.set_normal((normals*outward).normalized())
			surface.set_uv(Vector2(0.041*side,distance*1.5))
			surface.add_vertex(frame*(path[i]+across*0.022*side))
		if i > 0:
			for vertex in [count-2,count-1,count,count,count-1,count+1]:
				surface.add_index(vertex)
		count += 2

# A continuous head, with the eye sockets, cheekbones and bridge displaced
# before generating normals. Hairline and under-eye tones follow the skin.
func head(joint: Node3D, skin: StandardMaterial3D, hair: StandardMaterial3D, identity: int,
		brows: Array[Node3D], lids: Array[Node3D]) -> void:
	var frame := _bind(joint,skin)
	var normals := frame.basis.inverse().transposed()
	var profile := [[-0.114,0.008,0.009,-0.062],[-0.109,0.027,0.028,-0.054],
		[-0.099,0.043,0.045,-0.041],[-0.087,0.054,0.062,-0.022],[-0.07,0.061,0.076,-0.011],
		[-0.062,0.064,0.081,-0.009],[-0.054,0.065,0.086,-0.004],[-0.044,0.067,0.09,0],
		[-0.037,0.069,0.094,0.003],[-0.032,0.071,0.096,0.004],[-0.027,0.072,0.097,0.004],
		[-0.022,0.073,0.099,0.005],[-0.016,0.075,0.099,0.006],[-0.009,0.077,0.1,0.006],
		[0.0,0.078,0.101,0.006],[0.009,0.078,0.102,0.006],[0.016,0.079,0.103,0.006],
		[0.024,0.079,0.104,0.006],[0.034,0.079,0.105,0.007],[0.047,0.08,0.104,0.008],
		[0.061,0.08,0.101,0.009],[0.075,0.078,0.096,0.009],[0.09,0.072,0.088,0.01],
		[0.104,0.062,0.077,0.01],[0.115,0.05,0.059,0.012],[0.126,0.027,0.033,0.012],
		[0.13,0.001,0.001,0.012]]
	var jaw: float = [0.96,1.06,0.99,1.03,1.13,1.04,1.14,1.08][identity]
	var relief: float = [0.95,1.08,0.82,1.0,1.05,1.19,0.9,1.02][identity]
	var steps: int = [64,24,12][detail]
	var skip: int = [1,2,4][detail]
	var points := PackedVector3Array()
	var tones := PackedColorArray()
	for row in profile.size():
		if row%skip != 0 and row < profile.size()-1:
			continue
		var p: Array = profile[row]
		var y: float = p[0]
		for i in steps+1:
			var a := TAU*float(i)/steps-PI
			var x: float = p[1]*sin(a)*lerpf(jaw,1.0,smoothstep(-0.087,-0.01,y))
			var z: float = p[3]-p[2]*cos(a)
			var socket := Vector2((absf(x)-0.033)*53.0,(y-0.009)*85.0)
			var cheek := Vector2((absf(x)-0.047)*39.0,(y+0.016)*65.0)
			var bridge := Vector2(x*98.0,(y+0.009)*32.0)
			var nose := Vector2(x*72.0,(y+0.025)*105.0)
			var front := smoothstep(0.12,0.67,cos(a))
			var hollow := exp(-socket.length_squared())*front
			var flush := exp(-cheek.length_squared())*front
			var tip := exp(-nose.length_squared())*front
			var lips := exp(-pow(absf(x)*39.0,2.0)-pow((y+0.06)*99.0,2.0))
			z += 0.006*hollow - 0.004*flush - 0.004*lips*front
			z -= relief*(0.009*tip + 0.012*exp(-bridge.length_squared())*front)
			var line := lerpf(-0.059,0.071,smoothstep(-0.35,0.82,cos(a))) + 0.009*sin(4.0*a+0.37)
			line += 0.011*sin(a*3+identity*2.37)*front
			if identity >= 4:
				line += 0.009
			var roots := smoothstep(line-0.006,line+0.005,y)
			var strand := sin(23.0*a+17.0*y)*sin(11.0*a-9.0*y)
			var out := roots*(0.01+0.0026*strand)
			var n := Vector3(x,y,z).normalized()
			points.append(Vector3(x,y,z)+n*out)
			var tone := skin.albedo_color.lerp(Color("512d2b"),0.54*hollow)
			tone = tone.lerp(Color("a14537"),0.31*flush+0.22*tip)
			tone = tone.lerp(hair.albedo_color.lightened(0.026*(1.0+strand)),roots)
			if identity >= 4:
				var stubble := (1.0-smoothstep(-0.096,-0.063,y))*smoothstep(-0.26,0.08,cos(a))
				tone = tone.lerp(hair.albedo_color,stubble*0.52)
			tone.a = lerpf(0.12,0.58,roots)
			tones.append(tone)
	var stride := steps+1
	for i in points.size():
		var col := i%stride
		var right := points[i+1 if col < steps else i-steps+1]
		var left := points[i-1 if col > 0 else i+steps-1]
		var up := points[i+stride if i+stride < points.size() else i]
		var down := points[i-stride if i >= stride else i]
		if detail == 0:
			# Average across adjoining contours to soften the jaw and hairline.
			if i+2*stride < points.size():
				up = up.lerp(points[i+2*stride],0.46)
			if i >= 2*stride:
				down = down.lerp(points[i-2*stride],0.46)
		var pt := points[i]
		var side := 0 if pt.x < 0 else 1
		var face := (1.0-smoothstep(0.014,0.027,absf(absf(pt.x)-0.033))) if pt.z < -0.06 else 0.0
		var lid := face*(1.0-smoothstep(0.008,0.015,absf(pt.y-0.009)))
		var brow := face*(1.0-smoothstep(0.005,0.023,absf(pt.y-0.029)))*(1.0-lid)
		surface.set_bones(PackedInt32Array([joints.find(joint),joints.find(lids[side]),joints.find(brows[side]),0]))
		surface.set_weights(PackedFloat32Array([1.0-lid-brow,lid,brow,0.0]))
		surface.set_normal((normals*(up-down).cross(right-left)).normalized())
		surface.set_color(tones[i])
		surface.set_uv(Vector2(float(col)/steps,points[i].y*2.7))
		surface.add_vertex(frame*points[i])
		if i >= stride and col > 0:
			var p := count-stride-1
			for index in [p,p+1,count-1,p+1,count,count-1]:
				surface.add_index(index)
		count += 1
