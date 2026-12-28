extends RefCounted
## State shared by both readings of the tablet, the physical inscriptions
## and the counterplay. Never advance these timers from a render callback.

const NAMES := ["TOOTH","KNOT","KEY","THORN","NAIL"]
const CYCLE := 120.
const READING := 10.
const TAG := 15.
const NOTICE := 2.4
const TURN := 8.
const REACH := 2.35
const BOARD_WIDTH := 2.12
const BOARD_MIN := 1.4
const BOARD_MAX := 3.17
const DISTANCE := 3.12
const WIDTH := 2.4
const HEIGHT := 3.1
const RISE := 1.8
const PROCESSION := 8.
const MOURNING := 12.
const SLOW := .5

var timed := false
var left := 0.
var read_left := 0.
var marked := -1
var expiry := 0.
var serial := 0
var threatened := -1
var version := -1
var opening := 0.
var turning := 0.
var start_angle := 0.
var approach := 0.
var passage := 0
var smoke := -1
var spent := 0.


func start() -> void:
	if left<=0. and timed:
		left = CYCLE


func label(id: int) -> String:
	return "%d  %s"%[id+1,NAMES[id]]


func tablet(order: Array[int]) -> String:
	var words := PackedStringArray()
	for id in order:
		words.append(label(id))
	return "  ›  ".join(words)


func inscription(order: Array[int], id: int) -> String:
	var i := order.find(id)
	return "BEGIN HERE" if i==0 else "AFTER  "+label(order[i-1])


func tag(id: int) -> void:
	marked = -1 if marked==id else id
	expiry = TAG if marked>=0 else 0.


func change() -> void:
	serial += 1
	threatened = -1
	version = -1


func ready() -> void:
	left = 0.
	passage += 1
	approach = RISE+PROCESSION


func failure(id: int) -> void:
	change()
	smoke = id
	spent = 1.65
	approach = 0.
	marked = -1
	expiry = 0.


func finish() -> void:
	change()
	marked = -1
	expiry = 0.
	read_left = 0.
	left = 0.
	opening = 0.
	turning = 0.
	approach = 0.


func tick(delta: float) -> bool:
	read_left = maxf(0.,read_left-delta)
	expiry = maxf(0.,expiry-delta)
	if expiry<=0.:
		marked = -1
	approach = maxf(0.,approach-delta)
	spent = maxf(0.,spent-delta)
	var rest := delta
	if opening>0.:
		var step := minf(opening,delta)
		rest -= step
		opening -= step
		if opening<=0.:
			turning = TURN
	turning = maxf(0.,turning-rest)
	if left<=0.:
		return false
	left = maxf(0.,left-delta)
	return left<=0.


func curtain(angle: float) -> void:
	start_angle = angle
	opening = NOTICE


func heading() -> float:
	return start_angle-TAU*turning/TURN


# An opaque, walk-through screen. Intersect the actual rectangle on the
# moving radius, in either direction. A floor trace can pass under its hem.
static func tablet_blocks(origin: Vector3, target: Vector3, centre: Vector3) -> bool:
	var signed_a := origin.z-centre.z
	var signed_b := target.z-centre.z
	# Targeting the inscription itself is allowed from either side.
	if signed_a*signed_b>=0.:
		return false
	var hit := origin.lerp(target,signed_a/(signed_a-signed_b))-centre
	return absf(hit.x)<BOARD_WIDTH*.5 and hit.y>=BOARD_MIN and hit.y<=BOARD_MAX


func crosses(origin: Vector3, target: Vector3, centre: Vector3) -> bool:
	if turning<=0.:
		return false
	var along := Vector3.BACK.rotated(Vector3.UP,heading())
	var a := origin-centre
	var span := target-origin
	var den := span.dot(along)
	if absf(den)<.00001:
		return false
	var u := (DISTANCE-a.dot(along))/den
	if u<=0. or u>=1.:
		return false
	var hit := a+span*u
	return hit.y>=.06 and hit.y<=HEIGHT and absf(hit.dot(Vector3.UP.cross(along)))<=WIDTH*.5
