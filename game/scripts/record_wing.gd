extends Node3D
## An optional service loop whose geometry, hand map and navigation grid
## change together. Never displace a visitor when the partitions move.
const Plan = preload("res://scripts/record_plan.gd")
const Works = preload("res://scripts/record_works.gd")
const WARN := 3.2
const LIFT := 1.65
var game
var passage
var plan := Plan.new()
var works := Works.new()
var opened := 1
var timer := 0.0
var state := "rest"
var travel := 0.0
var held := -1
var found := false
var fitted := [false,false]
var reading := 0.0
var dial := 0
var changed := 0
var reversals := 0
var dropped := [false,false]
var visits := 0
var inside := false


func build(path, side: int) -> void:
	passage = path
	game = passage.hall.game
	plan.prepare(passage.id,side,game.seed_value)
	name = "LowerRecord" if side>0 else "UpperRecord"
	opened = plan.approach
	timer = Plan.SHIFTS[plan.realm]
	dial = (plan.answer+1+int(plan.side>0))%4
	works.build(self,game.arena,passage.flooring,plan)
	works.gates[opened].position.y += Works.CLEARANCE
	works.update_gate(opened,"rest",0.0)
	works.turn_dial(dial)
	for wall in plan.walls()+plan.screens+[plan.rack(0),plan.rack(1),plan.pit(),plan.counter(),plan.gate(-opened)]:
		passage.obstacles.append(plan.footprint(wall))


func _exit_tree() -> void:
	works.retire()


func coords(point: Vector3) -> Vector2:
	return plan.local(to_local(point))


func in_area(point: Vector3, margin := 0.0) -> bool:
	var local := coords(point)
	return local.x>=-margin and local.x<Plan.DEPTH+0.5 and absf(local.y)<16.0 and absf(to_local(point).y-plan.height)<3.0


func _occupies(point: Vector3, dir: int) -> bool:
	var p := coords(point)
	return absf(p.x-Plan.BARRIER)<1.29 and absf(p.y-Plan.TRACK*dir)<2.78 and absf(to_local(point).y-plan.height)<3.2


func occupied(dir: int) -> bool:
	for member: EyesSurvivor in game.actors:
		if not member.eliminated and _occupies(member.global_position,dir):
			return true
	for creature in game.shadows:
		if is_instance_valid(creature.node) and _occupies(creature.node.global_position,dir):
			return true
	return false


func _block(area: Rect2, closed: bool) -> void:
	var rect := plan.footprint(area)
	if passage.obstacles.has(rect)==closed:
		return
	var centre := Vector2i(int(passage.hall.position.x),int(passage.hall.position.z))
	if closed:
		passage.obstacles.append(rect)
		passage.hall.cover.append(rect)
	else:
		passage.obstacles.erase(rect)
		passage.hall.cover.erase(rect)
		passage._mark_wall(game.navigation,centre,rect,false)
	passage.mark_grid(game.navigation,centre)
	game.ui.map_route.clear()
	for data in game.bots:
		data.repath = 0.0
	for shadow in game.shadows:
		if is_instance_valid(shadow.node):
			shadow.node.think = 0.0
			shadow.node.route.path = PackedVector2Array()
			shadow.node.route.index = 0


func _sound(key: String, p: Vector2, gain := -12.0) -> void:
	game.soundscape.play_at(key,to_global(plan.point(p,1.26)),1.0,gain)


func _elevate(dir: int, rise: float) -> void:
	var door: Node3D = works.gates[dir]
	door.position.y = plan.height+Works.HEADROOM*0.5+smoothstep(0.0,1.0,rise)*Works.CLEARANCE


