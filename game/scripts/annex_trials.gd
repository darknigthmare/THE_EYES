extends RefCounted
## Solo workshop rules. The arena owns reach and sight checks before interact().
## Positions, captions and warnings come from the same state as admission.

# Emit once at each transition. The HUD and admission still use simulation time.
signal cue(kind: String, origin: Vector3)

const Span = preload("res://scripts/span_record.gd")
const Glass = preload("res://scripts/glass_record.gd")
const Line = preload("res://scripts/tow_line.gd")
const Cycle = preload("res://scripts/index_cycle.gd")
const IDS = ["labyrinth", "threads", "illusions", "glass", "babel", "mirrors", "abyss", "chains", "marionette", "spiral", "time", "gauntlet", "carousel", "masks", "bone", "whispers"]
const RUNES = ["SUN", "STAR", "MOON"]
const LANES = ["WEST", "MIDDLE", "EAST"]
const Faces = preload("res://scripts/face_cycle.gd")
const HOLLOW_GAIN := .42
const FACES = ["STILL", "HOLLOW", "LANTERN"]
const THREATS = ["NOISE", "SIGHT", "DARK"]
const POSES = ["BOW", "JUMP", "FREEZE", "STEP"]
const SPAWN = Vector3(0, 0, 13)

var trial_id: String = ""
var stage: int = 0
var completed: bool = false
var feedback: String = ""
var errors: int = 0

var gallery: Glass
var faces: Faces
var cycle: Cycle
var _pattern: Array[int] = []
var _feet := SPAWN
var span: Span
var tow: Line
var burned := false
var _elapsed := 0.0
var _remaining := 0.0
var _hold := 0.0
var _angle := 0.0
var _selected := -1
var _active := false
var _passed := false
var _contact := false
var _return_to_plate := false
var _supports: Array[int] = []
var _braked: Array[int] = []


func configure(id: String, seed_value: int) -> bool:
	if id not in IDS or seed_value < 1 or seed_value > 999999:
		return false
	trial_id = id
	stage = 0
	completed = false
	errors = 0
	feedback = ""
	_feet = SPAWN
	tow = null
	burned = false
	_angle = 0.0
	_braked.clear()
	faces = Faces.new() if id=="masks" else null
	cycle = Cycle.new() if id=="labyrinth" else null
	_pattern.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in range(12):
		_pattern.append(rng.randi_range(0, 99999))
	span = Span.new(_pattern) if id=="illusions" else null
	gallery = Glass.new(_pattern) if id=="mirrors" else null
	_reset_section()
	return true


func _reset_section() -> void:
	if trial_id=="threads" and not completed:
		if tow==null or tow.near!=Line.post(stage):
			tow = Line.new()
			tow.set_course(stage)
		else:
			tow.reset()
	if cycle!=null and stage<3:
		cycle.start(_pick())
	_supports.clear()
	_elapsed = 0.0
	_remaining = 0.0
	_hold = 0.0
	_selected = -1
	_active = false
	_passed = false
	_contact = false
	_return_to_plate = false


func hand_over() -> void:
	# A replacement cannot inherit a carried object or another actor's stance.
	if not completed:
		_reset_section()
		if span!=null:
			span.warning = -1
			span.rejoin()
		if gallery!=null:
			gallery.at_lip = false
		_return_to_plate = trial_id == "gauntlet" and stage == 1
		feedback = "New operator. Continue from the last checkpoint."


func _count() -> int:
	return 4 if trial_id in ["labyrinth", "glass"] else 3


func _bank() -> void:
	if span!=null:
		span.advance(_selected)
	if faces!=null:
		faces = Faces.new()
	stage += 1
	completed = stage == _count()
	_reset_section()
	feedback = "Drill complete" if completed else "Checkpoint %d secured" % stage


func _error(reason: String) -> void:
	errors += 1
	feedback = reason


func _pick(offset: int = 0, choices: int = 3) -> int:
	return _pattern[stage * 3 + offset] % choices


func progress() -> float:
	return float(stage) / _count()


func _station(position: Vector3, label: String, kind: String, lit: bool = false, danger: bool = false) -> Dictionary:
	return {"position": position, "label": label, "kind": kind, "lit": lit, "danger": danger}


func _lane(index: int, z: float) -> Vector3:
	return Vector3(6 * (index - 1), 0, z)


func _z() -> float:
	return 7.0 - 7.0 * stage


func _announce() -> void:
	cue.emit("intake", _lane(Cycle.PRIMARY[cycle.next()],_z()))


func early_shift() -> bool:
	if cycle==null or stage>=3 or _passed or not cycle.accelerate():
		return false
	_announce()
	return true


func _anchor(offset: int = 0) -> Vector3:
	var band := stage + offset
	var x := 0.0
	if trial_id == "threads":
		return Line.post(band)
	elif trial_id == "abyss":
		x = [0.0, 4.0, -2.0, 2.0][band]
	return Vector3(x, 0, 11 - 7 * band)


func sled_position() -> Vector3:
	return tow.point if _active else _anchor()


func release_tow(result: int) -> void:
	if not _active or tow==null:
		return
	_active = false
	cue.emit("cut",tow.point)
	tow.reset()
	burned = result==Line.Code.STRAIN
	match result:
		Line.Code.EDGE: _error("Caught by the tray. Winch in at TOW.")
		Line.Code.STRAIN: _error("Shared strain spent. Return to TOW.")
		_: _error("Tether released. Reattach at the last anchor.")


