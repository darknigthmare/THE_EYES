extends RefCounted
## Four inspected plans. A bit is an admitted west, middle or east
## crossing. Service aisles south and north of the row never move.
const PLANS := [1,2,4,3]
const LEGENDS := ["WEST","MIDDLE","EAST","WEST + MIDDLE"]
const PRIMARY := [0,1,2,1]
const PERIOD := 6.0
const NOTICE := 2.4
const TRAVEL := .84
const EPS := .000001
var plan := 0
var left := PERIOD
var advanced := false
var urgent := false


func start(first: int) -> void:
	plan = first
	left = PERIOD
	urgent = false


func admits(lane: int, future := false) -> bool:
	return (PLANS[(plan+int(future))%PLANS.size()] & (1<<lane))!=0


func next() -> int:
	return (plan+1)%PLANS.size()


func can_advance() -> bool:
	return not advanced and left>NOTICE+TRAVEL


func accelerate() -> bool:
	if not can_advance():
		return false
	advanced = true
	urgent = true
	left = NOTICE
	return true


# Bit 0 starts the warning, bit 1 announces a new set of admissions.
# Skip stale warning events after a long step spanning whole shifts.
func tick(delta: float) -> int:
	var before := left
	left -= delta
	if left>EPS:
		return int(before>NOTICE+EPS and left<=NOTICE+EPS)
	var count := 1+floori((EPS-left)/PERIOD)
	left += count*PERIOD
	plan = (plan+count)%PLANS.size()
	urgent = false
	return 2+int(left<=NOTICE+EPS)


func prompt() -> String:
	return "Cross %s · Shift in %.1fs\n%sNext opening: %s"%[
		LEGENDS[plan],left,"EARLY  /  " if urgent else "",LEGENDS[next()]]
