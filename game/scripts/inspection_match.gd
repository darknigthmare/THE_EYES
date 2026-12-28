extends RefCounted
## Competitive inspection uses a single physical operator. Other survivors
## escort, rescue or run to the exit. Trial authority stays with the director.
const Hall = preload("res://scripts/inspection_hall.gd")
const SOCKETS := [Vector3(0,4.85,-14.5),Vector3(10,4.85,0),Vector3(0,4.85,14.5),Vector3(-10,4.85,0)]
const PLATES := [Vector3(-3,0,-10.5),Vector3(3,0,-10.5),Vector3(-3,0,-3.5),Vector3(3,0,-3.5),
	Vector3(-3,0,3.5),Vector3(3,0,3.5),Vector3(-3,0,10.5),Vector3(3,0,10.5)]
const EXIT := Vector3(0,0,-14.6)
const FORMATION := [0.0,-2.0,2.0,-4.0,4.0,-6.0,6.0]

var game
var hall: Hall
var director: TrialDirector
var operator: EyesSurvivor
var pilot: Pilot
const Pilot = preload("res://scripts/inspection_pilot.gd")
var exit_point: Vector3
var exit_trim: Array[MeshInstance3D] = []
var holds := {}
var old_grid: AStarGrid2D
var travelling := false


func configure(controller) -> void:
	game = controller
	hall = game.hall
	director = game.director
	old_grid = game.navigation
	game.arena.move_devices(hall,SOCKETS,PLATES,0.55)
	game.arena.bursts.reparent(game,false)
	var sockets: Array[Vector3] = []
	var plates: Array[Vector3] = []
	for p in SOCKETS:
		sockets.append(hall.to_global(p))
	for p in PLATES:
		plates.append(hall.to_global(p))
	game.socket_points = sockets
	game.trap_points = plates
	exit_point = hall.to_global(EXIT)
	var arena: EyesArena = game.arena
	for side in [-1,1]:
		exit_trim.append(arena.box(Vector3(side*1.52,1.58,-15.08),Vector3(0.15,3.16,0.25),arena.mats.brass,false,hall))
	exit_trim.append(arena.box(Vector3(0,3.14,-15.08),Vector3(3.2,0.15,0.25),arena.mats.brass,false,hall))
	arena.box(Vector3(0,1.55,-15.26),Vector3(2.94,3.1,0.1),arena.mats.iron,false,hall)
	if game.squad_world != null:
		game.squad_world.order = "follow"
	_begin_leg()


func shutdown() -> void:
	game.arena.move_devices(game.arena,EyesArena.SOCKETS,EyesArena.TRAP_POSITIONS,1.0)
	game.arena.bursts.reparent(game.arena,false)
	game.socket_points = EyesArena.SOCKETS
	game.trap_points = EyesArena.TRAP_POSITIONS
	game.navigation = old_grid


func _begin_leg() -> void:
	if game.strategy!=null:
		game.strategy.clear_contact(game)
	var grid := AStarGrid2D.new()
	var centre := Vector2i(int(hall.position.x),int(hall.position.z))
	var span := hall.passage.width-1 if hall.passage != null else 10
	grid.region = Rect2i(centre-Vector2i(span,15),Vector2i(2*span+1,31))
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	game.navigation = grid
	if hall.passage != null:
		hall.passage.drop(game.player,true)
		hall.passage.mark_grid(grid,centre)
	for x in [-9,9]:
		if hall.passage != null:
			for z in [-4,4]:
				game._block_rect(Vector2(centre)+Vector2(x,z),Vector2(2,2))
		else:
			for z in [-9,0,9]:
				game._block_rect(Vector2(centre)+Vector2(x,z),Vector2(0,4))
	if hall.works!=null:
		hall.works.link_grid(grid)
	if director.annex.trial_id == "labyrinth":
		for x in [-3,3]:
			for z in [-7,0,7]:
				game._block_rect(Vector2(centre)+Vector2(x,z),Vector2(2,4))
	for i in game.actors.size():
		var actor: EyesSurvivor = game.actors[i]
		if actor.eliminated:
			continue
		actor.global_position = hall.to_global(Hall.Rules.SPAWN + Vector3.RIGHT*FORMATION[i])
		actor.velocity = Vector3.ZERO
		actor.rotation.y = 0.0
		actor.pitch = 0.0
		actor.head.rotation.x = 0.0
		actor.move_target = actor.global_position
		actor.bot_hold = false
		actor.bot_jump = false
		actor.bot_crouch = false
		actor.respawn_shield = maxf(actor.respawn_shield,3.0)
		if game.squad_world != null:
			game.squad_world.hold_points[actor.get_instance_id()] = actor.global_position
	for data in game.bots:
		data.repath = 0.0
		data.task = ""
		data.action_time = 0.0
	# Existing hazards cannot stay inside newly erected walls. Keep all paid
	# cooldowns, health, eliminations, rescue budgets and the match clock.
	for shadow in game.shadows:
		shadow.node.queue_free()
	game.shadows.clear()
	if game.hazards!=null:
		game.hazards.reset()
	if game.powers!=null:
		game.powers.reset()
	if game.perceptions!=null and game.perceptions.visible:
		game.perceptions.end_episode()
	for i in game.traps.size():
		game.traps[i] = {"state":"idle","left":0.0,"hit":[]}
		game.arena.set_trap(i,"idle")
	game.tracking.clear()
	game.noise_memory = 0.0
	game.sight_memory = 0.0
	operator = null
	_select_operator()


