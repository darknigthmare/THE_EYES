extends SceneTree
## Scene and physics contracts. Native captures validate the rendered result.

const MAIN_SCENE = preload("res://scenes/main.tscn")
var failures: int = 0
var assertions: int = 0
var cases: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.physics_ticks_per_second = 60
	var game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.qa_capture = "test-only-no-file"
	game.qa_done = true
	game.soundscape.set_enabled(false)
	_test_instancing(game)
	_test_lighting(game)
	game.ui.settings.audio = false
	game.ui.settings.reduced_motion = false
	game.set_physics_process(false)
	_test_eye(game)
	await _test_warnings(game)
	_test_progress(game)
	await _test_audio(game.soundscape)
	var streams := [weakref(game.soundscape.ambience.stream), weakref(game.soundscape.sounds.echo),
		weakref(game.soundscape.sounds.tension)]
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	# Fixed-step scenes can reach quit before the audio mixer has consumed
	# the stop commands. Let the mixer release its references in wall time.
	var deadline := Time.get_ticks_msec() + 1500
	var pending := func(stream: WeakRef) -> bool: return stream.get_ref() != null
	while streams.any(pending) and Time.get_ticks_msec() < deadline:
		OS.delay_msec(8)
		await process_frame
	_check(not streams.any(pending), "mixer released ambient, echo and spatial warning samples")
	print("Presentation: %d cases, %d assertions, %d failures" % [cases, assertions, failures])
	quit(1 if failures > 0 else 0)


func _check(condition: bool, description: String) -> void:
	assertions += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + description)


func _check_batch(parent: Node3D, batch_name: String, size: Vector3, mat: Material, expected: Array[Transform3D]) -> void:
	var group := parent.get_node_or_null(batch_name) as MultiMeshInstance3D
	_check(group != null and group.multimesh != null, batch_name + " exists under its moving or static parent")
	if group == null or group.multimesh == null:
		return
	var batch := group.multimesh
	var box := batch.mesh as BoxMesh
	_check(group.material_override == mat, batch_name + " retains its material")
	_check(box != null and box.size.is_equal_approx(size), batch_name + " preserves box dimensions")
	_check(batch.instance_count == expected.size(), batch_name + " has the expected number of instances")
	_check(group.visible and batch.visible_instance_count in [-1, expected.size()], batch_name + " displays every instance")
	# The dummy rendering server discards the instance buffer. Read it back
	# in the native run, not from its identity placeholder in headless mode.
	if DisplayServer.get_name() == "headless":
		return
	for i in range(mini(batch.instance_count, expected.size())):
		var actual := group.transform * batch.get_instance_transform(i)
		_check(actual.is_equal_approx(expected[i]), "%s[%d] preserves position, rotation and scale" % [batch_name, i])


