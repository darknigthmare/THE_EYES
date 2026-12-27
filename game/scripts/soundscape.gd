class_name EyesSoundscape
extends Node

# Each cue has its own voices so footsteps and pickups cannot steal a hazard.
const CUES = [
	"step","warning","seal","fail","echo","pickup","blink","heartbeat",
	"tension","trap","retract","mark","shadow","checkpoint","deposit","drop",
	"cut","exit","sight","hidden","hurt","recover","victory","defeat"
]
const VOICES = {"echo":4, "pickup":2, "step":2, "warning":2, "seal":3, "deposit":2}
const COOLDOWN_MS = {"step":75, "pickup":80, "hurt":120, "fail":120, "warning":100}

var enabled: bool = true
var ambience: AudioStreamPlayer
var sounds: Dictionary = {}
var _voices: Dictionary = {}
var _last_played: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if DisplayServer.get_name() == "headless":
		return
	_load_palette()

func _load_palette() -> void:
	for key in CUES:
		sounds[key] = load("res://assets/audio/"+key+".wav")
	ambience = AudioStreamPlayer.new()
	ambience.stream = load("res://assets/audio/ambience.wav")
	if ambience.stream is AudioStreamWAV:
		ambience.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		ambience.stream.loop_end = 44100*12
	ambience.volume_db = -22
	add_child(ambience)
	# The main scene reads the player's settings and --mute later in _ready.
	_start_ambience.call_deferred()

func _start_ambience() -> void:
	if enabled and is_instance_valid(ambience) and ambience.stream != null and not ambience.playing:
		ambience.play()

func play(key: String, pitch: float = 1.0, volume: float = -10.0) -> void:
	_play(key,Vector3.INF,pitch,volume)

func play_at(key: String, point: Vector3, pitch: float = 1.0, volume: float = -10.0) -> void:
	_play(key,point,pitch,volume)

func _play(key: String, point: Vector3, pitch: float, volume: float) -> void:
	if not enabled or not sounds.has(key) or not is_inside_tree() or get_tree().paused:
		return
	var spatial := point.is_finite()
	var channel := key + ("_world" if spatial else "")
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(channel,-1000)) < int(COOLDOWN_MS.get(key,0)):
		return
	var pool: Array = _voices.get(channel,[])
	var voice
	for candidate in pool:
		if not candidate.playing:
			voice = candidate
			break
	if voice == null:
		if pool.size() >= int(VOICES.get(key,1)):
			return
		if spatial:
			voice = AudioStreamPlayer3D.new()
			# Linear attenuation across the observatory keeps nearby warnings legible.
			voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
			voice.max_distance = 65.0
		else:
			voice = AudioStreamPlayer.new()
		voice.stream = sounds[key]
		add_child(voice)
		pool.append(voice)
		_voices[channel] = pool
	if spatial:
		voice.global_position = point
	voice.pitch_scale = pitch
	voice.volume_db = volume
	voice.play()
	_last_played[channel] = now

func set_enabled(value: bool) -> void:
	enabled = value
	if enabled:
		_start_ambience.call_deferred()
	else:
		clear_effects()
		if is_instance_valid(ambience):
			ambience.stop()

func clear_effects() -> void:
	for pool in _voices.values():
		for voice in pool:
			voice.stop()
	_last_played.clear()

func _exit_tree() -> void:
	stop_all()

func stop_all() -> void:
	for child in get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D:
			child.stop()
			child.stream = null
	_voices.clear()
	_last_played.clear()
	sounds.clear()
