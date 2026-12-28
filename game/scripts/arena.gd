class_name EyesArena
extends Node3D
## Physical observatory and its shared inspection-hall materials.

const Ocular = preload("res://scripts/eye_anatomy.gd")
const Ward = preload("res://scripts/ward.gd")
const SOCKETS: Array[Vector3] = [Vector3(0,8,-21),Vector3(23,8,0),Vector3(0,8,21),Vector3(-23,8,0)]
const STATIONS: Dictionary = {"silent":Vector3(-17,0,-13),"echoes":Vector3(17,0,-13),"relay":Vector3(0,0,14)}
const MOTE_POSITIONS: Array[Vector3] = [Vector3(-21,0,9),Vector3(20,0,9),Vector3(14,0,-3)]
const TRAP_POSITIONS: Array[Vector3] = [Vector3(-14,0,-13),Vector3(14,0,-13),Vector3(-5,0,14),Vector3(5,0,14),Vector3(-16,0,5),Vector3(16,0,5),Vector3(-7,0,-18),Vector3(7,0,-18)]
const EXIT_POSITION: Vector3 = Vector3(0,0,-22)
const SPAWN: Vector3 = Vector3(0,0,20)
const TRAP_RADIUS := 1.85
const TRAP_WARNING := 1.5
const SHAFT_SHADER := preload("res://assets/materials/moonshaft.gdshader")

var mats: Dictionary = {}
var eyes: Array[Node3D] = []
var stations: Dictionary = {}
var motes: Array[Node3D] = []
var cradles: Array[MeshInstance3D] = []
var mote_heights := PackedFloat32Array([1.49,1.49,1.49])
var trap_meshes: Array[MeshInstance3D] = []
var trap_materials: Array[StandardMaterial3D] = []
var trap_spikes: Array[Node3D] = []
var trap_rims: Array[MeshInstance3D] = []
var trap_ticks: Array[MultiMeshInstance3D] = []
var door_seals: Dictionary = {}
var door_trim: Array[MeshInstance3D] = []
var receivers: Array[MeshInstance3D] = []
var bursts := Node3D.new()
var reduced_motion := false
var portal: MeshInstance3D
var ward := Ward.new()
var lift := preload("res://scripts/lift.gd").new()
var relay_wheel: Node3D
var workshop := preload("res://scripts/workshop.gd").new()
var echo_lights: Array[StandardMaterial3D] = []
var beacon_lights: Dictionary = {}
var station_titles: Dictionary = {}
var station_subtitles: Dictionary = {}
var observance_mark: Label3D
var echo_meshes: Array[MeshInstance3D] = []
var slot_trials: Dictionary = {"silent":"silent","echoes":"echoes","relay":"relay"}
var environment: Environment
var moon: DirectionalLight3D
var eye_beam: MeshInstance3D
var elapsed: float = 0.0

func _ready() -> void:
	add_child(bursts)
	get_viewport().use_occlusion_culling = true
	_materials()
	_environment()
	_architecture()
	_build_stations()
	_build_eyes()
	_build_traps()
	_build_motes()
	lift.build(self)
	preload("res://scripts/service_works.gd").build(self,self,Vector2(26.0,23.0))
	set_socket(0)

