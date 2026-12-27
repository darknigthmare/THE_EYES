extends RefCounted
## Assemble the costume once in skeleton rest space. Rigid details get one
## influence, loose cloth blends between two hinges on the same surface.

const SEGMENTS := 20
const SHADER = preload("res://assets/materials/costume.gdshader")

var joints: Array[Node3D]
var surface := SurfaceTool.new()
var cube: Array
var sphere: Array
var count := 0

func _init(bones: Array[Node3D]) -> void:
	joints = bones
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	cube = BoxMesh.new().get_mesh_arrays()
	var unit := SphereMesh.new()
	unit.radius = 1.0
	unit.height = 2.0
	unit.radial_segments = 12
	unit.rings = 6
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
	var frame := _bind(joint,mat,hem)
	if not legs.is_empty():
		surface.set_bones(PackedInt32Array([joints.find(joint),joints.find(legs[0]),joints.find(legs[1]),0]))
	var normals := frame.basis.inverse().transposed()
	for row in profile.size():
		var ring: Array = profile[row]
		var lo: Array = profile[maxi(row-1,0)]
		var hi: Array = profile[mini(row+1,profile.size()-1)]
		var slope: float = (hi[1]+hi[2]-lo[1]-lo[2]) / (2.0*(hi[0]-lo[0]))
		var offset: float = ring[3] if ring.size() > 3 else 0.0
		if hem:
			var weight := smoothstep(0.25,0.84,ring[0]/profile[0][0])
			surface.set_weights(PackedFloat32Array([1.0-weight,weight,0.0,0.0]))
		for col in SEGMENTS+1:
			var u := float(col)/SEGMENTS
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
				var p := count-SEGMENTS-2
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
