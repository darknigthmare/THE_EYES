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
	cases += 1
	audio.configure_mix(EyesSoundscape.HEADPHONES,50,25)
	var filtered := AudioServer.get_bus_index(alarm.bus)
	_check(filtered > blocked and is_zero_approx(alarm.panning_strength), "binaural voice replaces speaker panning")
	_check(AudioServer.get_bus_send(filtered) == audio._blocked_bus, "headphone obstruction retained")
	_check(is_equal_approx(alarm.volume_db,-10.0+linear_to_db(0.5)), "effects trim reaches active alarm")
	_check(is_equal_approx(audio.ambience.volume_db,-31.0+linear_to_db(0.25)+audio._duck_db), "independent ambience trim")
	_check(audio.ears.slots[0].priority == 2, "warnings keep their priority on a live mix change")
	camera.position.x = 5.0
	audio._probe_sources()
	_check(AudioServer.get_bus_send(filtered) == audio._room_bus, "clear path preserves both ear filters")
	audio.ears.follow(camera)
	var taps: AudioEffectDelay = audio.ears.slots[0].ears
	_check(taps.tap1_delay_ms < taps.tap2_delay_ms, "left-side alarm reaches the near ear first")
	var previous := AudioServer.bus_count
	audio.configure_mix(EyesSoundscape.HEADPHONES,100,100)
	_check(AudioServer.bus_count == previous and is_equal_approx(alarm.volume_db,-10), "no duplicate bus or cumulative attenuation")
	audio.configure_mix(EyesSoundscape.NIGHT,100,100)
	var night := AudioServer.get_bus_index(audio._mix_bus)
	_check(audio.ears.slots.is_empty() and is_equal_approx(alarm.panning_strength,1.0), "leaving headphones restores speaker panning")
	_check(not AudioServer.is_bus_bypassing_effects(night) and AudioServer.get_bus_effect(night,0) is AudioEffectCompressor, "night compression is active")
	_check(AudioServer.get_bus_send(room) == audio._mix_bus and audio._voices.echo[0].bus == audio._mix_bus, "night catches both dry and room mix")
	audio.configure_mix(EyesSoundscape.SPEAKERS,100,100)
	_check(AudioServer.is_bus_bypassing_effects(night) and audio._voices.echo[0].bus == &"Master", "speaker mode restores original dynamics")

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
	audio.set_enabled(true)
	var boot := EyesSurvivor.new()
	scene.add_child(boot)
	boot.set_physics_process(false)
	boot.position = Vector3(1,0,-1.7)
	for realm in ["carnival","archive","dollhouse","void","inspection"]:
		audio.set_room(scene,realm)
		var clip: String = EyesSoundscape.STEP_FINISH.get(realm,"step")
		boot.is_bot = false
		audio.footfall(boot,0.68,1.42)
		var foot: AudioStreamPlayer = audio._voices.step[0]
		_check(foot.stream == audio.sounds[clip] and foot.bus == audio._room_bus,realm + " uses its own floor finish")
		boot.is_bot = true
		audio.footfall(boot,0.68,1.69)
		var shoe: AudioStreamPlayer3D = audio._voices.step_world[0]
		_check(shoe.stream == foot.stream and shoe.max_distance == 15.0 and audio._priorities[shoe] == 0,realm + " nearby allies yield to warnings")
		_check(shoe.global_position.is_equal_approx(boot.global_position + Vector3.UP*0.08),realm + " source at the ally's shoe")
		audio.clear_effects()
	_check(audio._voices.step.size() == 1 and audio._voices.step_world.size() == 1,"same channels reused between rooms")

	cases += 1
	audio.configure_mix(audio.SPEAKERS,100.,100.)
	var drain := Vector3(1.,2.,-3.)
	audio.rainfall(1.,60.,drain)
	var wash: AudioStreamPlayer = audio._voices.squall[0]
	_check(wash.playing and wash.stream.loop_end==264600 and wash.bus==audio._room_bus,"seamless six-second rainfall")
	audio.rainfall(.5,72.,drain)
	_check(audio._voices.gutter_world[0].global_position.is_equal_approx(drain),"drain location")
	_check(is_equal_approx(wash.volume_db,-21.+linear_to_db(.5)),"proximity")
	audio.configure_mix(audio.SPEAKERS,100.,25.)
	audio.play("warning")
	audio._physics_process(.22)
	_check(audio._duck_db<0 and is_equal_approx(wash.volume_db,-21.+linear_to_db(.125)+audio._duck_db),"warning and ambience mix")
	audio.set_hall(true)
	_check(not wash.playing and not audio._voices.gutter_world[0].playing,"sealed beyond the threshold")
	audio.set_hall(false)
	audio.rainfall(.58,90.,drain)
	_check(wash.playing and audio._voices.squall.size()==1,"one voice reused")
	audio.set_enabled(false)
	audio.rainfall(.66,91.,drain)
	_check(not wash.playing,"muted")
	audio.set_enabled(true)
	audio.rainfall(.66,92.,drain)
	_check(wash.playing,"unmute mid-shower")
	audio.clear_effects()
	_check(not wash.playing and audio._rain_slot==-1,"match reset")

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