func _eligible(actor: EyesSurvivor) -> bool:
	return actor != null and actor.active and not actor.downed and not actor.eliminated


func _select_operator() -> void:
	var chosen: EyesSurvivor
	var squad: EyesSquadWorld = game.squad_world
	if _eligible(game.player) and (squad == null or squad.order != "work"):
		chosen = game.player
	else:
		for data in game.bots:
			var bot: EyesSurvivor = data.actor
			if _eligible(bot) and (squad == null or not squad.assignments.values().has(bot.get_instance_id())):
				chosen = bot
				break
		if chosen == null and _eligible(game.player):
			chosen = game.player
	if chosen == operator:
		return
	if operator != null:
		operator.bot_hold = false
		operator.bot_jump = false
		if not travelling and director.annex == hall.rules:
			var r = director.annex
			# Pass a loose face hand to hand only. Dropped masks go back
			# to the case, and an unbanked seal always returns to its post.
			var exchange: bool = r.faces!=null and r._selected>=0 and not r._passed and _eligible(operator) and _eligible(chosen) and (
				operator.global_position.distance_to(chosen.global_position)<=r.Faces.REACH and
				game.has_sight(operator.target_point(),chosen.target_point()))
			if exchange:
				r.cue.emit("strap",hall.to_local(chosen.global_position))
				r.feedback = "%s passed to %s."%[r.FACES[r._selected],chosen.display_name]
			else:
				r.hand_over()
	operator = chosen
	if hall.rules==director.annex and not travelling:
		hall._refresh()
	pilot = Pilot.new() if operator != null and operator.is_bot else null


func _move(data: Dictionary, target: Vector3, delta: float) -> void:
	var actor: EyesSurvivor = data.actor
	data.repath -= delta
	if data.repath <= 0.0 or data.target.distance_to(target) > 1.0:
		data.target = target
		data.repath = 0.45
		data.path = game._path(actor.global_position,target)
		data.path_index = 0
	actor.move_target = actor.global_position+game._path_direction(actor.global_position,data)*1.5
	actor.bot_crouch = false
	actor.bot_sprint = director.phase == "escape"
	actor.bot_hold = false


func _escort(data: Dictionary, i: int, delta: float) -> void:
	var actor: EyesSurvivor = data.actor
	data.task = "escort"
	var destination := hall.to_global(Vector3(7.8 if i%2 else -7.8,0,6 if i<2 else -6))
	if operator != null:
		destination.z = clampf(operator.global_position.z+(3 if i<2 else -3),-13.0,13.0)
	if i >= 4:
		destination.x += 1.8 if i%2 == 0 else -1.8
		destination.z = clampf(destination.z+2.6,-13.0,13.0)
	_move(data,destination,delta)
	for index in game.traps.size():
		if game.traps[index].state == "warning" and game._in_trap(actor,index):
			actor.move_target = destination
			actor.bot_sprint = true


func open_exit() -> void:
	for bar in exit_trim:
		bar.material_override = game.arena.mats.cyan
	hall.points = [{"kind":"gate","label":"EXIT","position":EXIT,"lit":true,"danger":false}]
	hall.arena.inscription("EXIT   /   HOLD E",Vector3(0,2.2,-14.95),Color("b8f5de"),31,hall)
	for data in game.bots:
		data.repath = 0.0
		data.actor.bot_hold = false


func _at_door(actor: EyesSurvivor) -> bool:
	return actor.global_position.distance_to(exit_point) <= 2.2 and game.has_sight(actor.target_point(),exit_point+Vector3.UP)


func _escape(actor: EyesSurvivor, delta: float) -> void:
	var id := actor.get_instance_id()
	var held := actor.is_bot or actor.held("interact")
	holds[id] = float(holds.get(id,0.0))+delta if held and _at_door(actor) else 0.0
	if holds[id] >= TrialDirector.EXIT_HOLD:
		game.ledger.crossed = actor == game.player
		director.register_escape()


