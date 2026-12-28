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
	return _save(folder,MIXES[mix],samples,rate,"step_balance_db=%.1f %.1f"%[first,second])


func _save(folder: String, name: String, samples: PackedVector2Array, rate: int, stats: String) -> bool:
	var length := samples.size()
	var bytes := PackedByteArray()
	bytes.resize(4*length)
	var peak := 0.0
	for i in samples.size():
		var pair := samples[i]
		peak = maxf(peak,maxf(absf(pair.x),absf(pair.y)))
		bytes.encode_s16(i*4,roundi(pair.x*32767))
		bytes.encode_s16(i*4+2,roundi(pair.y*32767))
	if peak < 0.001 or peak >= 1.0:
		push_error("Silent or clipping mix "+name)
		return false
	var pcm := AudioStreamWAV.new()
	pcm.format = AudioStreamWAV.FORMAT_16_BITS
	pcm.mix_rate = rate
	pcm.stereo = true
	pcm.data = bytes
	var destination := folder.path_join(name+".wav")
	if pcm.save_to_wav(destination) != OK:
		push_error("Could not write "+destination)
		return false
	print("QA_AUDIO %s frames=%d peak_dbfs=%.1f %s" % [
		destination,length,linear_to_db(peak),stats])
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
	if ok:
		ok = await _barriers(args[0],bank,capture)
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



func _wall(z: float, width: float) -> StaticBody3D:
	var wall := StaticBody3D.new()
	wall.position.z = z
	wall.collision_layer = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width,6,0.42)
	shape.shape = box
	wall.add_child(shape)
	root.add_child(wall)
	return wall


## Record one field probe at one position, first in the open, then behind
## a short baffle, a complete wall and two walls. No changes to the gain.
func _barriers(folder: String, bank: EyesSoundscape, capture: AudioEffectCapture) -> bool:
	bank.clear_effects()
	bank.configure_mix(bank.HEADPHONES,100,0)
	var walls := [_wall(-4.0,1.3),_wall(-2.0,9),_wall(-6.0,9)]
	var rate := int(AudioServer.get_mix_rate())
	var length := roundi(SECONDS*rate)
	var discarded := capture.get_discarded_frames()
	var source := Vector3(0,0,-8)
	capture.clear_buffer()
	var deadline := Time.get_ticks_msec()+30000
	var phase := 0
	var start := 0.31
	var spacing := 1.48
	while capture.get_frames_available()<length and Time.get_ticks_msec()<deadline:
		await physics_frame
		var clock := capture.get_frames_available()/float(rate)
		if phase<4 and clock>=start+spacing*phase:
			walls[0].collision_layer = int(phase==1)
			walls[1].collision_layer = int(phase>=2)
			walls[2].collision_layer = int(phase==3)
			await physics_frame
			bank.play_at("probe",source,1.0,-6.0)
			bank._probe_sources()
			phase += 1
		elif phase==4 and clock>=5.96:
			bank.play_at("hoist",Vector3(-3,0,-1),1.0,-10.0)
			phase += 1
		elif phase==5 and clock>=7.64:
			bank.play_at("bridge",Vector3(3,0,-1),1.0,-6.0)
			phase += 1
		OS.delay_msec(4)
	for wall in walls:
		wall.queue_free()
	if phase!=6 or capture.get_frames_available()<length or capture.get_discarded_frames()>discarded:
		push_error("Incomplete barrier recording")
		return false
	var samples := capture.get_buffer(length)
	var last := 0.0
	var levels := PackedStringArray()
	for i in 4:
		var sum := 0.0
		var begin := roundi((start+spacing*i)*rate)
		var frames := roundi(rate*1.1)
		for j in range(begin,begin+frames):
			sum += samples[j].length_squared()
		var db := linear_to_db(sqrt(sum/(2*frames)))
		levels.append("%.1f"%db)
		if not is_finite(db) or db>=last-1.0 or db<=-78.0:
			push_error("Invalid barrier response "+str(levels))
			return false
		last = db
	return _save(folder,"barriers",samples,rate,"rms_dbfs="+" ".join(levels))
