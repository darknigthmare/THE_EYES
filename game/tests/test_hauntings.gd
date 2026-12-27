extends SceneTree
## Verify physical source positions and accessibility independently of match RNG.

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
	var chamber := Node3D.new()
	chamber.position = EyesSoundscape.HALL_CENTER
	root.add_child(chamber)
	preload("res://scripts/service_works.gd").build(arena,chamber,Vector2(11,15.5))
	var observatory = arena.get_node("EnvironmentalDecay")
	var hall = chamber.get_node("EnvironmentalDecay")
	var ear := Camera3D.new()
	chamber.add_child(ear)
	ear.current = true
	ear.position = Vector3(0,1.65,-4.7)
	ear.look_at(chamber.to_global(Vector3(-10,1.65,-4.7)))
	var wall := StaticBody3D.new()
	var obstacle := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1,7,32)
	obstacle.shape = box
	wall.add_child(obstacle)
	wall.position.x = -4
	chamber.add_child(wall)
	var audio := EyesSoundscape.new()
	root.add_child(audio)
	audio._load_palette()
	audio.set_physics_process(false)
	await physics_frame
	await physics_frame

	cases += 1
	for location in [observatory,hall]:
		_check(location.get_child_count() == 6, "two surfaces, a reusable bead, splash and footprint batches and a veil")
		_check(location.find_children("*","CollisionObject3D",true,false).is_empty(), "decay has no collisions")
		_check(location._joints.size() == 12, "one pool per leaking coupling")
		_check(not location.is_physics_processing(), "inactive room stays still")
		_check(location.get_node("Spalling").mesh.get_surface_count() == 1, "debris and roots share a surface")
		_check(location.get_node("Seepage").mesh.get_surface_count() == 1, "pools and wall stains share a surface")

	cases += 1
	audio.set_room(arena)
	_check(observatory.is_physics_processing() and not hall.is_physics_processing(), "only the active room animates")
	observatory._appear(0)
	audio.set_hall(true)
	audio.set_room(chamber)
	_check(not observatory._figure.visible and not observatory.is_physics_processing(), "leaving the observatory ends its apparition")
	_check(not audio._voices.apparition_world[0].playing, "chamber change interrupts the old sound")
	hall._drip_in = 0.0
	hall._physics_process(0.01)
	_check(hall._drop.position in hall._joints, "fall starts at a real coupling")
	# Place this drop behind the test wall to exercise the very first transient.
	hall._drop.position = hall._joints[0]
	var start: Vector3 = hall._drop.position
	hall._physics_process(0.5)
	_check(hall._drop.visible and is_equal_approx(hall._drop.position.y,start.y-9.81*0.125), "bead falls from its joint under gravity")
	hall._physics_process(0.6)
	var drip: AudioStreamPlayer3D = audio._voices.drip_world[0]
	_check(not hall._drop.visible and hall._ripple == 0.0, "impact starts the ripple")
	_check(drip.global_position.is_equal_approx(chamber.to_global(Vector3(start.x,0.009,start.z))), "impact pans from the local pool in world space")
	_check(drip.max_distance < 26.0 and drip.bus == audio._blocked_bus, "wall muffles the first transient of a nearby drop")
	hall._physics_process(1.0)
	_check(hall._ripple < 0.0, "ripple expires")
	var pool: Vector3 = chamber.to_global(hall._pools[-1])
	_check(not hall.wet_step(pool+Vector3.UP,0.8), "jumping over a pool is silent")
	_check(hall.wet_step(pool,0.8), "standing water under the boot")
	hall._physics_process(0.1)
	_check(hall._boot.z > 0.0 and hall._droplets.visible, "splash leaves the surface")
	hall.wet_step(pool+Vector3.RIGHT*0.15,0.4)
	_check(hall._previous.z > 0 and hall._boot.z == 0, "overlapping ripples have independent ages")
	hall._physics_process(1.0)
	_check(hall._previous.z < 0 and hall._boot.z < 0 and not hall._droplets.visible, "reusable splash expires")

	cases += 1
	hall._haunt_in = 0.0
	hall._physics_process(0.01)
	_check(not hall._figure.visible, "wall blocks every visible anchor")
	wall.collision_layer = 0
	await physics_frame
	audio.play("warning")
	hall._haunt_in = 0.0
	hall._physics_process(0.01)
	_check(not hall._figure.visible, "no apparition during a warning")
	audio._physics_process(2.0)
	hall._haunt_in = 0.0
	hall._physics_process(0.01)
	var voice: AudioStreamPlayer3D = audio._voices.apparition_world[0]
	_check(hall._figure.visible and voice.playing, "clear line of sight starts a manifestation")
	_check(voice.global_position.is_equal_approx(hall._figure.global_position+Vector3.UP*1.22), "sound comes from the veil")
	_check(audio._voices.apparition_world.size() == 1 and hall._haunt_in > 50.0, "rare events reuse a single voice")
	var level := voice.volume_db
	audio.play("echo")
	audio._physics_process(0.06)
	_check(voice.volume_db < level-11.9, "teaching cue cuts through the veil")
	await physics_frame
	await physics_frame
	paused = true
	var age: float = hall._age
	await process_frame
	await process_frame
	_check(hall._age == age and voice.stream_paused, "pause freezes the veil and its sound")
	paused = false
	audio.set_enabled(false)
	hall._physics_process(0.7)
	_check(hall._age > age and hall._figure.visible and not voice.playing, "mute preserves visual timing")
	hall._physics_process(4.0)
	_check(not hall._figure.visible, "the veil dissolves")

	cases += 1
	audio.set_enabled(true)
	hall._appear(1)
	arena.reduced_motion = true
	await physics_frame
	await physics_frame
	_check(not hall._figure.visible and not hall._drop.visible and hall._ripple < 0.0, "reduced motion stops all moving decoration")
	_check(not voice.playing and not drip.playing, "reduced motion silences associated events")
	_check(hall.wet_step(pool,0.82) and hall._boot.z < 0 and not hall._droplets.visible, "wet steps remain audible without motion")
	_check(hall.get_node("Seepage").visible, "static decay remains visible")
	arena.reduced_motion = false
	hall._physics_process(0.1)
	_check(hall._haunt_in > 20.0, "leaving reduced motion schedules a fresh delay")
	audio.clear_effects()
	_check(not hall.is_physics_processing() and not observatory.is_physics_processing(), "restart disconnects both rooms")
	audio.stop_all()
	audio.queue_free()
	chamber.queue_free()
	arena.queue_free()
	OS.delay_msec(120)
	await process_frame
	print("Hauntings: %d cases, %d assertions, %d failures" % [cases,assertions,failures])
	quit(1 if failures > 0 else 0)
