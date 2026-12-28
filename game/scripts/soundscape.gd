class_name EyesSoundscape
extends Node

# Each cue has its own voices so footsteps and pickups cannot steal a hazard.
const CUES = [
	"step","board","tile","parquet","flagstone","warning","seal","fail","echo","pickup","blink","heartbeat",
	"tension","trap","retract","mark","shadow","checkpoint","deposit","drop",
	"cut","exit","sight","hidden","hurt","recover","victory","defeat",
	"rumble","duct","creak","breath","drip","apparition","scrape","hollow","wings",
	"splinter","splash","drag","locate","inhale","rattle","lunge","short",
	"ratchet","escapement","porcelain","slate",
	"arm","bridge","capacitor","chain","cinder","clamp","gauze","gimbal","hoist","iris",
	"paper","pebble","press","probe","resonance","reversal","shutter","siphon","stamp",
	"switchgear","thread","typewheel","witness",
	"float","pane","pawl","treadle","tumbler","crazing","clapper","counterfeit","clutch","blind","uncouple","kindle","shiver","chalk","shears","carriage","jolt",
	"crown","spire","halo","vessel","crown_felt","spire_felt","halo_felt","vessel_felt","buckle","runner",
	"filecase","vice","return_spring","exchange","slip","flint","snuff","potsherd","drape","shuffle","winder","meshing","dog","backset",
	"intake","portcullis",
	"strap","craquelure","throat",
	"towpin","twist","haulback","shuttle",
	"groove","sash","knuckle","double",
	"squall","gutter",
	"plumb","void_knock","buckling","span_fall","detent","reel","span_call",
	"pressure","resonator","undertow","baffle","strain_glass","scatter_glass","silencer"
]
const DECAY_RANGE = {"pressure":46.,"resonator":38.,"undertow":29.,"baffle":29.,"strain_glass":38.,"scatter_glass":37.,"silencer":34.,
	"plumb":22.,"void_knock":27.,"buckling":30.,"span_fall":36.,"detent":19.,"reel":27.,"span_call":42.,
	"squall":24.,"gutter":19.,
	"groove":15.,"sash":27.,"knuckle":28.,"double":17.,
	"towpin":17.,"twist":24.,"haulback":18.,"shuttle":28.,
	"strap":12.,"craquelure":24.,"throat":32.,
	"intake":33.,"portcullis":38.,
	"filecase":21.,"vice":16.,"return_spring":26.,"exchange":29.,"slip":9.,"flint":17.,"snuff":19.,"potsherd":11.,"drape":26.,"shuffle":23.,"winder":14.,"meshing":21.,"dog":14.,"backset":25.,"runner":27.,"buckle":11.,"crown_felt":10.,"spire_felt":10.,"halo_felt":10.,"vessel_felt":10.,"chalk":12.,"shears":16.,"carriage":31.,"jolt":35.,"kindle":28.,"uncouple":12.,"shiver":15.,"clutch":16.0,"blind":24.0,"pane":19.0, "drip":22.0, "apparition":33.0, "scrape":42.0, "hollow":42.0, "wings":16.0}
const STEP_FINISH := {"carnival":"board","archive":"tile","dollhouse":"parquet","void":"flagstone"}
const PLATE_FINISH := {"carnival":"ratchet","archive":"escapement","dollhouse":"porcelain","void":"slate"}
const VOICES = {"exchange":2,"shuffle":2,"echo":4, "pickup":2, "warning":2, "seal":3, "deposit":2, "splash":3, "lunge":2, "inhale":2, "rattle":2}
const COOLDOWN_MS = {"buckling":580,"plumb":214,"void_knock":214,"detent":105,"potsherd":150,"meshing":115,"treadle":70,"iris":5500,"shutter":115,"typewheel":90,"paper":320,"gauze":420,"capacitor":2000,"pickup":80, "hurt":120, "fail":120, "warning":100}
const FOREGROUND = ["pressure","strain_glass","scatter_glass","span_call","buckling","span_fall","counterfeit","crazing","clapper","arm","press","chain","cinder","resonance","reversal","siphon","thread","switchgear","inhale","rattle","lunge","warning","tension","trap","mark","shadow","echo","seal","exit","heartbeat","sight","hurt","victory","defeat"]
const INTERACTIONS = ["pressure","resonator","undertow","baffle","strain_glass","scatter_glass","silencer",
	"plumb","void_knock","buckling","span_fall","detent","reel","span_call",
	"groove","sash","knuckle","double",
	"towpin","twist","haulback","shuttle",
	"strap","craquelure","throat",
	"intake","portcullis",
	"filecase","vice","return_spring","exchange","slip","flint","snuff","potsherd","drape","shuffle","winder","meshing","dog","backset","crown","spire","halo","vessel","crown_felt","spire_felt","halo_felt","vessel_felt","buckle","runner",
	"chalk","shears","jolt","carriage","uncouple","kindle","shiver","clutch","blind","treadle","float","tumbler","pawl","switchgear","bridge","clamp","gauze","gimbal","hoist","paper","shutter","pebble","probe","typewheel","stamp","splinter","splash","short","fail","hidden","checkpoint","deposit","cut","retract","recover","pickup","drop","blink"]
