extends SceneTree
## Verify movement in metres, perspective and cuts without driving the game.
## Native runs measure near and far combs and a fixed patch of UI.
const Shutter = preload("res://scripts/camera_shutter.gd")
const STEP := 1./60.
var rig := Node3D.new()
var view := Camera3D.new()
var shutter := Shutter.new()
var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",why)


func _cuts() -> void:
	var other := Camera3D.new()
	rig.add_child(other)
	shutter.sample(view,STEP)
	_check(shutter.plane==null,"disabled by default")
	for level in 4:
		shutter.configure(true,false,level)
		shutter.sample(view,STEP)
		shutter.sample(view,STEP)
		_check(shutter.plane==null or not shutter.plane.visible,"stationary view")
		view.position.x += .048
		shutter.sample(view,STEP)
		_check(shutter.plane.visible and shutter.coating.get_shader_parameter("pairs")==level+1,"preset sample count")
		_check(is_equal_approx(shutter.coating.get_shader_parameter("exposure"),.5),"half a frame")
		view.rotate_y(.04)
		shutter.sample(view,STEP*.5)
		_check(shutter.plane.visible and is_equal_approx(shutter.coating.get_shader_parameter("exposure"),1.),"same shutter at 120 Hz")
		view.position.x += 3.
		shutter.sample(view,STEP)
		_check(not shutter.plane.visible,"teleport")
		view.rotate_y(.8)
		shutter.sample(view,STEP)
		_check(not shutter.plane.visible,"socket change")
		view.position.x -= .22
		shutter.sample(view,.32)
		_check(not shutter.plane.visible,"hitch")
		shutter.sample(view,STEP)
		view.rotate_x(.08)
		shutter.sample(view,STEP,true)
		_check(not shutter.plane.visible,"menu")
		shutter.sample(view,STEP)
		view.position.x += .17
		view.fov = 70.+level
		shutter.sample(view,STEP)
		_check(not shutter.plane.visible,"changing field of view")
		shutter.sample(other,STEP)
		_check(shutter.plane==null,"switching camera")
	shutter.configure(true,true,3)
	shutter.sample(view,STEP)
	view.rotate_y(.03)
	shutter.sample(view,STEP)
	_check(not shutter.enabled and shutter.plane==null,"reduced motion")
	other.queue_free()


func _comb(distance: float, sign_y: float) -> void:
	for i in range(-22,23):
		var face := MeshInstance3D.new()
		var panel := QuadMesh.new()
		panel.size = Vector2(.051,.55)*distance
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(.96,.96,.96) if i%2 else Color(.09,.09,.09)
		panel.material = m
		face.mesh = panel
		rig.add_child(face)
		face.position = Vector3(.05*i,sign_y*.28,-1.)*distance


func _read(id: String) -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and args[0].is_absolute_path():
		frame.save_png(args[0]+"/"+id+".png")
	return frame


func _strip(a: Image,b: Image,at: float) -> float:
	var y := int(at*a.get_height())
	var size := a.get_width()
	var total := 0.
	for x in range(int(.11*size),int(.89*size)):
		total += absf(a.get_pixel(x,y).r-b.get_pixel(x,y).r)
	return total/(.78*size)


func _pixels() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	view.environment = env
	view.fov = 60.
	view.transform = Transform3D.IDENTITY
	root.msaa_3d = Viewport.MSAA_DISABLED
	_comb(3.,1.)
	_comb(12.,-1.)
	var hud := ColorRect.new()
	hud.color = Color(.11,.861,.57)
	root.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.anchor_top = .475
	hud.anchor_bottom = .525
	await process_frame
	var sharp := await _read("still")
	shutter.configure(true,false,2)
	view.position.x = -.136
	shutter.sample(view,STEP)
	view.position.x = .0
	shutter.sample(view,STEP)
	var moving := await _read("move")
	var near := _strip(moving,sharp,.25)
	var far := _strip(moving,sharp,.75)
	var caption := _strip(moving,sharp,.5)
	_check(near>.025 and far>.001 and near>far*1.9,"displacement depends on depth")
	_check(caption<.0001 and sharp.get_pixel(sharp.get_width()/2,sharp.get_height()/2).g>.7,"unmodified UI")
	shutter.cut()
	view.rotation.y = .036
	shutter.sample(view,STEP)
	view.rotation.y = 0.
	shutter.sample(view,STEP)
	var turning := await _read("turn")
	var top := _strip(turning,sharp,.25)
	var bottom := _strip(turning,sharp,.75)
	_check(top>.013 and absf(top-bottom)<.017,"rotation independent of distance")
	shutter.sample(view,STEP)
	var stopped := await _read("stop")
	_check(_strip(stopped,sharp,.25)<.0001,"zero history at rest")
	print("Camera exposure near ",near," far ",far," UI ",caption," rotation ",top," / ",bottom)
	hud.queue_free()


func _run() -> void:
	root.add_child(rig)
	rig.add_child(view)
	view.current = true
	await process_frame
	_cuts()
	if DisplayServer.get_name()!="headless":
		await _pixels()
	shutter.reset()
	rig.queue_free()
	await process_frame
	await process_frame
	print("Camera shutter: %d checks, %d failures"%[checks,failures])
	quit(1 if failures>0 else 0)
