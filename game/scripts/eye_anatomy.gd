extends Node3D
## The optical axis is always local -Z. Only the authoritative socket can
## aim the root. The yoke cancels pitch while the inner cup follows it.
const IRIS = preload("res://assets/materials/iris.gdshader")
const LID = preload("res://assets/materials/eyelid.gdshader")
const TRANSFER_SECONDS := 0.55
const REST_OPENING := 0.185
const EFFORT := 0.625
const CHARGE := 0.92
const YOKE_LAYER := 3

var lids: Array[ShaderMaterial] = []
var iris := ShaderMaterial.new()
var cornea: MeshInstance3D
var cup: MeshInstance3D
var yoke: MeshInstance3D
var lamp: OmniLight3D
var contacts: MultiMeshInstance3D
var filament: StandardMaterial3D
var selected := false
var initialized := false
var transfer := 0.0
var contraction := 0.0
var aperture := 0.0
var age := 0.0
var charge := 0.0
var diameter := 0.0
var pitch := INF


func build(arena, index: int) -> void:
	age = index * 1.79
	cup = arena.workshop.mount(self,preload("res://assets/works/socket.res"),"Cup")
	cup.rotation.y = PI
	yoke = arena.workshop.mount(self,preload("res://assets/works/yoke.res"),"Yoke")
	# Do not draw the current socket's overhead bracket into its own view.
	yoke.layers = 1<<(YOKE_LAYER-1+index)
	filament = arena.mats.brass.duplicate()
	filament.emission_enabled = true
	filament.emission = Color("e69655")
	filament.albedo_color = Color("967054")
	var globe: MeshInstance3D = arena.sphere(Vector3.ZERO,2.5,arena.mats.sclera,self)
	globe.name = "Sclera"
	globe.scale = Vector3(1,0.85,0.55)
	_pigment(globe,arena.mats.sclera,index)
	iris.shader = IRIS
	iris.set_shader_parameter("stroma",preload("res://assets/materials/ocular_iris.png"))
	iris.set_shader_parameter("rotation_offset",index*.237)
	cornea = _patch("Cornea",iris,47,47)
	for side in [1.0,-1.0]:
		var skin := ShaderMaterial.new()
		skin.shader = LID
		skin.set_shader_parameter("side",side)
		skin.set_shader_parameter("phase",index*1.418)
		skin.set_shader_parameter("hide",preload("res://assets/materials/ocular_lid.png"))
		_patch("UpperLid" if side>0.0 else "LowerLid",skin,71,39)
		lids.append(skin)
	lamp = arena.light(Vector3(0.843,1.12,-3.18),Color("e1ac81"),0.54,13,self)


func _patch(id: String, surface: Material, width: int, height: int) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.orientation = PlaneMesh.FACE_Z
	mesh.subdivide_width = width
	mesh.subdivide_depth = height
	var part := MeshInstance3D.new()
	part.name = id
	part.mesh = mesh if id=="Cornea" else _fringe(mesh,id=="UpperLid")
	part.custom_aabb = AABB(Vector3(-2.77,-2.61,-2.18),Vector3(5.54,5.22,3.04))
	part.material_override = surface
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part


# The short fibres are attached to the same moving surface as the lids.
# COLOR stores length, thickness, curl and a skin flag, UV2 the shaft
# parameter and section. At distance the extra indices disappear completely.
func _fringe(plane: PlaneMesh, upper: bool) -> ArrayMesh:
	var data := plane.get_mesh_arrays()
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var coords: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var bare := indices.duplicate()
	var shaft := PackedVector2Array()
	shaft.resize(points.size())
	var gloss := PackedColorArray()
	gloss.resize(points.size())
	gloss.fill(Color.WHITE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 36711+(3 if upper else 0)+roundi(age*100.)
	var count := 96 if upper else 52
	for i in count:
		var u := clampf((i+rng.randf())/count,0.01,0.99)
		var arc := sin(u*PI)
		var root_uv := Vector2(0.13+u*.74,rng.randf_range(.047,.079))
		var reach := rng.randf_range(.19,.89)*(.37+.63*arc)*(1. if upper else .59)
		var tint := Color(reach,rng.randf_range(.28,.92),rng.randf(),0.)
		for j in 5:
			var start := points.size()
			for k in 3:
				points.append(Vector3.ZERO)
				coords.append(root_uv)
				shaft.append(Vector2(j*.25,k/3.))
				gloss.append(tint)
				if j>0:
					var v := start+k
					var w := start+(k+1)%3
					indices.append_array(PackedInt32Array([v-3,v,w,w,w-3,v-3]))
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_TEX_UV] = coords
	data[Mesh.ARRAY_TEX_UV2] = shaft
	data[Mesh.ARRAY_COLOR] = gloss
	data[Mesh.ARRAY_NORMAL] = null
	data[Mesh.ARRAY_TANGENT] = null
	data[Mesh.ARRAY_INDEX] = indices
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{0.036:bare})
	return surface


