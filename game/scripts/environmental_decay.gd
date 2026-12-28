extends Node3D
## Cosmetic only. Nothing here participates in collisions, gameplay noise,
## visibility tests for the Eye or the random stream of an active contract.

const DreadProfile := preload("res://scripts/dread_profile.gd")
const Realm = preload("res://scripts/realm_plan.gd")
const DURATION := {"pane":3.6,"apparition":3.6,"wings":2.8,"scrape":3.2,"hollow":3.6}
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
var _effect: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _drip_in := 0.0
var _haunt_in := 0.0
var _fall := 0.0
var _ripple := -1.0
var _pools: Array[Vector3] = []
var _radii: Array[Vector2] = []
var _boot := STILL
var _previous := STILL
var _droplets: MultiMeshInstance3D
var _tracks := preload("res://scripts/wet_tracks.gd").new()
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

	_tracks.build(grain)
	add_child(_tracks)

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
	# Shallow standing water in two well-travelled bays. Stay clear of
	# trial plates, the exit threshold and the central line of sight.
	for side: int in [-1,1]:
		var place := Vector3(side*6.9,_floor_y,side*9.15) if annex else Vector3(side*10.8,_floor_y,side*9.3)
		_patch(films,place,Vector3.RIGHT*2.3,Vector3.FORWARD*1.74,true)
	if portals and "passage" in get_parent() and get_parent().passage != null:
		_record_damage(films,solids,get_parent().passage)
		_gallery_damage(films,solids,get_parent().passage)
	var rubble: StandardMaterial3D = arena.mats.stone.duplicate()
	rubble.albedo_color = Color.WHITE
	rubble.vertex_color_use_as_albedo = true
	rubble.vertex_color_is_srgb = true
	rubble.roughness = 0.91
	rubble.cull_mode = BaseMaterial3D.CULL_DISABLED
	solids.generate_normals()
	_mesh("Spalling",solids.commit(),rubble)
	var seepage := _mesh("Seepage",films.commit(),_film)
	const Plates = preload("res://scripts/plate_view.gd")
	seepage.layers = 1<<(Plates.MIRROR-1)
	for i in _pools.size():
		var frame := Transform3D(Basis(Vector3.RIGHT,-PI*.5),_pools[i])
		Plates.register(seepage,"Pool%d"%i,frame,_radii[i]*(2./.61),_film,i+1)

	var bead := SphereMesh.new()
	bead.radius = 0.023
	bead.height = 0.084
	bead.radial_segments = 8
	bead.rings = 4
	_drop = _mesh("Condensation",bead,arena.material(Color("83a2aa"),0.08,0.22,0.24))
	var spray := MultiMesh.new()
	spray.transform_format = MultiMesh.TRANSFORM_3D
	spray.mesh = bead
	spray.instance_count = 14
	_droplets = arena._place_batch(self,"Spray",Vector3.ZERO,spray,_drop.material_override)
	_droplets.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_droplets.hide()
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
	if pool:
		_pools.append(center)
		_radii.append(Vector2(right.length(),up.length())*0.61)
	var offset := Vector2(_rng.randf(),float(pool))
	if pool:
		# Integer multiples of ten preserve the three periodic grain bands.
		offset.x += 10.*_pools.size()
	for uv: Vector2 in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ONE,Vector2.RIGHT,Vector2.ZERO]:
		surface.set_normal(right.cross(up).normalized())
		surface.set_uv(uv)
		surface.set_uv2(offset)
		surface.add_vertex(center + right*(2*uv.x-1) + up*(2*uv.y-1))