func warn_sweep(from: float) -> bool:
	if completed or tow==null or not tow.mark(from):
		return false
	cue.emit("twist",tow.middle())
	return true


func _spiral(index: int) -> Vector3:
	var angle := (stage * 2 + index) * PI / 3.0
	var radius := 8.0 - 0.5 * (stage * 2 + index)
	return Vector3(sin(angle), 0, cos(angle)) * radius


func _brake(index: int) -> Vector3:
	var angle := _angle + index * TAU / 3.0
	return Vector3(sin(angle) * 7.0, 0, cos(angle) * 7.0)


func false_witness(lane: int) -> bool:
	if gallery==null or completed or _selected==lane or not gallery.mark(lane):
		return false
	cue.emit("knuckle",Glass.frame(stage,lane))
	return true


func age_glass(delta: float) -> void:
	if gallery==null or completed or not is_finite(delta) or delta<=0.:
		return
	var released := gallery.tick(delta)
	if released>=0:
		cue.emit("double",Glass.frame(stage,released))
	if gallery.locked[stage]>=0:
		return
	gallery.left -= delta
	if gallery.left<=0.:
		gallery.left = Glass.WINDOW
		gallery.chalk = -1
		_selected = -1
		_error("Time up. Inspect this gallery again.")


func _gust() -> bool:
	return fmod(_elapsed, 5.0) >= 3.0


func _grid_open() -> bool:
	return fmod(_elapsed, 5.0) >= 2.0


func _thread_endpoints() -> Array[Vector3]:
	var side := 1.0 if _pick(0, 2) == 0 else -1.0
	return [Vector3(-10 * side, 0, _z()), Vector3(3 * side, 0, _z())]


func _load() -> int:
	return 3 + (_pattern[0] + stage) % 3


func wearing(face: int) -> bool:
	return trial_id=="masks" and not completed and _selected==face


func crack_face(index: int) -> bool:
	if faces==null or completed or _passed or _selected==index or not faces.mark(index):
		return false
	cue.emit("craquelure",_lane(index,7.))
	return true


func _threat() -> int:
	return (_pattern[0] + stage) % 3


func _light_pin() -> int:
	return _pick(0, 2)


func stations() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if trial_id.is_empty() or completed:
		return result
	var z := _z()
	match trial_id:
		"labyrinth":
			if stage == 3:
				return [_station(Vector3(0, 0, -13), "EXIT", "gate", true)]
			for i in range(3):
				var open := cycle.admits(i)
				result.append(_station(_lane(i, z), "OPEN" if open else "CLOSED", "gate", open, not open))
			result.append(_station(_lane(_pick(1), z - 4), "INDEX %d" % (stage + 1), "lever", _passed))
		"threads":
			result.append(_station(_anchor(), "TOW", "anchor", _active))
			result.append(_station(_anchor(1), "SECURE", "anchor", _active and tow.ready()))
		"illusions":
			if span.fallen>=0:
				var lower := Span.centre(span.fallen)-Vector3.UP*Span.DROP
				return [_station(lower,"WINCH","plate",span.wheel==span.target[stage])]
			for i in 3:
				var key := stage*3+i
				var tested := span.known(key)
				var code: String = RUNES[span.marks[key]] if not tested else ("SOLID" if span.correct(key) else "HOLLOW")
				result.append(_station(Span.centre(key),code,"plate",tested and span.correct(key),span.warning==key or (tested and not span.correct(key))))
		"glass":
			if stage == 3:
				return [_station(Vector3(0, 0, -13), "EMITTER", "lever", true)]
			for i in range(3):
				var panel := "low" if stage == 1 else "full"
				if i != _pick():
					panel = "glass" if i == (_pick() + 1) % 3 else "open"
				var label: String = {"low":"LOW SHIELD","full":"SHIELD","glass":"GLASS","open":"OPEN FRAME"}[panel]
				var fixture := _station(_lane(i, z), label, "shield", _active and i == _pick(), _active and i != _pick())
				fixture.panel = panel
				result.append(fixture)
		"babel":
			for i in range(3):
				result.append(_station(_lane(i, 5), "LOAD %d" % (i + 1), "block", _supports.has(i)))
			result.append(_station(Vector3(0, 0, -3), "TEST %d" % _load(), "lever"))
		"mirrors":
			for i in range(3):
				var label := gallery.evidence(i) if _selected==i else "FRAME %d"%(i+1)
				if gallery.locked[stage]==i:
					label = "OPEN"
				result.append(_station(_lane(i,z),label,"mirror",_selected==i or label=="OPEN",gallery.active()==i))
		"abyss":
			result.append(_station(_anchor(), "START", "anchor", _active))
			result.append(_station(_anchor(1), "HOLD E", "anchor", _active, _active and _gust()))
		"chains":
			for i in range(2):
				result.append(_station(Vector3(-5 + 10 * i, 0, z), "LIGHT" if i == _light_pin() else "HEAVY", "lever", _passed or _selected == i))
			result.append(_station(Vector3(0, 0, z - 3), "BRAKE", "brake", _passed))
		"marionette":
			result.append(_station(Vector3(0, 0, 4), "STAGE", "plate", _active))
		"spiral":
			result.append(_station(_spiral(0), "EXTEND", "lever", _active))
			result.append(_station(_spiral(1), "TREAD", "plate", _passed, not _active))
			result.append(_station(_spiral(2), "LOCK", "lever", _passed))
		"time":
			result.append(_station(_anchor(), "VESSEL", "anchor", _active))
			result.append(_station(_thread_endpoints()[1], "CUTTER", "lever", _hold > 0.0))
			result.append(_station(_anchor(1), "DELIVER", "gate", _active))
		"gauntlet":
			if stage == 1:
				result.append(_station(Vector3(-5, 0, z + 2), "PRESS", "plate", _remaining > 0.0))
			else:
				var safe := _grid_open() if stage == 0 else _passed
				var text := ("DARK" if safe else "BEAM") if stage == 0 else "DUCK"
				result.append(_station(Vector3(0, 0, z), text, "beam", safe, not safe))
			result.append(_station(Vector3(0, 0, z - 4), "DOOR", "gate", _passed))
		"carousel":
			for i in range(3):
				var pos := _brake(i)
				var locked := i in _braked
				var open := pos.z > 5.0
				result.append(_station(pos, "LOCKED" if locked else ("OPEN" if open else "WAIT"), "brake", locked or open, not open and not locked))
		"masks":
			for i in range(3):
				result.append(_station(_lane(i, 7), FACES[i], "mask", _selected == i, faces.pending()==i))
			result.append(_station(Vector3(0, 0, -8), THREATS[_threat()], "gate", _passed))
			result.append(_station(Vector3.ZERO, "BANK", "anchor", _passed))
		"bone":
			result.append(_station(Vector3(-6, 0, z + 4), "SHORT", "beam", _selected == 0))
			result.append(_station(Vector3(6, 0, z + 4), "HEAVY", "beam", _selected == 1))
			result.append(_station(Vector3(-6, 0, z), "NEAR", "anchor", _selected == 0 and _active))
			result.append(_station(Vector3(6, 0, z - 3), "FAR", "anchor", _selected == 1 and _active))
			result.append(_station(Vector3(-1, 0, z + 2), "BRACE", "block", _passed and _selected == 0))
			result.append(_station(_anchor(1), "LOCK", "lever", _passed))
		"whispers":
			result.append(_station(Vector3(0, 0, z + 4), RUNES[_pick()] if _active else "BELL", "bell", _active))
			for i in range(3):
				var claim: String = LANES[(i + _pick(1)) % 3]
				var caption: String = "%s > %s" % [RUNES[i], claim] if _active else LANES[i]
				result.append(_station(_lane(i, z), caption, "gate"))
	return result


