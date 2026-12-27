extends Node3D
## Cosmetic only. Nothing here participates in collisions, gameplay noise,
## visibility tests for the Eye or the random stream of an active contract.

const DreadProfile := preload("res://scripts/dread_profile.gd")
const DURATION := {"apparition":3.6,"wings":2.8,"scrape":3.2,"hollow":3.6}
const RIPPLE_SECONDS := 0.88
const GRAVITY := 9.81
const STILL := Vector3(0,0,-1)

var portals := false
var _bounds: Vector2
var _dread: DreadProfile
var _impression := ShaderMaterial.new()
var _wings := ShaderMaterial.new()
var _panel := QuadMesh.new()
var _shroud_mesh: ArrayMesh
var _swarm: ArrayMesh
var _kind := ""
var _origin: Vector3
var _flight: Vector3
var _focus := 0.0
var _presence := 1.0
var _arena
var _sound
var _joints: Array[Vector3] = []
var _floor_y: float
var _film := ShaderMaterial.new()
var _veil := ShaderMaterial.new()
var _drop: MeshInstance3D
var _figure: MeshInstance3D
var _rng := RandomNumberGenerator.new()
var _drip_in := 0.0
var _haunt_in := 0.0
var _fall := 0.0
var _ripple := -1.0
var _age := 0.0
var _reduced := false


func build(arena, half_size: Vector2, has_portals: bool = false) -> void:
	_arena = arena
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_physics_process(false)
	var annex := half_size.x < 14.0
	portals = annex and has_portals
	_bounds = half_size if annex else half_size+Vector2(0.5,0.5)
	_floor_y = 0.009 if annex else 0.039
	# Generate a small seamless map once, then reuse it for both materials.
	var noise := FastNoiseLite.new()
	noise.frequency = 0.031
	noise.fractal_octaves = 4
	var image := noise.get_seamless_image(192,192)
	image.generate_mipmaps()
	var grain := ImageTexture.create_from_image(image)
	_film.shader = preload("res://assets/materials/seepage.gdshader")
	_veil.shader = preload("res://assets/materials/apparition.gdshader")
	_impression.shader = preload("res://assets/materials/impression.gdshader")
	_wings.shader = preload("res://assets/materials/paper_moths.gdshader")
	for mat: ShaderMaterial in [_film,_veil,_impression]:
		mat.set_shader_parameter("grain",grain)

	var films := SurfaceTool.new()
	var solids := SurfaceTool.new()
	films.begin(Mesh.PRIMITIVE_TRIANGLES)
	solids.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Damage is fixed between runs. Its geometry follows the actual collars
	# on the lowest supply line, including the hall's shallower wall recess.
	_rng.seed = 1921 if annex else 1784
	for side: float in [-1.0,1.0]:
		var inward := Vector3.LEFT*side
		var along := Vector3.BACK*side
		var height := 5.4 if annex else 6.3
		var inset := 0.0 if annex else 0.5
		for i: int in [-3,-2,-1,1,2,3]:
			var z := i*(half_size.y-0.55)/3.2
			var relocated := portals and absi(i) == 2
			if relocated:
				z = signi(i)*12.25
			var base := Vector3(side*(half_size.x+inset-0.019),_floor_y,z)
			var joint := Vector3(side*(half_size.x-0.18),height-0.19,z)
			# Move past the wall bracket and clear the vertical return pipes.
			if relocated:
				joint += inward*0.205 + Vector3.UP*0.11
			else:
				joint += inward*0.095
			_joints.append(joint)
			var pool := Vector3(joint.x,_floor_y,joint.z)
			var width := 0.93 if portals else _rng.randf_range(1.13,1.82)
			_patch(films,base+Vector3.UP*height*0.5,along*width,Vector3.UP*height*0.5,false)
			_patch(films,pool,Vector3.RIGHT*0.97,Vector3.FORWARD*_rng.randf_range(0.7,1.23),true)
			_debris(solids,base,inward,along)
			if abs(i) != 2:
				_roots(solids,base+inward*0.012,along)
		# Condensation collects below the sleeves on the vertical returns.
		for index: float in [-1.0,1.0]:
			var pipe := Vector3(side*(half_size.x-0.18),0,index*(12.25 if portals else (half_size.y-0.55)*0.59))
			for sleeve: float in [0.35,1.8,4.7]:
				for i in 12:
					var direction := inward.rotated(Vector3.UP,_rng.randf_range(-1.43,1.43))
					var bead := pipe + direction*0.119 + Vector3.UP*(sleeve-_rng.randf_range(0.018,0.31))
					_condensation(films,bead,_rng.randf_range(0.004,0.013))
		if not annex:
			for x: float in [-9.0,9.0]:
				_patch(films,Vector3(x,1.75,23.48*side),Vector3.LEFT*side*1.98,Vector3.UP*1.75,false)
	var rubble: StandardMaterial3D = arena.mats.stone.duplicate()
	rubble.albedo_color = Color.WHITE
	rubble.vertex_color_use_as_albedo = true
	rubble.vertex_color_is_srgb = true
	rubble.roughness = 0.91
	rubble.cull_mode = BaseMaterial3D.CULL_DISABLED
	solids.generate_normals()
	_mesh("Spalling",solids.commit(),rubble)
	_mesh("Seepage",films.commit(),_film)

	var bead := SphereMesh.new()
	bead.radius = 0.023
	bead.height = 0.084
	bead.radial_segments = 8
	bead.rings = 4
	_drop = _mesh("Condensation",bead,arena.material(Color("83a2aa"),0.08,0.22,0.24))
	_shroud_mesh = _shroud()
	_swarm = _moths()
	_panel.size = Vector2(1.95,1.95)
	_figure = _mesh("Veil",_shroud_mesh,_veil)
	_figure.hide()
	_drop.hide()
	_rng.randomize()