func _record_damage(films: SurfaceTool, solids: SurfaceTool, passage) -> void:
	var state := _rng.state
	for room in passage.rooms:
		var plan = room.plan
		# Water collects on the cabinet side of each turn and seeps down
		# the two posts, always at that landing's own elevation.
		for k in [-1,1]:
			var corner: Vector3 = plan.point(Vector2(9.26,k*15.056),_floor_y)
			var along: Vector3 = Vector3.RIGHT*(-k)
			_patch(films,corner+Vector3.UP*1.78,along*2.7,Vector3.UP*1.78,false)
			_roots(solids,corner-Vector3.BACK*k*0.147,along)
			_debris(solids,corner,Vector3.FORWARD*k,along)
			var pool: Vector3 = plan.point(Vector2(8.15,k*12.68),_floor_y)
			_patch(films,pool,Vector3.RIGHT*1.72,Vector3.FORWARD*2.13,true)
			var post: Vector3 = plan.point(Vector2(1.02,k*3.35),_floor_y)
			_patch(films,post+Vector3.UP*1.43,Vector3.FORWARD*plan.side*1.21,Vector3.UP*1.43,false)
			_roots(solids,post+Vector3.RIGHT*plan.side*0.016,Vector3.FORWARD*plan.side)
	_rng.state = state


func _gallery_damage(films: SurfaceTool, solids: SurfaceTool, passage) -> void:
	for side: int in [-1,1]:
		var deck := Realm.landing(passage.id,side)
		_patch(films,deck+Vector3(-1.35*side,_floor_y,0),Vector3.RIGHT*1.31,Vector3.FORWARD*2.22,true)
		var inset := Vector3(side*(Realm.WIDTH[passage.id]+Realm.EXTENSION-0.017),_floor_y,0)
		var along := Vector3.BACK*side
		var inward := Vector3.LEFT*side
		for end: int in [-1,1]:
			var corner := inset+Vector3.BACK*end*8.46
			_patch(films,corner+Vector3.UP*1.43,along*1.3,Vector3.UP*1.43,false)
			_roots(solids,corner+inward*0.012,along)
			_debris(solids,corner,inward,along)
			var basin := Vector3(deck.x,_floor_y,end*8.66)
			_patch(films,basin,Vector3.RIGHT*2.7,Vector3.FORWARD*1.61,true)
			var stain := Vector3(side*12.018,1.67,end*3.84)
			_patch(films,stain,-along*1.76,Vector3.UP*1.67,false)
			_roots(solids,stain+Vector3.DOWN*1.66-inward*0.012,-along)


func _pool_index(point: Vector3) -> int:
	for i in _pools.size():
		var v := point-_pools[i]
		if absf(v.y) <= 0.21 and (Vector2(v.x,v.z)/_radii[i]).length_squared() <= 1.0:
			return i
	return -1


func contains_water(world: Vector3) -> bool:
	return _pool_index(to_local(world)) >= 0


func wet_step(world: Vector3, loudness: float, actor: EyesSurvivor = null) -> bool:
	var point := to_local(world)
	var pool := _pool_index(point)
	if pool < 0:
		return false
	if not _arena.reduced_motion:
		if actor != null:
			_tracks.soak(actor)
		if _boot.z >= 0.0:
			_previous = _boot
		_boot = Vector3(point.x,point.z,0.0)
		_droplets.position = Vector3(point.x,_pools[pool].y,point.z)
		_droplets.scale = Vector3.ONE*clampf(0.39+loudness,0.4,1.0)
		_splash(0.0)
	return true


func _splash(delta: float) -> void:
	if _previous.z >= 0.0:
		_previous.z += delta/RIPPLE_SECONDS
		if _previous.z >= 1.0:
			_previous = STILL
		_film.set_shader_parameter("previous",_previous)
	if _boot.z < 0.0:
		return
	_boot.z += delta/RIPPLE_SECONDS
	var t := _boot.z*RIPPLE_SECONDS
	_droplets.visible = t < 0.39
	if _droplets.visible:
		for i in _droplets.multimesh.instance_count:
			var speed := 1.3+0.59*sin(i*1.56)
			var lift := t*(speed-0.5*GRAVITY*t)
			var point := Vector3(sin(i*2.4),0,cos(i*2.4))*(0.058+t*(0.54+0.35*cos(i*4.2)))
			point.y = lift
			var size := 0.33 if lift > 0.0 else 0.0
			var axes := Basis(point.normalized().cross(Vector3.UP).normalized(),0.42-t*2.4)
			_droplets.multimesh.set_instance_transform(i,Transform3D(axes.scaled_local(Vector3.ONE*size),point))
	if _boot.z >= 1.0:
		_boot = STILL
	_film.set_shader_parameter("boot",_boot)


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