const ROOM_SOUNDS = {
	"rumble": {"interval":Vector2(12,21), "gain":-18.0},
	"duct": {"interval":Vector2(9,16), "gain":-19.0},
	"creak": {"interval":Vector2(8,19), "gain":-16.0}
}
const FIRST_SOUND = {"rumble":1.3, "duct":3.8, "creak":8.4}
# Sources sit just in front of the grilles and pipe joints in service_works.gd.
const VENTS = [Vector3(-9,3.2,22.5), Vector3(9,3.2,-22.5), Vector3(-9,3.2,-22.5), Vector3(9,3.2,22.5)]
const HALL_CENTER := Vector3(96,0,0)
const HALL_VENTS = [Vector3(-10.6,5.4,8.82), Vector3(10.6,5.4,-8.82), Vector3(-10.6,5.4,-8.82), Vector3(10.6,5.4,8.82)]
const PROBE_BUDGET := 5
const Paths = preload("res://scripts/acoustic_paths.gd")
const Realm = preload("res://scripts/realm_plan.gd")
const FINISH_WET := {"carnival":0.132,"archive":0.195,"dollhouse":0.11,"void":0.219}
var paths := Paths.new()
var captions := preload("res://scripts/directional_caption.gd").new()
var _wall_bus: StringName
var _deep_bus: StringName
var _realm := ""
var _side_room := false
var rays_used := 0
const SPEAKERS := 0
const HEADPHONES := 1
const NIGHT := 2

var profile := SPEAKERS
var ears := preload("res://scripts/binaural.gd").new()
var _head_timer := 0.0
var _mix_bus: StringName
var _ambience_db := 0.0
var _effects_db := 0.0
var _effect_levels := {}
var _dry: Array[AudioStreamPlayer] = []
var _priorities := {}

var enabled: bool = true
var ambience: AudioStreamPlayer
var _rain_slot := -1
var sounds: Dictionary = {}
var _voices: Dictionary = {}
var _last_played: Dictionary = {}
var _room_bus: StringName
var _blocked_bus: StringName
var _reverb: AudioEffectReverb
var _hall := false
var _step_cue := "step"
var _decay
var _spatial: Array[AudioStreamPlayer3D] = []
var _probe_left := 0.0
var _probe_index := 0
var _room_timers := FIRST_SOUND.duplicate()
var _rng := RandomNumberGenerator.new()
var _bed_levels: Dictionary = {}
var _duck_db := 0.0
var _duck_left := 0.0
var _effort := 0.0
var _breath_left := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_physics_process(false)
	if DisplayServer.get_name() == "headless":
		return
	_load_palette()

func _load_palette() -> void:
	if not sounds.is_empty():
		return
	_create_room_buses()
	for key in CUES:
		sounds[key] = load("res://assets/audio/"+key+".wav")
	var wash: AudioStreamWAV = sounds.squall
	wash.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wash.loop_end = roundi(wash.mix_rate*wash.get_length())
	ambience = AudioStreamPlayer.new()
	ambience.stream = load("res://assets/audio/ambience.wav")
	if ambience.stream is AudioStreamWAV:
		ambience.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		ambience.stream.loop_end = 44100*12
	ambience.volume_db = -31
	ambience.bus = _room_bus
	_bed_levels[ambience] = ambience.volume_db
	ambience.volume_db += _ambience_db
	add_child(ambience)
	set_physics_process(enabled)
	# The main scene reads the player's settings and --mute later in _ready.
	_start_ambience.call_deferred()

func _start_ambience() -> void:
	if enabled and is_instance_valid(ambience) and ambience.stream != null and not ambience.playing:
		ambience.play()

