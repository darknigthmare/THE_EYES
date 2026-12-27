extends Node3D
## Cosmetic only. Nothing here participates in collisions, gameplay noise,
## visibility tests for the Eye or the random stream of an active contract.

const VEIL_SECONDS := 3.6
const RIPPLE_SECONDS := 0.88
const GRAVITY := 9.81
const STILL := Vector3(0,0,-1)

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


func build(arena, half_size: Vector2) -> void:
	_arena = arena
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_physics_process(false)
	var annex := half_size.x < 14.0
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
	for mat: ShaderMaterial in [_film,_veil]:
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
			var base := Vector3(side*(half_size.x+inset-0.019),_floor_y,z)
			var joint := Vector3(side*(half_size.x-0.18),height-0.19,z)
			# Move past the wall bracket and clear the vertical return pipes.
			joint += inward*0.095
			_joints.append(joint)
			var pool := Vector3(joint.x,_floor_y,joint.z)
			_patch(films,base+Vector3.UP*height*0.5,along*_rng.randf_range(1.13,1.82),Vector3.UP*height*0.5,false)
			_patch(films,pool,Vector3.RIGHT*0.97,Vector3.FORWARD*_rng.randf_range(0.7,1.23),true)
			_debris(solids,base,inward,along)
			if abs(i) != 2:
				_roots(solids,base+inward*0.012,along)
		# Condensation collects below the sleeves on the vertical returns.
		for index: float in [-1.0,1.0]:
			var pipe := Vector3(side*(half_size.x-0.18),0,index*(half_size.y-0.55)*0.59)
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
	_figure = _mesh("Veil",_shroud(),_veil)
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


func activate(sound) -> void:
	if _sound != null:
		_sound.stop_decay()
	_sound = sound
	_reset_motion()
	_reduced = _arena.reduced_motion
	set_physics_process(_sound != null)


func _reset_motion() -> void:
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
		_age += delta
		_veil.set_shader_parameter("phase",minf(1.0,_age/VEIL_SECONDS))
		if _age >= VEIL_SECONDS:
			_figure.hide()
	elif _haunt_in > 0.0:
		_haunt_in -= delta
	else:
		_haunt_in = _rng.randf_range(4.0,9.0)
		if not _sound.foreground_active():
			_seek_wall()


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


func _appear(index: int) -> void:
	_haunt_in = _rng.randf_range(53.0,119.0)
	_age = 0.0
	var anchor := _anchor(index)
	_figure.position = anchor-Vector3.UP*1.22
	_figure.rotation.y = -signf(anchor.x)*PI/2 + _rng.randf_range(-0.38,0.38)
	_veil.set_shader_parameter("phase",0.0)
	_figure.show()
	_sound.play_at("apparition",to_global(anchor),_rng.randf_range(0.93,1.07),-15)