func _materials() -> void:
	mats.stone = material(Color("303d44"),0.88)
	mats.dark = material(Color("17232c"),0.8)
	mats.floor = material(Color("28363b"),0.7)
	mats.bone = material(Color("b3b09b"),0.35)
	# Only the wet sclera transmits warm light. Other bone surfaces stay opaque.
	mats.sclera = mats.bone.duplicate()
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		mats.sclera.subsurf_scatter_enabled = true
		mats.sclera.subsurf_scatter_strength = 0.28
		mats.sclera.subsurf_scatter_transmittance_enabled = true
		mats.sclera.subsurf_scatter_transmittance_color = Color("e1956f")
		mats.sclera.subsurf_scatter_transmittance_depth = 0.35
	else:
		# Compatibility and Mobile lack the Forward+ subsurface pass.
		mats.sclera.backlight_enabled = true
		mats.sclera.backlight = Color("703b29")
	mats.brass = material(Color("ad8c53"),0.28,0.65)
	mats.black = material(Color("090e13"),0.15)
	mats.cyan = material(Color("86bbae"),0.38,0.2,0.58)
	mats.amber = material(Color("d28b44"),0.35,0.2,0.58)
	mats.red = material(Color("c24d37"),0.45,0.1,0.78)
	mats.violet = material(Color("ad97bc"),0.4,0.2,0.58)
	mats.iron = material(Color("6c6260"),0.89,0.94)
	mats.enamel = material(Color("b2a693"),0.92,0.06)
	for m: StandardMaterial3D in [mats.stone,mats.floor,mats.dark,mats.enamel]:
		_weather(m,false)
	for m: StandardMaterial3D in [mats.iron,mats.brass]:
		_weather(m,true)
	# Six metre courses. The three maps share the same chipped edge field.
	mats.floor.albedo_texture = preload("res://assets/materials/pavers_base.png")
	mats.floor.normal_texture = preload("res://assets/materials/pavers_normal.png")
	mats.floor.ao_texture = preload("res://assets/materials/pavers_orm.png")
	mats.floor.roughness_texture = mats.floor.ao_texture
	mats.floor.uv1_scale = Vector3.ONE/6.0
	mats.floor.normal_scale = 0.81
	mats.floor.roughness = 0.97
	mats.dark.uv1_scale = Vector3.ONE*0.17
	mats.stone.metallic_specular = 0.31
	mats.dark.metallic_specular = 0.24
	mats.sclera.roughness = 0.21
	mats.sclera.clearcoat_enabled = true
	mats.sclera.clearcoat = 0.54
	mats.sclera.clearcoat_roughness = 0.23


func _weather(m: StandardMaterial3D, metal: bool) -> void:
	# Shared, seamless sets. World coordinates keep adjoining panels continuous.
	var orm := preload("res://assets/materials/oxide_orm.png") if metal else preload("res://assets/materials/concrete_orm.png")
	m.albedo_texture = preload("res://assets/materials/oxide_base.png") if metal else preload("res://assets/materials/concrete_base.png")
	m.normal_texture = preload("res://assets/materials/oxide_normal.png") if metal else preload("res://assets/materials/concrete_normal.png")
	m.normal_enabled = true
	m.normal_scale = 0.36 if metal else 0.32
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE*(0.38 if metal else 0.215)
	m.ao_enabled = true
	m.ao_texture = orm
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.ao_light_affect = 0.34
	m.roughness_texture = orm
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	if metal:
		m.metallic_texture = orm
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		m.roughness = 1.0

static func material(color: Color, roughness: float = 0.7, metallic: float = 0.0, emission: float = 0.0) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	if emission > 0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m

