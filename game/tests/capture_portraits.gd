extends "res://tests/capture_observatory.gd"
## Fixed lighting for comparing the eight in-game meshes and the alarm pose.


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
	camera.environment.ambient_light_color = Color("8ba3ad")
	camera.environment.ambient_light_energy = 0.46
	for side in [-1,1]:
		var lamp := DirectionalLight3D.new()
		root.add_child(lamp)
		lamp.position = Vector3(0.52*side,0.65,side)
		lamp.look_at(Vector3.ZERO)
		lamp.light_color = Color("ffdfc2") if side < 0 else Color("98c5d6")
		lamp.light_energy = 1.28 if side < 0 else 1.77
		lamp.shadow_enabled = true
		lamp.directional_shadow_max_distance = 2.4
		lamp.shadow_bias = 0.11
		lamp.shadow_normal_bias = 1.55
		lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	var actors: Array[EyesSurvivor] = []
	for i in 4:
		var actor := EyesSurvivor.new()
		root.add_child(actor)
		actor.reset_body(Vector3(0.6-i*0.4,0,absf(i-1.5)*0.084),EyesSurvivor.ARCHETYPES.keys()[i],true)
		actor.set_process(false)
		actor.set_physics_process(false)
		actor.tag.hide()
		actor.marker.hide()
		actor.rotation.y = -0.31+i*0.22
		actors.append(actor)
	camera.fov = 33.0
	camera.position = Vector3(0,1.58,-1.7)
	camera.look_at(Vector3(0,1.525,0))
	for alternate in [false,true]:
		for actor in actors:
			if alternate:
				actor.set_character_name("Alternate")
			actor.rig.pose(actor,0.0)
		await _capture("alternates" if alternate else "survivors")
	# Place one survivor in the same frame at rest and during a sighting.
	for i in 3:
		actors[i].hide()
	var lead := actors[3]
	lead.set_character_name(lead.params.name)
	lead.position = Vector3.ZERO
	lead.rotation.y = -0.13
	camera.position = Vector3(0,1.60,-0.87)
	camera.look_at(Vector3(0,1.54,0))
	lead.rig.pose(lead,0.0)
	await _capture("vigil")
	lead.gaze = 90.0
	# First look, before the gloved hand obscures the eyes.
	for i in 24:
		lead.rig.pose(lead,1.0/60)
		if i == 19:
			await _capture("alarm")
	await _capture("guard")
	quit(1 if failed else 0)
