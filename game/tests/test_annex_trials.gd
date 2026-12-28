extends SceneTree
## Solo annex contracts. Solutions use the public markers, hints and inputs.
## These are rule fixtures. The 3D interaction layer owns reach and sight.

const Rules = preload("res://scripts/annex_trials.gd")
var cases: int = 0
var assertions: int = 0
var failures: int = 0


func _initialize() -> void:
	_catalogue()
	for id: String in Rules.IDS:
		for seed_value in [1, 271126, 999999]:
			_complete(id, seed_value)
		_recover(id)
	_test_timing()
	_test_gauntlet_handover()
	_test_sound_events()
	print("Annex trials: %d cases, %d assertions, %d failures" % [cases, assertions, failures])
	quit(1 if failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func _catalogue() -> void:
	cases += 1
	var entries := Rules.catalogue()
	_check(entries.size() == 16, "sixteen new workshop entries")
	for i in range(entries.size()):
		var entry: Dictionary = entries[i]
		_check(entry.trial_id == Rules.IDS[i] and entry.slot_id == "annex", "catalogue order and bay")
		_check(entry.instructions.size() in [3, 4] and not entry.summary.is_empty() and not entry.title.is_empty()
			and not entry.controls.is_empty() and not entry.checkpoints.is_empty(), entry.trial_id + " has a full guide")
	entries[0].instructions.clear()
	_check(not Rules.catalogue()[0].instructions.is_empty(), "fresh guides")
	var rules := Rules.new()
	_check(not rules.configure("echoes", 1) and not rules.configure("masks", 0) and not rules.configure("masks", 1000000), "reject unrelated bays and invalid seeds")
	rules.interact(0)
	rules.step(1, Vector3.ZERO, false, 0, false)
	_check(rules.stations().is_empty() and rules.segments().is_empty() and rules.progress() == 0.0, "inactive rules are inert")


func _complete(id: String, seed_value: int) -> void:
	cases += 1
	var rules := Rules.new()
	var label := "%s seed %d" % [id, seed_value]
	_check(rules.configure(id, seed_value), label + " starts")
	var markers := rules.stations()
	var clue := rules.hint()
	_check(not markers.is_empty() and not clue.is_empty(), label + " shows the first objective")
	_check(not rules.configure("unknown", 1) and rules.trial_id == id, label + " survives invalid reconfiguration")
	rules.interact(-1)
	rules.interact(markers.size())
	rules.step(NAN, Vector3.ZERO, false, 1, true)
	_check(rules.progress() == 0.0 and rules.errors == 0 and rules.stations() == markers, label + " rejects invalid events")
	var visit := func(index: int) -> void:
		var before := rules.progress()
		var points := rules.stations()
		_check(index >= 0 and index < points.size(), label + " action references an existing station")
		for i in range(points.size()):
			var p: Vector3 = points[i].position
			_check(absf(p.x) <= 10 and absf(p.z) <= 15 and p.y == 0 and not points[i].label.is_empty(), label + " station inside the room")
			for j in range(i):
				_check(p.distance_to(points[j].position) >= 3.8, label + " distinct reach circles")
		for line in rules.segments():
			_check(line.a.is_finite() and line.b.is_finite() and line.a != line.b, label + " valid visible segment")
		_check(not rules.hint().is_empty() and rules.hint().count("\n") <= 1, label + " short HUD hint")
		rules.interact(index)
		_check(rules.progress() >= before and rules.progress() <= 1.0, label + " checkpoint monotonicity")
	solve(rules, visit)
	_check(rules.completed and rules.progress() == 1.0 and rules.errors == 0, label + " solved without errors")
	var finished := rules.stage
	rules.interact(0)
	rules.step(30, Rules.SPAWN, false, 8, true)
	_check(rules.completed and rules.stage == finished and rules.stations().is_empty() and rules.segments().is_empty(), label + " retires permanently")
	_check(rules.configure(id, seed_value) and rules.stations() == markers and rules.hint() == clue
		and not rules.completed and rules.progress() == 0.0, label + " deterministic retry")


static func _use(rules: Rules, visit: Callable, index: int) -> void:
	if visit.is_valid():
		visit.call(index)
	else:
		rules.interact(index)


static func _walk(rules: Rules, a: Vector3, b: Vector3, brace: bool = false) -> void:
	var frames := ceili(a.distance_to(b) * 30.0)
	for i in range(1, frames + 1):
		rules.step(1.0 / 60.0, a.lerp(b, float(i) / frames), brace, 2.0, false)


static func solve(rules: Rules, visit: Callable = Callable()) -> void:
	# A scene fixture can supply its own interaction admission via visit(index).
	for attempt in range(4):
		if rules.completed:
			return
		var previous := rules.stage
		_section(rules, visit)
		if rules.stage == previous:
			return


static func _section(rules: Rules, visit: Callable) -> void:
	var points := rules.stations()
	var z := 7.0 - 7.0 * rules.stage
	match rules.trial_id:
		"labyrinth":
			if rules.stage == 3:
				_use(rules, visit, 0)
				return
			for point in points:
				if point.label == "OPEN":
					rules.step(0.1, point.position, false, 4.0, false)
			_use(rules, visit, 3)
		"threads", "abyss":
			_use(rules, visit, 0)
			_walk(rules, points[0].position, points[1].position, true)
			if rules.trial_id == "threads":
				_use(rules, visit, 1)
			else:
				rules.step(1.1, points[1].position, true, 0, true)
		"illusions":
			for i in range(3):
				if rules.hint().contains(points[i].label):
					_use(rules, visit, i)
					rules.step(1.1, points[i].position, false, 0, false)
					return
		"glass":
			if rules.stage == 3:
				_use(rules, visit, 0)
				return
			for i in range(3):
				if points[i].label.contains("SHIELD"):
					_use(rules, visit, i)
					rules.step(4.1, points[i].position, points[i].label == "LOW SHIELD", 0, false)
					return
		"babel":
			var load_target: int = points[3].label.get_slice(" ", 1).to_int()
			for i in range(3):
				if i + 1 != 6 - load_target:
					_use(rules, visit, i)
			_use(rules, visit, 3)
		"mirrors":
			var arrow := "LEFT" if rules.hint().contains("LEFT") else "RIGHT"
			for i in range(3):
				_use(rules, visit, i)
				if rules.stations()[i].label == arrow + " / scratch":
					_use(rules, visit, i)
					rules.step(1.11,points[i].position,false,0,false)
					_walk(rules,points[i].position,points[i].position+Vector3.FORWARD*3.2)
					return
		"chains":
			var first := 0 if points[0].label == "LIGHT" else 1
			_use(rules, visit, first)
			_use(rules, visit, 1 - first)
			_use(rules, visit, 2)
		"marionette":
			_use(rules, visit, 0)
			var phrase := rules.hint().split("\n")[0]
			for i in range(3):
				var pose := phrase.split("  ")[i].trim_prefix("Preview · ")
				var feet: Vector3 = points[0].position
				if pose == "JUMP":
					feet.y = 0.8
				rules.step(3.1 if i == 0 else 3.0, feet, pose == "BOW", 2.0 if pose == "STEP" else 0.0, false)
		"spiral":
			_use(rules, visit, 0)
			_walk(rules, points[0].position, points[1].position)
			_walk(rules, points[1].position, points[2].position)
			_use(rules, visit, 2)
		"time":
			_use(rules, visit, 0)
			_use(rules, visit, 1)
			_walk(rules, points[1].position, points[2].position)
			_use(rules, visit, 2)
		"gauntlet":
			if rules.stage == 0:
				rules.step(2.1, Rules.SPAWN, false, 0, false)
			if rules.stage == 1:
				rules.step(0.1, points[0].position, false, 0, false)
			rules.step(0.1, Vector3(0, 0, z), rules.stage == 2, 2, false)
			_use(rules, visit, 1)
		"carousel":
			for tick in range(250):
				for i in range(3):
					if rules.stations()[i].label == "OPEN":
						_use(rules, visit, i)
						return
				rules.step(0.1, Vector3(0, 0, 7), false, 0, false)
		"masks":
			var face := Rules.THREATS.find(points[3].label)
			_use(rules, visit, face)
			_use(rules, visit, 3)
			_use(rules, visit, 4)
		"bone":
			var route := rules.stage % 2
			_use(rules, visit, route)
			_use(rules, visit, route + 2)
			if route == 0:
				_use(rules, visit, 4)
			_use(rules, visit, 5)
		"whispers":
			_use(rules, visit, 0)
			var claims := rules.stations()
			for i in range(1, 4):
				var parts: PackedStringArray = claims[i].label.split(" > ")
				if parts[0] == claims[0].label:
					_use(rules, visit, Rules.LANES.find(parts[1]) + 1)
					return


func _recover(id: String) -> void:
	cases += 1
	var rules := Rules.new()
	rules.configure(id, 271126)
	_section(rules, Callable())
	var points := rules.stations()
	var before := rules.progress()
	_check(before > 0.0 and not rules.completed, id + " has a real checkpoint")
	match id:
		"labyrinth":
			rules.interact(3)
		"threads":
			rules.interact(0)
			rules.step(0.1, points[1].position, false, 8, false)
		"illusions":
			var wrong := 1 if rules.hint().contains(points[0].label) else 0
			rules.interact(wrong)
			rules.step(1.1, points[wrong].position, false, 0, false)
			_check(rules.span.fallen>=0, "hollow tile drops to the winch")
			var shelf: Vector3 = rules.stations()[0].position
			rules.step(.74,shelf,false,0,false)
			for i in 2:
				if rules.span.wheel!=rules.span.target[rules.stage]:
					_check(rules.turn_winch(), "dial takes one detent")
			rules.interact(0)
			rules.step(1.5,shelf,false,0,false)
			_check(rules.span.fallen==-1, "winch brings the operator back")
		"glass":
			rules.interact(0)
			rules.step(4.1, points[0].position, false, 0, false)
		"babel":
			rules.interact(3)
		"mirrors":
			for i in range(3):
				rules.interact(i)
				if rules.stations()[i].label.contains("smooth"):
					rules.interact(i)
					rules.step(3.0, points[i].position, false, 0, false)
					break
		"abyss":
			rules.interact(0)
			rules.step(3.2, points[0].position.lerp(points[1].position, 0.5), false, 4, false)
		"chains":
			rules.interact(0 if points[0].label == "LIGHT" else 1)
			rules.step(8.1, points[0].position, false, 0, false)
		"marionette":
			rules.interact(0)
			rules.step(12.1, Rules.SPAWN, false, 0, false)
		"spiral":
			rules.interact(0)
			rules.step(10.1, points[1].position, false, 0, false)
		"time":
			rules.interact(0)
			rules.step(12.1, points[0].position, false, 0, false)
		"gauntlet":
			rules.interact(1)
		"carousel":
			for i in range(3):
				if points[i].label == "WAIT":
					rules.interact(i)
					break
		"masks":
			rules.interact((Rules.THREATS.find(points[3].label) + 1) % 3)
			rules.interact(3)
		"bone":
			rules.interact(0)
			rules.interact(2)
			rules.interact(5)
			rules.step(18.1, points[5].position, false, 0, false)
		"whispers":
			rules.interact(0)
			var claims := rules.stations()
			for i in range(1, 4):
				if claims[i].label.begins_with(claims[0].label):
					var actual := Rules.LANES.find(claims[i].label.split(" > ")[1])
					rules.interact(1 + (actual + 1) % 3)
					break
	_check(rules.errors > 0 and not rules.feedback.is_empty(), id + " rejects an incorrect attempt with feedback")
	_check(rules.progress() == before and not rules.completed, id + " failure preserves its checkpoint")
	solve(rules)
	_check(rules.completed, id + " recoverable after failure")


func _test_timing() -> void:
	cases += 1
	var rules := Rules.new()
	rules.configure("time", 1)
	rules.interact(0)
	for i in range(60):
		rules.step(1.0 / 60.0, Vector3(0, 0, 7), false, 0, false)
	_check(rules.errors == 1, "continuous thread contact charges a single debt")
	rules.configure("abyss", 1)
	var points := rules.stations()
	rules.interact(0)
	_walk(rules, points[0].position, points[1].position, true)
	rules.step(0.7, points[1].position, true, 0, true)
	rules.step(0.1, points[1].position, true, 0, false)
	rules.step(0.7, points[1].position, true, 0, true)
	_check(rules.stage == 0, "interrupted stabilizer cannot bank")
	rules.step(0.4, points[1].position, true, 0, true)
	_check(rules.stage == 1, "continuous hold banks at the far stabilizer")


func _test_gauntlet_handover() -> void:
	cases += 1
	var rules := Rules.new()
	rules.configure("gauntlet", 271126)
	_section(rules, Callable())
	rules.hand_over()
	_walk(rules, Vector3(0, 0, -4), Vector3(0, 0, 1))
	_check(rules.errors == 0 and rules.stage == 1, "replacement can return to the plate side safely")
	_check(not rules.stations()[1].lit, "retreat grants no door access")
	_walk(rules, Vector3(0, 0, 1), Vector3(0, 0, -1))
	_check(rules.errors == 1 and not rules.stations()[1].lit, "passing forward still requires a fresh latch")
	_section(rules, Callable())
	_check(rules.stage == 2 and rules.errors == 1, "the replacement can press the plate and complete the crossing")


func _test_sound_events() -> void:
	cases += 1
	var rules := Rules.new()
	var events: Array[String] = []
	rules.cue.connect(func(kind: String, source: Vector3):
		_check(source.is_finite(), "audio source is in the room")
		events.append(kind))
	for row in [["labyrinth","shift",6.0], ["glass","wave",3.0], ["abyss","gust",3.0], ["marionette","beat",3.0]]:
		rules.configure(row[0],271126)
		if row[0] != "labyrinth":
			rules.interact(0)
		var feet: Vector3 = rules.stations()[0].position
		rules.step(row[2]-0.05,feet,true,0.0,false)
		if row[0]=="labyrinth":
			_check(events==["intake"], "one advance notice before a shift")
			events.clear()
		_check(events.is_empty(), "no early " + row[1])
		rules.step(0.06,feet,true,0.0,false)
		rules.step(0.01,feet,true,0.0,false)
		_check(events == [row[1]], "one event at " + row[1])
		events.clear()
	rules.configure("whispers",271126)
	rules.interact(0)
	rules.configure("time",271126)
	rules.interact(0)
	rules.interact(1)
	_check(events == ["bell","cut"], "manual actions emit their own sounds")