func _create_room_buses() -> void:
	# Only sounds in this chamber enter its reverb. Keep puzzle tones dry.
	_room_bus = "EyesRoom_%d" % get_instance_id()
	_blocked_bus = "EyesBlocked_%d" % get_instance_id()
	_mix_bus = "EyesMix_%d" % get_instance_id()
	var mix := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(mix,_mix_bus)
	var compressor := AudioEffectCompressor.new()
	compressor.threshold = -25.0
	compressor.ratio = 3.6
	compressor.attack_us = 1150.0
	compressor.release_ms = 212.0
	compressor.gain = 2.0
	AudioServer.add_bus_effect(mix,compressor)
	AudioServer.set_bus_bypass_effects(mix,profile != NIGHT)
	var room := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(room,_room_bus)
	AudioServer.set_bus_send(room,_mix_bus)
	_reverb = AudioEffectReverb.new()
	_reverb.predelay_feedback = 0.12
	_reverb.damping = 0.63
	_reverb.wet = 0.17
	set_hall(_hall)
	AudioServer.add_bus_effect(room,_reverb)
	_wall_bus = "EyesWall_%d"%get_instance_id()
	_deep_bus = "EyesDeep_%d"%get_instance_id()
	_barrier(_blocked_bus,2200.0,-4.0,6.7,13.2)
	_barrier(_wall_bus,1490.0,-6.5,10.5,23.7)
	_barrier(_deep_bus,895.0,-10.0,15.2,32.4)
	_mute_room(not enabled or get_tree().paused)


func _barrier(bus: StringName, cutoff: float, gain: float, first: float, second: float) -> void:
	var index := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(index,bus)
	AudioServer.set_bus_send(index,_room_bus)
	AudioServer.set_bus_volume_db(index,gain)
	var filter := AudioEffectLowPassFilter.new()
	filter.cutoff_hz = cutoff
	AudioServer.add_bus_effect(index,filter)
	# Two low-level early reflections, fed forward only. The original
	# filtered onset stays on time so a cue cannot shift a warning window.
	var bounce := AudioEffectDelay.new()
	bounce.dry = 1.0
	bounce.feedback_active = false
	bounce.tap1_delay_ms = first
	bounce.tap2_delay_ms = second
	bounce.tap1_level_db = -15.0
	bounce.tap2_level_db = -21.0
	bounce.tap1_pan = 0.19
	bounce.tap2_pan = -0.25
	AudioServer.add_bus_effect(index,bounce)


func _trim(percent: float) -> float:
	return -100.0 if percent <= 0.0 else linear_to_db(clampf(percent*0.01,0.00001,1.0))


func configure_mix(output: int, effects: float, bed: float) -> void:
	var previous := profile
	profile = clampi(output,SPEAKERS,NIGHT)
	_effects_db = _trim(effects)
	_ambience_db = _trim(bed)
	if sounds.is_empty():
		return
	if previous != profile:
		var mix := AudioServer.get_bus_index(_mix_bus)
		AudioServer.set_bus_bypass_effects(mix,profile != NIGHT)
		for voice in _dry:
			voice.bus = _mix_bus if profile == NIGHT else &"Master"
		ears.clear()
		var camera := get_viewport().get_camera_3d()
		if profile == HEADPHONES and camera != null:
			for source in _spatial:
				if source.playing:
					ears.attach(source,camera,source.bus,_priorities.get(source,0))
	for voice in _bed_levels:
		voice.volume_db = _bed_levels[voice]+_ambience_db+_duck_db
	for voice in _effect_levels:
		voice.volume_db = _effect_levels[voice]+_effects_db


func _mute_room(muted: bool) -> void:
	var index := AudioServer.get_bus_index(_room_bus)
	if index > 0:
		AudioServer.set_bus_mute(index,muted)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED:
		_mute_room(not enabled or what == NOTIFICATION_PAUSED)

func rainfall(amount: float, seconds: float, point: Vector3) -> void:
	if not is_inside_tree() or get_tree().paused:
		return
	var slot := floori(seconds/12.)
	if amount<=.005 or _hall:
		if _rain_slot>=0:
			_rain_slot = -1
			for channel in ["squall","gutter_world"]:
				for voice in _voices.get(channel,[]):
					voice.stop()
		return
	var level := -21.+linear_to_db(clampf(amount,.005,1.))
	if _rain_slot<0 or (enabled and sounds.has("squall") and (not _voices.has("squall") or not _voices.squall[0].playing)):
		play("squall",1.,level)
	elif slot==_rain_slot+1 and amount>.36 and not foreground_active():
		play_at("gutter",point,.92+.037*posmod(slot,5),level+5.)
	_rain_slot = slot
	for voice in _voices.get("squall",[]):
		_bed_levels[voice] = level
		voice.volume_db = level+_duck_db+_ambience_db