func _test_instancing(game) -> void:
	var arena: EyesArena = game.arena
	print("Instance readback: ", "requires native renderer" if DisplayServer.get_name() == "headless" else "220 native transforms")
	cases += 1
	var batches := arena.find_children("*", "MultiMeshInstance3D", true, false)
	var trap_ticks := arena.find_children("TrapTicks*", "MultiMeshInstance3D", true, false)
	var decay = arena.get_node("EnvironmentalDecay")
	var film: MeshInstance3D = decay.get_node("Seepage")
	_check(film.mesh.get_surface_count()==1 and film.get_child_count()==decay._pools.size(),"one draw for all standing water")
	for i in film.get_child_count():
		var marker = film.get_child(i)
		_check(marker.pool==i+1 and marker.coating==film.material_override and marker.is_in_group("Silver") and
			marker.position==decay._pools[i] and marker.basis.z.dot(Vector3.UP)>.999,"water lens "+str(i))
	var spray: MultiMeshInstance3D = decay.get_node("Spray")
	_check(batches.has(spray) and spray.multimesh.instance_count == 14 and not spray.visible, "one reusable batch for all droplets")
	batches.erase(spray)
	var tracks: MultiMeshInstance3D = decay.get_node("WetTracks")
	_check(batches.has(tracks) and tracks.multimesh.instance_count == 20 and not tracks.visible,"one hidden footprint pool")
	batches.erase(tracks)
	var blind = arena.workshop.levers
	var shade: MultiMeshInstance3D = blind.curtain
	_check(batches.has(shade) and not shade.visible and shade.multimesh.visible_instance_count==0,"folded shade submits no blades")
	_check(shade.multimesh.instance_count==20 and shade.multimesh.mesh==preload("res://assets/works/slat.res"),"twenty profiled slats reuse one batch")
	batches.erase(shade)
	if DisplayServer.get_name()!="headless":
		blind._set_length(4.5)
		for index in 20:
			var slat := shade.multimesh.get_instance_transform(index)
			var centre := Vector3(0,3.716,4.565-.225*(index+.5))
			_check(slat.is_equal_approx(Transform3D(Basis.IDENTITY,centre)),"deployed blade %02d at pitch"%index)
		blind.reset()
	_check(arena.trap_spikes.size()==8,"eight sets of five needles")
	for spikes in arena.trap_spikes:
		var needles: MultiMeshInstance3D = spikes.get_node("Needles")
		batches.erase(needles)
		var pin := needles.multimesh.mesh as CylinderMesh
		_check(needles.multimesh.instance_count==5 and is_equal_approx(pin.height,1.6) and pin.top_radius<0.02,"tapered needles in one batch per plate")
		if DisplayServer.get_name()!="headless":
			for i in 5:
				var pos := Vector3(cos(i*TAU/5)*0.75,0.8,sin(i*TAU/5)*0.75)
				_check(needles.multimesh.get_instance_transform(i).origin.is_equal_approx(pos),"five needles keep their reach")
	_check(arena.ward.cards.size()==3,"each seal controls one card batch")
	for index in 3:
		var flags: MultiMeshInstance3D = arena.ward.cards[EyesArena.STATIONS.keys()[index]]
		_check(batches.has(flags) and flags.multimesh.instance_count==4 and flags.multimesh.mesh==preload("res://assets/works/shutter_card.res"),"four faces of seal "+str(index))
		batches.erase(flags)
		if DisplayServer.get_name()!="headless":
			for face in 4:
				var turn := Basis(Vector3.UP,face*PI/2.0)
				var at := flags.multimesh.get_instance_transform(face)
				var expected := turn*Vector3((index-1)*1.043,2.524,2.528)
				_check(at.origin.is_equal_approx(expected) and at.basis.is_equal_approx(turn),"ledger aperture %d, face %d"%[index,face])
	if DisplayServer.get_name()!="headless":
		print("Ledger readback: 12 native transforms")
	_check(batches.size() - trap_ticks.size() == 21, "220 decorations use 21 local batches")
	if DisplayServer.get_name() != "headless":
		arena.reduced_motion = false
		var slope := Vector3(0,1,-0.56).normalized()
		var base := Transform3D(Basis.IDENTITY,Vector3(1,2,-3))
		for step in 4:
			tracks._stamp(base,slope,step)
			var mark := tracks.global_transform * tracks.multimesh.get_instance_transform(step)
			var stain := tracks.multimesh.get_instance_custom_data(step)
			_check(mark.basis.y.is_equal_approx(slope) and absf((mark.origin-base.origin).dot(slope)-0.006)<0.001,"heel grounded on sloping floor")
			_check((mark.origin.x>base.origin.x) == (step%2==0) and is_equal_approx(mark.basis.determinant(),1.0),"alternating foot and upright sole")
			_check(stain.r > 0.99 and absf(stain.b-(1.0-0.18*step)) < 0.01,"wetness attenuates with distance")
		tracks.clear()
		_check(decay.wet_step(decay.to_global(decay._pools[0]),0.83), "contact over standing water")
		decay._splash(0.1)
		for index in spray.multimesh.instance_count:
			var drop := spray.multimesh.get_instance_transform(index)
			_check(drop.is_finite() and drop.origin.y > 0.02 and drop.basis.determinant() > 0, "native splash %d lifts clear of water" % index)
		decay._splash(1.0)
		_check(not spray.visible, "the native spray settles")
		print("Spray readback: 14 native transforms")
	for x in range(-24, 25, 6):
		var tiles: Array[Transform3D] = []
		for z in range(-21, 22, 6):
			tiles.append(Transform3D(Basis.IDENTITY, Vector3(x, 0.005, z)))
		_check_batch(arena, "FloorTiles_%d" % x, Vector3(5.92, 0.05, 5.92), arena.mats.floor, tiles)

	cases += 1
	for z in [-23, 23]:
		var wall := "North" if z < 0 else "South"
		var pillars: Array[Transform3D] = []
		var trim: Array[Transform3D] = []
		for x in [-24, -18, -12, -6, 6, 12, 18, 24]:
			pillars.append(Transform3D(Basis.IDENTITY, Vector3(x, 5, z)))
			trim.append(Transform3D(Basis.IDENTITY, Vector3(x, 3.2, z)))
		_check_batch(arena, wall + "Pillars", Vector3(0.85, 10, 1.3), arena.mats.dark, pillars)
		_check_batch(arena, wall + "Trim", Vector3(0.1, 5.5, 1.4), arena.mats.brass, trim)
	for x in [-26, 26]:
		var wall := "West" if x < 0 else "East"
		var pillars: Array[Transform3D] = []
		var trim: Array[Transform3D] = []
		for z in [-18, -10, 0, 10, 18]:
			pillars.append(Transform3D(Basis.IDENTITY, Vector3(x, 5, z)))
			trim.append(Transform3D(Basis.IDENTITY, Vector3(x, 3, z)))
		_check_batch(arena, wall + "Pillars", Vector3(1.3, 10, 0.85), arena.mats.dark, pillars)
		_check_batch(arena, wall + "Trim", Vector3(1.4, 5.6, 0.1), arena.mats.brass, trim)

	cases += 1
	_check(arena.eyes.size() == 4, "four Eye sockets retain their independent orientation")
	var rays: Array[Transform3D] = []
	for j in range(24):
		var angle := deg_to_rad(j * 15.0)
		var pos := Vector3(cos(angle) * 2.814, sin(angle) * 2.814, -0.326)
		rays.append(Transform3D(Basis(Vector3.BACK, angle - PI / 2), pos))
	for eye in arena.eyes:
		_check_batch(eye, "IrisRays", Vector3(0.044, 0.156, 0.041), eye.filament, rays)

	cases += 1
	var space := arena.get_world_3d().direct_space_state
	for point: Vector3 in [EyesArena.SPAWN, Vector3(-24, 0, -21), Vector3(24, 0, 21)]:
		var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP, point + Vector3.DOWN, 1)
		var hit := space.intersect_ray(query)
		_check(not hit.is_empty() and hit.collider is StaticBody3D and hit.position.distance_to(point) < 0.001,
			"physical floor remains at ground level beneath the decorative tiles at %s" % point)


