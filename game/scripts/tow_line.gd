extends RefCounted
## Pure T03 constraint. The operator moves under their own input. The line
## can tax a stride, but never changes a character's transform or velocity.
const SLACK := .86
const SPEED := 2.8
const TAUT := 3.2
const LONG := 4.12
const CUT := 6.85
const BITE := 8.
const LOAD_SECONDS := 1.65
const HAUL := 1.48
const HAUL_SPEED := 5.4
const CONTACT := 2.
const TRAY := 4.2
const NOTICE := 2.4
const SWEEP := 4.25
const HALF := 7.65
const SWEEP_RADIUS := .67
const SWEEP_LIFT := 1.31
const REACH := 2.6
const SEEK := 9.
const LIFT := 1.24
const BELOW := -.17
enum Fall { CLEAR, DRIVER, HELPER }
const BAND := [0.,-4.,4.,0.]
enum Code { OK, RELEASE, EDGE, STRAIN }
var near := Vector3.ZERO
var far := Vector3.ZERO
var point := Vector3.ZERO
var meter := 0.
var drag := 1.
var reach := 0.
var was_taut := false
var ratchet := 0.
var wound := false
var paired := false
var sweep_used := false
var until := 0.
var side := 1.
var nicked := false
var caught := 0.
var fall := Fall.CLEAR
var lifting := false
var lift_left := 0.


static func post(i: int) -> Vector3:
	return Vector3(BAND[i],0,11-7*i)


func set_course(i: int) -> void:
	near = post(i)
	far = post(i+1)
	reset()


func reset() -> void:
	point = near
	drag = 1.
	meter = 0.
	reach = 0.
	ratchet = 0.
	caught = 0.
	clear_tray()
	was_taut = false
	paired = false


func clear_tray() -> void:
	fall = Fall.CLEAR
	lifting = false
	lift_left = 0.


func catch(who: int) -> void:
	if fall!=Fall.CLEAR:
		return
	fall = who
	lifting = false
	lift_left = LIFT
	meter = 0.


func draw_up() -> bool:
	if lifting or fall==Fall.CLEAR:
		return false
	lifting = true
	return true


func winch() -> bool:
	if wound or paired:
		return false
	wound = true
	ratchet = HAUL
	return true


func mark(from: float) -> bool:
	if sweep_used or not is_finite(from):
		return false
	side = -1. if from<0. else 1.
	sweep_used = true
	until = NOTICE+SWEEP
	return true


func middle() -> Vector3:
	return (near+far)*.5


func arm() -> Vector3:
	var t := clampf(1.-until/SWEEP,0.,1.)
	return Vector3(lerpf(HALF,-HALF,t)*side,SWEEP_LIFT,middle().z)


func sweep_tick(delta: float) -> bool:
	if until<=0.:
		return false
	var before := until
	until = maxf(0.,before-delta)
	return before>SWEEP and until<=SWEEP and until>0.


func ready() -> bool:
	return fall==Fall.CLEAR and point.distance_squared_to(far)<=CONTACT*CONTACT


func follow(delta: float, at: Vector3, low: bool) -> int:
	# A discontinuity releases the hitch at the last bank. A late frame or
	# external relocation can never stand in for sustained strain.
	var gap := at.distance_to(point)
	if gap>CUT:
		return Code.RELEASE
	var off := at.distance_to(Geometry3D.get_closest_point_to_segment(at,near,far))
	if off>TRAY:
		return Code.EDGE
	if fall!=Fall.CLEAR:
		drag = .36
		reach = gap
		if lifting:
			lift_left = maxf(0.,lift_left-delta)
		return Code.OK
	if not paired:
		var close := at.distance_squared_to(far)<=CONTACT*CONTACT
		var fast := minf(delta,ratchet)
		var walk := SPEED*(delta-fast)+HAUL_SPEED*fast
		point = point.move_toward(far if close else at,walk if close else minf(walk,maxf(0.,gap-SLACK)))
	ratchet = maxf(0.,ratchet-delta)
	caught = maxf(0.,caught-delta)
	reach = at.distance_to(point)
	if not nicked and not low and until>0. and until<=SWEEP and arm().slide(Vector3.UP).distance_to(at)<=SWEEP_RADIUS:
		caught = .82
		nicked = true
		meter = minf(.85,meter+.29)
	drag = 1.-.33*smoothstep(TAUT,4.82,reach)
	if caught>0.:
		drag = minf(drag,.62)
	if reach>LONG:
		meter = minf(1.,meter+minf(delta,.1)/LOAD_SECONDS)
	elif reach<TAUT:
		meter = maxf(0.,meter-delta*.76)
	return Code.STRAIN if meter>=1. else Code.OK


func status() -> String:
	if fall==Fall.HELPER:
		return "Winch running · Wait for your partner." if lifting else "Partner in tray · R at the winch."
	if fall==Fall.DRIVER:
		return "Your partner is winding. Walk up the slope."
	if until>SWEEP:
		return "Sweep in %.1fs · Crouch or stay clear."%(until-SWEEP)
	if until>0. and not nicked:
		return "Crouch under the moving shuttle."
	if caught>0.:
		return "Caught · Ease the line."
	if ratchet>0.:
		return "Hauling %.1fs · Let it run in."%ratchet
	if reach>=LONG:
		return "Overload · Stop now to avoid injury."
	if reach>=TAUT:
		return "Pulling tight · Slow down or wait."
	if ready():
		return "E at SECURE to lock both ends."
	return "Keep pace with your partner." if paired else "Walk slowly."
