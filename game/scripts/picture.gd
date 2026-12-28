extends RefCounted
## Picture presets change presentation only. Collision, timing, light-sensitive
## gameplay and warning meshes never depend on the graphics profile.

const SAMPLES := [Viewport.MSAA_DISABLED,Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X]
const ATLAS := [512,1024,2048,4096]
const DETAIL := [2.6,1.55,1.0,0.75]
const LOD_PIXELS := [2.4,1.66,1.,.75]
const POOL_SIZE := 3

var lights: Array[OmniLight3D] = []
var fixtures: Array[Light3D] = []
var failed_lamp: Light3D
var shades: Array[Node] = []
var keys: Array[SpotLight3D] = []
var shadow: SpotLight3D
var local_shadows := false
var healthy_energy := 0.0
var last_cycle := -1
var enabled := true
var launch_limit := Engine.max_fps
var shutter := preload("res://scripts/camera_shutter.gd").new()
var silver := preload("res://scripts/plate_view.gd").new()
var radiance := preload("res://scripts/radiance.gd").new()
var bounce := preload("res://scripts/diffuse_return.gd").new()


# Use a single resolved normal/depth buffer on Forward+ High. Some
# drivers provide no usable normals when resolving the 2x prepass.
static func antialias(view: Viewport, level: int, forward: bool) -> void:
	var single := forward and level==2
	view.msaa_3d = Viewport.MSAA_DISABLED if single else SAMPLES[level]
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if single else Viewport.SCREEN_SPACE_AA_DISABLED


func apply(game, settings: Dictionary) -> void:
	var view: Viewport = game.get_viewport()
	var level: int = settings.quality
	Engine.max_fps = launch_limit if settings.cap == 0 else EyesInterface.CAPS[settings.cap]
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = settings.scale_3d * 0.01
	view.mesh_lod_threshold = LOD_PIXELS[level]
	shutter.configure(settings.motion_blur,settings.reduced_motion,level)
	silver.configure(level,settings.reduced_motion)
	game.arena.weather.configure(level,settings.reduced_motion)
	var forward := RenderingServer.get_current_rendering_method()=="forward_plus"
	antialias(view,level,forward)
	game.arena.emissions.tier = level
	view.positional_shadow_atlas_size = ATLAS[level]
	game.arena.moon.shadow_enabled = level > 0
	game.arena.moon.directional_shadow_max_distance = 36.0 if level == 1 else 58.0
	var sky: Environment = game.arena.environment
	sky.glow_enabled = level>=2
	game.arena.moon.light_angular_distance = .6 if forward and level>=2 else 0.
	game.arena.moon.shadow_blur = 1.29 if level>=2 else 1.
	if forward:
		sky.ssao_enabled = level >= 2
		sky.ssil_enabled = level >= 2
		sky.ssil_radius = 2.45 if level==3 else 1.72
		sky.ssil_intensity = 0.85
		sky.ssil_sharpness = 0.91
		sky.ssil_normal_rejection = 1.2
		sky.ssr_enabled = level >= 2
		sky.ssr_max_steps = 64 if level == 3 else 32
		sky.volumetric_fog_enabled = level >= 2
	for actor in game.actors:
		actor.detail_bias = DETAIL[level]
	for beam in game.get_tree().get_nodes_in_group("LightColumns"):
		if game.is_ancestor_of(beam):
			beam.visible = level > 0
	for lamp in game.get_tree().get_nodes_in_group("ShadowLamp"):
		if game.is_ancestor_of(lamp):
			lamp.shadow_enabled = level >= 2
	local_shadows = level>=2
	if not local_shadows:
		_choose(null)
	enabled = settings.dynamic_lights
	radiance.configure(game,level,enabled)
	bounce.configure(game,enabled and not forward and level>=2,level==3)
	if not enabled or settings.reduced_motion:
		_repair()
	if not enabled:
		for light in lights:
			light.hide()


func begin(game) -> void:
	radiance.begin(game)
	for actor in game.actors:
		actor.detail_bias = DETAIL[game.ui.settings.quality]
	if lights.is_empty():
		for i in POOL_SIZE:
			var lamp := OmniLight3D.new()
			lamp.name = "Spill%d" % i
			lamp.omni_range = 4.1
			lamp.shadow_enabled = false
			lamp.hide()
			game.add_child(lamp)
			lights.append(lamp)
	rescan(game)
	game.arena.weather.advance(game.seed_value,game.elapsed,game.hall!=null,true)


# New room assemblies attach their own practical lamps. Discard old light,
# shadow and diffuser references together before the previous set is freed.
func rescan(game) -> void:
	_repair()
	_choose(null)
	bounce.reset()
	shades.clear()
	keys.clear()
	fixtures.clear()
	var room: Node = game.hall if game.hall != null else game.arena
	for lamp in game.get_tree().get_nodes_in_group("Practical"):
		if room.is_ancestor_of(lamp):
			fixtures.append(lamp)
			if lamp.is_in_group("RecordKey") or lamp.is_in_group("BenchKey"):
				keys.append(lamp)
	for shade in game.get_tree().get_nodes_in_group("Diffusers"):
		if room.is_ancestor_of(shade):
			shades.append(shade)