func _test_lighting(game) -> void:
	cases += 1
	var arena: EyesArena = game.arena
	var worlds := arena.find_children("*", "WorldEnvironment", false, false)
	var moons := arena.find_children("*", "DirectionalLight3D", false, false)
	_check(worlds.size() == 1 and worlds[0].environment.tonemap_mode == Environment.TONE_MAPPER_ACES, "arena uses ACES tone mapping")
	_check(moons.size() == 1 and moons[0].shadow_enabled, "directional moon casts shadows")
	_check(arena.mats.floor.albedo_color.is_equal_approx(Color("28363b")), "floor albedo")
	_check(arena.mats.dark.albedo_color.is_equal_approx(Color("17232c")), "pillar albedo")
	_check(arena.mats.brass.albedo_color.is_equal_approx(Color("ad8c53")), "trim and iris ray albedo")
	_check(game.get_viewport().use_occlusion_culling and arena.find_children("*","OccluderInstance3D",true,false).size() >= 11, "solid structures carry inset occluders")
	_check(arena.trap_spikes.all(func(spikes): return not spikes.visible), "idle spikes submit no geometry")
	var env: Environment = worlds[0].environment
	_check(env.sky.sky_material is PhysicalSkyMaterial and env.fog_enabled and env.fog_sun_scatter > 0, "sky and atmospheric scattering")
	for key in ["floor","stone","dark","iron","brass","enamel"]:
		var surface: StandardMaterial3D = arena.mats[key]
		_check(surface.albedo_texture != null and surface.uv1_world_triplanar, key + " uses world aligned colour")
		for texture: Texture2D in [surface.albedo_texture,surface.normal_texture,surface.ao_texture]:
			_check(texture.get_width() == 2048 and texture.get_height() == 2048, key+" full resolution material set")
		_check(surface.normal_enabled and surface.normal_texture != null, key + " has surface relief")
		_check(surface.ao_enabled and surface.ao_texture != null and surface.ao_texture == surface.roughness_texture and surface.roughness_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_GREEN, key + " uses packed occlusion and roughness")
	_check(arena.mats.iron.metallic_texture == arena.mats.iron.ao_texture and arena.mats.iron.metallic_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_BLUE, "oxide masks metallic reflection")
	_check(env.reflected_light_source == Environment.REFLECTION_SOURCE_SKY, "sky feeds specular reflections")
	var shafts := 0
	for node in arena.find_children("*","MeshInstance3D",false,false):
		var mat = node.mesh.surface_get_material(0)
		if mat is ShaderMaterial and mat.shader == EyesArena.SHAFT_SHADER:
			shafts += 1
			_check(node.basis.y.normalized().is_equal_approx(moons[0].basis.z), "shaft follows moon direction")
	_check(shafts == 3, "three bounded shafts")
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		_check(env.volumetric_fog_enabled and env.volumetric_fog_density > 0.0, "Forward+ volumetric transport")
		_check(env.ssr_enabled and env.ssao_enabled, "Forward+ adds contact shading and local reflections")
		_check(arena.mats.sclera.subsurf_scatter_enabled, "sclera uses native SSS")
	else:
		_check(arena.mats.sclera.backlight_enabled and not arena.mats.bone.backlight_enabled, "transmission fallback is local to the sclera")