func _mesh(label: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part


func _patch(surface: SurfaceTool, center: Vector3, right: Vector3, up: Vector3, pool: bool) -> void:
	var offset := Vector2(_rng.randf(),float(pool))
	for uv: Vector2 in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ONE,Vector2.RIGHT,Vector2.ZERO]:
		surface.set_normal(right.cross(up).normalized())
		surface.set_uv(uv)
		surface.set_uv2(offset)
		surface.add_vertex(center + right*(2*uv.x-1) + up*(2*uv.y-1))


func _condensation(surface: SurfaceTool, center: Vector3, radius: float) -> void:
	var axis := Vector3.RIGHT
	var top := Vector3.UP*_rng.randf_range(1.3,2.4)
	for i in 6:
		var next := Vector3.RIGHT.rotated(Vector3.DOWN,TAU*(i+1)/6)
		for p: Vector3 in [Vector3.DOWN,next,axis,axis,next,top]:
			surface.set_normal(p.normalized())
			surface.set_uv(Vector2.ZERO)
			surface.set_uv2(Vector2(0,2))
			surface.add_vertex(center+p*radius)
		axis = next


func _debris(surface: SurfaceTool, base: Vector3, inward: Vector3, along: Vector3) -> void:
	for i in 13:
		var origin := base+along*_rng.randf_range(-1.24,1.24)+inward*_rng.randf_range(0.08,1.38)
		var radius := 0.026 + 0.13*pow(_rng.randf(),2.0)
		var tint := Color("64554b").lerp(Color("acaa94"),_rng.randf())
		var corners: Array[Vector3] = []
		var axis := inward.rotated(Vector3.UP,_rng.randf_range(0,TAU))
		var lift := Vector3.UP*(0.012+radius*_rng.randf_range(0.11,0.47))
		for j in 5:
			var angle := TAU*(j+_rng.randf()*0.43)/5.0
			var offset := axis*cos(angle)+axis.cross(Vector3.UP)*sin(angle)*0.59
			corners.append(origin+offset*radius*_rng.randf_range(0.52,1.1)-Vector3.UP*0.011)
		# Broken chunks with a chipped edge and a tilted upper face.
		var top := origin+lift+axis*radius*0.24
		for j in 5:
			var a := corners[j-1]
			var b := corners[j]
			var c := top.lerp(a,0.69)+lift*0.31
			var d := top.lerp(b,0.69)+lift*0.31
			for point in [a,b,d,d,c,a]:
				surface.set_color(tint.darkened(0.3))
				surface.add_vertex(point)
			for point in [c,d,top]:
				surface.set_color(tint)
				surface.add_vertex(point)