func shift(delta: float) -> void:
	# A second full route opens before the old one is marked unavailable.
	# During reversal the new gate is already clear and never descends.
	match state:
		"rest":
			timer = maxf(0.0,timer-delta)
			if timer<=0.0:
				state = "warning"
				timer = WARN
				_sound("ratchet",Vector2(Plan.BARRIER,0))
		"warning":
			timer = maxf(0.0,timer-delta)
			if timer<=0:
				state = "opening"
				travel = 0.0
				_sound("hoist",Vector2(Plan.BARRIER,-opened*Plan.TRACK))
		"opening":
			travel = minf(1.0,travel+delta/LIFT)
			_elevate(-opened,travel)
			if travel>=1.0:
				_block(plan.gate(-opened),false)
				state = "clear"
				timer = 0.96
		"clear":
			timer = 0.96 if occupied(opened) else maxf(timer-delta,0.0)
			if timer<=0:
				state = "closing"
				_block(plan.gate(opened),true)
				_sound("hoist",Vector2(Plan.BARRIER,opened*Plan.TRACK))
				travel = 1.0
		"closing":
			if occupied(opened):
				state = "reversing"
				reversals += 1
			else:
				travel = maxf(0.0,travel-delta/LIFT)
				_elevate(opened,travel)
				if travel<=0.0:
					opened = -opened
					changed += 1
					state = "rest"
					timer = Plan.SHIFTS[plan.realm]
					_sound("retract",Vector2(Plan.BARRIER,-opened*Plan.TRACK),-15)
		"reversing":
			travel = minf(1.0,travel+delta/LIFT)
			_elevate(opened,travel)
			if travel>=1.0:
				_block(plan.gate(opened),false)
				state = "clear"
				timer = 1.4
	works.update_gate(opened,state,timer)


func step(delta: float) -> void:
	if get_tree().paused or not game.director.is_live() or game.punishment:
		return
	reading = maxf(0.0,reading-delta)
	var visitor := false
	for member: EyesSurvivor in game.actors:
		if not member.eliminated and in_area(member.global_position,3.8):
			visitor = true
			break
	if not visitor:
		for creature in game.shadows:
			if in_area(creature.node.global_position,3.8):
				visitor = true
				break
	if visitor or state!="rest":
		shift(delta)
	var present: bool = game.mode=="survivor" and not game.player.eliminated and in_area(game.player.global_position)
	if present and not inside:
		visits += 1
		game.ui.toast(plan.title+"    /    Side record. The match clock continues.",3.4)
	if held>=0 and not present:
		release(game.player,true)
	inside = present


func eligible(actor: EyesSurvivor) -> bool:
	return actor==game.player and actor.active and not actor.is_bot and not actor.eliminated and not actor.downed and not actor.guarding and not actor.aiding \
		and game.mode=="survivor" and game.director.is_live() and not game.punishment and not get_tree().paused and in_area(actor.global_position)


func _near(actor: EyesSurvivor, target: Vector3) -> bool:
	return actor.target_point().distance_to(target)<Plan.REACH and game.has_sight(actor.target_point(),target)


func _action(actor: EyesSurvivor) -> String:
	if not eligible(actor):
		return ""
	if held>=0:
		return "fit" if _near(actor,to_global(plan.point(Plan.FIT,1.1))) else ""
	for i in 2:
		if not fitted[i] and _near(actor,works.bars[i].global_position+Vector3(-0.15*plan.side,0.15,0)):
			return str(i)
	if ready_bridge() and _near(actor,to_global(plan.point(Vector2(Plan.DESK-0.51,0),1.08))):
		return "read"
	return ""


func ready_bridge() -> bool:
	return fitted[0] and fitted[1]


func cargo(actor: EyesSurvivor) -> Node3D:
	return works.bars[held] if held>=0 and actor==game.player else null


func release(actor: EyesSurvivor, reclaim := false) -> bool:
	if held<0 or actor!=game.player:
		return false
	var index := held
	held = -1
	var bar: Node3D = works.bars[index]
	var standing := actor.global_position
	var at := coords(standing)
	var valid := in_area(standing) and at.x>1.3 and absf(to_local(standing).y-plan.height)<0.28 \
		and not _occupies(standing,1) and not _occupies(standing,-1)
	if valid and not reclaim:
		var cell := Vector2i(roundi(standing.x),roundi(standing.z))
		valid = game.navigation.is_in_boundsv(cell) and not game.navigation.is_point_solid(cell)
	dropped[index] = valid and not reclaim
	bar.position = plan.point(at,0.21) if dropped[index] else works.home[index]
	bar.show()
	game.ui.toast("Support set down. Approach it to take it back." if dropped[index] else "Support returned to the marked rack.",2.2)
	return true