func _line(a: Vector3, b: Vector3, danger: bool = false) -> Dictionary:
	return {"a": a, "b": b, "danger": danger}


func segments() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if trial_id.is_empty() or completed:
		return result
	var z := _z()
	match trial_id:
		"labyrinth":
			if stage < 3:
				for i in range(3):
					result.append(_line(_lane(i, z) + Vector3.LEFT * 1.8, _lane(i, z) + Vector3.RIGHT * 1.8, not cycle.admits(i)))
		"threads":
			if _active and tow.point.distance_to(_feet) > 0.01:
				result.append(_line(tow.point,_feet,tow.reach>=Line.TAUT))
		"glass":
			if stage < 3:
				var wave := z - (_remaining if _active else 4.0 - fmod(_elapsed, 4.0)) * 1.5
				result.append(_line(Vector3(-9, 0, wave), Vector3(9, 0, wave), _active))
		"abyss":
			result.append(_line(_anchor(), _anchor(1), _active and _gust()))
		"chains":
			if _active:
				result.append(_line(Vector3(0, 0, z - 3), Vector3(-5 + 10 * _light_pin(), 0, z)))
			if _passed:
				result.append(_line(Vector3(0, 0, z - 3), Vector3(5 - 10 * _light_pin(), 0, z)))
		"spiral":
			for i in range(2):
				result.append(_line(_spiral(i), _spiral(i + 1), not _active))
		"time":
			var ends := _thread_endpoints()
			result.append(_line(ends[0], ends[1], _hold <= 0.0))
		"gauntlet":
			var armed := (stage == 0 and not _grid_open()) or (stage == 1 and _remaining == 0.0) or stage == 2
			result.append(_line(Vector3(-10, 0, z), Vector3(10, 0, z), armed and not _passed))
		"carousel":
			for i in range(3):
				result.append(_line(Vector3.ZERO, _brake(i), i not in _braked and _brake(i).z <= 5.0))
		"bone":
			if _active:
				var x := -6 if _selected == 0 else 6
				result.append(_line(Vector3(x, 0, z + 4), Vector3(x, 0, z if _selected == 0 else z - 3), not _passed))
	return result


func shift_span(key: int) -> bool:
	if completed or span==null or not span.order(key):
		return false
	cue.emit("span_call",Span.centre(key))
	feedback = "Three seconds to stop the switch. Stand on either marked tile."
	return true


func turn_winch() -> bool:
	if span==null or span.fallen<0 or span.rising>0. or not span.at_shelf:
		return false
	span.wheel = (span.wheel+1)%3
	feedback = "Dial  /  %s    Match %s"%[RUNES[span.wheel],RUNES[span.target[stage]]]
	cue.emit("detent",Span.centre(span.fallen)-Vector3.UP*Span.DROP)
	return true


