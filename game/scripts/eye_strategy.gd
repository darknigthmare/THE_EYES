extends RefCounted
## The Register Eye competes through the same command gates as a seated Eye.
## A turn in a previously observed route is weak evidence, never authority.
const Memory = preload("res://scripts/eye_memory.gd")
const Hunter = preload("res://scripts/hunter.gd")
const REACTION := {"story":1.1,"standard":0.74,"ruthless":0.5}
const INTERVAL := {"story":3.35,"standard":1.84,"ruthless":1.43}
const SWITCH := {"story":10.2,"standard":7.6,"ruthless":6.2}
var memory := Memory.new()
var reasons: Array[String] = []
var decisions := 0
var turns := 0
var diversions := 0
var next_turn := Vector3.ZERO
var last_decision := ""
var last_diversion := -5.0
var latest_call := Vector3.INF


func _note(reason: String) -> void:
	last_decision = reason
	decisions += 1
	if reasons.size()>=12:
		reasons.pop_front()
	reasons.append(reason)


func clear_contact(game) -> void:
	memory.interrupt()
	next_turn = Vector3.ZERO
	latest_call = Vector3.INF
	game.sight_memory = 0.0
	game.noise_memory = 0.0
	game.tracking.clear()


func _listen(game) -> void:
	if game.noise_memory<=0.0:
		latest_call = Vector3.INF
	elif latest_call!=game.last_noise:
		latest_call = game.last_noise
		memory.hear(latest_call,game.noise_memory)


func _search(game, delta: float, contact: EyesSurvivor) -> Vector3:
	var d: TrialDirector = game.director
	var elapsed: float = game.elapsed
	_listen(game)
	if contact!=null:
		if memory.subject!=contact.get_instance_id():
			next_turn = Vector3.ZERO
		memory.observe(contact.get_instance_id(),contact.global_position,delta)
		if d.difficulty!="story":
			game.tracking.see(memory.subject,contact.global_position,delta)
		game.last_seen = contact.target_point()
		game.sight_memory = 2.85
		var lead: Vector3 = game.tracking.lead(0.28 if d.difficulty=="ruthless" else 0.14)
		return game.last_seen+lead
	memory.forget_contact()
	game.tracking.clear()
	if game.sight_memory>2.05:
		return game.last_seen
	if memory.signal_until>memory.clock:
		if memory.clock-last_diversion>=4.0:
			diversions += 1
			last_diversion = memory.clock
		return memory.signal_area
	if game.sight_memory>0:
		return game.last_seen+next_turn*0.68
	var sweep := Vector3(sin(elapsed*0.27),0,cos(elapsed*0.21))
	if d.phase=="escape":
		var exit: Vector3 = game.inspection.exit_point if game.inspection!=null else EyesArena.EXIT_POSITION
		return exit+Vector3.UP+sweep*5.7
	if game.inspection!=null:
		return game.hall.to_global(Vector3(sweep.x*8,1,sweep.z*12))
	return Vector3(sweep.x*18,1.0,sweep.z*17)


func _choose_socket(game, aim: Vector3) -> int:
	var seat: int = game.director.eye_socket
	var best := -INF
	var next := -1
	for k in 4:
		if k==seat:
			continue
		var point: Vector3 = game.socket_points[k]
		var score := memory.socket_score(k,point.distance_to(aim),game.has_sight(point,aim))
		if score>best:
			best = score
			next = k
	return next