func _environment() -> void:
	var world = WorldEnvironment.new()
	var env = Environment.new()
	var atmosphere := PhysicalSkyMaterial.new()
	atmosphere.rayleigh_coefficient = 2.4
	atmosphere.mie_coefficient = 0.006
	atmosphere.energy_multiplier = 0.045
	atmosphere.ground_color = Color("0b131c")
	env.sky = Sky.new()
	env.sky.sky_material = atmosphere
	env.background_mode = Environment.BG_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		env.ssao_enabled = true
		env.ssil_enabled = true
		env.ssao_radius = 1.15
		env.ssao_intensity = 1.7
		env.ssr_enabled = true
		env.ssr_max_steps = 32
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.012
		env.volumetric_fog_anisotropy = 0.52
		env.volumetric_fog_albedo = Color("a6b0a7")
		env.volumetric_fog_length = 52.0
		env.volumetric_fog_temporal_reprojection_enabled = false
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("82928f")
	env.ambient_light_energy = 0.42
	# The GL and Forward+ lighting passes feed ACES different mid-tones.
	# Equalise in exposure, then share a print curve that keeps the blacks
	# cool and the brass whites just below paper. Never grade the HUD.
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 4.1
	env.tonemap_exposure = 1.18 if RenderingServer.get_current_rendering_method()=="forward_plus" else 1.77
	var stock := GradientTexture1D.new()
	stock.width = 256
	var grade := Gradient.new()
	grade.offsets = PackedFloat32Array([0.,.03,.095,.33,.68,1.])
	grade.colors = PackedColorArray([Color("050706"),Color("101415"),Color("232728"),Color("535554"),Color("aba9a4"),Color("fff9ee")])
	stock.gradient = grade
	env.adjustment_enabled = true
	env.adjustment_saturation = .87
	env.adjustment_contrast = .995
	env.adjustment_color_correction = stock
	env.glow_intensity = .38
	env.glow_strength = .77
	env.glow_bloom = .02
	env.glow_hdr_threshold = .93
	env.glow_hdr_scale = 1.64
	env.fog_enabled = true
	env.fog_light_color = Color("253231")
	env.fog_light_energy = 0.5
	env.fog_density = 0.016
	env.fog_sun_scatter = 0.18
	env.fog_sky_affect = 0.32
	environment = env
	world.environment = env
	add_child(world)
	moon = DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55,-28,0)
	moon.light_color = Color("9fb3bb")
	moon.light_energy = 0.55
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_split_1 = 0.32
	moon.directional_shadow_max_distance = 58.0
	add_child(moon)
	_moonshafts()
	for p: Vector3 in STATIONS.values():
		var lamp := SpotLight3D.new()
		lamp.name = "TaskLight"
		lamp.position = p+Vector3(-1.32,5.75,1.95)
		lamp.light_color = Color("ffe6c1")
		lamp.spot_range = 10.1
		lamp.spot_angle = 37
		lamp.spot_angle_attenuation = 0.94
		lamp.shadow_bias = 0.045
		lamp.light_energy = 4.65
		lamp.light_specular = 0.76
		add_child(lamp,true)
		lamp.look_at(p+Vector3.UP*1.3)
		lamp.add_to_group("Practical")
		lamp.add_to_group("BenchKey")
		light(p+Vector3(1.7,3.8,-1.7),Color("8fa4a2"),1.3,10)
	light(Vector3(0,7,0),Color("ce8351"),1.8,19)

func _moonshafts() -> void:
	var volume := BoxMesh.new()
	volume.size = Vector3.ONE * 2.0
	var scatter := ShaderMaterial.new()
	scatter.shader = SHAFT_SHADER
	volume.material = scatter
	# Local Y points back at the moon through the three gaps in the brass ribs.
	var axis := moon.basis.z
	var half_length := 6.0 / axis.y
	for aperture: Vector3 in [Vector3(-11.5,12,2), Vector3(0.5,12,11.3), Vector3(10.4,12,4.6)]:
		var beam := MeshInstance3D.new()
		beam.mesh = volume
		beam.basis = Basis(moon.basis.x * 2.3, axis * half_length, -moon.basis.y * 1.45)
		beam.position = aperture - axis * half_length
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)
		beam.add_to_group("LightColumns")

func light_column(parent: Node3D, centre: Vector3, radii: Vector3, tint: Color) -> void:
	# Bounded depth integration on all renderers. Forward+ also scatters
	# shadowed local lights in the environment fog.
	var beam := MeshInstance3D.new()
	var volume := BoxMesh.new()
	volume.size = Vector3.ONE*2.0
	var scatter := ShaderMaterial.new()
	scatter.shader = SHAFT_SHADER
	scatter.set_shader_parameter("tint",tint)
	volume.material = scatter
	beam.mesh = volume
	beam.scale = radii
	beam.position = centre
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(beam)
	beam.add_to_group("LightColumns")


