extends Node3D
## Shared astronomical clock and open-roof weather. Never consume a match
## RNG, alter actor visibility checks or advance while the host is paused.
const CYCLE := 720.
const FRONT := 125.
const CLOUD_BASE := 31.
const STEPS := [0,5,10,16]
const DROPS := [0,124,320,584]
const WINTER = preload("res://assets/materials/winter.exr")
const VOLUME = preload("res://assets/materials/weather_volume.res")
const STRATUS = preload("res://assets/materials/stratus.gdshader")
const STREAK = preload("res://assets/materials/rain_streak.gdshader")
const SHAFTS := [Vector3(-11.5,12,2),Vector3(.5,12,11.3),Vector3(10.4,12,4.6)]
const WELLS := [Vector3(-10.8,12.5,-9.3),Vector3(10.8,12.5,9.3),
	Vector3(-9.,12.5,-.4),Vector3(8.63,12.5,.54),Vector3(.37,12.5,10.9)]
var moon: DirectionalLight3D
var sun := DirectionalLight3D.new()
var env: Environment
var sky: PhysicalSkyMaterial
var cloud := MeshInstance3D.new()
var vapour := ShaderMaterial.new()
var keys: Array[MeshInstance3D] = []
var apertures: Array[GPUParticles3D] = []
var tier := 2
var moving := true
var dry := true
var rain := .0
var daylight := 0.
var previous := -INF
var offset := Vector2.ZERO
var key := -1
var wet_floor: ShaderMaterial
var surface: StandardMaterial3D
var base_roughness := .0


# The two clocks are deliberately independent. Each front starts and ends
# dry so a change of front strength cannot introduce a cut.
static func sample(seed_value: int, elapsed: float) -> Dictionary:
	var time := maxf(elapsed,0.) if is_finite(elapsed) else 0.
	var angle := TAU*(time/CYCLE+.052*(posmod(seed_value,5)-2))
	var az := -.573-1.42*sin(angle)
	var altitude := -.721*cos(angle)
	var day := smoothstep(-.105,.227,altitude)
	var dusk := 1.-smoothstep(.0,.309,absf(altitude))
	var field := time/FRONT+.167*posmod(seed_value,6)
	var sequence := floori(field)
	var wave := sin(PI*(field-sequence))
	var strength: float = [.92,.47,1.,.72][posmod(sequence+seed_value,4)]
	var water := smoothstep(.49,.972,wave)*strength
	var cloud_cover := clampf(.287+wave*.32+water*.354+.073*sin(angle+4.),.05,.99)
	var drift := Vector2(time*.0041+.085*sin(time*.021),time*.00172)+Vector2(posmod(seed_value,61),posmod(seed_value,17))*.123
	# The high nocturnal key takes over at the horizon. Keep oblique
	# shafts finite during handoff and agree with the solar disc by day.
	var key_height := lerpf(.942+.061*cos(2.*angle),maxf(.32,altitude),smoothstep(-.21,.32,altitude))
	return {"sun":Vector3(sin(az)*cos(altitude),sin(altitude),cos(az)*cos(altitude)),
		"axis":Vector3(sin(az)*cos(key_height),sin(key_height),cos(az)*cos(key_height)),
		"day":day,"dusk":dusk,"rain":water,"cover":cloud_cover,"drift":drift}


func build(arena) -> void:
	name = "Weather"
	env = arena.environment
	sky = env.sky.sky_material
	sky.night_sky = WINTER
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	moon = arena.moon
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	sun.sky_mode = DirectionalLight3D.SKY_MODE_SKY_ONLY
	sun.name = "SkyDisc"
	sun.shadow_enabled = false
	add_child(sun)
	surface = arena.mats.floor
	base_roughness = surface.roughness
	var films := arena.get_node_or_null("EnvironmentalDecay/Seepage") as MeshInstance3D
	if films!=null:
		wet_floor = films.material_override
	for beam in arena.get_children():
		if beam.is_in_group("LightColumns") and beam is MeshInstance3D:
			keys.append(beam)
	var ceiling := PlaneMesh.new()
	ceiling.size = Vector2(576,576)
	vapour.shader = STRATUS
	vapour.set_shader_parameter("field",VOLUME)
	vapour.render_priority = -115
	ceiling.material = vapour
	cloud.name = "CloudBase"
	cloud.mesh = ceiling
	cloud.position = Vector3.UP*CLOUD_BASE
	cloud.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud)
	for at: Vector3 in WELLS:
		expose(at,Vector2(1.94,1.31) if absf(at.x)>10. else Vector2(2.64,1.98))
	configure(2,false)
	advance(0,0.,false,true)