func _test_eye(game) -> void:
	cases += 1
	game.start_match("eye","Keeper","story",271126)
	game._update_hud()
	var ui: EyesInterface = game.ui
	_check(ui.command_panel.visible and not ui.stamina_bar.visible, "Eye shows commands instead of stamina")
	for key in TrialDirector.POWER_SPECS:
		var row: Dictionary = ui.command_rows[key]
		_check(row.cost.text == "%d ENERGY" % int(TrialDirector.POWER_SPECS[key].cost), "authoritative cost for " + key)
		_check(row.status.text == "LOCKED", "grace period locks " + key)
	game.director.step(8.0)
	game._update_hud()
	_check(ui.command_rows.blink.status.text == "READY", "socket available after preparation")
	_check(game._set_socket(1), "switch socket")
	for i in 4:
		_check(game.eye_camera.get_cull_mask_value(EyesArena.Ocular.YOKE_LAYER+i)==(i!=1),"Eye only suppresses its own bracket")
	game._update_hud()
	_check(ui.command_rows.blink.status.text == "2.0 s" and ui.compass_label.text.begins_with("WEST"), "compass follows camera and Blink cools down")
	_check(ui.overlay_material.get_shader_parameter("blink") == 1.0, "eyelid closes on socket transfer")
	ui.settings.reduced_motion = true
	game._update_hud()
	_check(ui.overlay_material.get_shader_parameter("blink") == 0.0, "reduced motion keeps socket switch unobstructed")
	ui.settings.reduced_motion = false
	_check(not game.director.can_use("trap") and ui.command_rows.trap.status.text=="0.9 s","command display agrees with the transfer")
	game.director.step(TrialDirector.OPENING)
	game.director.energy = 7
	game.director.step(0.01)
	game._update_hud()
	_check(ui.command_rows.trap.status.text == "LOW ENERGY", "insufficient energy")
	_check(game.director.energy < 8 and game.shadows.is_empty(), "preview does not spend, regenerate or cast")

	cases += 1
	game._set_socket(0,true)
	game.director.energy = 100
	var point := Vector3(0,0,-5)
	var actor: EyesSurvivor = game.actors[0]
	actor.global_position = Vector3(0,0,-2.5)
	_check(not game.eye_sees(actor.target_point()), "actor hidden inside the central blocker for the visibility fixture")
	_check(game._summon_status(point,true) == "ready" and game._summon_status(point,false) == "blocked", "preview does not disclose an occluded occupant")
	_check(not game._summon(point) and game.director.energy == 100, "real cast enforces proximity without spending")
	actor.global_position = Vector3(0,0,-12)
	_check(game._summon_status(point,true) == "ready" and game._summon(point), "unoccupied ground admits the summon")
	game._update_hud()
	_check(game.arena.eyes[0].charge>0.0 and ui.eye_label.text.begins_with("SURGE"), "paid summon charges the physical socket and HUD")
	game.elapsed += 1.0
	game._update_hud()
	_check(game.iris_signal().is_empty() and not ui.eye_label.text.begins_with("SURGE"), "the surge expires")
	if not game.shadows.is_empty():
		var shadow: Dictionary = game.shadows[0]
		game._update_shadows(0.5)
		_check(shadow.arrival.visible and "1.5 s" in shadow.arrival.text, "summon time is visible")
		game._update_shadows(1.51)
		_check(not shadow.arrival.visible and shadow.anchor.scale == Vector3.ONE, "summon warning ends when the shadow deploys")