func set_hall(active: bool) -> void:
	if active != _hall:
		_hall = active
		if active:
			rainfall(0.,0.,Vector3.ZERO)
		for key in ROOM_SOUNDS:
			for voice in _voices.get(key + "_world",[]):
				voice.stop()
		_room_timers = FIRST_SOUND.duplicate()
	_tune_room(false)


func _tune_room(side: bool) -> void:
	_side_room = side
	if _reverb==null:
		return
	_reverb.room_size = 0.39 if side else (0.56 if _hall else 0.78)
	_reverb.predelay_msec = 11.0 if side else (18.0 if _hall else 36.0)
	_reverb.wet = float(FINISH_WET.get(_realm,0.17))*(0.78 if side else 1.0)
	_reverb.damping = 0.79 if _realm in ["carnival","dollhouse"] else 0.63

# The room owns its visuals even when playback is disabled. Switching rooms
# also cuts off the previous impact and apparition without touching the result cue.
func set_room(room: Node3D, realm: String = "") -> void:
	_realm = realm
	_tune_room(false)
	_step_cue = STEP_FINISH.get(realm,"step")
	if is_instance_valid(_decay):
		_decay.activate(null)
	_decay = null
	if room != null:
		_decay = room.get_node_or_null("EnvironmentalDecay")
		if _decay != null:
			_decay.activate(self)

func stop_decay() -> void:
	for key in DECAY_RANGE:
		for voice in _voices.get(key + "_world",[]):
			voice.stop()

func footfall(actor: EyesSurvivor, loudness: float, clock: float) -> void:
	if wet_step(actor,loudness):
		return
	var pitch := 0.94 + 0.064 * sin(clock*2.7 + actor.global_position.x)
	var volume := -30.0 + loudness*9.0
	if actor.is_bot:
		play_at(_step_cue,actor.global_position + Vector3.UP*0.08,pitch,volume-1.0)
	else:
		play(_step_cue,pitch,volume)


func wet_step(actor: EyesSurvivor, loudness: float) -> bool:
	if not is_instance_valid(_decay) or not _decay.wet_step(actor.global_position,loudness,actor):
		return false
	var gain := -26.0+10.0*loudness
	if actor.is_bot:
		play_at("splash",actor.global_position,1.06-loudness*0.19,gain)
	else:
		play("splash",1.14-loudness*0.17,gain)
	return true

func foreground_active() -> bool:
	return _duck_left > 0.0

func local_pressure() -> float:
	return _decay.local_pressure() if is_instance_valid(_decay) else 0.0

func reserve_attention(seconds: float) -> void:
	if is_instance_valid(_decay):
		_decay.reserve_attention(seconds)

func available_for_illusion() -> bool:
	return not foreground_active() and (not is_instance_valid(_decay) or _decay.available_for_illusion())

func observe_player(delta: float, player: EyesSurvivor, seen: bool, allowed: bool) -> void:
	if is_instance_valid(_decay) and not get_tree().paused:
		_decay.observe_player(delta,player,seen,allowed)

# A single source follows the centre of the moving wing cloud. Both moving
# and fixed apparitions keep their original, independent ducking gain.
func track_illusion(key: String, point: Vector3, fade: float) -> void:
	for voice in _voices.get(key + "_world",[]):
		if not voice.playing:
			continue
		if fade <= 0.0:
			voice.stop()
		else:
			voice.global_position = point
			voice.volume_db = _bed_levels[voice] + _duck_db + _ambience_db + linear_to_db(fade)

func set_exertion(fraction: float) -> void:
	if not enabled or sounds.is_empty():
		return
	var effort := clampf(fraction,0.0,1.0)
	if effort == 0.0 and _effort > 0.0:
		for voice in _voices.get("breath",[]):
			voice.stop()
		_breath_left = 0.0
	_effort = effort

