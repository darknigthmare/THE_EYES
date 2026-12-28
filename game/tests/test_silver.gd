extends SceneTree
## Two colored witnesses behind the observer and blue paper directly behind
## the plate. Read real pixels at the analytic ray/plane intersections.
const Plate = preload("res://scripts/plate_view.gd")
const SPOTS := [Vector3(-1.48,.78,3.98),Vector3(1.37,-.98,3.73)]
var failures := 0
var checks := 0
var room := Node3D.new()
var view := Camera3D.new()
var silver := Plate.new()
var glass: Plate.Reflector


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: "+message)


func _marker(at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var cube := BoxMesh.new()
	cube.size = size
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = tint
	cube.material = ink
	var out := MeshInstance3D.new()
	out.mesh = cube
	room.add_child(out)
	out.position = at
	return out


func _at(eye: Vector3) -> void:
	view.position = eye
	view.look_at(room.global_position,room.global_basis.y)


func _projection() -> void:
	var lens := Camera3D.new()
	room.add_child(lens)
	for eye: Vector3 in [Vector3(0,0,3.1),Vector3(.91,.42,2.8),Vector3(-.77,-.32,2.65)]:
		_at(eye)
		_check(silver._choose(view)==glass,"see the silvered face")
		Plate.set_lens(lens,glass,view.global_position)
		var behind := eye.reflect(Vector3.BACK)*-1.
		_check(room.to_local(lens.global_position).distance_to(behind)<.0001,"reflection centre")
		_check(lens.global_basis.z.dot(glass.global_basis.z)<-.999,"lens normal")
		_check(absf(lens.near-eye.z-Plate.SKIN)<.00001 and lens.frustum_offset.distance_to(Vector2(eye.x,-eye.y)*(lens.near/eye.z))<.0001,"oblique clip and alignment")
		_check(lens.projection==Camera3D.PROJECTION_FRUSTUM,"off-axis frustum")
	_at(Vector3(0,0,-1.7))
	_check(silver._choose(view)==null,"no reverse side")
	_at(Vector3(0,0,13.))
	_check(silver._choose(view)==null,"distant cull")
	_at(Vector3(0,0,2.74))
	view.rotate_y(PI)
	_check(silver._choose(view)==null,"behind observer")
	lens.queue_free()


func _pixels(id: String, eye: Vector3) -> void:
	_at(eye)
	silver.refresh(view,null,.1)
	await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and args[0].is_absolute_path():
		frame.save_png(args[0]+"/"+id+".png")
		silver.target.get_texture().get_image().save_png(args[0]+"/"+id+"_source.png")
	var blue := 0
	var samples := PackedInt32Array([0,0])
	var centres := PackedVector2Array([Vector2.ZERO,Vector2.ZERO])
	for y in range(0,frame.get_height(),2):
		for x in range(0,frame.get_width(),2):
			var c := frame.get_pixel(x,y)
			if c.b>.38 and maxf(c.r,c.g)<.21:
				blue += 1
			for i in 2:
				if c[i]>.36 and c[1-i]<.19 and c.b<.19:
					samples[i] += 1
					centres[i] += Vector2(x,y)
	for i in 2:
		var virtual: Vector3 = SPOTS[i]*Vector3(1,1,-1)
		var point := eye.lerp(virtual,eye.z/(eye.z-virtual.z))
		var expected := view.unproject_position(room.to_global(point))*Vector2(frame.get_size())/root.get_visible_rect().size
		var found := centres[i]/maxi(1,samples[i])
		print("Mirror pixels ",id," ",i," ",samples[i]," measured ",found," expected ",expected)
		_check(samples[i]>20 and found.distance_to(expected)<5.2,"parallax and handedness "+id+" / "+str(i))
	_check(blue==0,"backing excluded")
	_check(root.get_camera_3d()==view and silver.target.get_camera_3d()==silver.lens,"local camera unaffected")
	_check(not (silver.lens.cull_mask & Plate.EXCLUDE) and silver.lens.get_cull_mask_value(Plate.DOUBLE),"no recursion, hands or text")
	_check(maxi(silver.target.size.x,silver.target.size.y)==Plate.RESOLUTION[2],"budget")


func _run() -> void:
	root.add_child(room)
	room.position = Vector3(96.,4.51,-13.)
	room.rotation.y = .487
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	var world := WorldEnvironment.new()
	world.environment = env
	room.add_child(world)
	room.add_child(view)
	view.fov = 68
	view.current = true
	silver.configure(2,false)
	glass = Plate.plate(room,"First",Transform3D.IDENTITY,Vector2(3.2,2.8))
	var neighbour := Plate.plate(room,"Other",Transform3D(Basis.IDENTITY,Vector3(3.72,0,0)),Vector2(2.31,2.63))
	neighbour.hide()
	# A visible practical with shadows is part of every working hall.
	# Compatibility silently clears the return if its light has no atlas.
	var practical := SpotLight3D.new()
	practical.position = Vector3(0,4.32,2.4)
	practical.rotation.x = -PI*.5
	practical.spot_angle = 69.
	practical.spot_range = 10.
	practical.shadow_enabled = true
	room.add_child(practical)
	_marker(SPOTS[0],Vector3(.64,.54,.016),Color.RED)
	_marker(SPOTS[1],Vector3(.48,.49,.016),Color.GREEN)
	_marker(Vector3(0,0,-.045),Vector3(3.18,2.78,.036),Color.BLUE)
	await process_frame
	_projection()
	if DisplayServer.get_name()!="headless":
		await _pixels("normal",Vector3(0,0,3.1))
		await _pixels("left",Vector3(-.78,-.32,2.65))
		await _pixels("right",Vector3(.91,.42,2.8))
		room.rotation.x = -1.32
		await _pixels("inclined",Vector3(.58,.73,3.2))
		var target := silver.target
		var cost := silver.passes
		silver.refresh(view,null,.0001)
		_check(cost==silver.passes,"idle frame reuse")
		neighbour.show()
		view.position = Vector3(3.72,0,2.1)
		view.look_at(neighbour.global_position,room.global_basis.y)
		silver.refresh(view,null,.051)
		_check(silver.panel==neighbour and silver.target==target and not glass.coating.get_shader_parameter("reflecting"),"switch plates, reuse target")
		neighbour.hide()
		glass.hide()
		silver.refresh(view,null,3.2)
		_check(silver.target==null,"retire unused view")
	silver.configure(0,true)
	silver.refresh(view,null,.05)
	_check(silver.target==null and silver.panel==null,"low uses only baked glass")
	room.queue_free()
	await process_frame
	await process_frame
	print("Planar reflections: %d checks, %d failures"%[checks,failures])
	quit(1 if failures>0 else 0)