func _test_warnings(game) -> void:
	cases += 1
	game.start_match("survivor","Keeper","story",271126)
	game.director.step(8.0)
	game.player.active = false
	var arena: EyesArena = game.arena
	await process_frame
	_check(arena.bursts.get_child_count() == 0, "rematch clears the shadow spray")
	var ui: EyesInterface = game.ui
	game.player.gaze = 35.0
	game.player.respawn_shield = 2.5
	game._update_hud()
	_check(ui.gaze_label.text == "PROTECTED  /  3 s", "spawn shield is not cover")
	game.player.respawn_shield = 0.0
	game.socket_warning_left = 0.5
	game._update_hud()
	_check(ui.gaze_label.text == "EYE REOPENING  /  0.5 s", "socket transfer is not cover")
	game.socket_warning_left = 0.0
	var index := 6
	game.eye_yaw = 2.0
	game.eye_pitch = -0.75
	game._update_eye_rotation()
	_check(game._activate_trap(index), "north socket arms the northwest plate")
	var plate: Vector3 = EyesArena.TRAP_POSITIONS[index]
	game.player.global_position = plate
	game._update_traps(0.75)
	game._update_hud()
	var ticks := arena.trap_ticks[index]
	_check(ticks.visible and ticks.multimesh.visible_instance_count == 6, "half the warning ticks remain")
	_check(not ui.command_panel.visible and ui.trap_alert_panel.visible and "0.8 s" in ui.trap_alert_label.text, "warning rounds up and works when muted")
	game.player.global_position.x += EyesArena.TRAP_RADIUS + 0.01
	game._update_hud()
	_check(not ui.trap_alert_panel.visible, "leave the damage zone to clear the warning")
	game.player.global_position = plate
	game._update_traps(0.76)
	game._update_hud()
	_check("SPIKES UP" in ui.trap_alert_label.text and ticks.visible, "active spikes have a distinct caption")
	_check(arena.bursts.get_child_count() == 1, "trap fires one spray")
	game._update_traps(1.3)
	game._update_hud()
	_check(not ticks.visible and not ui.trap_alert_panel.visible, "retraction clears the warning")

	cases += 1
	ui.settings.reduced_motion = true
	game._apply_settings(ui.settings,false)
	await process_frame
	arena.spray(plate, Color.WHITE)
	_check(arena.bursts.get_child_count() == 0, "motion preference cancels and suppresses sprays")
	arena.set_trap(index,"warning")
	arena.update_trap_warning(index,0.2)
	_check(ticks.visible and ticks.multimesh.visible_instance_count == 12, "reduced motion retains static hazard outline")
	game.start_practice("strings","Keeper",271126)
	game._update_hud()
	_check(not ui.command_panel.visible and not ui.trap_alert_panel.visible and not ticks.visible, "practice has no competitive overlays or leftover warning")
	ui.settings.reduced_motion = false


