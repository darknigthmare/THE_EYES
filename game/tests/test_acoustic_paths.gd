extends SceneTree
## Architecture-only acoustic routes and equivalent silent captions.
const Paths = preload("res://scripts/acoustic_paths.gd")
const SOURCE := Vector3(0,0,-8)
var bank: EyesSoundscape
var camera: Camera3D
var scene: Node3D
var assertions := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures += 1
		printerr("FAIL: "+label)


func _wall(z: float, width: float) -> StaticBody3D:
	var wall := StaticBody3D.new()
	wall.position.z = z
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width,6,0.42)
	shape.shape = box
	wall.add_child(shape)
	scene.add_child(wall)
	return wall


func _route(expect: int) -> void:
	await physics_frame
	await physics_frame
	var space := camera.get_world_3d().direct_space_state
	var result := bank.paths.classify(space,camera.global_position,SOURCE)
	_check(result==expect,"path %d, received %d"%[expect,result])
	_check(bank.paths.rays<=Paths.RAY_LIMIT,"blocked path work stays bounded")


func _run() -> void:
	var buses := AudioServer.bus_count
	scene = Node3D.new()
	root.add_child(scene)
	camera = Camera3D.new()
	scene.add_child(camera)
	camera.current = true
	bank = EyesSoundscape.new()
	scene.add_child(bank)
	bank._load_palette()
	bank.set_physics_process(false)
	await process_frame
	bank.ambience.stop()
	_check(bank.sounds.size()==bank.CUES.size() and bank.sounds.size()>=79 and bank.ambience.stream!=null,"all registered effects plus ambience")
	for id in bank.sounds:
		var clip := bank.sounds[id] as AudioStreamWAV
		_check(clip!=null and not clip.stereo and clip.mix_rate==44100 and clip.get_length()>0.05,id+" finite positional source")
	var filter_hz := 44100.0
	for name in [bank._blocked_bus,bank._wall_bus,bank._deep_bus]:
		var bus := AudioServer.get_bus_index(name)
		var filter := AudioServer.get_bus_effect(bus,0) as AudioEffectLowPassFilter
		var echo := AudioServer.get_bus_effect(bus,1) as AudioEffectDelay
		_check(filter.cutoff_hz<filter_hz and AudioServer.get_bus_send(bus)==bank._room_bus,"successive barriers lose treble")
		_check(not echo.feedback_active and echo.dry==1.0 and echo.tap1_delay_ms<echo.tap2_delay_ms,"finite early reflections preserve onset")
		filter_hz = filter.cutoff_hz
	await _route(Paths.Path.DIRECT)
	var little := _wall(-4.0,1.3)
	await _route(Paths.Path.EDGE)
	little.collision_layer = 2
	await _route(Paths.Path.DIRECT)
	var a := _wall(-2,9)
	await _route(Paths.Path.WALL)
	var b := _wall(-6,9)
	await _route(Paths.Path.DEEP)
	bank.play_at("witness",SOURCE,0.07)
	bank.play_at("rattle",SOURCE,0.07)
	await physics_frame
	bank._probe_sources()
	var quiet: AudioStreamPlayer3D = bank._voices.witness_world[0]
	var urgent: AudioStreamPlayer3D = bank._voices.rattle_world[0]
	_check(quiet.bus==bank._deep_bus,"multiple partitions muffle diegetic cues")
	_check(urgent.bus==bank._wall_bus,"critical warnings retain a midrange floor")
	bank.configure_mix(bank.HEADPHONES,80,40)
	_check(AudioServer.get_bus_send(AudioServer.get_bus_index(quiet.bus))==bank._deep_bus,"the headset preserves both walls")
	b.position.x = 18
	await _route(Paths.Path.WALL)
	bank._probe_sources()
	_check(AudioServer.get_bus_send(AudioServer.get_bus_index(quiet.bus))==bank._wall_bus,"a moving partition changes the live send")
	a.position.x = -18
	await _route(Paths.Path.DIRECT)
	for sound in ["hoist","press","cinder","siphon","thread","bridge"]:
		bank.play_at(sound,SOURCE,0.1)
	await physics_frame
	bank._probe_sources()
	_check(bank.rays_used<=bank.PROBE_BUDGET*Paths.RAY_LIMIT,"bounded probes under simultaneous load")
	bank.set_hall(true)
	bank.set_room(scene,"archive")
	var size := bank._reverb.room_size
	camera.position = bank.HALL_CENTER+Vector3.RIGHT*31
	bank._probe_sources()
	_check(bank._reverb.room_size<size and bank._reverb.predelay_msec==11,"smaller response inside the records")
	camera.position = bank.HALL_CENTER
	bank._probe_sources()
	_check(bank._reverb.room_size==size,"leaving a record restores the main hall")
	bank.clear_effects()
	var fixed := {"tumbler":Vector3(0,1.91,-23.08),"float":Vector3(-16.538,2.18,-13.223),
		"pawl":Vector3(0,1.85,14.741),"treadle":Vector3(17.5115,1.858,-12.586)}
	for id in fixed:
		bank.machine(id,3)
		var emitted: AudioStreamPlayer3D = bank._voices[id+"_world"][0]
		_check(emitted.stream==bank.sounds[id] and emitted.global_position.is_equal_approx(fixed[id]),id+" at the mechanism")
	bank.play_at("clapper",SOURCE)
	bank.play("crazing")
	_check(bank._voices.clapper_world[0].global_position==SOURCE,"the strike has a world location")
	_check(bank._voices.crazing[0].stream==bank.sounds.crazing and bank._voices.crazing[0].playing,"private stress fracture")
	bank.play_at("pane",SOURCE)
	var pane: AudioStreamPlayer3D = bank._voices.pane_world[0]
	_check(pane.max_distance==19 and bank._bed_levels.has(pane),"glass contacts are local ambience")
	bank.track_illusion("pane",SOURCE,0.0)
	_check(not pane.playing,"ending a contact stops the glass")
	bank.clear_effects()
	bank.set_enabled(false)
	camera.position = Vector3.ZERO
	_captions()
	# The dummy mixer runs in wall time even with --fixed-fps. Its live
	# playbacks can outlast the entire physics test on a fast CI runner.
	var sources: Array[WeakRef] = [weakref(bank.ambience.stream)]
	for id in ["witness","rattle","hoist","press","cinder","siphon","thread","bridge","tumbler","float","pawl","treadle","pane","clapper","crazing"]:
		sources.append(weakref(bank.sounds[id]))
	bank.stop_all()
	scene.queue_free()
	await process_frame
	await process_frame
	var pending := func(ref: WeakRef) -> bool: return ref.get_ref()!=null
	var deadline := Time.get_ticks_msec()+1500
	while sources.any(pending) and Time.get_ticks_msec()<deadline:
		OS.delay_msec(8)
		await process_frame
	_check(not sources.any(pending),"mixer released the simultaneous one-shots and ambience")
	_check(AudioServer.bus_count==buses,"no room or ear buses leaked")
	print("Acoustic paths: %d assertions, %d failures"%[assertions,failures])
	quit(1 if failures>0 else 0)


func _captions() -> void:
	var cc = bank.captions
	bank.play_at("shutter",SOURCE)
	bank.play_at("witness",Vector3.RIGHT*35)
	_check(cc.read(camera)=="","no distant private rustle or caption for own light")
	bank.play_at("hoist",Vector3.RIGHT*6.2)
	_check(cc.read(camera).begins_with("RIGHT") and not bank.enabled,"direction with audio muted")
	camera.rotation.y = -PI/2
	_check(cc.read(camera).begins_with("AHEAD"),"listener orientation updates without moving an emitter")
	camera.rotation.y = PI/2
	_check(cc.read(camera).begins_with("BEHIND"),"no ambiguous front-back reversal")
	bank.play_at("paper",Vector3.LEFT)
	_check(cc.key=="hoist","a warning survives quieter foley")
	cc.tick(1.7)
	_check(cc.key.is_empty(),"expired captions release the HUD")
	bank.play_at("pebble",Vector3.LEFT)
	_check(cc.read(camera).ends_with("stone skips"),"audible decoy has an equivalent cue")
	cc.enabled = false
	cc.tick(0.0)
	bank.play_at("tension",Vector3.LEFT)
	_check(cc.read(camera).is_empty() and cc.key=="","captions independently optional")
