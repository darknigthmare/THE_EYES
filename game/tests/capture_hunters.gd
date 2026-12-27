extends "res://tests/capture_observatory.gd"
## Inspect silhouettes and windups without perspective or light changes.
const Form = preload("res://scripts/hunter_form.gd")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].is_absolute_path() or DisplayServer.get_name() == "headless":
		push_error("Use a native renderer and an absolute capture directory.")
		quit(1)
		return
	output = args[0]
	DirAccess.make_dir_recursive_absolute(output)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.current = true
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("101414")
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("9bafb9")
	camera.environment.ambient_light_energy = 0.49
	for side in [-1,1]:
		var lamp := DirectionalLight3D.new()
		root.add_child(lamp)
		lamp.position = Vector3(0.74*side,0.84,side)
		lamp.look_at(Vector3.ZERO)
		lamp.light_color = Color("ffdfc2") if side < 0 else Color("98c5d6")
		lamp.light_energy = 1.13 if side < 0 else 1.7
		lamp.shadow_enabled = true
		lamp.directional_shadow_max_distance = 13.0
		lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	var arena := EyesArena.new()
	arena.box(Vector3(0,-0.05,0),Vector3(32,0.1,14),arena.material(Color("242824")),false,_floor())
	var figures: Array[Form] = []
	for kind: String in ["Hollow","Listener","Reflection","Seamstress","Usher"]:
		var figure := Form.new()
		root.add_child(figure)
		figure.build(arena,kind)
		figure.position.x = 3.32-figures.size()*1.66
		figure.rotation.y = -0.22+figures.size()*0.1
		figures.append(figure)
	arena.bursts.free()
	arena.free()
	camera.fov = 39
	camera.position = Vector3(0,1.34,-8.19)
	camera.look_at(Vector3(0,1.16,0))
	for state in ["stalk","windup"]:
		for figure in figures:
			figure.pose(0.318,1.96 if state == "stalk" else 0.0,state,0.92,false)
		await _capture(state)
	for figure in figures:
		for other in figures:
			other.visible = figure == other
		var low := figure.kind == "Listener"
		var focus := figure.position+Vector3.UP*(0.68 if low else 1.55)
		camera.position = focus+Vector3(-0.74 if figure.position.x < 0 else 0.62,0.25,-2.36)
		camera.look_at(focus)
		await _capture(figure.kind.to_lower())
	quit(1 if failed else 0)


func _floor() -> Node3D:
	var base := Node3D.new()
	root.add_child(base)
	return base