func _roots(surface: SurfaceTool, base: Vector3, along: Vector3) -> void:
	# Bifurcating dried filaments grow out of the damp lower courses.
	for direction: float in [-1.0,1.0]:
		var p := base
		var step := Vector3.UP*0.14 + along*direction*0.038
		for i in 16:
			var end := p + step + along*_rng.randf_range(-0.09,0.09)
			var width := along*0.03*(1.0-i/16.0)
			_strand(surface,p,end,width)
			if i % 3 == 1:
				var fork := end+step+along*direction*_rng.randf_range(0.11,0.3)
				_strand(surface,end,fork,width*0.64)
				_strand(surface,fork,fork+step*1.8,width*0.36)
			p = end


func _strand(surface: SurfaceTool, a: Vector3, b: Vector3, width: Vector3) -> void:
	for point in [a-width,b-width*0.8,b+width*0.8,b+width*0.8,a+width,a-width]:
		surface.set_color(Color("4a231b"))
		surface.add_vertex(point)


func _shroud() -> ArrayMesh:
	# Bent shoulders flow into an empty, tattered train. Each level gives
	# the height, half-width, depth and forward displacement of the cloth.
	var fabric := SurfaceTool.new()
	fabric.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous: Array[Vector3] = []
	for level: Vector4 in [
		Vector4(0.10,0.55,0.27,-0.05),Vector4(0.56,0.44,0.20,0.00),
		Vector4(1.10,0.29,0.14,0.05),Vector4(1.55,0.33,0.13,0.01),
		Vector4(1.84,0.37,0.17,0.04),Vector4(1.94,0.28,0.14,0.08),
		Vector4(2.03,0.135,0.14,0.12),Vector4(2.19,0.155,0.20,0.20),
		Vector4(2.32,0.115,0.145,0.17),Vector4(2.38,0.002,0.002,0.16)
	]:
		var ring: Array[Vector3] = []
		for i in 36:
			var t := TAU*i/36
			var fold := 1.0 + 0.115*sin(11*t+level.x)
			ring.append(Vector3(level.y*cos(t)*fold + 0.048*sin(3*level.x),
				level.x + 0.045*cos(t), level.w + level.z*sin(t)*fold))
		if not previous.is_empty():
			for i in ring.size():
				for p in [previous[i-1],previous[i],ring[i-1],previous[i],ring[i],ring[i-1]]:
					fabric.add_vertex(p)
		previous = ring
	fabric.generate_normals()
	fabric.index()
	return fabric.commit()


func _moths() -> ArrayMesh:
	# Two forewings and two shorter hindwings, batched into one surface.
	var flight := SurfaceTool.new()
	flight.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 27:
		var size := _rng.randf_range(0.055,0.115)
		var traits := Vector2(float(i)/27.0,_rng.randf())
		for side: float in [-1.0,1.0]:
			for p: Vector2 in [Vector2(0,0.25),Vector2(0.86,0.63),Vector2(1,0.18),
					Vector2(0,0.25),Vector2(1,0.18),Vector2(0,-0.23),
					Vector2.ZERO,Vector2(0.63,0.03),Vector2(0.46,-0.6),
					Vector2.ZERO,Vector2(0.46,-0.6),Vector2(0,-0.28)]:
				flight.set_uv(p)
				flight.set_uv2(traits)
				flight.add_vertex(Vector3(p.x*side,p.y,0.0)*size)
	var mesh := flight.commit()
	mesh.custom_aabb = AABB(-Vector3.ONE*1.4,Vector3.ONE*2.8)
	return mesh


