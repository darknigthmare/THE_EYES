extends RefCounted
## Answer sheet and independent clock for Bridge of Illusions. Keys are
## physical slots. Only the engraved inserts in an unopened bank can move.
enum State { UNTESTED, CERTIFIED, WARNING, COLLAPSED, LOCKED }
const WINDOW := 120.
const HOLD := 1.
const CALL := 3.
const SWAP := .66
const AIM := 1.65
const DROP := 2.52
const RISE := 1.45
const LAG := .33
const HALF := Vector2(1.94,1.58)
var marks := PackedInt32Array([0,1,2,0,1,2,0,1,2])
var target := PackedInt32Array()
var tested := 0
var recorded := PackedInt32Array([-1,-1,-1])
var spent := 0
var chalk := -1
var warning := -1
var fallen := -1
var wheel := -1
var rising := 0.
var at_shelf := false
var left := WINDOW
var swapping := -1
var offset := -1
var wait := .0
var glare := -1
var row := 0
var occupied := 0
var drops := PackedFloat32Array([9.,9.,9.,9.,9.,9.,9.,9.,9.])


func _init(pattern: Array[int]) -> void:
	for bank in 3:
		target.append(pattern[bank*3]%3)


static func centre(key: int) -> Vector3:
	return Vector3(6*(key%3-1),0,7-7*floori(key/3.))


static func contains(key: int, point: Vector3, padding := 0.) -> bool:
	var relative := (point-centre(key)).abs()
	return relative.x<HALF.x+padding and relative.z<HALF.y+padding


func correct(key: int) -> bool:
	return marks[key]==target[floori(key/3.)]


func sound(key: int) -> void:
	tested |= 1<<key
	drops[key] = 0.


func known(key: int) -> bool:
	return bool(tested&(1<<key))


func state(key: int) -> State:
	if key<row*3:
		return State.LOCKED
	if key==fallen:
		return State.COLLAPSED
	if key==warning:
		return State.WARNING
	if known(key) and correct(key):
		return State.CERTIFIED
	return State.UNTESTED


func destination(key: int) -> int:
	if key<(row+1)*3 or key>=9 or swapping>=0:
		return -1
	var bank := floori(key/3.)
	if spent&(1<<bank) or (occupied|tested)&(1<<key):
		return -1
	for n in range(1,3):
		var other := bank*3+(key+n)%3
		if not (occupied|tested)&(1<<other) and (correct(key) or correct(other)):
			return other
	return -1


func order(key: int) -> bool:
	var other := destination(key)
	if other<0:
		return false
	swapping = key
	offset = other
	wait = CALL+SWAP
	spent |= 1<<floori(key/3.)
	return true


func cancel() -> void:
	swapping = -1
	offset = -1
	wait = 0.


func age(delta: float) -> String:
	for key in drops.size():
		if drops[key]<2.:
			drops[key] += delta
	if swapping<0:
		return ""
	if swapping<(row+1)*3 or (occupied|tested)&((1<<swapping)|(1<<offset)):
		cancel()
		return "caught"
	var before := wait
	wait = maxf(0.,wait-delta)
	if wait<=.00001:
		var old := marks[swapping]
		marks[swapping] = marks[offset]
		marks[offset] = old
		glare = offset if correct(swapping) else swapping
		cancel()
		return "latched"
	return "sliding" if before>SWAP and wait<=SWAP else ""


func fall(key: int) -> void:
	fallen = key
	warning = -1
	wheel = marks[key]
	at_shelf = false
	chalk = -1


func level() -> float:
	if fallen<0:
		return 0.
	return -DROP if rising<=0. else -DROP*smoothstep(0.,RISE,rising)


func rejoin() -> void:
	fallen = -1
	rising = .0
	at_shelf = false
	wheel = -1


func advance(lane: int) -> void:
	recorded[row] = lane
	row += 1
	if swapping>=0 and swapping<(row+1)*3:
		cancel()
	chalk = -1
	warning = -1