func box(pos: Vector3, size: Vector3, mat: Material, solid: bool = false, parent: Node3D = null) -> MeshInstance3D:
	var owner_node: Node3D = self if parent == null else parent
	var mesh = MeshInstance3D.new()
	var shape = BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.material_override = mat
	mesh.position = pos
	owner_node.add_child(mesh)
	if solid:
		var body = StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 2
		var col = CollisionShape3D.new()
		var bs = BoxShape3D.new()
		bs.size = size
		col.shape = bs
		body.add_child(col)
		mesh.add_child(body)
		# Occluders stay inside opaque static geometry. No floors, animated
		# props, doorways, transparent panels or dynamically opening gates.
		if size.y >= 1.5 and minf(size.x,size.z) >= 0.5 and maxf(size.x,size.z) >= 2.0 and mat in [mats.stone,mats.dark]:
			var occlusion := OccluderInstance3D.new()
			var block := BoxOccluder3D.new()
			block.size = size - Vector3.ONE*0.06
			occlusion.occluder = block
			mesh.add_child(occlusion)
	elif minf(size.x,minf(size.y,size.z)) < 0.09:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

func cylinder(pos: Vector3, radius: float, height: float, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var m = MeshInstance3D.new()
	var shape = CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = 12 if radius < 0.2 else 24
	m.mesh = shape
	m.material_override = mat
	m.position = pos
	(self if parent == null else parent).add_child(m)
	return m

func sphere(pos: Vector3, radius: float, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var m = MeshInstance3D.new()
	var shape = SphereMesh.new()
	shape.radius = radius
	shape.height = radius*2
	shape.radial_segments = 12 if radius < 0.15 else 24
	shape.rings = 6 if radius < 0.15 else 12
	m.mesh = shape
	m.material_override = mat
	m.position = pos
	(self if parent == null else parent).add_child(m)
	return m

func ring(pos: Vector3, inner: float, outer: float, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var m = MeshInstance3D.new()
	var shape = TorusMesh.new()
	shape.inner_radius = inner
	shape.outer_radius = outer
	shape.rings = 24 if outer < 0.9 else 40
	shape.ring_segments = 6 if outer-inner < 0.13 else 8
	m.mesh = shape
	m.material_override = mat
	m.position = pos
	(self if parent == null else parent).add_child(m)
	return m

func light(pos: Vector3, color: Color, energy: float, radius: float, parent: Node3D = null) -> OmniLight3D:
	var l = OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = radius
	(self if parent == null else parent).add_child(l)
	return l

func inscription(text_value: String, pos: Vector3, color: Color, size: int = 40, parent: Node3D = null) -> Label3D:
	var label = Label3D.new()
	label.text = text_value
	label.font_size = size
	label.pixel_size = 0.012
	label.modulate = color
	label.outline_size = 5
	label.outline_modulate = Color("101a20")
	label.position = pos
	label.layers = 2
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	(self if parent == null else parent).add_child(label)
	return label

func _box_batch(size: Vector3, transforms: Array[Transform3D]) -> MultiMesh:
	var shape := BoxMesh.new()
	shape.size = size
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = shape
	batch.instance_count = transforms.size()
	for i in range(transforms.size()):
		batch.set_instance_transform(i, transforms[i])
	return batch

func _place_batch(parent: Node3D, batch_name: String, pos: Vector3, batch: MultiMesh, mat: Material) -> MultiMeshInstance3D:
	var group := MultiMeshInstance3D.new()
	group.name = batch_name
	group.position = pos
	group.multimesh = batch
	group.material_override = mat
	parent.add_child(group)
	return group

func _architecture() -> void:
	box(Vector3(0,-0.65,0),Vector3(54,1.3,48),mats.dark,true)
	# Compatibility selects local lights per batch, so keep columns and walls separate.
	var tiles: Array[Transform3D] = []
	for z in range(-21,22,6):
		tiles.append(Transform3D(Basis.IDENTITY, Vector3(0,0.005,z)))
	var column := _box_batch(Vector3(5.92,0.05,5.92), tiles)
	for x in range(-24,25,6):
		_place_batch(self, "FloorTiles_%d" % x, Vector3(x,0,0), column, mats.floor)
	# Perimeter walls; the exit is a real aperture in the north wall.
	box(Vector3(-15,4,-24),Vector3(24,8,1),mats.stone,true)
	box(Vector3(15,4,-24),Vector3(24,8,1),mats.stone,true)
	box(Vector3(0,4,24),Vector3(54,8,1),mats.stone,true)
	for x in [-27,27]:
		box(Vector3(x,4,0),Vector3(1,8,48),mats.stone,true)
	var along_x: Array[Transform3D] = []
	for x in [-24,-18,-12,-6,6,12,18,24]:
		along_x.append(Transform3D(Basis.IDENTITY, Vector3(x,0,0)))
	var end_pillars := _box_batch(Vector3(0.85,10,1.3), along_x)
	var end_trim := _box_batch(Vector3(0.1,5.5,1.4), along_x)
	for z in [-23,23]:
		var wall := "North" if z < 0 else "South"
		_place_batch(self, wall + "Pillars", Vector3(0,5,z), end_pillars, mats.dark)
		_place_batch(self, wall + "Trim", Vector3(0,3.2,z), end_trim, mats.brass)
	var along_z: Array[Transform3D] = []
	for z in [-18,-10,0,10,18]:
		along_z.append(Transform3D(Basis.IDENTITY, Vector3(0,0,z)))
	var side_pillars := _box_batch(Vector3(1.3,10,0.85), along_z)
	var side_trim := _box_batch(Vector3(1.4,5.6,0.1), along_z)
	for x in [-26,26]:
		var wall := "West" if x < 0 else "East"
		_place_batch(self, wall + "Pillars", Vector3(x,5,0), side_pillars, mats.dark)
		_place_batch(self, wall + "Trim", Vector3(x,3,0), side_trim, mats.brass)
	# Top cornice and floating observatory ribs.
	box(Vector3(0,9,-23.5),Vector3(54,0.5,1.6),mats.brass)
	box(Vector3(0,9,23.5),Vector3(54,0.5,1.6),mats.brass)
	for x in [-26.5,26.5]:
		box(Vector3(x,9,0),Vector3(1.6,0.5,48),mats.brass)
	for i in range(3):
		var r = ring(Vector3(0,12+i*1.8,0),11.9+i*2,12.12+i*2,mats.brass)
		r.rotation_degrees.z = 9*i
	ward.build(self)
	# Ground inlays are directional and never mistaken for lethal hazards.
	for x in [-24,24]:
		box(Vector3(x,0.05,0),Vector3(0.045,0.025,44),mats.brass)
	for z in [-21,21]:
		box(Vector3(0,0.05,z),Vector3(47,0.025,0.045),mats.brass)
	for z in range(8,21,3):
		box(Vector3(0,0.08,z),Vector3(0.8,0.03,0.05),mats.cyan)

func _build_stations() -> void:
	var titles = {"silent":"I   /   SILENT COUNTDOWN","echoes":"II   /   TRIAL OF THE ECHOES","relay":"III   /   CLOCKWORK RELAY"}
	var colors = {"silent":mats.cyan,"echoes":mats.violet,"relay":mats.amber}
	for key in STATIONS:
		var p: Vector3 = STATIONS[key]
		var s = Node3D.new()
		s.position = p
		add_child(s)
		stations[key] = s
		# The body under the casting retains the original navigation footprint.
		box(Vector3(0,0.65,0),Vector3(1.3,1.3,1.1),mats.stone,true,s).hide()
		var lens := sphere(Vector3(0,0.901,0.618),0.081,colors[key],s)
		(lens.mesh as SphereMesh).radial_segments = 24
		(lens.mesh as SphereMesh).rings = 14
		lens.scale.z = 0.51
		beacon_lights[key] = lens
		station_titles[key] = inscription(titles[key],Vector3(0,0.563,0.604),Color("e9e1ce"),42,s)
		var subtitle = {"silent":"DELIVER THREE WHISPER MOTES","echoes":"OBSERVE. REMEMBER. REPEAT.","relay":"HOLD THE WHEEL. BREAK THE GAZE."}
		station_subtitles[key] = inscription(subtitle[key],Vector3(0,0.474,0.604),Color("9cbbb8"),34,s)
		workshop.plaque(station_titles[key])
		workshop.plaque(station_subtitles[key])
	workshop.build(self)

func _build_motes() -> void:
	for i in range(MOTE_POSITIONS.size()):
		var root = Node3D.new()
		root.position = MOTE_POSITIONS[i]
		add_child(root)
		var intake := workshop.mount(self,preload("res://assets/works/cradle.res"),"Cradle%d"%(i+1),MOTE_POSITIONS[i])
		intake.look_at(Vector3.ZERO,Vector3.UP,true)
		cradles.append(intake)
		var id := inscription("WHISPER\n%02d"%(i+1),Vector3(0,0.54,0.375),Color("c9ddca"),44,intake)
		id.font = preload("res://assets/fonts/ObservanceSerif.ttf")
		id.pixel_size = 0.0016
		id.outline_size = 0
		id.visibility_range_end = 6.0
		id.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		var glass := ShaderMaterial.new()
		glass.shader = preload("res://assets/materials/whisper.gdshader")
		glass.set_shader_parameter("mark",float(i))
		glass.set_shader_parameter("patina",preload("res://assets/materials/oxide_base.png"))
		glass.set_shader_parameter("etched",preload("res://assets/materials/oxide_normal.png"))
		var orb = sphere(Vector3.UP*mote_heights[i],0.27,glass,root)
		(orb.mesh as SphereMesh).radial_segments = 48
		(orb.mesh as SphereMesh).rings = 24
		motes.append(orb)


func mote_height(index: int, point: Vector3) -> float:
	return 1.49 if point.is_equal_approx(MOTE_POSITIONS[index]) else 0.327


func place_mote(index: int, point: Vector3) -> void:
	# Only the glass can leave its socket. Never bring the furniture with it.
	var mote := motes[index]
	var base := mote.get_parent() as Node3D
	if base.position!=point or not mote.visible:
		base.position = point
		mote_heights[index] = mote_height(index,point)
		mote.position.y = mote_heights[index]
		mote.show()


func _build_eyes() -> void:
	var rays: Array[Transform3D] = []
	for j in range(24):
		var angle: float = float(j)*TAU/24.0
		var pos := Vector3(cos(angle)*2.814,sin(angle)*2.814,-0.326)
		rays.append(Transform3D(Basis.from_euler(Vector3(0,0,angle-PI/2)), pos))
	var iris_rays := _box_batch(Vector3(0.044,0.156,0.041), rays)
	for i in range(4):
		var eye := Ocular.new()
		eye.position = SOCKETS[i]
		add_child(eye)
		eye.look_at(Vector3(0,1.5,0))
		eye.build(self,i)
		eye.contacts = _place_batch(eye,"IrisRays",Vector3.ZERO,iris_rays,eye.filament)
		eye.contacts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eyes.append(eye)
		var number := inscription("%02d"%(i+1),Vector3(0,-2.874,-0.406),Color("ddd1b8"),44,eye)
		number.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		number.rotation.y = PI
		number.pixel_size = 0.0059
		number.outline_size = 2

func _build_traps() -> void:
	var ticks: Array[Transform3D] = []
	for i in range(12):
		var turn := Basis(Vector3.UP, -TAU*i/12.0)
		ticks.append(Transform3D(turn,turn * Vector3.FORWARD*(TRAP_RADIUS-0.1)))
	var needles := preload("res://scripts/fittings.gd").new()
	var shape := CylinderMesh.new()
	shape.bottom_radius = 0.15
	shape.top_radius = 0.01
	shape.height = 1.6
	shape.radial_segments = 12
	for p in TRAP_POSITIONS:
		var tm = mats.iron.duplicate()
		trap_materials.append(tm)
		var mesh = cylinder(p+Vector3(0,0.06,0),1.65,0.1,tm)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trap_meshes.append(mesh)
		var dial := workshop.mount(mesh,preload("res://assets/works/dial.res"),"Dial")
		dial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dial.visibility_range_end = 18.0
		dial.visibility_range_end_margin = 1.1
		trap_rims.append(ring(p+Vector3(0,0.12,0),1.55,1.65,mats.brass))
		trap_rims.back().cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var marks := _place_batch(self, "TrapTicks%d" % trap_ticks.size(), p+Vector3.UP*0.13,
			_box_batch(Vector3(0.115,0.035,0.2),ticks), mats.amber)
		marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marks.hide()
		trap_ticks.append(marks)
		var spikes = Node3D.new()
		spikes.position = p+Vector3(0,-2,0)
		add_child(spikes)
		for k in range(5):
			var a: float = k*TAU/5
			needles.block(Vector3(cos(a)*0.75,0.8,sin(a)*0.75),Vector3.ONE)
		needles.mount(self,spikes,"Needles",mats.brass,true,shape)
		spikes.hide()
		trap_spikes.append(spikes)

# Move the same four sockets and eight plates between rooms. Materials,
# countdown buffers and authored spike heights stay shared.
func move_devices(room: Node3D, sockets: Array, plates: Array, size: float) -> void:
	for i in eyes.size():
		var eye := eyes[i]
		eye.reparent(room,false)
		eye.position = sockets[i]
		eye.scale = Vector3.ONE*size
		eye.look_at(room.to_global(Vector3.UP*1.5))
	for i in plates.size():
		set_trap(i,"idle")
		for part: Node3D in [trap_meshes[i],trap_ticks[i],trap_rims[i],trap_spikes[i]]:
			part.reparent(room,false)
			part.position = plates[i]+Vector3.UP*part.position.y


func configure_trials(mapping: Dictionary, names: Dictionary) -> void:
	slot_trials = mapping.duplicate()
	var subtitles = {"silent":"DELIVER THREE WHISPER MOTES","echoes":"OBSERVE. REMEMBER. REPEAT.","relay":"HOLD THE WHEEL. BREAK THE GAZE.","vault":"FOUR RELICS. FOUR EXACT CRADLES.","ritual":"CARRY THE EMBER. BANK EACH PAIR.","clock":"THREE COUPLED HANDS. ONE CONSTELLATION.","light":"THREE CELLS. PERMANENT REFUGES.","strings":"READ BOTH CLUES. CUT WITH CARE.","chimes":"TWO PHRASES. EVERY SOUND HAS A COST."}
	var index = 0
	for slot in STATIONS:
		var trial: String = mapping[slot]
		station_titles[slot].text = "%s   /   %s" % [["I","II","III"][index],names.get(trial,"INACTIVE BAY")]
		station_subtitles[slot].text = subtitles.get(trial,"NO TASK IN THIS PRACTICE SESSION")
		workshop.plaque(station_titles[slot])
		workshop.plaque(station_subtitles[slot])
		beacon_lights[slot].visible = not trial.is_empty()
		index += 1
	for mesh in echo_meshes:
		mesh.visible = mapping.echoes == "echoes"
	workshop.configure(mapping)
	relay_wheel.visible = mapping.relay == "relay"
	relay_wheel.rotation.z = 0.0
	# The distant monument inscription otherwise sits inside the Clock's face.
	observance_mark.visible = mapping.relay not in ["clock","chimes"]
	observance_mark.text = "THE FIRST\nOBSERVANCE" if mapping=={"silent":"silent","echoes":"echoes","relay":"relay"} else "THE\nOBSERVANCE"
	for i in motes.size():
		motes[i].get_parent().visible = mapping.silent == "silent"
		cradles[i].visible = mapping.silent == "silent"
	for receiver in receivers:
		receiver.visible = mapping.silent == "silent"
		receiver.position.y = 1.827
		receiver.material_override = mats.brass

func set_socket(index: int, opening := TrialDirector.OPENING) -> void:
	for i in range(eyes.size()):
		eyes[i].select_socket(i == index,reduced_motion,opening)

func pulse_iris(index: int, heavy := false, delay := 0.0) -> void:
	eyes[index].pulse(reduced_motion,heavy,delay)

func open_exit(opened: bool, instant := false) -> void:
	for strip in door_trim:
		strip.material_override = mats.cyan if opened else mats.brass
	lift.set_open(opened,instant or reduced_motion)

func set_seal(key: String, completed: bool, instant := false) -> void:
	if beacon_lights.has(key):
		door_seals[key].material_override = mats.cyan if completed else mats.amber
		lift.dogs[key].visible = not completed
		ward.set_seal(key,completed,instant or reduced_motion)
		beacon_lights[key].material_override = mats.cyan if completed else {"silent":mats.cyan,"echoes":mats.violet,"relay":mats.amber}[key]
		beacon_lights[key].scale = Vector3(1,1,0.51)*(1.18 if completed else 1.0)

func show_echo(index: int, duration := 0.0) -> void:
	workshop.release_left = duration
	workshop.lit = index
	for i in range(echo_lights.size()):
		echo_lights[i].emission_enabled = true
		echo_lights[i].emission = Color("a688b9")
		echo_lights[i].emission_energy_multiplier = 3.0 if i == index else 0.1

func set_trap(index: int, state: String) -> void:
	var ticks := trap_ticks[index]
	ticks.visible = state != "idle"
	ticks.material_override = mats.cyan if state=="safe" else (mats.red if state=="active" else mats.amber)
	ticks.multimesh.visible_instance_count = 12
	var m: StandardMaterial3D = trap_materials[index]
	m.emission_enabled = state != "idle"
	# Keep the illuminated disc darker than its countdown and the rising brass spikes.
	m.albedo_color = Color("b73b24") if state == "active" else (Color("ac661e") if state == "warning" else Color("4b4442"))
	if state=="safe":
		m.albedo_color = Color("416661")
	m.emission = m.albedo_color
	m.emission_energy_multiplier = 0.38 if state != "idle" else 0.0
	trap_spikes[index].visible = state == "active"
	trap_spikes[index].position.y = 0.0 if state == "active" else -2.0

func update_trap_warning(index: int, remaining: float) -> void:
	var batch := trap_ticks[index].multimesh
	batch.visible_instance_count = 12 if reduced_motion else clampi(ceili(12.0 * remaining / TRAP_WARNING),1,12)

func clear_bursts() -> void:
	for effect in bursts.get_children():
		effect.hide()
		effect.queue_free()

func spray(at: Vector3, tint: Color, radius: float = 0.25, debris: bool = false) -> void:
	if reduced_motion or bursts.get_child_count() >= 6:
		return
	var sparks := CPUParticles3D.new()
	sparks.emitting = false
	sparks.one_shot = true
	sparks.amount = 24
	sparks.lifetime = 0.72
	sparks.explosiveness = 0.88
	sparks.lifetime_randomness = 0.35
	sparks.position = at
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = radius
	sparks.direction = Vector3.UP
	sparks.spread = 56.0
	sparks.initial_velocity_min = 1.6
	sparks.initial_velocity_max = 4.0
	sparks.gravity = Vector3.DOWN * 7.5
	sparks.particle_flag_align_y = true
	sparks.scale_amount_min = 0.45
	sparks.scale_amount_max = 1.0
	sparks.scale_amount_curve = Curve.new()
	sparks.scale_amount_curve.add_point(Vector2(0,1))
	sparks.scale_amount_curve.add_point(Vector2(1,0))
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shard := BoxMesh.new()
	shard.size = Vector3(0.045,0.135,0.045)
	if debris:
		shard.size = Vector3(0.019,0.124,0.012)
		shard.material = material(tint,0.82)
		sparks.angular_velocity_min = -360.0
		sparks.angular_velocity_max = 360.0
		sparks.particle_flag_align_y = false
		sparks.gravity = Vector3.DOWN*9.81
	else:
		shard.material = material(tint,0.3,0.1,1.5)
	sparks.mesh = shard
	bursts.add_child(sparks)
	sparks.finished.connect(sparks.queue_free)
	sparks.emitting = true

func _process(delta: float) -> void:
	if visible:
		workshop.step(self,delta)
		lift.step(delta,reduced_motion)
		ward.step(delta,reduced_motion)
	for eye in eyes:
		if eye.visible:
			eye.animate(delta,reduced_motion)
	if reduced_motion:
		return
	elapsed += delta
	for i in range(motes.size()):
		if motes[i].visible:
			motes[i].position.y = mote_heights[i]+sin(elapsed*1.7+i)*0.027