func _pigment(globe: MeshInstance3D, sclera: StandardMaterial3D, index: int) -> void:
	var sphere := globe.mesh as SphereMesh
	sphere.radial_segments = 72
	sphere.rings = 40
	var arrays := sphere.get_mesh_arrays()
	var colors := PackedColorArray()
	var coords := PackedVector2Array()
	# The conjunctiva is continuous with the sclera. Its vascular network
	# shares the surface, even at grazing incidence and across texture mips.
	var offset := [0.0,0.42,-.33,PI]
	for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		var uv := Vector2(vertex.x,vertex.y).rotated(offset[index])/(2.*sphere.radius)
		coords.append(uv+Vector2.ONE*.5)
		var shade := 1.-.53*smoothstep(.55,1.,absf(vertex.y/sphere.radius))-.18*smoothstep(.32,.54,uv.length())
		colors.append(Color(shade,shade,shade,1.))
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = coords
	sclera.vertex_color_use_as_albedo = true
	sclera.vertex_color_is_srgb = true
	sclera.albedo_texture = preload("res://assets/materials/ocular_sclera.png")
	sclera.albedo_color = Color("e9ddd2")
	sclera.metallic_specular = 0.35
	var tissue := ArrayMesh.new()
	tissue.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	globe.mesh = tissue


func select_socket(value: bool, reduced: bool, opening: float) -> void:
	if initialized and selected != value and not reduced:
		transfer = clampf(TRANSFER_SECONDS+opening-TrialDirector.OPENING,0.,TRANSFER_SECONDS)
	else:
		transfer = 0.0
	selected = value
	initialized = true
	contraction = 0.0
	charge = 0.0
	animate(0.0,reduced)


func pulse(reduced: bool, heavy: bool, delay: float) -> void:
	contraction = 0.0 if reduced else maxf(0.,1.-delay/EFFORT)
	if heavy:
		charge = maxf(charge,CHARGE-delay)
	animate(0.0,reduced)


func animate(delta: float, reduced: bool) -> void:
	if not is_equal_approx(rotation.x,pitch):
		pitch = rotation.x
		yoke.basis = Basis(Vector3.RIGHT,-pitch)*Basis(Vector3.UP,PI)
	# Both lids meet during transfer. An active gaze remains open after
	# the acquisition warning. Only an unoccupied socket may fully blink.
	transfer = 0.0 if reduced else maxf(0.0,transfer-delta)
	contraction = 0.0 if reduced else maxf(0.0,contraction-delta/EFFORT)
	charge = maxf(0.,charge-delta)
	var pulse := sin(PI * pow(contraction,2.0))
	var breath := 0.0
	var rest := REST_OPENING
	if not reduced:
		age += delta
		breath = sin(age*1.62)*0.016+sin(age*0.63)*0.009
		var cycle := fposmod(age,8.7)
		rest *= smoothstep(.08,.38,absf(cycle-3.1))
	var open := 1.0 - smoothstep(0.0,TRANSFER_SECONDS-0.09,transfer)
	aperture = open * ((1.0 if selected else rest) + breath - 0.113*pulse)
	aperture = clampf(aperture,0.,1.04)
	for skin in lids:
		skin.set_shader_parameter("aperture",aperture)
		skin.set_shader_parameter("effort",pulse)
	var radius := (0.418 if selected else .61) + breath*0.79 - 0.177*pulse
	diameter = radius*2.*1.273
	iris.set_shader_parameter("opening",radius)
	iris.set_shader_parameter("aperture",aperture)
	iris.set_shader_parameter("awake",open if selected else 0.0)
	iris.set_shader_parameter("contraction",pulse)
	var bright := smoothstep(0.,.26,charge)
	filament.emission_energy_multiplier = (.51 if selected else .038)+pulse*.51+bright*3.1
	if contacts!=null:
		var compression := 1.-.055*(1.-open)
		contacts.scale = Vector3(compression,compression,1.)
	lamp.light_energy = (0.61 if selected else 0.125)+pulse*.24+bright*.15
