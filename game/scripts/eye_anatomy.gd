extends Node3D
## Cosmetic local geometry. The parent scene remains the sole authority on aim.

const IRIS = preload("res://assets/materials/iris.gdshader")
const LID = preload("res://assets/materials/eyelid.gdshader")
const TRANSFER_SECONDS := 0.55
const REST_OPENING := 0.24
const VEIN_SEGMENTS := 30

var lids: Array[ShaderMaterial] = []
var iris := ShaderMaterial.new()
var pupil: MeshInstance3D
var lamp: OmniLight3D
var selected := false
var initialized := false
var transfer := 0.0
var contraction := 0.0
var aperture := 0.0
var age := 0.0

func build(arena, index: int) -> void:
	age = index * 1.79
	var globe: MeshInstance3D = arena.sphere(Vector3.ZERO,2.5,arena.mats.sclera,self)
	globe.scale = Vector3(1,0.85,0.55)
	_pigment(globe,arena.mats.sclera,index)
	_capillaries(arena.material(Color("b05346"),0.3,0.0,0.075),index)
	iris.shader = IRIS
	var disc: MeshInstance3D = arena.sphere(Vector3(0,0,-1.21),1.35,iris,self)
	disc.scale.z = 0.21
	disc.mesh.radial_segments = 48
	pupil = arena.sphere(Vector3(0,0,-1.52),0.66,arena.material(Color("0a0808"),0.1),self)
	pupil.scale = Vector3(0.46,1.68,0.13)
	# Corneal reflections on the pupil rather than a glowing pupil.
	var glint: StandardMaterial3D = arena.material(Color("d8c8ab"),0.12,0.05,0.34)
	arena.sphere(Vector3(-0.33,0.32,-0.94),0.115,glint,pupil).scale = Vector3(1.0,0.26,1.0)
	arena.sphere(Vector3(-0.1,0.38,-0.96),0.046,glint,pupil).scale = Vector3(1.0,0.26,1.0)
	# The opaque globe supplies the silhouette for shadow maps. Corneal
	# glints, lids and the iris are thin layers on the same curved surface.
	for detail in [disc,pupil]+pupil.get_children():
		detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var patch := PlaneMesh.new()
	patch.orientation = PlaneMesh.FACE_Z
	patch.subdivide_width = 47
	patch.subdivide_depth = 23
	for side in [1.0,-1.0]:
		var lid := MeshInstance3D.new()
		lid.name = "UpperLid" if side > 0 else "LowerLid"
		lid.mesh = patch
		lid.custom_aabb = AABB(Vector3(-2.7,-2.4,-2.2),Vector3(5.4,4.8,2.8))
		var skin := ShaderMaterial.new()
		skin.shader = LID
		skin.set_shader_parameter("side",side)
		lid.material_override = skin
		lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lids.append(skin)
		add_child(lid)
	lamp = arena.light(Vector3(0,0,-2.3),Color("de9662"),0.8,13,self)

func _pigment(globe: MeshInstance3D, sclera: StandardMaterial3D, index: int) -> void:
	# Tinted tissue fades into the wet corners. Vertex colors keep the shared
	# transmission material and its native subsurface pass intact.
	var sphere := globe.mesh as SphereMesh
	sphere.radial_segments = 96
	sphere.rings = 56
	var arrays := sphere.get_mesh_arrays()
	var colors := PackedColorArray()
	var mottling := FastNoiseLite.new()
	mottling.frequency = 2.3
	mottling.seed = 109 + index
	for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		var grain := mottling.get_noise_3dv(vertex)
		var flush := smoothstep(0.54,1.04,1.0 - absf(vertex.z)/sphere.radius*0.52 + grain*0.32)
		colors.append(Color.WHITE.lerp(Color("ab3027"),flush*0.9))
	arrays[Mesh.ARRAY_COLOR] = colors
	sclera.vertex_color_use_as_albedo = true
	sclera.vertex_color_is_srgb = true
	var tissue := ArrayMesh.new()
	tissue.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	globe.mesh = tissue

func _capillaries(material: StandardMaterial3D, index: int) -> void:
	# Use a private seed so an Eye never changes a trial's random sequence.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1373 + index
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var strip := 0
	for i in 29:
		var angle := float(i) * TAU / 29.0 + rng.randf_range(-0.09,0.09)
		var end := rng.randf_range(0.49,0.96)
		var width := rng.randf_range(0.009,0.018)
		var fork := _vein(surface,strip,angle,1.5,end,width,rng.randf_range(-0.13,0.13),rng)
		strip += 1
		var drift := rng.randf_range(0.08,0.19) * (-1.0 if i%2 else 1.0)
		for j in rng.randi_range(1,2):
			_vein(surface,strip,fork.y,fork.x,end+rng.randf_range(-0.03,0.11),width*0.44,drift,rng)
			strip += 1
			drift *= -0.69
	var vessels := MeshInstance3D.new()
	vessels.mesh = surface.commit()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	vessels.material_override = material
	vessels.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(vessels)

func _vein(surface: SurfaceTool, strip: int, angle: float, start: float, end: float,
		width: float, drift: float, rng: RandomNumberGenerator) -> Vector2:
	var branch := Vector2.ZERO
	var fork_at := rng.randi_range(8,17)
	var phase := rng.randf_range(0.0,TAU)
	var axes := Vector3(2.506,2.131,1.381)
	for step in VEIN_SEGMENTS+1:
		var t := float(step)/VEIN_SEGMENTS
		var a := lerpf(start,end,t)
		var wave := sin(t*11.0+phase) + 0.42*sin(t*24.0+angle) + 0.16*sin(t*47.0+phase)
		var b := angle + t*drift + sin(t*PI)*wave*minf(0.029,(start-end)*0.064)
		if step == fork_at:
			branch = Vector2(a,b)
		for side in [-1.0,1.0]:
			var edge: float = b + side * width * (1.0-t)
			var n := Vector3(sin(a)*cos(edge),sin(a)*sin(edge),-cos(a))
			surface.set_normal((n / axes).normalized())
			surface.add_vertex(n * axes)
		if step > 0:
			var first := 2 * (strip * (VEIN_SEGMENTS+1) + step - 1)
			for i in [0,1,2,2,1,3]:
				surface.add_index(first+i)
	return branch

func select_socket(value: bool, reduced: bool) -> void:
	if initialized and selected != value and not reduced:
		transfer = TRANSFER_SECONDS
	else:
		transfer = 0.0
	selected = value
	initialized = true
	contraction = 0.0
	animate(0.0,reduced)

func animate(delta: float, reduced: bool) -> void:
	# Open the new socket during the existing 0.85 s reacquisition warning.
	# Ambient movement must never cover an active gaze.
	transfer = 0.0 if reduced else maxf(0.0,transfer-delta)
	contraction = 0.0 if reduced else maxf(0.0,contraction-delta*1.6)
	var pulse := sin(PI * pow(contraction,2.0))
	var breath := 0.0
	if not reduced:
		age += delta
		breath = sin(age*1.62) * 0.02 + sin(age*0.63) * 0.014
	var open := 1.0 - smoothstep(0.0,TRANSFER_SECONDS-0.09,transfer)
	aperture = open * ((1.0 if selected else REST_OPENING) + breath - 0.14*pulse)
	for skin in lids:
		skin.set_shader_parameter("aperture",aperture)
	pupil.scale.x = (0.44 if selected else 0.62) + 1.8 * breath - 0.24 * pulse
	iris.set_shader_parameter("awake",open if selected else 0.0)
	iris.set_shader_parameter("contraction",pulse)
	lamp.light_energy = (0.95 if selected else 0.23) + pulse * 0.4