func age_span(delta: float) -> void:
	if span==null or completed or not is_finite(delta) or delta<=0.:
		return
	var before := span.swapping
	match span.age(delta):
		"caught":
			feedback = "Switch blocked. Plates remain in place."
		"sliding":
			cue.emit("reel",Span.centre(before))
		"latched":
			feedback = "The supports changed. Trust the engraving."
			cue.emit("plumb",Span.centre(before))
	if span.rising>0.:
		span.rising = maxf(0.,span.rising-delta)
		if span.rising<=0.:
			span.rejoin()
			feedback = "Back on the span. Find a solid plate."
			_return_to_plate = true
	span.left -= delta
	if span.left<=0.:
		span.left = Span.WINDOW
		_hold = .0
		_selected = -1
		span.warning = -1
		_error("Crossing bell. Resume at the last bank.")
		cue.emit("span_call",_lane(1,_z()))


func probe(impact: Vector3) -> bool:
	if completed or span==null or span.fallen>=0 or not impact.is_finite() or absf(impact.y)>0.45:
		return false
	for i in 3:
		if impact.distance_to(_lane(i,_z()))<1.6:
			interact(i)
			return true
	return false


func feed_vessel() -> bool:
	if completed or trial_id!="time" or not _active or _remaining<=0.0 or _remaining>8.0:
		return false
	_remaining += 4.0
	return true


func interact(index: int) -> void:
	if trial_id.is_empty() or completed or index < 0 or index >= stations().size():
		return
	match trial_id:
		"labyrinth":
			if stage == 3 or (index == 3 and _passed):
				_bank()
			elif index == 3:
				_error("Walk through the open frame before using this index.")
			elif not cycle.admits(index):
				_error("Closed frame. Wait for the next shift.")
		"threads":
			if index == 0:
				if not _active:
					_active = true
					tow.reset()
					cue.emit("towpin",tow.near)
					feedback = "Tether attached. Move slowly."
			elif _active and tow.ready():
				_bank()
			else:
				_error("Both ends must reach this anchor.")
		"illusions":
			if span.fallen>=0:
				if not span.at_shelf or span.rising>0.:
					return
				if span.wheel!=span.target[stage]:
					feedback = "No purchase. R to align the winch."
					cue.emit("detent",Span.centre(span.fallen)-Vector3.UP*Span.DROP)
					return
				span.rising = Span.RISE
				feedback = "The cage is rising."
				cue.emit("reel",Span.centre(span.fallen)-Vector3.UP*Span.DROP)
				return
			var key := stage*3+index
			_return_to_plate = false
			span.sound(key)
			_selected = index
			if span.correct(key):
				feedback = "Solid support. Stand still on the tile."
				cue.emit("plumb",Span.centre(key))
			else:
				feedback = "Hollow return! Step away."
				cue.emit("void_knock",Span.centre(key))
		"glass":
			if stage == 3:
				_bank()
			elif not _active:
				_active = true
				_remaining = 4.0
				feedback = "Wave inbound. Find solid cover."
		"babel":
			if index == 3:
				if _supports.size() == 2 and _supports[0] + _supports[1] + 2 == _load():
					_bank()
				else:
					_error("Unbalanced. Change the pair to match load %d." % _load())
			elif _supports.has(index):
				_supports.erase(index)
			elif _supports.size() == 2:
				_error("Two clamps full. Release a support first.")
			else:
				_supports.append(index)
		"mirrors":
			if gallery.locked[stage]>=0 or gallery.phantom>0.:
				return
			var point := Glass.frame(stage,index)
			if _selected!=index or gallery.false_frame==index:
				var imitation := gallery.false_frame==index
				gallery.unmark(index)
				_selected = index
				cue.emit("groove",point)
				feedback = ("Double dispelled · " if imitation else "")+gallery.evidence(index)
			elif gallery.open(index):
				cue.emit("sash",point)
				feedback = "Genuine. Walk through the lifted frame."
			else:
				cue.emit("knuckle",point)
				_error("False reflection. Step away from the glass.")
				_selected = -1
		"abyss":
			if index == 0 and not _active:
				_active = true
				_elapsed = 0.0
				feedback = "Beam engaged. Brace during gusts."
			elif index == 1 and not _active:
				_error("The near anchor is still open.")
		"chains":
			if index == 2 and _passed:
				_bank()
			elif index == _light_pin():
				if not _active:
					_active = true
					_selected = index
					_remaining = 8.0
			elif index != 2 and _active:
				_passed = true
			else:
				_error("Brake engaged. Pin the light weight first, then the heavy one.")
		"marionette":
			if not _active:
				_active = true
				_remaining = 12.0
				_selected = 0
		"spiral":
			if index == 0 and not _active:
				_active = true
				_remaining = 10.0
			elif index == 2 and _passed:
				_bank()
			elif index == 2:
				_error("Extend the rail and step on its tread first.")
		"time":
			if index == 0 and not _active:
				_active = true
				_remaining = 12.0
			elif index == 1 and _active:
				_hold = 4.0
				cue.emit("cut", _thread_endpoints()[1])
				feedback = "Thread cut for four seconds."
			elif index == 2:
				if _active and _passed:
					_bank()
				else:
					_error("Carry a charged vessel across this field first.")
		"gauntlet":
			if index == 1:
				if _passed:
					_bank()
				else:
					_error("Cross the marked line safely to open this door.")
		"carousel":
			if index in _braked:
				return
			if _brake(index).z > 5.0:
				_braked.append(index)
				_bank()
			else:
				_error("Outside the south arc. Wait for OPEN.")
		"masks":
			if index < 3 and not _passed:
				if faces.split==index:
					feedback = "Wait for the crack to close, or use another cradle."
					return
				if index!=_selected:
					cue.emit("strap",_lane(index,7.))
				faces.defend(index)
				_selected = index
				feedback = "%s face equipped" % FACES[index]
			elif index == 3 and not _passed:
				cue.emit("throat",Vector3(0,0,-8))
				if _selected == _threat():
					_passed = true
					faces.clear()
					feedback = "Seal recovered. Bring it to the central stand."
				else:
					_error("Unprotected. Match your face to the threat.")
					_selected = -1
			elif index == 4:
				if _passed:
					_bank()
				else:
					_error("Bring a seal from the phantom pedestal.")
			else:
				feedback = "Deposit this seal before changing masks."
		"bone":
			if index < 2 and not _active:
				if _selected == -1:
					_remaining = 18.0
				_selected = index
			elif index in [2, 3]:
				if index - 2 == _selected:
					_active = true
					_passed = _selected == 1 or _passed
				else:
					_error("Short fits NEAR. Heavy fits FAR.")
			elif index == 4:
				if _active and _selected == 0:
					_passed = true
				else:
					_error("Only an installed short beam needs a brace.")
			elif index == 5:
				if _passed:
					_bank()
				else:
					_error("Unsupported span. Install a heavy beam or brace a short one.")
		"whispers":
			if index == 0:
				_active = true
				cue.emit("bell", Vector3(0, 0, _z() + 4))
				feedback = "Listen to the %s speaker." % RUNES[_pick()]
			elif _active and index - 1 == (_pick() + _pick(1)) % 3:
				_bank()
			else:
				_active = false
				_error("Detour. Read the bell again.")