func _test_progress(game) -> void:
	cases += 1
	game.start_match("survivor","Keeper","story",271126)
	game.director.step(8.0)
	var arena: EyesArena = game.arena
	for i in range(3):
		game.director.deliver_mote()
		_check(arena.receivers[i].material_override == arena.mats.cyan, "receiver lights at delivery")
	for symbol in game.director.echo_sequence:
		game.director.input_echo(symbol)
	game.director.charge_relay(4.0,true)
	game.director.charge_relay(1.0,false)
	game.director.charge_relay(4.0,true)
	var locks = game.event_log.filter(func(e): return e.kind == "relay_checkpoint")
	_check(locks.size() == 2, "one click per permanent relay bank")
	game.ui.minimap.show()
	game._update_hud()
	_check(game.ui.map_route.is_empty(), "the escape route stays hidden until the last seal")
	game.director.charge_relay(4.0,true)
	game._update_hud()
	_check(game.director.phase == "escape" and arena.door_trim[0].material_override == arena.mats.cyan, "third seal changes the door outline")
	var route: PackedVector2Array = game.ui.map_route
	_check(route.size() >= 2 and route[0] == Vector2(0,20) and route[-1] == Vector2(0,-22), "map connects spawn to the north door")
	for i in range(1,route.size()):
		_check(not game.navigation.is_point_solid(Vector2i(route[i])) and route[i].distance_to(route[i-1]) <= 1.415, "no gaps or blocked cells on the escape route")
	for key in arena.door_seals:
		_check(arena.door_seals[key].material_override == arena.mats.cyan and game.ui.seal_status[key].text == "BROKEN", "seal mirrors HUD " + key)
	game.start_match("survivor","Keeper","story",271126)
	_check(arena.door_trim[0].material_override == arena.mats.brass and arena.receivers[0].material_override == arena.mats.brass, "rematch resets the lights")
	_check(game.ui.map_route.is_empty(), "rematch clears the escape route")


func _test_audio(audio: EyesSoundscape) -> void:
	cases += 1
	if DisplayServer.get_name() == "headless":
		audio._load_palette()
	for key in EyesSoundscape.CUES:
		_check(audio.sounds.get(key) is AudioStreamWAV and audio.sounds[key].get_length() > 0.1, "sample loaded for " + key)
	audio.play("mark")
	_check(audio.get_child_count() == 1 and not audio.ambience.playing, "mute blocks effects and ambience")
	audio.set_enabled(true)
	await process_frame
	for i in range(12):
		audio.play("echo")
		# Stretch this voice so slow software rendering cannot finish it before pause.
		audio.play_at("tension",Vector3(i+1,0,0),0.05)
	await physics_frame
	await physics_frame
	var warning: AudioStreamPlayer3D = audio._voices.tension_world[0]
	_check(audio._voices.echo.size() == 4 and audio._voices.tension_world.size() == 1, "voice pools are bounded per cue")
	_check(warning.global_position == Vector3.RIGHT and warning.playing, "active spatial warning stays anchored")
	paused = true
	await process_frame
	_check(warning.stream_paused and audio.ambience.stream_paused, "pause stops both layers")
	paused = false
	audio.set_enabled(false)
	_check(not warning.playing and not audio.ambience.playing, "muting interrupts active voices")
