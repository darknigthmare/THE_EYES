extends RefCounted
## Mechanical and acoustic state of the south station. Identities never move
## in the score, only one carriage can move, and only at the checkpoint.

const ORIGINS: Array[Vector3] = [Vector3(-4.5,0,14),Vector3(-2,0,18),Vector3(2,0,18),Vector3(4.5,0,14)]
const NAMES: Array[String] = ["CROWN","SPIRE","HALO","VESSEL"]
# The inner pair must leave the entire foot of each low cabinet clear.
const RAIL := 2.5
const CLEARANCE := 1.31
const WARNING := 2.4
const TRAVEL := 1.35
const BEAT := .78
const BUDGET := 120.
const REST := 4.
const ALARM := 20.
const REACH := 2.4

var automatic := false
var timed := false
var remaining := 0.
var rest := 0.
var mark := -1
var warning := 0.
var moving := 0.
var travel := 0.
var muted := 0.
var preview := -1
var preview_left := 0.
var alarm_left := 0.


func start() -> void:
	if timed and remaining==0. and rest==0.:
		remaining = BUDGET


func locked() -> bool:
	return warning>0. or moving>0. or rest>0.


func position(index: int) -> Vector3:
	var origin := ORIGINS[index]
	if index==mark:
		origin.x += signf(origin.x)*travel
	return origin


static func end(index: int) -> Vector3:
	var origin := ORIGINS[index]
	return origin+Vector3.RIGHT*signf(origin.x)*RAIL


func at_rail(at: Vector3) -> int:
	if mark>=0:
		return -1
	var closest := REACH*REACH
	var index := -1
	for i in ORIGINS.size():
		var d := at.distance_squared_to(Geometry3D.get_closest_point_to_segment(at,ORIGINS[i],end(i)))
		if d<closest:
			index = i
			closest = d
	return index


func bank() -> void:
	if mark>=0:
		warning = WARNING


func request_preview() -> bool:
	if preview>=0 or locked():
		return false
	preview = 0
	preview_left = BEAT
	return true


func cancel_preview() -> void:
	preview = -1
	preview_left = 0.


func next_beat(delta: float) -> bool:
	if preview<0:
		return false
	preview_left -= delta
	if preview_left>0.:
		return false
	# A stalled renderer may skip a beat. Never burst several bells on one frame.
	var count := 1+floori(-preview_left/BEAT)
	preview_left += BEAT*count
	preview += count
	if preview>=4:
		cancel_preview()
		return false
	return true


func tick(delta: float) -> bool:
	muted = maxf(0.,muted-delta)
	alarm_left = maxf(0.,alarm_left-delta)
	if rest>0.:
		delta -= rest
		rest = maxf(0.,-delta)
		if delta<0.:
			return false
		remaining = BUDGET
	if remaining>0. and warning==0. and moving==0.:
		remaining -= delta
		if remaining<=0.:
			# One late frame must not emit a cascade of failures.
			var late := fposmod(-remaining,BUDGET+REST)
			rest = maxf(0.,REST-late)
			remaining = BUDGET+REST-late if rest==0. else 0.
			cancel_preview()
			return true
	return false


func advance(delta: float, clear: bool) -> String:
	# Leave the wheel where the brake caught it. A body crossing during the
	# move can never be pushed, crushed or used to stall the next phrase.
	if warning>0.:
		delta -= warning
		warning = maxf(0.,-delta)
		if delta<0.:
			return ""
		moving = TRAVEL
	if moving<=0.:
		return ""
	if not clear:
		moving = 0.
		return "brake"
	var started := moving==TRAVEL
	moving = maxf(0.,moving-delta)
	travel = RAIL*smoothstep(0.,TRAVEL,TRAVEL-moving)
	if moving==0.:
		return "arrived"
	return "runner" if started and delta>0. else ""