func observe_player(delta: float, player: EyesSurvivor, seen: bool, allowed: bool) -> void:
	if _arena.reduced_motion:
		return
	if _dread == null:
		_dread = DreadProfile.new()
	_dread.observe(delta,player,seen,allowed)
	# Bring the first episode closer after a severe pursuit. A real threat
	# still blocks it. Later attacks never shorten an existing rest interval.
	if _dread.last.is_empty() and _dread.pressure > 0.62 and _haunt_in > 7.0:
		_haunt_in = _rng.randf_range(4.5,7.0)


func reserve_attention(seconds: float) -> void:
	if _dread != null:
		_dread.quiet = maxf(_dread.quiet,seconds)


func activate(sound) -> void:
	if _sound != null:
		_sound.stop_decay()
	_sound = sound
	_reset_motion()
	_reduced = _arena.reduced_motion
	set_physics_process(_sound != null)


func _reset_motion() -> void:
	_dread = null
	_figure.hide()
	_drop.hide()
	_film.set_shader_parameter("ripple",STILL)
	_ripple = -1.0
	_drip_in = _rng.randf_range(0.5,3.8)
	_haunt_in = _rng.randf_range(28.0,76.0)


func _physics_process(delta: float) -> void:
	if _reduced != _arena.reduced_motion:
		_reduced = _arena.reduced_motion
		_reset_motion()
		_sound.stop_decay()
	if _reduced:
		return
	_tick_water(delta)
	if _figure.visible:
		_tick_illusion(delta)
	elif _haunt_in > 0.0:
		_haunt_in -= delta
	elif not _sound.foreground_active() and (_dread == null or _dread.quiet <= 0.0):
		_haunt_in = _rng.randf_range(4.0,9.0)
		var kind := _dread.choose(_rng) if _dread != null else "apparition"
		if kind == "apparition":
			_seek_wall()
		else:
			_seek_periphery(kind)


func _tick_illusion(delta: float) -> void:
	_age += delta
	var t := minf(1.0,_age/float(DURATION[_kind]))
	_figure.material_override.set_shader_parameter("phase",t)
	var point := _origin
	if _kind == "wings":
		point += _flight*t + Vector3.UP*(0.62*sin(t*PI))
		_figure.global_position = point
	if _dread != null:
		var camera := get_viewport().get_camera_3d()
		if camera != null:
			var direction := camera.global_position.direction_to(point)
			var watching := direction.dot(-camera.global_basis.z) > 0.967
			_focus = _focus+delta if watching else 0.0
		# Looking directly at a phantom breaks it. A real hazard or a
		# puzzle instruction clears it faster, even with sound disabled.
		var urgent: bool = _dread.quiet > 0.0 or _sound.foreground_active()
		if urgent or _focus > 0.16 or _presence < 1.0:
			_presence = maxf(0.0,_presence-delta*(8.0 if urgent else 2.8))
			_figure.material_override.set_shader_parameter("presence",_presence)
		_sound.track_illusion(_kind,point,_presence if t < 1.0 else 0.0)
	if t >= 1.0 or _presence <= 0.0:
		_figure.hide()


func _tick_water(delta: float) -> void:
	if _drop.visible:
		_fall += delta
		_drop.position.y -= GRAVITY*delta*(_fall-0.5*delta)
		if _drop.position.y <= _floor_y:
			_drop.hide()
			_drop.position.y = _floor_y
			_ripple = 0.0
			_sound.play_at("drip",_drop.global_position,_rng.randf_range(0.8,1.24),-14.0)
	elif _ripple >= 0.0:
		_ripple += delta/RIPPLE_SECONDS
		if _ripple >= 1.0:
			_ripple = -1.0
		_film.set_shader_parameter("ripple",Vector3(_drop.position.x,_drop.position.z,_ripple))
	else:
		_drip_in -= delta
		if _drip_in <= 0.0:
			_drop.position = _joints[_rng.randi_range(0,_joints.size()-1)]
			_drop.show()
			_fall = 0.0
			_drip_in = _rng.randf_range(0.34,4.6)


