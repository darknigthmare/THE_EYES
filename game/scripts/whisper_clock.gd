extends RefCounted
## Compact route only. The timer belongs to the team. Each carrier has
## a separate needle driven by in-game footfalls. No microphone sampling.
const CYCLE := 120.0
const TRIP := 0.70
const GRACE := 1.2
const RING := 3.5
const TIMEOUT := 3
const NONE := -1
var remaining := 0.0
var strain := PackedFloat32Array([0.,0.,0.])
var grace := PackedFloat32Array([0.,0.,0.])
var quiet := PackedFloat32Array([0.,0.,0.])
var ringing := 0.0
var serial := 0
var source := Vector3.ZERO
var recalled := NONE


func reset() -> void:
	remaining = 0.0
	strain.fill(0.0)
	grace.fill(0.0)
	quiet.fill(0.0)
	ringing = 0.0
	serial = 0
	source = Vector3.ZERO
	recalled = NONE


func release(index: int) -> void:
	strain[index] = 0.0
	grace[index] = 0.0
	quiet[index] = 0.0


func footstep(index: int, loudness: float) -> bool:
	if remaining<=0.0 or ringing>0.0 or index not in [0,1,2] or not is_finite(loudness) or loudness<=0.25:
		return false
	# A walk settles before the next step. A running stride keeps adding
	# strain. Quiet Step and crouch do not charge the glass.
	strain[index] = minf(1.,strain[index]+(minf(1.,loudness)-0.25)*0.56)
	if loudness>0.45:
		quiet[index] = 0.0
	if strain[index]<TRIP or grace[index]>0.0:
		return false
	grace[index] = GRACE
	return true


func advance(delta: float) -> int:
	if remaining<=0.0 or delta<=0.0:
		return NONE
	ringing = maxf(0.,ringing-delta)
	remaining -= delta
	if remaining<=0.0:
		remaining = CYCLE
		# An overflow just before the deadline already sounded this cycle.
		return NONE if ringing>0.0 else TIMEOUT
	for i in 3:
		if strain[i]<=0.0 and grace[i]<=0.0:
			continue
		strain[i] = maxf(0.,strain[i]-delta*0.32)
		if grace[i]<=0.0:
			continue
		quiet[i] += delta
		# Walking or pausing for half a second interrupts the warning.
		# Compare the two deadlines even on slow frames.
		if quiet[i]>=0.52 and quiet[i]-0.52>=delta-grace[i]:
			release(i)
			continue
		grace[i] = maxf(0.,grace[i]-delta)
		if grace[i]<=0.0:
			return i
	return NONE


func strike(origin: Vector3) -> void:
	serial += 1
	ringing = RING
	recalled = NONE
	source = origin
	for i in 3:
		release(i)


# Local and team readouts have the same shape. Never replicate the other
# carriers' needles or a list of their IDs. An inactive trial costs no rows.
func view(index: int) -> Array:
	if remaining<=0.0:
		return []
	var held := index in [0,1,2]
	return [remaining,strain[index] if held else 0.,grace[index] if held else 0.,
		ringing,recalled if ringing>0.0 else NONE]


func pulse() -> Array:
	return [serial,source] if ringing>0.0 else []
