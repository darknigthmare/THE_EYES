extends SceneTree
## The Dummy audio driver still mixes in real time. Read the actual stereo
## stream before room reverb so measurements are independent of its tail.
const Ears = preload("res://scripts/binaural.gd")
var failures := 0
var checks := 0
var camera := Camera3D.new()
var source := AudioStreamPlayer3D.new()
var ears := Ears.new()
var capture := AudioEffectCapture.new()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		print("FAIL: ",message)
		failures += 1


func _pulse(direction: Vector3) -> Vector4:
	source.stop()
	source.position = direction*3.0
	ears.attach(source,camera,&"Master")
	capture.clear_buffer()
	source.play()
	# Wait for physics to publish the listener transform and for the
	# device thread to mix a complete impulse response.
	for i in 90:
		await physics_frame
		OS.delay_msec(4)
		if capture.get_frames_available() >= AudioServer.get_mix_rate()*0.16:
			break
	var data := capture.get_buffer(capture.get_frames_available())
	var energy := Vector2.ZERO
	var onset := Vector2i(-1,-1)
	for i in data.size():
		var pair := data[i]
		energy += pair*pair
		if onset.x < 0 and absf(pair.x) > 0.0005:
			onset.x = i
		if onset.y < 0 and absf(pair.y) > 0.0005:
			onset.y = i
	var lag := 1000.0*(onset.x-onset.y)/AudioServer.get_mix_rate()
	print("EARS ",direction," delay_ms=",snappedf(lag,0.001)," energy=",energy)
	_check(onset.x >= 0 and onset.y >= 0,"pulse audible in both channels")
	return Vector4(lag,energy.x,energy.y,data.size())


func _run() -> void:
	var buses := AudioServer.bus_count
	root.add_child(camera)
	camera.current = true
	root.add_child(source)
	source.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	var pulse := AudioStreamWAV.new()
	pulse.mix_rate = int(AudioServer.get_mix_rate())
	pulse.format = AudioStreamWAV.FORMAT_16_BITS
	var pcm := PackedByteArray()
	pcm.resize(int(pulse.mix_rate*0.26)*2)
	pcm.encode_s16(int(pulse.mix_rate*0.043)*2,24576)
	pulse.data = pcm
	source.stream = pulse
	await physics_frame
	ears.attach(source,camera,&"Master")
	AudioServer.add_bus_effect(AudioServer.get_bus_index(ears.slots[0].bus),capture)
	var right := await _pulse(Vector3.RIGHT)
	var left := await _pulse(Vector3.LEFT)
	var centre := await _pulse(Vector3.FORWARD)
	var back := await _pulse(Vector3.BACK)
	_check(right.x > 0.59 and right.x < 0.71 and left.x < -0.59 and left.x > -0.71,"delay reverses with azimuth")
	_check(right.z > right.y*2 and left.y > left.z*2,"head shadow reverses with azimuth")
	_check(absf(centre.x) < 0.03 and is_equal_approx(centre.y,centre.z),"no lateral bias in front")
	_check(back.y < centre.y and back.z < centre.z,"rear impulse loses treble")
	camera.rotate_y(PI)
	var reversed := await _pulse(Vector3.RIGHT)
	_check(reversed.x < -0.59 and reversed.y > reversed.z,"listener turn swaps the leading ear")
	var extras: Array[AudioStreamPlayer3D] = []
	for i in Ears.LIMIT+1:
		var extra := AudioStreamPlayer3D.new()
		root.add_child(extra)
		extra.stream = pulse
		extra.pitch_scale = 0.1
		extra.play()
		extras.append(extra)
		var attached := ears.attach(extra,camera,&"Master")
		if i == Ears.LIMIT:
			_check(not attached and extra.panning_strength == 1.0,"overflow keeps the standard route")
	_check(ears.slots.size() == Ears.LIMIT,"bounded audio bus pool")
	_check(ears.attach(extras.back(),camera,&"Master",2),"priority cue obtains a slot")
	_check(extras.back().panning_strength == 0.0 and extras.back().bus != &"Master","warning bypasses ordinary panning")
	for extra in extras:
		extra.stop()
		extra.queue_free()
	source.stop()
	ears.clear()
	_check(source.panning_strength == 1.0 and source.bus == &"Master" and AudioServer.bus_count == buses,"speaker route restored")
	source.queue_free()
	camera.queue_free()
	await process_frame
	OS.delay_msec(90)
	print("Binaural: 2 cases, %d assertions, %d failures" % [checks,failures])
	quit(1 if failures else 0)
