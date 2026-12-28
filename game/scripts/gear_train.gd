extends RefCounted
## A differential transfers both teeth to the free hand when the other
## is pinned. Sum parity stays invariant across a clutch or offset change.

const EFFECTS: Array[Vector3i] = [Vector3i(1,1,0),Vector3i(0,1,1),Vector3i(1,0,1)]
const LETTER := ["A","B","C"]
const CYCLE := 150.
const GRIP := 9.
const COOPERATE := 12.
const NOTICE := 2.4
const REVERSE := 10.
# Lever B is 1.8 m from the protected 4 m spawn. Leave a useful
# strip of visible legal floor beyond the boundary for that handle.
const RADIUS := 2.85
const DISPLAY := 5.
const SECTORS := [2,3]

var timed := false
var persistent := false
var left := 0.
var saved: Array[int] = []
var pin := -1
var owner := 0
var grip := 0.
var assisted := false
var warned := -1
var warning := 0.
var reversed_lever := -1
var remaining := 0.
var covered := false
var example := -1
var preview_left := 0.
var version := 0


func start() -> void:
	if left<=0. and timed:
		left = CYCLE


func clear_pin() -> void:
	if pin>=0:
		version += 1
	pin = -1
	owner = 0
	grip = 0.


func operate(lever: int, actor: int) -> void:
	start()
	clear_example()
	if lever==pin:
		clear_pin()
		return
	pin = lever
	owner = actor
	grip = 0. if persistent else GRIP
	version += 1


func sample() -> void:
	start()
	example = (example+1)%6
	preview_left = DISPLAY


func clear_example() -> void:
	example = -1
	preview_left = 0.


func overlap(actor: int, lever: int) -> bool:
	if not timed or assisted or pin<0 or actor<=0 or actor==owner or EFFECTS[lever][pin]==0:
		return false
	assisted = true
	left += COOPERATE
	return true


func offset(lever: int) -> bool:
	if lever<0 or lever>=3 or warned>=0 or reversed_lever>=0:
		return false
	warned = lever
	warning = NOTICE
	return true


func finish() -> void:
	clear_pin()
	clear_example()
	left = 0.
	reversed_lever = -1
	warned = -1
	warning = 0.
	remaining = 0.
	covered = false


func tick(delta: float) -> bool:
	if example>=0:
		preview_left = maxf(0.,preview_left-delta)
		if preview_left<=0.:
			clear_example()
	if pin>=0 and not persistent:
		grip = maxf(0.,grip-delta)
		if grip<=0.:
			clear_pin()
	var time_left := delta
	if warned>=0:
		var step := minf(warning,time_left)
		time_left -= step
		warning -= step
		if warning<=0.:
			reversed_lever = warned
			warned = -1
			remaining = REVERSE
			version += 1
	if reversed_lever>=0:
		remaining = maxf(0.,remaining-time_left)
		if remaining<=0.:
			reversed_lever = -1
			version += 1
	if left>0.:
		left -= delta
		if left<=0.:
			left = CYCLE-fposmod(-left,CYCLE)
			return true
	return false


func teeth(lever: int) -> Vector3i:
	var change := EFFECTS[lever]
	if pin>=0 and change[pin]!=0:
		var free := (lever+1)%3 if lever==pin else lever
		change[pin] = 0
		change[free] = 2
	return -change if reversed_lever==lever else change


func label(lever: int) -> String:
	var moves := teeth(lever)
	var words: Array[String] = []
	for n in 3:
		if moves[n]!=0:
			words.append(LETTER[n]+("%+d"%moves[n]))
	return "   ".join(words)


func status() -> String:
	if warned>=0:
		return "%s REVERSES IN %.1f s"%[LETTER[warned],warning]
	if reversed_lever>=0:
		return "%s REVERSED   %.1f s"%[LETTER[reversed_lever],remaining]
	if pin>=0:
		return "%s HELD"%LETTER[pin] if persistent else "%s HELD   %.1f s"%[LETTER[pin],grip]
	if saved.size()>0:
		return "BANK   %d  %d  %d"%saved
	return "SIX DIVISIONS"