func age_face(delta: float) -> void:
	var cracked := faces.tick(delta)
	if cracked>=0:
		cue.emit("craquelure",_lane(cracked,7.))


func age_sweep(delta: float) -> void:
	if tow.sweep_tick(delta):
		cue.emit("shuttle",tow.arm())


func step(delta: float, feet: Vector3, crouching: bool, speed: float, holding: bool) -> void:
	if trial_id.is_empty() or completed or not is_finite(delta) or delta <= 0.0 or not feet.is_finite() or not is_finite(speed):
		return
	var before := _remaining
	_elapsed += delta
	_remaining = maxf(0.0, _remaining - delta)
	_feet = Vector3(feet.x, 0, feet.z)
	var grounded := absf(feet.y) < 0.2
	match trial_id:
		"labyrinth":
			if stage < 3 and not _passed:
				var events := cycle.tick(delta)
				if events & 2:
					cue.emit("shift", _lane(Cycle.PRIMARY[cycle.plan],_z()))
				if events & 1:
					_announce()
				var lane := clampi(roundi(_feet.x / 6.0) + 1, 0, 2)
				var offset := _feet-_lane(lane,_z())
				var inside := grounded and absf(offset.x)<1.48 and absf(offset.z)<.65
				if inside and cycle.admits(lane):
					_passed = true
					feedback = "Passage locked. Activate the index."
				elif inside and not _contact:
					_error("That route is closed. Follow the open frame.")
				_contact = inside
		"threads":
			age_sweep(delta)
			if _active:
				var prior := tow.nicked
				var code := tow.follow(delta,_feet,crouching)
				if code!=Line.Code.OK:
					release_tow(code)
				elif not prior and tow.nicked:
					cue.emit("towpin",_feet)
				elif not tow.was_taut and tow.reach>=Line.TAUT:
					cue.emit("twist",tow.point)
					tow.was_taut = true
				elif tow.reach<Line.TAUT-.45:
					tow.was_taut = false
		"illusions":
			age_span(delta)
			if _return_to_plate:
				if absf(feet.z-_z())>1.6 or absf(feet.x-roundf(feet.x/6.)*6.)>1.95:
					_return_to_plate = false
				return
			if span.fallen>=0:
				span.at_shelf = absf(feet.y+Span.DROP)<.19 and Span.contains(span.fallen,feet)
				return
			var lane := clampi(roundi(feet.x/6.)+1,0,2)
			var key := stage*3+lane
			if grounded and _feet.distance_to(Span.centre(key))<=1.6 and speed<.3 and (span.known(key) or not span.correct(key)):
				if not span.correct(key) and span.warning!=key:
					span.warning = key
					cue.emit("buckling",Span.centre(key))
					_hold = .0
				_selected = lane
				_hold += delta
				if _hold+.00001>=Span.HOLD:
					if span.correct(key):
						_bank()
					else:
						span.fall(key)
						cue.emit("span_fall",Span.centre(key))
						_selected = -1
						_hold = 0.
						_error("Support sheared. Match the mark on the winch.")
			else:
				span.warning = -1
				_hold = 0.
		"glass":
			if _active and before > 1.0 and _remaining <= 1.0:
				cue.emit("wave", Vector3(0, 0, _z()))
			if _active and _remaining == 0.0:
				if grounded and _feet.distance_to(_lane(_pick(), _z())) <= 1.9 and (stage != 1 or crouching):
					_bank()
				else:
					_active = false
					_error("Wave hit. Stay at a solid shield and duck if it is low.")
		"mirrors":
			age_glass(delta)
			if gallery.cross(_feet,grounded):
				_bank()
		"abyss":
			if _active:
				if _gust() and fmod(_elapsed - delta, 5.0) < 3.0:
					cue.emit("gust", _anchor(1))
				var near := _feet.distance_to(_anchor()) <= 1.9
				var far := _feet.distance_to(_anchor(1)) <= 1.9
				var line := Geometry3D.get_closest_point_to_segment(_feet, _anchor(), _anchor(1))
				if not near and not far and (_feet.distance_to(line) > 1.5 or (_gust() and not crouching)):
					_active = false
					_hold = 0.0
					_error("Balance lost. Reconnect at START.")
				elif far and grounded and holding and speed < 0.3:
					_hold += delta
					if _hold >= 1.0:
						_bank()
				else:
					_hold = 0.0
		"chains", "spiral":
			if _active and _remaining == 0.0:
				_reset_section()
				_error("Latch expired. Start this section again.")
			elif trial_id == "spiral" and _active and grounded and _feet.distance_to(_spiral(1)) < 1.7:
				_passed = true
		"marionette":
			if _active:
				if _remaining > 0.0 and floori((12.0 - before) / 3.0) != floori((12.0 - _remaining) / 3.0):
					cue.emit("beat", Vector3(0, 0, 4))
				_perform(grounded, feet.y, crouching, speed)
		"time":
			if _active:
				_hold = maxf(0.0, _hold - delta)
				var ends := _thread_endpoints()
				var point := Geometry3D.get_closest_point_to_segment(_feet, ends[0], ends[1])
				var touching := _feet.distance_to(point) < 0.45
				if touching and not _contact and _hold == 0.0:
					_remaining = maxf(0.0, _remaining - 4.0)
					_error("Thread contact. Four seconds of charge lost.")
				_contact = touching
				if _remaining == 0.0:
					_reset_section()
					_error("Empty vessel. Return to this field's start.")
				elif absf(_feet.z - _z()) <= 0.45:
					_passed = true
		"gauntlet":
			# A replacement can start beyond the gate. Retreat onto the plate
			# side without a strike or credit for crossing the armed line.
			if _return_to_plate:
				if _feet.z <= _z() + 0.5:
					return
				_return_to_plate = false
			if stage == 1 and grounded and _feet.distance_to(Vector3(-5, 0, _z() + 2)) < 1.5:
				_remaining = 5.0
			if stage == 1 and _remaining == 0.0:
				_passed = false
			var crossing := absf(_feet.z - _z()) < 0.5
			if crossing and not _passed:
				var safe: bool = [_grid_open(), _remaining > 0.0, crouching][stage]
				if safe and grounded:
					_passed = true
					feedback = "Clear. Activate the door."
				elif not _contact:
					_error("Hazard active. Retry the crossing.")
			_contact = crossing
		"carousel":
			_angle = fmod(_angle + delta * (0.65 - stage * 0.12), TAU)
		"masks":
			age_face(delta)
		"bone":
			if _selected >= 0 and _remaining == 0.0:
				_reset_section()
				_error("The basin overheated. Take a replacement beam.")