func reset() -> void:
	radiance.reset()
	_repair()
	bounce.reset()
	shutter.reset()
	silver.reset()
	_choose(null)
	shades.clear()
	keys.clear()
	fixtures.clear()
	last_cycle = -1
	for light in lights:
		light.hide()


func _choose(source: SpotLight3D) -> void:
	if shadow==source:
		return
	if is_instance_valid(shadow):
		shadow.shadow_enabled = false
	shadow = source
	if shadow!=null:
		shadow.shadow_enabled = true


func update_view(camera: Camera3D, actor: EyesSurvivor = null, delta := 0.) -> void:
	silver.refresh(camera,actor,delta)
	for glass in shades:
		glass.refresh()
	if not local_shadows or keys.is_empty():
		return
	# At most one shadowed task light in the records or bays. The hall maintains
	# its own key. Do not allocate an atlas pass for rooms beyond the wall.
	var nearest: SpotLight3D
	var cost := 9.4*9.4
	for key in keys:
		var room = key.get_parent()
		if key.is_in_group("RecordKey") and not room.in_area(camera.global_position,4.2):
			continue
		var distance := key.global_position.distance_squared_to(camera.global_position)
		if key==shadow:
			distance *= 0.79
		if distance<cost:
			cost = distance
			nearest = key
	_choose(nearest)


func _repair() -> void:
	if is_instance_valid(failed_lamp):
		failed_lamp.light_energy = healthy_energy
	failed_lamp = null


func _sag(game, camera: Camera3D) -> void:
	# A slow isolated brownout. No strobe, no gameplay RNG, no extinguished
	# objectives. Choose a visible room fixture only once per cycle.
	var cycle := floori(game.elapsed/17.0)
	var age := fmod(game.elapsed,17.0)-9.0
	if age < 0.0 or age >= 2.4 or game.arena.reduced_motion:
		_repair()
		return
	if cycle != last_cycle:
		_repair()
		last_cycle = cycle
		var distance := 13.0*13.0
		for lamp in fixtures:
			if not lamp.is_visible_in_tree() or not camera.is_position_in_frustum(lamp.global_position):
				continue
			var d := lamp.global_position.distance_squared_to(camera.global_position)
			if d < distance:
				distance = d
				failed_lamp = lamp
		if failed_lamp != null:
			healthy_energy = failed_lamp.light_energy
			if not game.soundscape.foreground_active():
				game.soundscape.play_at("short",failed_lamp.global_position,0.82,-23)
	if failed_lamp != null:
		var drop := smoothstep(0.0,0.54,age)*(1.0-smoothstep(0.85,2.4,age))
		failed_lamp.light_energy = healthy_energy*(1.0-0.58*drop)


func _spill(slot: int, point: Vector3, color: Color, energy: float) -> void:
	var light := lights[slot]
	light.global_position = point
	light.light_color = color
	light.light_energy = energy
	light.show()


func step(game, delta := 1.0/60.0) -> void:
	game.arena.weather.advance(game.seed_value,game.elapsed,game.hall!=null)
	var camera: Camera3D = game.get_viewport().get_camera_3d()
	if camera!=null:
		game.arena.weather.listen(game.soundscape,camera.global_position,game.elapsed,game.punishment)
	if not enabled:
		return
	if camera == null or game.punishment:
		_repair()
		bounce.reset()
		for lamp in lights:
			lamp.hide()
		return
	if game.powers==null or game.powers.dark_left<=0.0:
		_sag(game,camera)
	bounce.step(game.elapsed,delta,camera,fixtures,game.contract)
	var used := 0
	for shadow in game.shadows:
		var hunter = shadow.node
		if hunter.state not in ["arrive","windup","strike"]:
			continue
		var warning: bool = hunter.state != "arrive"
		var amount := 1.0 if game.arena.reduced_motion else 1.0-clampf(hunter.left/hunter.duration,0,1)
		_spill(used,hunter.global_position+Vector3.UP*0.68,Color("d77745") if warning else Color("92afb4"),0.55+amount*1.35)
		used += 1
		if used == POOL_SIZE:
			return
	for i in game.traps.size():
		var trap: Dictionary = game.traps[i]
		if trap.state not in ["warning","active"]:
			continue
		var level := 2.1 if trap.state == "active" else 1.13
		_spill(used,game.trap_points[i]+Vector3.UP*0.65,Color("ec904c"),level)
		used += 1
		if used == POOL_SIZE:
			return
	for i in range(used,POOL_SIZE):
		lights[i].hide()