func _physics_process(delta: float) -> void:
	_duck_left = maxf(0.0,_duck_left-delta)
	var target := -12.0 if _duck_left > 0 else 0.0
	if _duck_db != target:
		_duck_db = move_toward(_duck_db,target,delta*(240.0 if target < 0 else 15.0))
		for bed in _bed_levels:
			bed.volume_db = _bed_levels[bed] + _duck_db + _ambience_db

	# These timers use simulation time and an independent RNG. Ambience never
	# advances a trial seed, consumes AI noise or keeps playing through pause.
	for key in ROOM_SOUNDS:
		_room_timers[key] -= delta
		if _room_timers[key] <= 0.0:
			var interval: Vector2 = ROOM_SOUNDS[key].interval
			_room_timers[key] = _rng.randf_range(interval.x,interval.y)
			var vents := HALL_VENTS if _hall else VENTS
			var source: Vector3 = vents[_rng.randi_range(0,vents.size()-1)]
			if _hall:
				if is_instance_valid(_decay) and _decay.portals:
					source.z = signf(source.z)*12.25
				source += HALL_CENTER
			play_at(key,source,_rng.randf_range(0.88,1.09),ROOM_SOUNDS[key].gain)

	_breath_left = maxf(0.0,_breath_left-delta)
	if _effort > 0.17 and _breath_left == 0.0:
		play("breath",lerpf(0.91,1.19,_effort),lerpf(-28.0,-14.0,_effort))
		_breath_left = lerpf(2.6,1.1,_effort)

	if profile == HEADPHONES and not ears.slots.is_empty():
		_head_timer -= delta
		if _head_timer <= 0.0:
			_head_timer = 1.0/30.0
			var camera := get_viewport().get_camera_3d()
			if camera != null:
				ears.follow(camera)

	_probe_left -= delta
	if _probe_left <= 0.0 and (not _spatial.is_empty() or _hall):
		_probe_left = 0.125
		_probe_sources()

func _probe_sources() -> void:
	rays_used = 0
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	if _hall and Realm.WIDTH.has(_realm):
		var inside: bool = absf(camera.global_position.x-HALL_CENTER.x)>Realm.WIDTH[_realm]+Realm.EXTENSION
		if _side_room!=inside:
			_tune_room(inside)
	var space := camera.get_world_3d().direct_space_state
	var budget := PROBE_BUDGET
	for i in range(_spatial.size()):
		var source := _spatial[_probe_index]
		_probe_index = (_probe_index + 1) % _spatial.size()
		if not source.playing:
			continue
		_route_source(source,camera.global_position,space)
		rays_used += paths.rays
		budget -= 1
		if budget == 0:
			break

func _route_source(source: AudioStreamPlayer3D, listener: Vector3, space: PhysicsDirectSpaceState3D) -> void:
	# Layer 1 is architecture. A small lift avoids counting the floor as
	# an obstacle for vents, floor traps and low summon anchors.
	var route := paths.classify(space,listener,source.global_position+Vector3.UP*0.15)
	# Safety-critical transients keep midrange energy across several walls.
	if route==Paths.Path.DEEP and _priorities.get(source,0)==2:
		route = Paths.Path.WALL
	var bus: StringName = [_room_bus,_blocked_bus,_wall_bus,_deep_bus][route]
	if profile == HEADPHONES and ears.route(source,bus):
		return
	if source.bus != bus:
		source.bus = bus

# Secondary mechanical transients use real instrument positions. Keep the
# objective signals independent of the listener's range and occlusion.
func machine(key: String, index := 0) -> void:
	match key:
		"float":
			play_at(key,EyesArena.STATIONS.silent+Vector3((index-2)*0.462,2.18,-0.223),1.0,-15.0)
		"pawl":
			play_at(key,EyesArena.STATIONS.relay+Vector3(0,1.85,0.741),1.0,-14.0)
		"treadle":
			play_at(key,EyesArena.STATIONS.echoes+Vector3((index-1.5)*0.341,1.858,0.414),1.0,-20.0)
		"tumbler":
			play_at(key,Vector3(0,1.91,-23.08),1.0,-11.0)


func play(key: String, pitch: float = 1.0, volume: float = -10.0) -> void:
	_play(key,Vector3.INF,pitch,volume)

func play_at(key: String, point: Vector3, pitch: float = 1.0, volume: float = -10.0) -> void:
	_play(key,point,pitch,volume)

