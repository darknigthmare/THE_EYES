extends SceneTree
## Exercise real voices, mix routing and a physical obstruction with the Dummy driver.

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
	var original_buses := AudioServer.bus_count
	var scene := Node3D.new()
	root.add_child(scene)
	var camera := Camera3D.new()
	scene.add_child(camera)
	camera.current = true
	var wall := StaticBody3D.new()
	wall.position.z = -3.0
	var obstacle := CollisionShape3D.new()
	obstacle.shape = BoxShape3D.new()
	wall.add_child(obstacle)
	scene.add_child(wall)
	var audio := EyesSoundscape.new()
	scene.add_child(audio)
	audio.set_enabled(false)
	if DisplayServer.get_name() == "headless":
		audio._load_palette()
	await process_frame
	await physics_frame

	cases += 1
	var room := AudioServer.get_bus_index(audio._room_bus)
	var blocked := AudioServer.get_bus_index(audio._blocked_bus)
	_check(room > 0 and blocked > room, "separate room and obstruction buses")
	_check(AudioServer.get_bus_effect(room,0) is AudioEffectReverb, "room reverb")
	_check(AudioServer.get_bus_effect(blocked,0) is AudioEffectLowPassFilter, "occluded sounds lose high frequencies")
	_check(AudioServer.get_bus_send(blocked) == audio._room_bus, "filtered sounds retain the same room")
	_check(not audio.ambience.playing and AudioServer.is_bus_mute(room), "no ambience before unmute")
	audio.set_enabled(true)
	audio.set_physics_process(false)
	await process_frame
	_check(audio.ambience.playing and not AudioServer.is_bus_mute(room), "unmute restores ambience")

	cases += 1
	for key in ["rumble","duct","creak"]:
		audio._room_timers[key] = 0.0
	audio._physics_process(0.1)
	for key in ["rumble","duct","creak"]:
		var location: Vector3 = audio._voices[key+"_world"][0].global_position
		_check(location in EyesSoundscape.VENTS, key+" plays at a physical vent")
		_check(audio._room_timers[key] > audio.sounds[key].get_length(), key+" leaves quiet space")
	audio.set_exertion(0.1)
	audio._physics_process(0.1)
	_check(not audio._voices.has("breath"), "rest stays quiet")
	audio.set_exertion(1.0)
	audio._physics_process(0.1)
	var breath: AudioStreamPlayer = audio._voices.breath[0]
	_check(breath.playing and breath.pitch_scale > 1.0, "exertion raises breathing rate")
	var level := breath.volume_db
	audio.play("echo")
	audio._physics_process(0.05)
	_check(breath.volume_db <= level - 11.9, "teaching tones duck the bed")
	_check(audio._voices.echo[0].bus == &"Master", "puzzle pitch bypasses scene processing")
	audio.set_exertion(0.0)
	_check(not breath.playing, "spectating or returning to menu stops breathing")
	audio.clear_effects()
	_check(audio._duck_db == 0.0 and audio._effort == 0.0, "restart resets mix and effort")

	cases += 1
	var decay := audio._reverb.room_size
	audio.set_hall(true)
	_check(audio._reverb.room_size < decay, "smaller inspection hall has a shorter reverb")
	audio._room_timers.duct = 0.0
	audio._physics_process(0.1)
	var vent: AudioStreamPlayer3D = audio._voices.duct_world[0]
	var local := vent.global_position - Vector3(96,0,0)
	_check(absf(local.x) < 11.0 and absf(local.z) < 15.5 and local.y < 6.8, "inspection hall vent is inside the chamber")
	audio.set_hall(false)
	_check(not vent.playing and audio._reverb.room_size == decay, "leaving the hall retires the old duct source")
	audio._room_timers.duct = 0.0
	audio._physics_process(0.1)
	_check(vent.global_position in EyesSoundscape.VENTS, "return to observatory reuses the voice at a local vent")
	audio.clear_effects()

	cases += 1
	audio.play_at("tension",Vector3(0,0,-6),0.05)
	await physics_frame
	await physics_frame
	var alarm: AudioStreamPlayer3D = audio._voices.tension_world[0]
	audio._probe_sources()
	_check(alarm.bus == audio._blocked_bus and alarm.playing, "solid wall filters the warning without silencing it")
	camera.position.x = 5.0
	audio._probe_sources()
	_check(alarm.bus == audio._room_bus, "listener rounds the wall")
	camera.position.x = 0.0
	wall.collision_layer = 2
	await physics_frame
	audio._probe_sources()
	_check(alarm.bus == audio._room_bus, "survivor layer does not block audio")
	paused = true
	await process_frame
	_check(alarm.stream_paused and AudioServer.is_bus_mute(room), "pause silences reverb tails")
	paused = false
	audio.set_enabled(false)
	_check(not alarm.playing and not audio.ambience.playing, "mute interrupts spatial voices and ambience")

	cases += 1
	audio.stop_all()
	audio.stop_all()
	_check(AudioServer.bus_count == original_buses, "idempotent shutdown releases only owned buses")
	scene.queue_free()
	# The audio thread drains in wall time, even under --fixed-fps.
	OS.delay_msec(120)
	await process_frame
	_check(AudioServer.bus_count == original_buses, "scene exit leaves no audio buses")
	print("Soundscape: %d cases, %d assertions, %d failures" % [cases,assertions,failures])
	quit(1 if failures > 0 else 0)
