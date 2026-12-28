extends SceneTree
## The red source stays outside the camera and has no direct light. Only
## indirect illumination can affect the diffuse witness at the frame centre.
const Picture = preload("res://scripts/picture.gd")
const Radiance = preload("res://scripts/radiance.gd")
var failures := 0
var checks := 0
var chamber := Node3D.new()
var field := Radiance.new()
var env := Environment.new()
var view := Camera3D.new()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",why)


func _wall(pos: Vector3, size: Vector3, fixed: bool, glow := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var surface := StandardMaterial3D.new()
	surface.roughness = 1.
	surface.metallic_specular = .0
	if glow:
		surface.emission_enabled = true
		surface.emission = Color(1.,.017,.002)
		surface.emission_energy_multiplier = 9.
	mesh.material = surface
	var panel := MeshInstance3D.new()
	panel.position = pos
	panel.mesh = mesh
	if fixed:
		Radiance.fixed(panel)
	chamber.add_child(panel)
	return panel


func _exposure(id: String, frames: int) -> Color:
	for i in frames:
		await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		frame.save_png(args[0]+"/"+id+".png")
	var total := Color(0,0,0,0)
	var count := 0.
	for x in range(frame.get_width()*3/10,frame.get_width()*7/10,2):
		for y in range(frame.get_height()/4,frame.get_height()*3/4,2):
			total += frame.get_pixel(x,y)
			count += 1.
	return total/maxf(1.,count)


func _native() -> void:
	_check(root.msaa_3d==Viewport.MSAA_4X,"real Ultra resolve")
	var dark := await _exposure("unlit",2)
	field.open(chamber,env,false)
	_check(env.sdfgi_enabled and env.sdfgi_use_occlusion and not env.sdfgi_read_sky_light,"closed room")
	_check(env.sdfgi_cascades==3 and is_equal_approx(env.sdfgi_cascade0_distance,10.24),"cascade budget")
	var moving := _wall(Vector3(0,-2.,0),Vector3.ONE,false)
	_check(moving.gi_mode==GeometryInstance3D.GI_MODE_DYNAMIC,"future moving instances")
	field.open(chamber,env,true)
	_check(env.sdfgi_read_sky_light,"outdoor sky")
	field.open(chamber,env,false)
	var red := await _exposure("indirect",24)
	# Emissive geometry lies beyond both the frustum and the normal
	# buffer. Verify a switch to the High resolve keeps the receiver.
	Picture.antialias(root,2,true)
	var smooth := await _exposure("smoothed",9)
	_check(root.screen_space_aa==Viewport.SCREEN_SPACE_AA_SMAA and smooth.r>dark.r+.035 and smooth.r>smooth.g*1.35,"High resolve retains normals")
	field.reset()
	_check(not env.sdfgi_enabled and not node_added.is_connected(field._admit),"switch releases the field")
	var after := await _exposure("retired",3)
	print("Indirect samples ",dark," ",red," ",smooth," ",after)
	_check(red.r>dark.r+.035 and red.r>red.g*1.35,"offscreen colour bounces onto the witness")
	_check(after.r<=dark.r+.01,"no stale light after retirement")


func _run() -> void:
	Picture.antialias(root,3,RenderingServer.get_current_rendering_method()=="forward_plus")
	root.add_child(chamber)
	chamber.add_child(view)
	view.fov = 36.
	view.current = true
	var world := WorldEnvironment.new()
	world.environment = env
	chamber.add_child(world)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	var wall := _wall(Vector3(0,0,-5),Vector3(10,8,1),true)
	var emitter := _wall(Vector3(-3.85,0,-2.),Vector3(1.,6.,4.),true,true)
	var actor := _wall(Vector3(1.7,-1.,-.5),Vector3(.1,.4,.1),false)
	actor.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	var dust := _wall(Vector3(1.,8.,0.),Vector3.ONE,false)
	dust.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	field.room = chamber
	for node in [wall,emitter,actor,dust]:
		field._admit(node)
	field.reset()
	_check(wall.gi_mode==GeometryInstance3D.GI_MODE_STATIC and emitter.gi_mode==wall.gi_mode,"permanent contributors")
	_check(actor.gi_mode==GeometryInstance3D.GI_MODE_DYNAMIC,"no moving silhouette in the cache")
	_check(dust.gi_mode==GeometryInstance3D.GI_MODE_DISABLED,"retain explicit opt-out")
	for level in 4:
		_check(not Radiance.available(level,false),"reactive lighting switch")
		if level<3:
			_check(not Radiance.available(level,true),"lower tier budget")
	if Radiance.available(3,true):
		await _native()
	else:
		_check(not env.sdfgi_enabled,"fallback renderer")
	chamber.queue_free()
	await process_frame
	await process_frame
	print("Radiance: %d checks, %d failures"%[checks,failures])
	quit(1 if failures>0 else 0)