# Place an emitter only over an actual opening. Coordinates are relative
# to the room floor. Absorb falling drops below the exposed floor level.
func expose(at: Vector3, half: Vector2) -> GPUParticles3D:
	var root := GPUParticles3D.new()
	root.name = "Well%d"%apertures.size()
	root.emitting = false
	root.position = at
	root.amount = maxi(1,DROPS[tier])
	root.amount_ratio = .0
	root.lifetime = at.y/10.7
	root.fixed_fps = 30
	root.use_fixed_seed = true
	root.seed = 28527+apertures.size()*53
	root.local_coords = true
	root.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	root.visibility_aabb = AABB(Vector3(-half.x-2.,-at.y-.3,-half.y-2.),Vector3(2.*half.x+4.,at.y+.6,2.*half.y+4.))
	var atom := ParticleProcessMaterial.new()
	atom.direction = Vector3.DOWN
	atom.spread = 1.27
	atom.gravity = Vector3(.94,-2.14,-.38)
	atom.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	atom.emission_box_extents = Vector3(half.x,.25,half.y)
	atom.initial_velocity_min = 10.1
	atom.initial_velocity_max = 11.6
	atom.particle_flag_align_y = true
	root.process_material = atom
	var drop := QuadMesh.new()
	drop.size = Vector2(.014,.196)
	var water := ShaderMaterial.new()
	water.shader = STREAK
	drop.material = water
	root.draw_pass_1 = drop
	root.hide()
	add_child(root)
	apertures.append(root)
	return root


func configure(level: int, reduced: bool) -> void:
	tier = level
	moving = not reduced
	previous = -INF
	vapour.set_shader_parameter("steps",STEPS[tier])
	cloud.visible = tier>0 and not dry
	for well in apertures:
		well.amount = maxi(1,DROPS[tier])
	_apply_rain()


func _apply_rain() -> void:
	var amount := rain if moving and not dry and tier>0 else 0.
	for well in apertures:
		well.amount_ratio = amount
		well.emitting = amount>.018
		well.visible = well.emitting
	if wet_floor!=null:
		wet_floor.set_shader_parameter("rain",amount)
	surface.roughness = base_roughness*(1.-.24*rain) if not dry else base_roughness


func _lamps(frame: Dictionary) -> void:
	var day: float = frame.day
	var dusk: float = frame.dusk
	sun.basis = Basis.looking_at(-frame.sun,Vector3.UP)
	sun.light_energy = lerpf(.44,1.58,day)
	sun.light_color = Color("c6d9fc").lerp(Color("f0b37b"),dusk)
	sky.energy_multiplier = lerpf(.372,.233,day)
	# Fade the night panorama out of the lit sky. Only swap the texture
	# when the solar haze has already occluded the stars.
	if (sky.night_sky==null) != (day>.79):
		sky.night_sky = null if day>.79 else WINTER
	sky.turbidity = 6.7+rain*6.8
	sky.mie_coefficient = .006+.019*rain
	sky.sun_disk_scale = 1.72
	moon.basis = Basis.looking_at(-frame.axis,Vector3.UP)
	moon.light_color = Color("9fb3bb").lerp(Color("d9d4bb"),day).lerp(Color("e5a678"),dusk*.56)
	moon.light_energy = (.55+.43*day)*(1.-rain*.33)
	env.ambient_light_color = Color("82928f").lerp(Color("a6aca6"),day*.74)
	env.ambient_light_energy = .42+day*.079-rain*.025
	env.fog_density = .016+rain*.0052-day*.002
	env.fog_light_color = Color("253231").lerp(Color("525d57"),day*.6)
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		env.volumetric_fog_density = .012+rain*.005
	var light := moon.basis.z
	var length := 6./light.y
	for i in mini(keys.size(),SHAFTS.size()):
		var beam := keys[i]
		beam.basis = Basis(moon.basis.x*2.3,light*length,-moon.basis.y*1.45)
		beam.position = SHAFTS[i]-light*length
		if i==0:
			beam.mesh.material.set_shader_parameter("tint",moon.light_color*(.79+.15*day-.21*rain))


func advance(seed_value: int, seconds: float, indoors: bool, force := false) -> void:
	# Leave the sealed wings on their authored lighting. One achromatic
	# return is enough while the room is hidden.
	var now := seconds if is_finite(seconds) else 0.
	if not force and key==seed_value and dry==indoors and (indoors or (now>=previous and now-previous<.42)):
		if wet_floor!=null and not dry and rain>.0 and moving:
			wet_floor.set_shader_parameter("rain_time",now)
		return
	var frame := sample(seed_value,now)
	if indoors:
		frame = sample(0,0.)
		frame.rain = 0.
		frame.day = 0.
		frame.dusk = 0.
	if moving or key!=seed_value or dry!=indoors:
		offset = frame.drift
	previous = now
	key = seed_value
	dry = indoors
	rain = frame.rain
	daylight = frame.day
	cloud.visible = not indoors and tier>0
	vapour.set_shader_parameter("cover",frame.cover)
	vapour.set_shader_parameter("drift",offset)
	vapour.set_shader_parameter("day",daylight)
	vapour.set_shader_parameter("dusk",frame.dusk)
	vapour.set_shader_parameter("shower",rain)
	vapour.set_shader_parameter("direction",frame.axis)
	if wet_floor!=null:
		wet_floor.set_shader_parameter("rain_time",now)
	_lamps(frame)
	_apply_rain()


func listen(sound, ear: Vector3, elapsed: float, sealed: bool) -> void:
	if sealed or dry or rain<=.018:
		sound.rainfall(0.,elapsed,Vector3.ZERO)
		return
	var near := INF
	for well in apertures:
		var separation := well.global_position-ear
		near = minf(near,Vector2(separation.x,separation.z).length_squared())
	var gain := 1.-.69*smoothstep(5.,114.,near)
	var index := posmod(floori(elapsed/12.)+key,apertures.size())
	var scupper := apertures[index].global_position-Vector3.UP*7.
	sound.rainfall(rain*gain,elapsed,scupper)
