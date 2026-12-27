extends SceneTree
## Capture the real Master bus, including the hall and the selected mix.
## No normalisation. Identical event gains and positions for all three passes.

const MIXES := ["speakers","headphones","night"]
const SECONDS := 9.5
const EVENTS := [
	[0.25,"board",Vector3(-3,-1.2,0),-12.0],
	[0.96,"board",Vector3(3,-1.2,0),-12.0],
	[1.68,"drag",Vector3(0,-0.6,3),-13.0],
	[2.55,"splash",Vector3(2,-1.3,-1),-13.0],
	[3.32,"splinter",Vector3(-4,0,-1),-5.0],
	[4.64,"short",Vector3(0,2.4,-1.2),-10.0],
	[5.46,"inhale",Vector3(0,0,-2),-8.0],
	[6.39,"lunge",Vector3(0,0,-1),-8.0],
	[7.24,"rattle",Vector3(2,0,-1),-9.0],
	[8.19,"cut",Vector3(1,-0.5,-1),-10.0],
]


func _initialize() -> void:
	_run.call_deferred()


func _balance(samples: PackedVector2Array, rate: int, start: float, end: float) -> float:
	var power := Vector2.ZERO
	for i in range(roundi(start*rate),roundi(end*rate)):
		power += samples[i]*samples[i]
	return linear_to_db(sqrt(maxf(1e-12,power.x)/maxf(1e-12,power.y)))


func _record(folder: String, mix: int, bank: EyesSoundscape, capture: AudioEffectCapture) -> bool:
	print("Recording ",MIXES[mix])
	bank.configure_mix(mix,100,0)
	var rate := int(AudioServer.get_mix_rate())
	var length := roundi(SECONDS*rate)
	capture.clear_buffer()
	var discarded := capture.get_discarded_frames()
	var next := 0
	var deadline := Time.get_ticks_msec()+30000
	while capture.get_frames_available() < length and Time.get_ticks_msec() < deadline:
		await physics_frame
		var clock := capture.get_frames_available()/float(rate)
		if next < EVENTS.size() and clock >= EVENTS[next][0]:
			var event: Array = EVENTS[next]
			bank.play_at(event[1],event[2],1.0,event[3])
			next += 1
		# Dummy mixes on the audio thread in real time, even at fixed FPS.
		OS.delay_msec(4)
	if next != EVENTS.size() or capture.get_frames_available() < length or capture.get_discarded_frames() > discarded:
		push_error("Incomplete capture for "+MIXES[mix])
		return false
	var samples := capture.get_buffer(length)
	var first := _balance(samples,rate,0.2,0.87)
	var second := _balance(samples,rate,0.92,1.58)
	if first < 1.5 or second > -1.5:
		push_error("Missing or reversed lateral cues in "+MIXES[mix])
		return false
	var bytes := PackedByteArray()
	bytes.resize(4*length)
	var peak := 0.0
	for i in samples.size():
		var pair := samples[i]
		peak = maxf(peak,maxf(absf(pair.x),absf(pair.y)))
		bytes.encode_s16(i*4,roundi(pair.x*32767))
		bytes.encode_s16(i*4+2,roundi(pair.y*32767))
	if peak < 0.001 or peak >= 1.0:
		push_error("Silent or clipping mix "+MIXES[mix])
		return false
	var pcm := AudioStreamWAV.new()
	pcm.format = AudioStreamWAV.FORMAT_16_BITS
	pcm.mix_rate = rate
	pcm.stereo = true
	pcm.data = bytes
	var destination := folder.path_join(MIXES[mix]+".wav")
	if pcm.save_to_wav(destination) != OK:
		push_error("Could not write "+destination)
		return false
	print("QA_AUDIO %s frames=%d peak_dbfs=%.1f step_balance_db=%.1f %.1f" % [
		destination,length,linear_to_db(peak),first,second])
	return true


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].is_absolute_path() or DirAccess.make_dir_recursive_absolute(args[0]) != OK:
		push_error("Pass an absolute output directory after --")
		quit(1)
		return
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.current = true
	await physics_frame
	# Keep one graph and one output tap throughout all three recordings.
	var bank := EyesSoundscape.new()
	root.add_child(bank)
	bank._load_palette()
	bank.configure_mix(0,100,0)
	bank.set_hall(true)
	bank.set_physics_process(false)
	await process_frame
	bank.ambience.stop()
	var capture := AudioEffectCapture.new()
	capture.buffer_length = SECONDS+2.0
	var slot := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,capture)
	var ok := true
	for i in MIXES.size():
		if not await _record(args[0],i,bank,capture):
			ok = false
			break
	bank.set_enabled(false)
	# Let pending stop commands drain before removing effects and players.
	OS.delay_msec(120)
	AudioServer.remove_bus_effect(0,slot)
	bank.stop_all()
	bank.queue_free()
	camera.queue_free()
	await process_frame
	OS.delay_msec(120)
	quit(0 if ok else 1)
