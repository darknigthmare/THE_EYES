extends RefCounted
## Security glass has no mass in the acoustic model. A full shield has a
## steel back and two cheeks. Their inner faces also bound the safe pocket.
enum Masking { OPEN, BRITTLE, ARMED, SHATTERED, LOW, FULL }
const WINDOW := 90.
const PERIOD := 4.
const TRIM := .6
const ALARM := 2.4
const SPLINTERS := 2.85
const REACH := 1.71
const PULSE_HIT := 8.
const CHIP_HIT := 6.
const GRACE := 7.
const LOW := 1.18
const HIGH := 2.16
const BACK := -1.12
const CHEEK := 1.36
const HALF := 1.30
const DEPTH := 1.90
const HORN := 5.85
const MOUTH := -13.32
const SPREAD := 6.8
const LABEL := ["OPEN FRAME","GLASS","FRACTURE","BROKEN","LOW SHIELD","SHIELD"]
var home := PackedInt32Array()
var row := 0
var time := WINDOW
var miss := 0
var active := false
var broken := 0
var arm := .0
var debris := .0
var echo := false
var false_used := false
var side := 0
var latch := .0
var saved := 0
var play := .0
var phase := .0
var emitted := false
var off := false


func _init(pattern: Array[int]) -> void:
	for i in 3:
		home.append(pattern[3*i]%3)


static func horn(edge: int) -> Vector3:
	return Vector3(HORN*edge,0,MOUTH)


static func station(bank: int, index: int) -> Vector3:
	return Vector3(6.*(index-1),0,7.-7.*bank)


func screen() -> Vector3:
	return station(row,(home[row]+1)%3)


func panel(index: int) -> Masking:
	if index==home[row]:
		return Masking.LOW if row==1 and latch<=0. else Masking.FULL
	if index!=(home[row]+1)%3:
		return Masking.OPEN
	if broken&(1<<row):
		return Masking.SHATTERED
	return Masking.ARMED if arm>0. else Masking.BRITTLE


func shelter(local: Vector3, low: bool) -> bool:
	if row>=3 or (panel(home[row])==Masking.LOW and not low):
		return false
	var delta := local-station(row,home[row])
	return absf(delta.y)<.2 and absf(delta.x)<HALF and delta.z>BACK+.06 and delta.z<=DEPTH


func duration() -> float:
	return PERIOD+side*TRIM


func holds(index: int) -> bool:
	return row==1 and index==home[row] and latch<=0. and not off


func shutter(r,index: int) -> bool:
	if not holds(index):
		return false
	latch = GRACE
	r.cue.emit("baffle",station(row,index))
	r.feedback = "Shutter raised. Full cover for seven seconds."
	return true


func order(r,choice: String) -> void:
	match choice:
		"west","east":
			side = 1 if choice=="east" else -1
			r.feedback = "%s horn set. Wave travel %.1f s."%[choice.capitalize(),duration()]
			r.cue.emit("resonator",horn(side))
		"fracture":
			arm = ALARM
			r.feedback = "Cracked glass. Clear the marked circle."
			r.cue.emit("strain_glass",screen())
		"reflect":
			echo = true
			false_used = true
			r.feedback = "Reflected wave. Follow the paired edge."
			r.cue.emit("undertow",horn(source()))


func source() -> int:
	return side if side!=0 else (1 if row%2 else -1)


func begin(r,_index: int) -> void:
	if row==3:
		off = true
		r.cue.emit("silencer",Vector3(0,0,-13))
		r._bank()
	elif not active:
		r._active = true
		active = true
		r._remaining = duration()
		play = .0
		emitted = false
		r.feedback = "Paired front in %.1f s. Take shelter."%duration()


func reassign(r) -> void:
	# Handing off a live pulse does not stop its clock.
	r._active = active
	r._remaining = duration()-play if active else .0


func _advance(r) -> void:
	if latch>0.:
		saved |= 1<<row
	row += 1
	arm = .0
	debris = .0
	latch = .0
	phase = .0
	side = 0
	echo = false
	false_used = false
	r._bank()


func step(r,delta: float,feet: Vector3,crouching: bool) -> void:
	if off or row>=3:
		return
	var dt := minf(delta,duration()-play) if active else delta
	phase = fposmod(phase+dt,PERIOD)
	time -= dt
	if time<=0.:
		time = WINDOW
		r._error("Service bell. Resume at the last shutter.")
		r.cue.emit("resonator",horn(source()))
	latch = maxf(.0,latch-dt)
	debris = maxf(0.,debris-dt)
	if arm>0.:
		arm = maxf(.0,arm-dt)
		if arm<=.00001:
			broken |= 1<<row
			debris = SPLINTERS
			r.cue.emit("scatter_glass",screen())
			r.feedback = "Broken glass. Keep clear of the fragments."
	if not active:
		return
	play += dt
	r._remaining = maxf(0.,duration()-play)
	if r._remaining<=1.00001 and not emitted:
		emitted = true
		r.cue.emit("wave",horn(source()))
	if r._remaining>.00001:
		return
	active = false
	r._active = false
	play = 0.
	echo = false
	r._remaining = 0.
	if shelter(feet,crouching):
		_advance(r)
	else:
		miss += 1
		r._error("Missed the pocket. Stand between the sides and crouch at LOW.")


func instructions() -> String:
	if row>=3:
		return "Use E at the emitter to stop the waves."
	if arm>0.:
		return "Clear GLASS   /   %.1f s\nTake cover at the solid shield."%arm
	var movement := "Crouch at LOW SHIELD" if panel(home[row])==Masking.LOW else "Stay at SHIELD"
	if latch>0.:
		movement = "Full shutter   /   %.1f s"%latch
	if active:
		return "Paired wave   /   %.1f s\n%s"%[maxf(0.,duration()-play),movement]
	return "Practice wave   /   Bell %d s\nE start   ·   %s"%[ceili(time),movement]