func interact(actor: EyesSurvivor, turn := false) -> bool:
	var action := _action(actor)
	if action.is_empty() or (turn and action!="read"):
		return false
	if action in ["0","1"]:
		if actor.carrying>=0 or game.trial_world.has_cargo(actor):
			return false
		held = int(action)
		dropped[held] = false
		works.bars[held].hide()
		game.kit.cancel()
		_sound("pickup",coords(actor.global_position))
		game.ui.toast("Carry this support to the bridge. G sets it down.",3.0)
	elif action=="fit":
		fitted[held] = true
		works.fit(held)
		held = -1
		_sound("clamp",Plan.FIT,-8)
		if ready_bridge():
			_block(plan.pit(),false)
			works.open()
			game.ui.toast("Both supports secured. Read the word on the bridge.",3.5)
			_sound("bridge",Vector2(Plan.GAP,0),-7)
	elif found:
		if turn:
			return false
		reading = 14.0
		_sound("paper",Vector2(Plan.DESK,0),-13)
	elif turn:
		dial = (dial+1)%4
		works.turn_dial(dial)
		_sound("typewheel",Vector2(Plan.DESK,0),-11)
	elif dial==plan.answer:
		if game.track!=null:
			game.track.mark(game.elapsed,"relic")
		var saved: bool = game.chronicle.record_finding(plan.number,game.qa_capture.is_empty() and not game.profiling)
		if not found:
			game.event_log.append({"time":snappedf(game.elapsed,0.01),"kind":"record","data":{"index":plan.number}})
		reading = 14.0
		found = true
		works.reveal()
		_sound("paper",Vector2(Plan.DESK,0))
		game.ui.toast("Record entered in the Register." if saved else "Record kept for this session. Storage unavailable.",3.5)
	else:
		_sound("scrape",Vector2(Plan.DESK,0))
		game.ui.toast("Read the word between the brass rails, then turn the dial.",3.5)
	return true


func objective() -> String:
	var progress := fitted.count(true)
	var current := -opened if state in ["clear","closing","reversing"] else opened
	var msg := "Go through the %s door."%("north" if current<0 else "south")
	if held>=0:
		msg = "Fit the support at the central cut."
	elif ready_bridge():
		msg = "Read the bridge. Match the seal at the desk." if not found else "Use the gallery arch to return."
	elif coords(game.player.global_position).x>Plan.BARRIER:
		var next := 1 if fitted[0] else 0
		msg = "Find a support in the "+("south" if next==1 else "north")+" bay."
		if dropped[next]:
			msg = "Retrieve the loose support marked on TAB."
	return "%s   /   %d of 2 supports\n%s"%[plan.title,progress,msg]


func prompt(actor: EyesSurvivor) -> String:
	var action := _action(actor)
	if action=="read":
		if found:
			return "E   Read again    /    TAB   Find the gallery"
		return "R   Turn to match the bridge    /    E   Check\n"+Plan.DIALS[plan.realm][dial].to_upper()
	if action=="fit":
		return "E   Fit the support    /    G   Set down"
	if action in ["0","1"]:
		return "E   Take support 0"+str(int(action)+1)
	if state!="rest":
		return "PARTITIONS   /   %s"%("Step clear of the tracks" if state=="warning" else "Follow the open lamps")
	if held>=0:
		return "G   Set down    /    Find the bridge"
	return "Optional record    /    TAB   Floor plan"


## A plain snapshot lets the compass render a local plan without retaining
## room nodes on restart. Unknown dial answers and fragments stay off it.
func map_view(actor: EyesSurvivor) -> Dictionary:
	if not in_area(actor.global_position):
		return {}
	var items: Array[Vector2] = []
	for i in 2:
		if i!=held and not fitted[i]:
			items.append(coords(works.bars[i].global_position))
	var corridors: Array[int] = []
	for k in [-1,1]:
		if not passage.obstacles.has(plan.footprint(plan.gate(k))):
			corridors.append(k)
	var walls: Array = plan.walls()+plan.screens+[plan.rack(0),plan.rack(1),plan.counter()]
	if not ready_bridge():
		walls.append(plan.pit())
	return {"side":plan.side,"origin":plan.outer,"title":plan.title,"open":corridors,"phase":state,
		"walls":walls,"items":items,"span":ready_bridge(),"bridge":Plan.FIT,"desk":Vector2(Plan.DESK,0),
		"track":Vector2(Plan.BARRIER,Plan.TRACK),"facing":actor.rotation.y,"you":coords(actor.global_position)}