func _pose(beat: int) -> int:
	return (_pick(0, 4) + beat * (1 + 2 * _pick(1, 2))) % 4


func _perform(grounded: bool, height: float, crouching: bool, speed: float) -> void:
	var beat := floori((12.0 - _remaining) / 3.0) - 1
	if beat > _selected:
		_reset_section()
		_error("Missed beat. Press E on the stage to retry.")
	elif beat == _selected and _feet.distance_to(Vector3(0, 0, 4)) < 3.0:
		var correct := [grounded and crouching, height > 0.3,
			grounded and speed < 0.3 and not crouching, grounded and speed > 1.0 and not crouching]
		if correct[_pose(beat)]:
			_selected += 1
			feedback = "Beat %d matched" % _selected
			if _selected == 3:
				_bank()



func hint() -> String:
	if trial_id.is_empty() or completed:
		return "Drill complete" if completed else ""
	var wait := "%.1fs" % _remaining
	match trial_id:
		"labyrinth":
			if stage == 3:
				return "Three indices locked. Use E at the exit."
			if _passed:
				return "E at the %s index beyond the crossing." % LANES[_pick(1)]
			return cycle.prompt()
		"threads":
			if not _active:
				return "Press E at TOW to attach the sled." + ("\n"+tow.status() if tow.until>0. else "")
			var label := "Pair" if tow.paired else "Sled"
			return "%s   %.1f m   /   Strain %d%%\n%s"%[label,tow.reach,floori(100.*tow.meter),tow.status()]
		"illusions":
			var goal: String = RUNES[span.target[stage]]
			if span.fallen>=0:
				if span.rising>0.:
					return "Winch rising   /   %.1f s"%span.rising
				return "Match %s   /   Dial %s\nR turn   ·   E raise the cage"%[goal,RUNES[span.wheel]]
			if span.warning>=0:
				return "MOVE OFF   /   Cracking in %.1f s\nLook for %s"%[Span.HOLD-_hold,goal]
			if span.swapping>=0:
				return "Support mark: %s   /   E probe\nBank %d shifts in %.1f s"%[goal,1+floori(span.swapping/3.),maxf(0.,span.wait-Span.SWAP)]
			if _selected>=0 and span.correct(stage*3+_selected) and span.known(stage*3+_selected):
				return "Stand still on SOLID · %d%%" % int(_hold * 100)
			return "Support mark: %s   /   Bell %d s\nE probe   ·   Stand on SOLID for 1 s"%[goal,ceili(span.left)]
		"glass":
			if stage == 3:
				return "Use E at the emitter to stop the waves."
			if not _active:
				return "Watch the practice wave.\nPress E by a panel to start a real wave."
			return "Wave in %s · %s" % [wait, "Crouch at LOW SHIELD" if stage == 1 else "Stay at SHIELD"]
		"babel":
			var load_total := 0
			for i in _supports:
				load_total += i + 1
			return "Clamped %d/2 · Load %d / %d\nE to toggle a block or test at the press." % [_supports.size(), load_total, _load()]
		"mirrors":
			return "%s + scratch   /   %ds\n%s"%[Glass.TURN[gallery.source[stage]],ceili(gallery.left),gallery.instruction()]
		"abyss":
			if not _active:
				return "E at START, then follow the beam."
			return "%s · Hold E at the far end %d%%" % ["GUST! Crouch" if _gust() else "Gust in %.1fs" % (3.0 - fmod(_elapsed, 5.0)), int(_hold * 100)]
		"chains":
			if not _active:
				return "E pin LIGHT, then HEAVY.\nRelease the middle brake within 8s."
			return "%s · %s" % [wait, "E at BRAKE" if _passed else "E pin HEAVY"]
		"marionette":
			if not _active:
				return "E to begin · Stay near the stage.\nBow = crouch · Step = walk · Freeze = still"
			if _remaining > 9.0:
				return "Preview · %s  %s  %s\nFollow [ ] only. Ignore broken frames." % [POSES[_pose(0)], POSES[_pose(1)], POSES[_pose(2)]]
			var beat := floori((12.0 - _remaining) / 3.0) - 1
			if beat < _selected:
				return "Matched · Next beat in %.1fs" % (_remaining - (2 - beat) * 3)
			return "[ %s ]   / %s ...\nRespond within %.1fs" % [POSES[_pose(beat)], POSES[(_pose(beat) + 1) % 4], _remaining - (2 - beat) * 3]
		"spiral":
			if not _active:
				return "E at EXTEND. Follow the winding rail."
			return "%s · %s" % [wait, "E on the landing to lock" if _passed else "Step on the middle tread"]
		"time":
			if not _active:
				return "E at VESSEL to pick up 12s of charge."
			return "Charge %s · %s\nCross the line, then E at DELIVER." % [wait, "Cut %.1fs" % _hold if _hold > 0.0 else "Thread costs 4s · E cutter"]
		"gauntlet":
			if _passed:
				return "E at DOOR" + (" · %s" % wait if stage == 1 else "")
			if stage == 0:
				return "Walk across now · Grid dark" if _grid_open() else "Beam active. Wait %.1fs" % (2.0 - fmod(_elapsed, 5.0))
			if stage == 1:
				return "Cross the line · %s" % wait if _remaining > 0.0 else "Stand on PRESS to open the latch."
			return "Crouch across the sweep line."
		"carousel":
			return "Wait on the south arc near the entrance.\nE at a moving brake marked OPEN."
		"masks":
			var target: String = THREATS[_threat()]
			if _passed:
				return "%s · Seal held\nE at the central stand to bank it."%FACES[_selected]
			var risk := faces.pending()
			if risk>=0:
				return "Threat %s · Need %s\n%s   /   %s"%[target,FACES[_threat()],FACES[risk],faces.status()]
			if _selected>=0:
				return "Threat %s · Worn %s\n%s"%[target,FACES[_selected],Faces.LIMITS[_selected]]
			return "Threat %s · Need %s\nStill/noise · Hollow/sight · Lantern/dark" % [target,FACES[_threat()]]
		"bone":
			if _selected == -1:
				return "E take SHORT for NEAR + brace\nor HEAVY for FAR without a brace."
			if _active:
				return "%s · E at %s" % [wait, "LOCK" if _passed else "BRACE"]
			return "%s · Install at %s" % [wait, "NEAR" if _selected == 0 else "FAR"]
		"whispers":
			if not _active:
				return "E at BELL to identify the honest speaker."
			return "Trust %s · Read its gate claim.\nWest = left, middle = centre, east = right." % RUNES[_pick()]
	return ""