func local_pressure() -> float:
	return _dread.pressure if _dread!=null else 0.0


func available_for_illusion() -> bool:
	return _effect==null and (_dread==null or _dread.quiet<=0.0)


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
	_clear_illusion()
	_drop.hide()
	_film.set_shader_parameter("ripple",STILL)
	_ripple = -1.0
	_boot = STILL
	_previous = STILL
	_droplets.hide()
	_tracks.clear()
	_film.set_shader_parameter("boot",STILL)
	_film.set_shader_parameter("previous",STILL)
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
	_splash(delta)
	_tracks.advance(delta)
	if _effect!=null:
		_tick_illusion(delta)
	elif _haunt_in > 0.0:
		_haunt_in -= delta
	elif not _sound.foreground_active() and (_dread == null or _dread.quiet <= 0.0):
		_haunt_in = _rng.randf_range(4.0,9.0)
		var kind := _dread.choose(_rng) if _dread != null else "apparition"
		if kind == "apparition":
			if not _seek_pane():
				_seek_wall()
		else:
			_seek_periphery(kind)


func _tick_illusion(delta: float) -> void:
	_age += delta
	var t := minf(1.0,_age/float(DURATION[_kind]))
	_effect.set_shader_parameter("phase",t)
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
			_effect.set_shader_parameter("presence",_presence)
		_sound.track_illusion(_kind,point,_presence if t < 1.0 else 0.0)
	if t >= 1.0 or _presence <= 0.0:
		_clear_illusion()


func _clear_illusion() -> void:
	if _effect!=null:
		_effect.set_shader_parameter("presence",0.0)
		_effect = null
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


func _seek_pane() -> bool:
	# Only the survivor's room has a dread profile. Never reveal what is
	# really on the other side of a partition, even when the figure fades.
	if get_parent()!=_arena or _dread==null:
		return false
	var camera := get_viewport().get_camera_3d()
	if camera==null:
		return false
	var eye := camera.global_position
	var panes: Array = _arena.ward.panes
	var start := _rng.randi_range(0,panes.size()-1)
	var space := camera.get_world_3d().direct_space_state
	var probes := 0
	for i in panes.size():
		var pane: MeshInstance3D = panes[(start+i)%panes.size()]
		var local := pane.to_local(eye)
		if local.z<1.6 or local.z>12.5 or absf(local.x)>8.1:
			continue
		var first := _rng.randi_range(0,4)
		for column in 5:
			var x := float((first+column)%5-2)*1.24
			var target := pane.to_global(Vector3(x,-0.36,0.154))
			var cosine := eye.direction_to(target).dot(-camera.global_basis.z)
			if cosine>0.942 or cosine<0.58 or not camera.is_position_in_frustum(target):
				continue
			var ray := PhysicsRayQueryParameters3D.create(eye,target,1)
			if space.intersect_ray(ray).is_empty():
				var frost := pane.material_override as ShaderMaterial
				frost.set_shader_parameter("aperture",x)
				_present("pane",null,frost,target)
				return true
			probes += 1
			if probes==3:
				return false
	return false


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
		_dread.last = "apparition" if kind=="pane" else kind
	_kind = kind
	_origin = point
	_age = 0.0
	_focus = 0.0
	_presence = 1.0
	_clear_illusion()
	_effect = material
	if mesh!=null:
		_figure.mesh = mesh
		_figure.material_override = material
		_figure.global_position = point
		_figure.show()
	material.set_shader_parameter("presence",1.0)
	material.set_shader_parameter("phase",0.0)
	_sound.play_at(kind,point,1.0 if kind=="pane" else _rng.randf_range(0.93,1.07),-15)
