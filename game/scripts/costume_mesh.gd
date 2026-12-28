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

func _rest_frame(joint: Node3D) -> Transform3D:
	var frame := joint.transform
	var ancestor := joint.get_parent() as Node3D
	while ancestor != joints[0].get_parent():
		frame = ancestor.transform * frame
		ancestor = ancestor.get_parent()
	return frame

func _bind(joint: Node3D, mat: StandardMaterial3D, other: Node3D = null) -> Transform3D:
	surface.set_bones(PackedInt32Array([joints.find(joint),joints.find(other) if other else 0,0,0]))
	surface.set_weights(PackedFloat32Array([1.0,0.0,0.0,0.0]))
	surface.set_color(mat.albedo_color)
	surface.set_uv2(Vector2(mat.roughness,mat.metallic))
	return _rest_frame(joint)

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
		# Keep the unnormalised tangent. A fold can turn horizontally at
		# the collar or cuff, so its vertical component may be zero.
		var rise: float = hi[0]-lo[0]
		var run: float = 0.5*(hi[1]+hi[2]-lo[1]-lo[2])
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
			# Pinch cloth between seams. Hard fittings keep their exact profile.
			var tailoring := smoothstep(0.7,0.9,mat.roughness)*fold
			var diagonal := a*3.0+float(ring[0])*85.0
			groove += tailoring*16.0*sin(diagonal)*sin(2.0*a-1.6)
			var wave := 1.0 + fold*groove
			var depth: float = sin(a)*ring[2]*wave + offset
			if hem:
				depth += 0.009*sin(cos(a)*8.0+ring[0]*3.0)
			elif not legs.is_empty():
				# The short jacket follows both thighs below the belt.
				var low := smoothstep(0.0,0.077,-ring[0])
				var right := smoothstep(-0.31,0.31,cos(a))
				surface.set_weights(PackedFloat32Array([1-low,low*(1-right),low*right,0]))
			var normal := Vector3(cos(a)*rise,-run,sin(a)*rise*ring[1]/ring[2])
			surface.set_normal((normals*normal).normalized())
			surface.set_uv(Vector2(u*TAU*profile[1][1],ring[0])*1.5)
			var tuck: float = ring[1]*tailoring*(sin(a*2.0+0.74)+0.4*groove)
			surface.add_vertex(frame*Vector3(cos(a)*ring[1]*wave,ring[0]+tuck,depth))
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
			# The leather band gets an edge stitch in the costume material.
			surface.set_color(Color(mat.albedo_color,0.91))
			surface.set_uv(Vector2(0.041*side,distance*1.5))
			surface.add_vertex(frame*(path[i]+across*0.022*side))
		if i > 0:
			for vertex in [count-2,count-1,count,count,count-1,count+1]:
				surface.add_index(vertex)
		count += 2

# The offline mesh stores head-local weights. Remap them to this costume's
# joints so neutral meshes stay shareable while each face animates separately.
const HEADS = preload("res://assets/portraits.res")

func head(pivots: Array[Node3D], identity: int) -> void:
	var shape := HEADS.surface_get_arrays(3*identity+detail)
	var frame := _rest_frame(pivots[0])
	var norm := frame.basis.inverse().transposed()
	var vertices: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = shape[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = shape[Mesh.ARRAY_TEX_UV]
	var binding: PackedVector2Array = shape[Mesh.ARRAY_TEX_UV2]
	var colors: PackedColorArray = shape[Mesh.ARRAY_COLOR]
	var slots: Array[PackedInt32Array] = []
	for pivot in pivots:
		slots.append(PackedInt32Array([joints.find(pivots[0]),joints.find(pivot),0,0]))
	for i in vertices.size():
		var mix := binding[i]
		var w := mix.y if mix.x > 0 else 0.0
		surface.set_bones(slots[roundi(mix.x)])
		surface.set_weights(PackedFloat32Array([1.0-w,w,0.0,0.0]))
		surface.set_normal((norm*normals[i]).normalized())
		surface.set_uv(uv[i])
		surface.set_uv2(Vector2(vertices[i].z,identity))
		surface.set_color(colors[i])
		surface.add_vertex(frame*vertices[i])
	for index in shape[Mesh.ARRAY_INDEX]:
		surface.add_index(count+index)
	count += vertices.size()
