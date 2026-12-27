extends RefCounted
## Analytic spherical head, not an individualized HRTF. Each mono source
## keeps Godot's distance attenuation. Its two ear paths precede the room.
## The pool is bounded, with ordinary speaker panning on overflow.

const LIMIT := 6
const RADIUS := 0.0875
const SPEED := 343.0
const BASE_DELAY_MS := 1.0

var slots: Array[Dictionary] = []


func _new_slot() -> Dictionary:
	var index := AudioServer.bus_count
	var bus := StringName("EyesEars_%d_%d" % [get_instance_id(),slots.size()])
	AudioServer.add_bus()
	AudioServer.set_bus_name(index,bus)
	var ears := AudioEffectDelay.new()
	ears.dry = 0.0
	ears.tap1_pan = -1.0
	ears.tap2_pan = 1.0
	ears.feedback_active = false
	AudioServer.add_bus_effect(index,ears)
	# Short, feed-forward two-tap filter. Only the far ear loses treble.
	var shadow := AudioEffectDelay.new()
	shadow.dry = 0.63
	shadow.tap1_pan = -1.0
	shadow.tap2_pan = 1.0
	shadow.tap1_level_db = linear_to_db(0.37)
	shadow.tap2_level_db = shadow.tap1_level_db
	shadow.feedback_active = false
	AudioServer.add_bus_effect(index,shadow)
	var pinna := AudioEffectNotchFilter.new()
	pinna.resonance = 1.12
	AudioServer.add_bus_effect(index,pinna)
	var back := AudioEffectLowPassFilter.new()
	AudioServer.add_bus_effect(index,back)
	var slot := {"bus":bus,"ears":ears,"shadow":shadow,"pinna":pinna,"back":back,
		"source":null,"priority":0,"send":&"Master","direction":Vector3.INF}
	slots.append(slot)
	return slot


func attach(source: AudioStreamPlayer3D, listener: Camera3D, send: StringName, priority: int = 0) -> bool:
	var available := {}
	for slot in slots:
		if slot.source == source:
			available = slot
			break
		if not is_instance_valid(slot.source) or not slot.source.playing:
			available = slot
	if available.is_empty() and slots.size() == LIMIT:
		# A warning may take the ear filters from a vent. Its previous
		# owner keeps playing on its ordinary 3D bus without a restart.
		var least := priority
		for slot in slots:
			if slot.priority < least:
				available = slot
				least = slot.priority
		if available.is_empty():
			return false
	elif available.is_empty():
		available = _new_slot()
	if is_instance_valid(available.source) and available.source != source:
		_detach(available)
	available.source = source
	available.priority = priority
	source.panning_strength = 0.0
	source.bus = available.bus
	_route(available,send)
	_orient(available,listener)
	return true


func route(source: AudioStreamPlayer3D, send: StringName) -> bool:
	for slot in slots:
		if slot.source == source:
			_route(slot,send)
			return true
	return false


func _route(slot: Dictionary, send: StringName) -> void:
	if slot.send != send:
		slot.send = send
		AudioServer.set_bus_send(AudioServer.get_bus_index(slot.bus),send)


func _orient(slot: Dictionary, camera: Camera3D) -> void:
	var local := camera.to_local(slot.source.global_position).normalized()
	if local.distance_squared_to(slot.direction) < 0.000035:
		return
	slot.direction = local
	var azimuth := clampf(local.x,-1.0,1.0)
	var left := maxf(0.0,azimuth)
	var right := maxf(0.0,-azimuth)
	# Woodworth's path difference for sound arriving around a sphere.
	var lag := 1000.0*RADIUS/SPEED*(absf(azimuth)+asin(absf(azimuth)))
	var ears: AudioEffectDelay = slot.ears
	ears.tap1_delay_ms = BASE_DELAY_MS+(lag if left > 0 else 0.0)
	ears.tap2_delay_ms = BASE_DELAY_MS+(lag if right > 0 else 0.0)
	ears.tap1_level_db = -4.7*left
	ears.tap2_level_db = -4.7*right
	var shadow: AudioEffectDelay = slot.shadow
	shadow.tap1_delay_ms = left*0.105
	shadow.tap2_delay_ms = right*0.105
	# A broad pinna notch follows elevation. Sound arriving behind the
	# listener is duller, even when both ears are equidistant.
	var behind := maxf(0.0,local.z)
	slot.pinna.cutoff_hz = 8430.0+2410.0*local.y-1570.0*behind
	slot.back.cutoff_hz = 16400.0-9460.0*behind


func follow(listener: Camera3D) -> void:
	for slot in slots:
		if is_instance_valid(slot.source) and slot.source.playing:
			_orient(slot,listener)


func _detach(slot: Dictionary) -> void:
	if is_instance_valid(slot.source):
		slot.source.bus = slot.send
		slot.source.panning_strength = 1.0
	slot.source = null


func clear() -> void:
	for slot in slots:
		_detach(slot)
		var index := AudioServer.get_bus_index(slot.bus)
		if index > 0:
			AudioServer.remove_bus(index)
	slots.clear()