func step(delta: float) -> void:
	if game.punishment:
		game._update_punishment(delta)
		return
	if not director.is_live():
		return
	if hall.passage!=null:
		for room in hall.passage.rooms:
			room.step(delta)
	if director.phase == "hunt":
		if hall.rules != director.annex and not travelling:
			if hall.passage != null:
				travelling = true
				hall.passage.begin()
				game.ui.toast("Seal secured. Cross "+hall.passage.wing+".",3.0)
			else:
				_change_layout()
		_select_operator()
	for i in game.bots.size():
		var data: Dictionary = game.bots[i]
		var bot: EyesSurvivor = data.actor
		if not _eligible(bot):
			holds.erase(bot.get_instance_id())
			continue
		if game.squad_world != null:
			if game.squad_world.drive_bot(data,i,delta):
				holds.erase(bot.get_instance_id())
				continue
			game.squad_world.auto_ability(bot)
		if game.powers!=null and bot!=operator and game.powers.distracted(bot,delta):
			continue
		if director.phase == "escape":
			data.task = "escape"
			_move(data,exit_point,delta)
			_escape(bot,delta)
			if director.phase == "ended":
				return
		elif travelling:
			data.task = "crossing"
			var next: Vector3 = hall.passage.station.global_position
			if bot != operator:
				next.z += 1.8 if i%2 else -1.8
			_move(data,next,delta)
		elif bot == operator and hall.passage != null and absf(hall.to_local(bot.global_position).x) > 8.5:
			# A promoted escort may be behind a partition or still in a wing.
			_move(data,hall.to_global(Hall.Rules.SPAWN),delta)
		elif bot == operator:
			data.task = "operate"
			pilot.step(game,bot,delta)
			if hall.rules != director.annex or director.phase != "hunt":
				return
		else:
			_escort(data,i,delta)
	if game.squad_world != null:
		game._update_spectator()
	var aiding: bool = game.player.guarding or (game.squad_world != null and game.squad_world.player_rescuing)
	if director.phase == "escape":
		if _eligible(game.player) and not aiding:
			_escape(game.player,delta)
		else:
			holds.erase(game.player.get_instance_id())
	elif operator != null and not (operator == game.player and aiding):
		if travelling:
			if hall.passage.arrive(operator):
				_change_layout()
		else:
			hall.advance(delta,operator)
	elif not travelling and director.annex==hall.rules and hall.rules.faces!=null:
		# Guarding or a rescue must not prolong a purchased outage.
		hall.rules.age_face(delta)
		hall._refresh(delta)
	elif not travelling and director.annex==hall.rules and hall.rules.gallery!=null:
		hall.rules.age_glass(delta)
		hall._refresh(delta)
	elif not travelling and director.annex==hall.rules and hall.rules.span!=null:
		hall.works.sample(operator,delta)
		hall.rules.age_span(delta)
		hall._refresh(delta)
	elif not travelling and director.annex==hall.rules and hall.rules.tow!=null:
		hall.rules.age_sweep(delta)
		hall._refresh(delta)
	elif not travelling and director.annex==hall.rules and hall.works!=null and director.phase=="hunt":
		hall.works.unattended(delta)


func _change_layout() -> void:
	travelling = false
	hall.start_layout()
	_begin_leg()
	game.picture.rescan(game)
	game.ui.toast(briefing(),4.0)


func briefing() -> String:
	return "SEAL %d / %s" % [director.seals.values().count(true)+1,game.ui.trial_name(director.annex.trial_id)]


func objective() -> String:
	if travelling:
		return hall.passage.objective()
	if director.phase == "escape":
		return "The north exit is open. Hold E at the door for 1.5 seconds."
	return director.annex.hint()


func prompt() -> String:
	if director.phase == "preparation":
		return "Use the side bays for cover. Three trials. One clock."
	if game.squad_world != null and game.squad_world.nearby_downed(game.player) != null:
		return "[ HOLD E ]   Rescue ally"
	if hall.passage!=null:
		var room = hall.passage.room_at(game.player)
		if room!=null:
			return room.prompt(game.player)
		if hall.passage.room_at(game.player,3.8)!=null and director.phase=="hunt":
			return "Optional record   /   Step through the outer arch"
	if director.phase == "escape":
		return "[ HOLD E ]  Escape" if _at_door(game.player) else "Go north to the exit"
	if operator != null and operator.is_bot:
		return "%s operates  /  F  Take over" % operator.display_name
	if travelling:
		if hall.passage.can_break(game.player):
			return "[ E ]  Pry loose boards   /   Loud"
		return "Crossing  /  %d of %d    TAB  Route" % [hall.passage.index+1,hall.passage.targets.size()]
	return hall.prompt()