func _play(key: String, point: Vector3, pitch: float, volume: float) -> void:
	if not is_inside_tree() or get_tree().paused:
		return
	captions.post(key,point,get_viewport().get_camera_3d())
	# The puzzle or threat reserves the player's attention even when muted.
	if is_instance_valid(_decay) and (key in FOREGROUND or key in INTERACTIONS or PLATE_FINISH.find_key(key) != null):
		_decay.reserve_attention(maxf(1.4,sounds[key].get_length()/pitch) if sounds.has(key) else 1.6)
	if not enabled or not sounds.has(key):
		return
	var spatial := point.is_finite()
	var steps: bool = key == "step" or STEP_FINISH.find_key(key) != null
	# Dry steps compete only with dry steps. Share the same two spatial
	# voices across finishes and keep the player's own pair independent.
	var channel := ("step" if steps else key) + ("_world" if spatial else "")
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(channel,-1000)) < (75 if steps else int(COOLDOWN_MS.get(key,0))):
		return
	var pool: Array = _voices.get(channel,[])
	var voice
	for candidate in pool:
		if not candidate.playing:
			voice = candidate
			break
	if voice == null:
		if pool.size() >= (2 if steps else int(VOICES.get(key,1))):
			return
		if spatial:
			voice = AudioStreamPlayer3D.new()
			# Linear attenuation across the observatory keeps nearby warnings legible.
			voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
			voice.max_distance = 15.0 if steps else DECAY_RANGE.get(key,65.0)
			_spatial.append(voice)
			_priorities[voice] = 2 if key in FOREGROUND else (0 if steps or key in ROOM_SOUNDS or key in DECAY_RANGE else 1)
		else:
			voice = AudioStreamPlayer.new()
		add_child(voice)
		pool.append(voice)
		_voices[channel] = pool
	if voice.stream != sounds[key]:
		voice.stream = sounds[key]
	if spatial:
		voice.global_position = point
		var camera := get_viewport().get_camera_3d()
		if profile != HEADPHONES or camera == null or not ears.attach(voice,camera,_room_bus,_priorities[voice]):
			voice.bus = _room_bus
		# Route the first transient immediately on the physics thread.
		if camera != null and Engine.is_in_physics_frame():
			_route_source(voice,camera.global_position,camera.get_world_3d().direct_space_state)
	elif steps or key in ["squall","splash","cut","checkpoint","deposit","drop","exit"]:
		voice.bus = _room_bus
	else:
		if voice not in _dry:
			_dry.append(voice)
		voice.bus = _mix_bus if profile == NIGHT else &"Master"
	if key in FOREGROUND:
		_duck_left = maxf(_duck_left,voice.stream.get_length()/pitch)
	if key in ROOM_SOUNDS or key in DECAY_RANGE or key == "breath":
		_bed_levels[voice] = volume
		volume += _duck_db+_ambience_db
	else:
		_effect_levels[voice] = volume
		volume += _effects_db
	voice.pitch_scale = pitch
	voice.volume_db = volume
	voice.play()
	_last_played[channel] = now

func set_enabled(value: bool) -> void:
	enabled = value
	set_physics_process(enabled and not sounds.is_empty())
	_mute_room(not enabled or (is_inside_tree() and get_tree().paused))
	if enabled:
		_start_ambience.call_deferred()
	else:
		_reset_voices()
		if is_instance_valid(ambience):
			ambience.stop()

func clear_effects() -> void:
	captions.clear()
	set_room(null)
	_reset_voices()

func _reset_voices() -> void:
	_rain_slot = -1
	for pool in _voices.values():
		for voice in pool:
			voice.stop()
	_last_played.clear()
	_room_timers = FIRST_SOUND.duplicate()
	_breath_left = 0.0
	_effort = 0.0
	_probe_left = 0.0
	_duck_left = 0.0
	_duck_db = 0.0
	for bed in _bed_levels:
		bed.volume_db = _bed_levels[bed]+_ambience_db

func _exit_tree() -> void:
	stop_all()

func stop_all() -> void:
	set_room(null)
	set_physics_process(false)
	for child in get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D:
			child.stop()
			child.stream = null
	ears.clear()
	_dry.clear()
	_effect_levels.clear()
	_voices.clear()
	_last_played.clear()
	_spatial.clear()
	_priorities.clear()
	_probe_index = 0
	_reverb = null
	_bed_levels.clear()
	sounds.clear()
	# Resolve by name again, since another scene can change bus indices.
	for bus in [_deep_bus,_wall_bus,_blocked_bus,_room_bus,_mix_bus]:
		var index := AudioServer.get_bus_index(bus)
		if index > 0:
			AudioServer.remove_bus(index)
