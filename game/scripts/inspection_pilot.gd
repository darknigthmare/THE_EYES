extends RefCounted
## One operator at a time. Decisions use the hall's visible markers, current
## instructions and the same interaction admission as a human survivor.

const Rules = preload("res://scripts/annex_trials.gd")
const REACTION := 0.22
var _delay := REACTION


func step(game, actor: EyesSurvivor, delta: float) -> void:
	actor.move_target = actor.global_position
	actor.bot_crouch = false
	actor.bot_sprint = false
	actor.bot_hold = false
	actor.bot_jump = false
	var hall = game.hall
	if hall == null or not actor.active or actor.eliminated or actor.downed or game.get_tree().paused:
		return
	var rules: Rules = hall.rules
	var points: Array[Dictionary] = hall.points
	if rules == null or rules.completed or points.is_empty():
		return
	_delay = maxf(0.0, _delay - delta)
	var feet: Vector3 = hall.to_local(actor.global_position)
	feet.y = 0.0
	if absf(feet.x) > 8.6:
		# A replacement may be behind one of the side covers. Clear its end
		# before turning into the main aisle.
		var bay := clampf(roundf(feet.z / 9.0), -1.0, 1.0) * 9.0
		if absf(feet.z - bay) < 2.2:
			var side := 1.0 if feet.z >= bay else -1.0
			_approach(hall, actor, Vector3(feet.x, 0, bay + side * 2.8), false)
		else:
			_approach(hall, actor, Vector3(signf(feet.x) * 7.5, 0, feet.z), false)
		return
	var index := -1
	var operate := true
	match rules.trial_id:
		"labyrinth":
			_labyrinth(hall, actor, feet, points)
			return
		"threads", "abyss":
			if not points[0].lit:
				index = 0
			else:
				index = 1
				actor.bot_crouch = true
				operate = rules.trial_id == "threads" and points[1].lit
				actor.bot_hold = rules.trial_id == "abyss" and feet.distance_to(points[1].position) < 1.45
			if rules.trial_id == "threads" and hall.passage != null:
				# The two offset anchors overlap trap plates. Approach the far
				# edge, still in reach for both securing and reattaching.
				var end: Vector3 = points[index].position
				end.x += signf(end.x)*1.48
				_approach(hall,actor,end,operate)
				return
		"illusions":
			if rules.span.fallen>=0:
				if not rules.span.at_shelf or rules.span.rising>0.:
					return
				var aligned := rules.span.wheel==rules.span.target[rules.stage]
				_approach(hall,actor,points[0].position,aligned)
				if not aligned and _delay<=0. and hall._nearest(actor)==0:
					_delay = REACTION
					hall.alternate(actor)
				return
			var mark := rules.hint()
			for i in range(3):
				if points[i].lit or mark.contains(points[i].label):
					index = i
					operate = not points[i].lit
					break
		"glass":
			if points.size() == 1:
				index = 0
			else:
				for i in range(3):
					if points[i].label.contains("SHIELD"):
						index = i
						operate = not points[i].lit
						actor.bot_crouch = feet.distance_to(points[i].position) < 1.6
						break
		"babel":
			# One of the three blocks (1 + 2 + 3) must stay off the press.
			var unused: int = 6 - points[3].label.get_slice(" ", 1).to_int()
			index = 3
			for i in range(3):
				if points[i].lit != (i + 1 != unused):
					index = i
					break
		"mirrors":
			var orientation := "LEFT" if rules.hint().contains("LEFT") else "RIGHT"
			index = 0
			for i in range(3):
				if points[i].label=="OPEN":
					var lip := Rules.Glass.frame(rules.stage,i)
					var aligned := absf(feet.x-lip.x)<.47 and feet.z<lip.z+1.12
					if rules.gallery.at_lip or (aligned and feet.z>=lip.z):
						_approach(hall,actor,lip+Vector3.FORWARD*1.41,false)
					else:
						_approach(hall,actor,lip+Vector3.BACK*.74,false)
					return
				if points[i].lit:
					index = i if points[i].label==orientation+" / scratch" else (i+1)%3
			# Step out of the previous reveal before moving across the next
			# gallery. An operator promoted on another floor uses the grid.
			var line: float = points[0].position.z
			if rules.stage>0 and feet.z>line+3.99:
				var last := Rules.Glass.frame(rules.stage-1,rules.gallery.locked[rules.stage-1])
				if feet.z>last.z+1.57:
					var target: Vector3 = hall.to_global(last+Vector3.FORWARD*1.74)
					var path := {"path":game._path(actor.global_position,target),"path_index":0,"target":target}
					actor.move_target = actor.global_position+game._path_direction(actor.global_position,path)*1.6
				else:
					_approach(hall,actor,last+Vector3.FORWARD*2.35,false)
				return
		"chains":
			var first := 0 if points[0].label == "LIGHT" else 1
			if points[2].lit:
				index = 2
			else:
				index = 1 - first if points[first].lit else first
		"marionette":
			if not points[0].lit:
				index = 0
			else:
				_dance(hall, actor, feet, points[0].position, rules.hint())
				return
		"spiral":
			if points[2].lit:
				index = 2
			elif points[0].lit:
				index = 1
				operate = false
			else:
				index = 0
		"time":
			if not points[0].lit:
				index = 0
			elif points[1].lit or feet.z < points[1].position.z - 0.5:
				index = 2
			else:
				# Use the cutter from the safe side, before touching the thread.
				var approach: Vector3 = points[1].position + Vector3.BACK * 1.1
				_approach(hall, actor, approach, feet.distance_to(points[1].position) < 1.65)
				return
		"gauntlet":
			if points[1].lit:
				index = 1
			elif rules.stage == 0 and not points[0].lit:
				var side := 1.0 if feet.z >= points[0].position.z else -1.0
				_approach(hall, actor, points[0].position + Vector3.BACK * 2.0 * side, false)
				return
			elif rules.stage == 1 and not points[0].lit:
				index = 0
				operate = false
			else:
				actor.bot_crouch = rules.stage == 2
				# Cross the line even when a replacement operator starts beyond it.
				_approach(hall, actor, Vector3(0, 0, points[1].position.z + 4.0), false)
				return
		"carousel":
			actor.bot_crouch = feet.distance_to(Vector3(0, 0, 7)) < 1.4
			for point in points:
				if point.label == "OPEN" and feet.distance_to(point.position) < 1.3:
					_approach(hall, actor, point.position, true)
					return
			_approach(hall, actor, Vector3(0, 0, 7), false)
			return
		"masks":
			var face := Rules.THREATS.find(points[3].label)
			if points[3].lit:
				index = 4
			elif face >= 0:
				index = 3 if points[face].lit else face
				operate = rules.faces.split!=face
		"bone":
			if points[5].lit:
				index = 5
			elif points[2].lit:
				index = 4
			elif points[0].lit:
				index = 2
			else:
				index = 3 if points[1].lit else 1
		"whispers":
			if not points[0].lit:
				index = 0
			else:
				for i in range(1, 4):
					var claim: PackedStringArray = points[i].label.split(" > ")
					if claim.size() == 2 and claim[0] == points[0].label and claim[1] in Rules.LANES:
						index = 1 + Rules.LANES.find(claim[1])
						break
	if index >= 0:
		_approach(hall, actor, points[index].position, operate)