static func _entry(id: String, title: String, summary: String, instructions: Array, controls: String, checkpoints: String) -> Dictionary:
	return {"trial_id": id, "slot_id": "annex", "title": title, "summary": summary,
		"instructions": instructions, "controls": controls, "checkpoints": checkpoints}


static func catalogue() -> Array[Dictionary]:
	return [
		_entry("labyrinth", "The Labyrinth of Shadows", "Navigate three shifting crossings and open the exit.", [
			"Read OPEN and NEXT on the cabinets. The plan changes every six seconds.",
			"Cross any OPEN frame to hold the route. Use E at the press beyond it.",
			"Two knocks warn of a shift. A safety stop cannot certify a closed lane.",
			"Use the cross aisles to change lanes. After three stamps use E at EXIT.",
		], "Walk through frame · E switch / exit", "Each index locks its crossing."),
		_entry("threads", "Threads of Fate", "Tow a partner or sled to three anchors without breaking the tether.", [
			"E at TOW for the sled. In a squad, R at TOW calls a partner.",
			"Duck under the shuttle. R winds a fallen partner out or reels the sled once per anchor.",
			"E at SECURE locks both ends. Sustained overload costs health and resets this crossing.",
		], "E tow / secure · R call / reel", "Both ends lock at each anchor."),
		_entry("illusions", "Bridge of Illusions", "Probe three banks of uncertain tiles and cross on stable supports.", [
			"Match the bank engraving to a tile's symbol and test its support with E.",
			"A late reflection suggests a hollow tile. Trust the probe. Step away if it cracks.",
			"Hold still on SOLID for one second. A fall leads to a winch. R to match the symbol and E to rise.",
		], "E probe / raise · R mark / turn", "Locked spans stay solid."),
		_entry("glass", "Glass Symphony", "Shelter from three sound waves and silence the emitter.", [
			"Inspect a panel with E to start a wave. Only a solid shield stops sound.",
			"Stay close to the solid panel until the wave arrives. Crouch at a low shield.",
			"Missed waves can be retried. Shut off the far emitter with E.",
		], "E start wave / shut down · Ctrl crouch", "Each sheltered wave locks a shutter."),
		_entry("babel", "The Tower of Babel", "Balance pairs of supports to raise three tower platforms.", [
			"Read the load shown at the tower press.",
			"Choose two different supports whose ratings add up to that load. Press E again to remove a choice.",
			"Operate the press to test the pair. Replace any unsupported combination.",
		], "E clamp / remove / test", "Each balanced platform stays braced."),
		_entry("mirrors", "Mirrors of Deceit", "Inspect three galleries for a genuine reflection.", [
			"Read the original arrow and look for the matching direction with a scratch.",
			"E reads both marks and dispels a double. R leaves a chalk mark.",
			"Press E again to lift the sash. Walk through to bank it. Wrong frames release a phantom.",
		], "E read / lift · R mark", "Crossed frames stay open. Timeout clears the current reading."),
		_entry("abyss", "The Abyss Walk", "Brace against gusts and secure three narrow beams.", [
			"Use E on the near anchor to enter the marked lane.",
			"Follow the line. Crouch to brace during gusts. Straying off the beam breaks balance.",
			"Stand still by the far stabilizer and hold E for one second.",
		], "E start · Ctrl brace · Hold E secure", "Each stabilized beam becomes a refuge."),
		_entry("chains", "Warden’s Chains", "Move a locked carriage using two temporary counterweights.", [
			"Start with the lighter weight. A pin buys eight seconds of slack.",
			"Pin the heavier weight before the first latch expires.",
			"Pull the middle brake to release the carriage while both pins are set.",
		], "E pin / release brake", "Cleared locks stay open."),
		_entry("marionette", "The Marionette’s Dance", "Perform three timed phrases while ignoring broken frames.", [
			"Use E on the stage to preview the real sequence.",
			"Copy only the action inside square brackets. Ignore broken frames.",
			"Bow by crouching, jump, freeze upright or take a step during each response window.",
		], "E begin · Ctrl bow · Space jump · Move / stop", "A miss restarts only the current phrase."),
		_entry("spiral", "The Spiral Stairs", "Follow a winding rail through three timed landings.", [
			"Use the starting lever to extend a section for ten seconds.",
			"Walk over the middle tread before operating the landing lever.",
			"Follow the new rail direction from the locked landing. Retry if the treads retract.",
		], "E extend / lock · Walk over tread", "Each landing is a safe restart point."),
		_entry("time", "Strings of Time", "Deliver a charged vessel through three fields of delay threads.", [
			"Pick up a vessel. Its twelve seconds of charge begin immediately.",
			"Walk through the gap or use E at the cutter to silence the thread for four seconds.",
			"Contact costs four seconds. Deliver the vessel before its charge expires.",
		], "E pick up / cut / deliver", "Each delivery supplies a fresh vessel."),
		_entry("gauntlet", "The Gauntlet", "Pass a beam grid, a pressure latch and a sweep arm.", [
			"Cross the first marked line when the grid is dark.",
			"Stand on the plate to hold the second gate open for five seconds.",
			"Crouch through the last sweep. Activate the door after each obstacle.",
		], "Walk · Ctrl duck · E door", "Each door locks behind you."),
		_entry("carousel", "The Infernal Carousel", "Catch three moving brakes at the southern access window.", [
			"Wait near the south side of the rotating ring, towards the entrance.",
			"Press E on a passing brake while its window reads OPEN.",
			"Each secured brake slows the ring. Wait for another unlocked brake.",
		], "E brake in open arc", "Engaged brakes stay locked."),
		_entry("masks", "Masks of Fear", "Use three protective faces to recover phantom seals.", [
			"Choose Still against noise, Hollow against sight or Lantern against darkness.",
			"Take a cracking mask before it splits, or wait five seconds. The first seal is safe.",
			"E at the phantom for a seal. Bank it in the middle before changing masks.",
		], "E wear / retrieve / bank", "Each deposited seal is permanent."),
		_entry("bone", "The Bone Bridge", "Build three supported spans before the basin overheats.", [
			"Choose a short beam for the near rack or a reinforced beam for the far rack.",
			"Install the beam in its matching socket. The short route also requires a brace.",
			"Use the far anchor before the heat timer expires. Supplies replenish on a failed build.",
		], "E carry / install / brace / anchor", "Anchored spans survive the heat."),
		_entry("whispers", "Whispers of the Void", "Test competing testimony against the engraved bell at each gate.", [
			"Inspect the bell to reveal the gate's engraving.",
			"Read the three speakers. Trust only the speaker whose mark matches the bell.",
			"Open the gate named by that speaker. A false route sends you back to the bell.",
		], "E inspect bell / open gate", "Each correct gate remains unlocked."),
	]