func _seek_wall() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var start := _rng.randi_range(0,_joints.size()-1)
	var space := camera.get_world_3d().direct_space_state
	var budget := 3
	for i in _joints.size():
		var index := (start+i)%_joints.size()
		var target := to_global(_anchor(index))
		var distance := camera.global_position.distance_to(target)
		if distance < 5.0 or distance > 25.0 or not camera.is_position_in_frustum(target):
			continue
		var ray := PhysicsRayQueryParameters3D.create(camera.global_position,target,1)
		if space.intersect_ray(ray).is_empty():
			_appear(index)
			return
		budget -= 1
		if budget == 0:
			return


func _anchor(index: int) -> Vector3:
	var joint := _joints[index]
	return Vector3(joint.x-signf(joint.x)*0.48,1.37,joint.z)


func _seek_periphery(kind: String) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var screen := get_viewport().get_visible_rect().size
	var space := camera.get_world_3d().direct_space_state
	var side := -1.0 if _rng.randf() < 0.5 else 1.0
	var eye := camera.global_position
	for attempt in 3:
		side *= -1.0
		var uv := Vector2(0.5+side*_rng.randf_range(0.29,0.39),_rng.randf_range(0.43,0.54))
		var direction := camera.project_ray_normal(screen*uv)
		var ray := PhysicsRayQueryParameters3D.create(eye,eye+direction*33.0,1)
		var hit := space.intersect_ray(ray)
		if kind == "wings":
			# The cluster moves away from the sightline and toward the
			# viewer. Require a clear corridor before dispatching it.
			if not hit.is_empty() and eye.distance_to(hit.position) < 7.6:
				continue
			_flight = camera.global_basis.x*side*1.1 - direction*1.25
			_figure.global_basis = camera.global_basis
			_present(kind,_swarm,_wings,eye+direction*6.2)
			return
		if hit.is_empty() or absf(hit.normal.y) > 0.05:
			continue
		var n: Vector3 = hit.normal
		var p: Vector3 = hit.position
		var local := to_local(p).abs()
		var lateral := absf(local.x-_bounds.x) < 0.05
		# Never project a misleading symbol onto an altar, gate, prop,
		# moving actor, objective or open passage.
		if not lateral and absf(local.z-_bounds.y) >= 0.05:
			continue
		if lateral and portals and local.z > 4.8 and local.z < 12.2:
			continue
		var distance := eye.distance_to(p)
		if distance < 4.6 or n.dot(direction) > -0.43 or local.y > 4.6:
			continue
		var size := clampf(distance*0.11,1.0,1.64)
		if (lateral and local.z > _bounds.y-size) or (not lateral and (local.x < 4.5 or local.x > _bounds.x-size)):
			continue
		p.y = maxf(p.y,size+0.07)
		_impression.set_shader_parameter("face",kind == "hollow")
		_figure.global_basis = Basis.looking_at(n,Vector3.UP,true).scaled(Vector3.ONE*size)
		_present(kind,_panel,_impression,p+n*0.032)
		return


func _appear(index: int) -> void:
	var anchor := _anchor(index)
	_figure.basis = Basis(Vector3.UP,-signf(anchor.x)*PI/2 + _rng.randf_range(-0.38,0.38))
	_present("apparition",_shroud_mesh,_veil,to_global(anchor))
	_figure.position -= Vector3.UP*1.22


func _present(kind: String, mesh: Mesh, material: ShaderMaterial, point: Vector3) -> void:
	_haunt_in = _rng.randf_range(53.0,119.0)
	if _dread != null:
		_haunt_in *= lerpf(1.0,0.48,_dread.pressure)
		_dread.last = kind
	_kind = kind
	_origin = point
	_age = 0.0
	_focus = 0.0
	_presence = 1.0
	_figure.mesh = mesh
	_figure.material_override = material
	_figure.global_position = point
	material.set_shader_parameter("presence",1.0)
	material.set_shader_parameter("phase",0.0)
	_figure.show()
	_sound.play_at(kind,point,_rng.randf_range(0.93,1.07),-15)
