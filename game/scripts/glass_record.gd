extends RefCounted
## A sealed answer sheet, one mark from the traveller and one purchased
## imitation per gallery. Neither lamps nor reflection textures are inputs.
const WINDOW := 120.
const TURN := ["LEFT","RIGHT"]
const RECESS := 1.53
const LIFT := 2.92
const TRAVEL := 1.09
const CLEARANCE := 2.08
const HALF := 1.09
const PASS := .81
const CALL := 2.4
const DECOY := 3.65
const WARNING := .76
const RELEASE := 1.48
const LINGER := .58
const AIM := 2.29
var truth := PackedInt32Array()
var source := PackedInt32Array()
var locked := PackedInt32Array([-1,-1,-1])
var travel := PackedFloat32Array([0.,0.,0.])
var spent := PackedByteArray([0,0,0])
var row := 0
var mistake := -1
var phantom := .0
var false_frame := -1
var delay := 0.
var chalk := -1
var left := WINDOW
var at_lip := false


func _init(pattern: Array[int]) -> void:
	for i in 3:
		truth.append(pattern[i*3]%3)
		source.append(pattern[i*3+1]%2)


static func frame(bank: int, lane: int) -> Vector3:
	return Vector3(6*(lane-1),0,7-7*bank-RECESS)


func side(bank: int, lane: int) -> int:
	return 1-source[bank] if lane==(truth[bank]+1)%3 else source[bank]


func scratched(bank: int, lane: int) -> bool:
	return lane!=(truth[bank]+2)%3


func evidence(lane: int) -> String:
	return TURN[side(row,lane)]+(" / scratch" if scratched(row,lane) else " / smooth")


func unmark(lane: int) -> void:
	if lane==false_frame:
		delay = 0.
		false_frame = -1


func open(lane: int) -> bool:
	if row>=3 or lane<0 or lane>=3 or locked[row]>=0 or phantom>0.:
		return false
	if lane==truth[row]:
		locked[row] = lane
		unmark(false_frame)
		return true
	chalk = -1
	mistake = lane
	phantom = WARNING+RELEASE+LINGER
	return false


func accepts(lane: int) -> bool:
	return row<3 and lane>=0 and lane<3 and not spent[row] and locked[row]<0 and phantom<=0.


func mark(lane: int) -> bool:
	if not accepts(lane):
		return false
	spent[row] = 1
	delay = CALL+DECOY
	false_frame = lane
	return true


func active() -> int:
	if phantom>0. and phantom<=RELEASE+LINGER:
		return mistake
	if delay>0. and delay<=DECOY:
		return false_frame
	return -1


func tick(delta: float) -> int:
	if row>=3 or not is_finite(delta) or delta<=0.:
		return -1
	if locked[row]>=0:
		travel[row] = minf(TRAVEL,travel[row]+delta)
	var before := active()
	phantom = maxf(0.,phantom-delta)
	delay = maxf(0.,delay-delta)
	if phantom<=0.:
		mistake = -1
	if delay<=0.:
		false_frame = -1
	return active() if active()!=before else -1


func height(bank: int) -> float:
	return LIFT*smoothstep(0.,TRAVEL,travel[bank])


func cross(feet: Vector3, grounded: bool) -> bool:
	if row>=3 or locked[row]<0 or height(row)<CLEARANCE:
		return false
	var d := feet-frame(row,locked[row])
	if not feet.is_finite() or not grounded or absf(d.x)>PASS or absf(d.z)>1.24:
		at_lip = false
		return false
	if d.z>=.0 and d.z<1.17:
		at_lip = true
	if at_lip and d.z<=-.43:
		at_lip = false
		travel[row] = TRAVEL
		chalk = -1
		row += 1
		return true
	return false


func pin(lane: int) -> bool:
	if row>=3 or lane<0 or lane>=3 or locked[row]>=0 or phantom>0.:
		return false
	chalk = -1 if chalk==lane else lane
	return true


func instruction() -> String:
	if row>=3:
		return "Gallery clear."
	if locked[row]>=0:
		return "Keep clear while the sash rises." if height(row)<CLEARANCE else "Walk through the open frame."
	if phantom>RELEASE+LINGER:
		return "Step back · A double is coming."
	if phantom>0.:
		return "Reflection loose · %.1fs"%phantom
	if delay>DECOY:
		return "False witness at frame %d in %.1fs."%[false_frame+1,delay-DECOY]
	if delay>0.:
		return "Read the etching. E clears a double."
	if chalk>=0:
		return "Marked %d · R to move the mark."%(chalk+1)
	return "E to inspect · E again to open."