func step(game, delta: float, visible: EyesSurvivor) -> void:
	var d: TrialDirector = game.director
	memory.tick(delta)
	if game.socket_warning_left>0.0:
		visible = null
	var aim := _search(game,delta,visible)
	var desired: Vector3 = (aim-game.socket_points[d.eye_socket]).normalized()
	var speed := 0.63 if d.difficulty=="story" else 1.14
	game.eye_forward = game.eye_forward.slerp(desired,minf(1,delta*speed)).normalized()
	game.eye_camera.position = game.socket_points[d.eye_socket]+game.eye_forward*2.8
	game.eye_camera.look_at(game.eye_camera.position+game.eye_forward)
	game.ai_decision_left -= delta
	game.eye_switch_left -= delta
	if game.eye_switch_left<=0.0 and game.socket_warning_left<=0.0:
		game.eye_switch_left = 1.32
		if d.can_use("blink",false):
			var socket := _choose_socket(game,aim)
			if socket>=0 and game._set_socket(socket):
				memory.visit(socket)
				game.eye_switch_left = SWITCH[d.difficulty]
				game.ai_decision_left = maxf(game.ai_decision_left,REACTION[d.difficulty])
				_note("Inspect a different angle" if memory.signal_until<memory.clock else "Inspect a noise area")
				return
	if visible==null or game.ai_decision_left>0:
		return
	if memory.duration<REACTION[d.difficulty]:
		return
	# Commit the interval even if the target has just stepped behind cover.
	game.ai_decision_left = INTERVAL[d.difficulty]
	if not game.eye_sees(visible.target_point()) or visible.respawn_shield>0 or not game._away_from_start(visible):
		_note("Wait for a contestable sightline")
		return
	if memory.resting(memory.subject) or not game._trap_alert(visible).is_empty() or not game._hunter_alert(visible).is_empty():
		_note("Leave a recovery window")
		return
	next_turn = memory.likely_turn()
	if next_turn!=Vector3.ZERO:
		turns += 1
	var candidates := _options(game,visible)
	while not candidates.is_empty():
		var action: Dictionary = candidates.pop_back()
		var used := false
		match action.id:
			"trap": used = game._activate_trap(action.index)
			"mark": used = game._mark(visible)
			"trick": used = game.powers.consider(visible)
			"summon": used = _call(game,visible)
		if used:
			_note(action.reason)
			return
	_note("Hold energy for a legal command")


func _options(game, subject: EyesSurvivor) -> Array[Dictionary]:
	var choices: Array[Dictionary] = []
	var d: TrialDirector = game.director
	var at := subject.global_position
	if d.can_use("trap"):
		var lead: int = game.tracking.plate(game.trap_points,game.traps)
		for i in game.traps.size():
			if game.traps[i].state!="idle":
				continue
			var trap: Vector3 = game.trap_points[i]
			if not game.eye_sees(trap+Vector3.UP*0.18):
				continue
			if game.hazards.types[i]=="rewind" and not d.can_rewind():
				continue
			var close := (at-trap).slide(Vector3.UP).length()
			var learned := next_turn!=Vector3.ZERO and (at+next_turn-trap).slide(Vector3.UP).length()<EyesArena.TRAP_RADIUS
			if i==lead or learned or close<3.25:
				var reason := "Warn a repeated crossing" if learned else ("Lead visible motion" if i==lead else "Contest a nearby plate")
				var score := 8.7 if i==lead else (7.2 if learned else 6.9-close)
				choices.append({"id":"trap","index":i,"reason":reason,"score":score})
	if subject.gaze>(56 if d.difficulty=="story" else 32) and d.can_use("mark") and not game.marked_until.has(subject.get_instance_id()):
		choices.append({"id":"mark","reason":"Brand sustained exposure","score":4.2+subject.gaze*0.027})
	if game.powers!=null and d.terror>=4 and game.elapsed>=game.powers.next_attempt:
		choices.append({"id":"trick","reason":"Interrupt a familiar sightline","score":4.3})
	var limit := 1 if d.difficulty=="story" else 2
	if game.shadows.size()<limit and d.can_use("summon") and game.elapsed>34 and (d.rage or d.energy>=53):
		choices.append({"id":"summon","reason":"Guard a visible approach","score":4.18+0.026*(d.energy-53)})
	choices.sort_custom(func(a,b): return a.score<b.score)
	return choices


func _call(game, subject: EyesSurvivor) -> bool:
	var kind: int = int(game.metrics.shadows_called)%Hunter.KINDS.size()
	if game.hall!=null and game.hall.rules.trial_id=="marionette":
		kind = Hunter.KINDS.find("Listener")
	elif game.hall!=null and game.hall.rules.trial_id in ["masks","threads"]:
		kind = Hunter.KINDS.find("Seamstress")
	elif next_turn!=Vector3.ZERO and game.director.difficulty!="story":
		kind = Hunter.KINDS.find("Usher")
	game.summon_kind = kind
	var offset := next_turn
	if offset==Vector3.ZERO and game.tracking.confidence>=0.65:
		offset = game.tracking.motion
	if offset.length_squared()<0.1:
		offset = Vector3(sin(game.elapsed),0,cos(game.elapsed))
	var point := subject.global_position+offset.normalized()*5.1
	if game.hall!=null and game.hall.passage!=null:
		point.y = game.hall.passage.floor_height(point)
	# One proposal per decision. Hidden proximity vetoes are never used as
	# a scanning oracle to retry adjacent positions in the same interval.
	return game._summon(point)