func _approach(hall, actor: EyesSurvivor, position: Vector3, operate: bool) -> void:
	var target: Vector3 = hall.to_global(position)
	var distance := actor.global_position.distance_to(target)
	actor.bot_sprint = not actor.bot_crouch and distance > 4.0 and actor.stamina > 15.0
	if distance > 0.38:
		actor.move_target = target
	if operate and distance < 1.35 and _delay <= 0.0:
		_delay = REACTION
		hall.interact(actor)


func _dance(hall, actor: EyesSurvivor, feet: Vector3, centre: Vector3, cue: String) -> void:
	if feet.distance_to(centre) > 1.8 or not cue.begins_with("[ "):
		actor.bot_crouch = hall.passage != null and hall.passage.id == "carnival" and feet.distance_to(centre) < 0.8
		_approach(hall, actor, centre, false)
		return
	match cue.get_slice(" ", 1):
		"BOW":
			actor.bot_crouch = true
		"JUMP":
			actor.bot_jump = actor.is_on_floor()
		"STEP":
			# Keep walking in one direction while the body accelerates.
			actor.move_target = hall.to_global(centre + Vector3.RIGHT * 1.5)


func _labyrinth(hall, actor: EyesSurvivor, feet: Vector3, points: Array[Dictionary]) -> void:
	# Two columns of physical walls separate three lanes. Change lanes only
	# in the service spines between rows, including after an operator handoff.
	var row: float = points[0].position.z if points.size() > 1 else -7.0
	var x := clampf(roundf(feet.x / 6.0), -1.0, 1.0) * 6.0
	if points.size() == 1 or points[3].lit:
		if feet.z > row - 2.6:
			_approach(hall, actor, Vector3(x, 0, row - 3.4), false)
		else:
			_approach(hall, actor, points[-1].position, true)
		return
	var side := 1.0 if feet.z >= row else -1.0
	var spine := row + side * 3.4
	if absf(feet.z - row) > 4.6:
		_approach(hall, actor, Vector3(x, 0, spine), false)
		return
	for i in range(3):
		if not points[i].lit:
			continue
		var lane: Vector3 = points[i].position
		if absf(feet.x - lane.x) < 0.65:
			_approach(hall, actor, lane, false)
		elif absf(feet.z - row) < 2.6:
			_approach(hall, actor, Vector3(x, 0, spine), false)
		else:
			_approach(hall, actor, Vector3(lane.x, 0, spine), false)
		return
