extends SceneTree
## The presentation model observes the survivor. It cannot change a trial.

const Profile := preload("res://scripts/dread_profile.gd")
var cases := 0
var assertions := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + label)


func _run() -> void:
	var arena := EyesArena.new()
	root.add_child(arena)
	var player := EyesSurvivor.new()
	root.add_child(player)
	player.reset_body(Vector3.ZERO,"Keeper",false)
	player.set_physics_process(false)
	player.respawn_shield = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 902
	var memory := Profile.new()

	cases += 1
	player.gaze = 84.0
	player.health = 40.0
	memory.observe(0.25,player,true,true)
	var peak := memory.pressure
	_check(peak > 0.72 and memory.quiet >= 2.0, "remember danger but never intrude on exposure")
	player.gaze = 0.0
	memory.observe(2.2,player,false,true)
	_check(memory.quiet == 0.0 and memory.choose(rng) == "hollow", "the face follows the pursuit after a reprieve")
	_check(memory.pressure < peak and memory.pressure > 0.65, "exposure decays while injury persists")
	memory.last = "hollow"
	_check(memory.choose(rng) != "hollow", "no consecutive repetitions")
	player.health = 100.0
	memory.observe(0.1,player,false,false)
	_check(memory.pressure == 0.0 and memory.quiet > 0, "protected phase clears pressure")
	memory = Profile.new()
	player.crouching = true
	memory.observe(5.0,player,false,true)
	_check(memory.still == 1.0 and memory.choose(rng) == "scrape", "extended concealment calls the fingers")
	player.crouching = false
	player.stamina = 10.0
	player.velocity.x = 6.7
	memory.observe(3.0,player,false,true)
	_check(memory.still == 0.0 and memory.choose(rng) == "wings", "running disperses paper moths")
	player.velocity = Vector3.ZERO
	player.stamina = 100.0
	memory = Profile.new()
	player.rotation.y = PI-0.01
	memory.observe(0.1,player,false,true)
	player.rotation.y = -PI+0.01
	memory.observe(0.1,player,false,true)
	_check(memory.scanning < 0.01, "no false turn at the yaw seam")
	player.rotation.y = 0.0
	memory.observe(0.1,player,false,true)
	_check(memory.scanning > 0.9 and memory.pressure > 0.19, "a rapid look behind leaves a memory")

	var audio := EyesSoundscape.new()
	root.add_child(audio)
	audio._load_palette()
	audio.set_physics_process(false)
	audio.set_room(arena)
	var room = arena.get_node("EnvironmentalDecay")
	var original_slots: Array = room.get_children()
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.current = true
	camera.position = Vector3(-19,1.8,-14.5)
	camera.fov = 58.0
	camera.look_at(Vector3(-26.5,1.75,-14.5))
	await physics_frame
	await physics_frame
	room.set_physics_process(false)
	room._rng.seed = 7343
	cases += 1
	player.gaze = 90.0
	audio.observe_player(0.5,player,true,true)
	player.gaze = 0.0
	var earlier: bool = room._haunt_in >= 4.5 and room._haunt_in <= 7.0
	room._haunt_in = 0.0
	room._physics_process(0.01)
	_check(earlier and not room._figure.visible, "severe pursuit advances the first event but never shows it while watched")
	audio.observe_player(0.1,player,false,false)
	player.stamina = 15.0
	player.velocity.x = 6.9
	audio.observe_player(2.2,player,false,true)
	room._physics_process(0.01)
	_check(room._kind == "wings" and room._figure.visible, "pressure selects a free peripheral corridor")
	_check(room._figure.mesh.get_surface_count() == 1 and room.get_children() == original_slots, "all insects share one existing draw slot")
	_check(player.stamina == 15.0 and is_equal_approx(player.velocity.x,6.9) and player.health == 100.0, "no gameplay mutation")
	if not audio._voices.has("wings_world"):
		_check(false,"wing voice available")
		quit(1)
		return
	var wings: AudioStreamPlayer3D = audio._voices.wings_world[0]
	var start := wings.global_position
	room._physics_process(0.72)
	_check(wings.global_position.distance_to(start) > 0.25, "wing cloud travels")
	_check(wings.global_position.is_equal_approx(room._figure.global_position), "sound follows the visible centre")
	camera.look_at(room._figure.global_position)
	room._physics_process(0.2)
	_check(room._presence < 1 and room._presence > 0, "a deliberate look starts a smooth retreat")
	room._physics_process(0.4)
	_check(not room._figure.visible and not wings.playing, "the image and its source dissolve together")

	cases += 1
	camera.look_at(Vector3(-26.5,1.75,-14.5))
	player.stamina = 100.0
	player.velocity = Vector3.ZERO
	room._rng.seed = 7343
	room._seek_periphery("hollow")
	_check(room._kind == "hollow" and room._figure.visible, "face adheres to real architecture")
	_check(absf(room._figure.global_position.x+26.468) < 0.01, "relief sits just above the inner stone surface")
	_check(room._impression.get_shader_parameter("face"), "face relief enabled")
	audio.play("echo")
	room._physics_process(0.15)
	_check(not room._figure.visible and not audio._voices.hollow_world[0].playing, "essential audio clears the hallucination")
	audio._physics_process(3.0)
	audio.set_enabled(false)
	audio.observe_player(2.0,player,false,true)
	room._seek_periphery("scrape")
	_check(room._kind == "scrape" and room._figure.visible and not room._impression.get_shader_parameter("face"), "mute keeps the distinct handprints")
	_check(not audio._voices.has("scrape_world"), "muted event creates no voice")
	audio.play("tension")
	room._physics_process(0.2)
	_check(not room._figure.visible and room._dread.quiet > 1, "silent trap telegraph retains priority")

	cases += 1
	camera.fov = 78.0
	camera.global_position = Vector3(9,1.66,10.05)
	camera.look_at(Vector3(9,2.1,6.5))
	audio._physics_process(3.0)
	audio.observe_player(3.0,player,false,true)
	audio.captions.tick(3.0)
	await physics_frame
	var panes: Array = arena.ward.panes
	var window := panes.back().material_override as ShaderMaterial
	_check(room._seek_pane() and room._effect==window,"first visible frosted pane chosen on near face")
	_check(not room._figure.visible and not room.available_for_illusion() and room.get_children()==original_slots,"glass reserves attention without another figure")
	_check(room._kind=="pane" and room._dread.last=="apparition" and audio.captions.key=="pane","silent directional contact without a repeat appearance")
	_check(absf(window.get_shader_parameter("aperture"))>0.0,"contact starts outside the player's focus")
	room._physics_process(1.44)
	_check(is_equal_approx(window.get_shader_parameter("phase"),0.4) and is_equal_approx(window.get_shader_parameter("presence"),1.0),"muted figure approaches glass")
	camera.look_at(room._origin)
	room._physics_process(0.19)
	room._physics_process(0.31)
	_check(room._effect==null and is_zero_approx(window.get_shader_parameter("presence")),"direct gaze dissolves pane contact")
	camera.look_at(Vector3(9,2.1,6.5))
	var curtain := arena.box(Vector3(9,2.2,8.73),Vector3(12,5,0.2),arena.mats.iron,true)
	await physics_frame
	await physics_frame
	_check(not room._seek_pane(),"intervening shelter prevents a contact")
	curtain.queue_free()
	await physics_frame
	await physics_frame
	_check(room._seek_pane(),"pane is available when clear")
	room.reserve_attention(2.0)
	room._physics_process(0.2)
	_check(room._effect==null and is_zero_approx(window.get_shader_parameter("presence")),"priority cue clears contact")
	audio.observe_player(3.0,player,false,true)
	_check(room._seek_pane(),"reduced-motion test has a contact in flight")
	arena.reduced_motion = true
	room._physics_process(0.1)
	_check(room._effect==null and is_zero_approx(window.get_shader_parameter("presence")) and not room._seek_pane(),"comfort clears the glass")
	arena.reduced_motion = false
	room._physics_process(0.1)
	audio.observe_player(0.1,player,true,true)

	cases += 1
	var before: float = room._dread.quiet
	paused = true
	audio.observe_player(5.0,player,false,true)
	_check(room._dread.quiet == before, "pause preserves the quiet interval")
	paused = false
	player.downed = true
	audio.observe_player(5.0,player,false,true)
	_check(room._dread.pressure == 0.0 and room._dread.quiet > 0, "downed survivor receives no sensory pressure")
	player.downed = false
	player.eliminated = true
	audio.observe_player(5.0,player,false,true)
	_check(room._dread.quiet > 0, "spectating is protected")
	player.eliminated = false
	arena.reduced_motion = true
	room._physics_process(1.0)
	audio.observe_player(5.0,player,true,true)
	_check(room._dread == null and not room._figure.visible, "reduced motion suspends sensory memory")
	arena.reduced_motion = false
	room._physics_process(0.01)
	audio.observe_player(0.1,player,true,true)
	audio.clear_effects()
	_check(room._dread == null and not room.is_physics_processing(), "new round has no retained pressure")

	cases += 1
	var hall := Node3D.new()
	hall.position = EyesSoundscape.HALL_CENTER
	root.add_child(hall)
	preload("res://scripts/service_works.gd").build(arena,hall,Vector2(11,15.5),true)
	var gallery = hall.get_node("EnvironmentalDecay")
	var shifted := 0
	for joint: Vector3 in gallery._joints:
		if absf(joint.z) == 12.25:
			shifted += 1
	_check(shifted == 4, "all four leaks clear the side portals")
	audio.set_hall(true)
	audio.set_room(hall)
	audio.set_enabled(true)
	audio._room_timers.duct = 0
	audio._physics_process(0.01)
	var duct: AudioStreamPlayer3D = audio._voices.duct_world[0]
	_check(absf(duct.global_position.z) == 12.25, "the vent is audible at the new sleeve")
	_check(gallery._dread == null, "unobserved rooms keep the ambient regime")
	audio.stop_all()
	audio.queue_free()
	camera.queue_free()
	player.queue_free()
	hall.queue_free()
	arena.queue_free()
	OS.delay_msec(120)
	await process_frame
	print("Dread: %d cases, %d assertions, %d failures" % [cases,assertions,failures])
	quit(1 if failures > 0 else 0)
