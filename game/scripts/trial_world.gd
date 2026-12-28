class_name EyesTrialWorld
extends RefCounted

const RITUAL_RADIUS := 2.8
## Shared spatial command path: humans and bots use exactly these validations.

const Props = preload("res://scripts/trial_apparatus.gd")
const ThirdWorld = preload("res://scripts/third_world.gd")
var game
var state
var apparatus: EyesTrialApparatus
var clock_operator: int = 0
var third: ThirdWorld

func configure(p_game, p_state, p_apparatus: EyesTrialApparatus) -> void:
	game = p_game
	state = p_state
	apparatus = p_apparatus
	clock_operator = 0
	state.cards.timed = game.director.extended
	state.cards.team = state.cards.timed and game.session_mode=="squad"
	state.gears.timed = game.director.extended
	state.vigil.timed = game.director.extended
	third = ThirdWorld.new()
	third.configure(self,apparatus.third)

func _valid(actor: EyesSurvivor) -> bool:
	return actor in game.actors and not actor.eliminated and not actor.downed and state.live and not game.get_tree().paused and not (actor == game.player and game.punishment)

func _within(actor: EyesSurvivor, point: Vector3, radius: float) -> bool:
	return _valid(actor) and actor.global_position.distance_to(point) <= radius and game.has_sight(actor.target_point(),point+Vector3.UP*1.65)

func has_cargo(actor: EyesSurvivor) -> bool:
	if game.hall!=null and game.hall.passage!=null and game.hall.passage.cargo(actor)!=null:
		return true
	var id = actor.get_instance_id()
	return state.carried_relic(id) >= 0 or state.ember_owner == id or third.has_cargo(actor)

# Hand display reads the same ownership as deposit and release. A shelf
# may be hidden while carried, so share geometry without moving its root.
func cargo_source(actor: EyesSurvivor) -> Node3D:
	if game.hall!=null and game.hall.passage!=null:
		return game.hall.passage.cargo(actor)
	if actor.carrying >= 0:
		return game.arena.motes[actor.carrying]
	var id := actor.get_instance_id()
	var relic: int = state.carried_relic(id)
	if relic >= 0:
		return apparatus.relic_nodes[relic]
	if state.ember_owner == id:
		return apparatus.ember
	var cell: int = third.state.carried_cell(id)
	if cell >= 0:
		return apparatus.third.cell_nodes[cell]
	return null

func release(actor: EyesSurvivor) -> void:
	if game.hall!=null and game.hall.passage!=null:
		game.hall.passage.drop(actor,true)
	state.release_actor(actor.get_instance_id())
	third.release(actor)
	if actor.carrying >= 0:
		game._drop_mote(actor)
	if clock_operator == actor.get_instance_id():
		clock_operator = 0

func cancel_actor(actor: EyesSurvivor) -> void:
	third.cancel_actor(actor)

func cancel_all() -> void:
	third.cancel_all()

func _command(kind: String, index: int, point: Vector3, radius: float, title: String) -> Dictionary:
	return {"kind":kind,"index":index,"point":point,"radius":radius,"title":title}

func apparatus_options(actor: EyesSurvivor) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	if not _valid(actor):
		return options
	options.append_array(third.options(actor))
	var id = actor.get_instance_id()
	if state.trial_for_slot("silent") == "vault" and not game.director.seals.silent:
		var instruction := "[ E ]  Show the four relics  /  %ds"%int(state.cards.STUDY if state.cards.lesson else state.cards.WINDOW)
		if state.cards.shown>0.:
			instruction = "[ R ]  Pin a visible row   /   %.1fs"%state.cards.shown
		options.append(_command("vault_read",0,Props.VAULT_DESK,2.7,instruction))
		var relic: int = state.carried_relic(id)
		if relic >= 0:
			for i in range(4):
				if state.vault_cradles[i] < 0:
					options.append(_command("vault_deposit",i,Props.CRADLE_POSITIONS[i],1.85,"[ E ]  Place %s in cradle %d" % [Props.RELIC_NAMES[relic],i+1]))
		elif actor.carrying < 0 and state.ember_owner != id and not third.has_cargo(actor):
			for i in range(6):
				if state.relic_available(i):
					options.append(_command("vault_pickup",i,shelf(i),1.9,shelf_hint(i)))
	if state.trial_for_slot("echoes") == "ritual" and not game.director.seals.echoes:
		if state.ember_owner == 0 and state.ritual_index < 5 and not has_cargo(actor) and actor.carrying < 0:
			options.append(_command("ember_pickup",0,Props.EMBER_POSITION,1.8,"[ E ]  Take the shared ember"))
		if state.ritual_index==5 and game.director.is_practice() and state.vigil.approach>0.:
			options.append(_command("ritual_ward",0,Props.RITUAL_CENTER,2.4,"[ E ]  Dismiss the west procession"))
		if state.ritual_index<5:
			options.append(_command("ritual_read",0,Props.RITUAL_CENTER,2.4,"[ E ]  Copy the five names  /  10s"))
			for i in 5:
				if not state.ritual_vessel_lit(i):
					var word: String = state.vigil.label(i)
					var note: String = "[ R ]  %s %s"%["Unmark" if state.vigil.marked==i else "Mark",word]
					if state.ember_owner==id:
						note = "[ E ]  Light %s      "%word+note
					options.append(_command("ritual_light" if state.ember_owner==id else "ritual_mark",i,Props.VESSEL_POSITIONS[i],1.8,note))
	if state.trial_for_slot("relay") == "clock" and not game.director.seals.relay:
		for i in 3:
			var lever: String = state.gears.LETTER[i]
			var label := "[ E ]  %s   /   %s       [ R ]  Inverse"%[lever,state.gears.label(i)]
			if state.clock_target[i]==state.clock_hands[i]:
				label += "       [ X ]  %s %s"%["Release" if state.gears.pin==i else "Pin",lever]
			options.append(_command("clock_turn",i,Props.CLOCK_LEVERS[i],1.9,label))
		var restore := "Restore bank" if not state.gears.saved.is_empty() else "Reset"
		options.append(_command("clock_confirm",0,Props.CLOCK_CENTER,2.7,"[ E ]  Seal    [ R ]  Test next turn    [ X ]  "+restore))
	return options


func nearest(actor: EyesSurvivor) -> Dictionary:
	var best: Dictionary = {}
	var distance: float = INF
	for option in apparatus_options(actor):
		var d = actor.global_position.distance_to(option.point)
		if d < distance and _within(actor,option.point,option.radius):
			best = option
			distance = d
	return best

func interact(actor: EyesSurvivor, direction: int = 1, reset: bool = false) -> bool:
	var option = nearest(actor)
	if direction<0 and not reset:
		if option.get("kind")=="vault_read" and state.cards.shown>0.:
			return perform(actor,"vault_note")
		if state.carried_relic(actor.get_instance_id())>=0:
			return perform(actor,"vault_inspect")
	if option.is_empty():
		return false
	if reset:
		if option.kind=="clock_turn":
			return perform(actor,"clock_latch",option.index)
		if option.kind == "clock_confirm":
			perform(actor,"clock_reset",0)
			return true
		return false
	if option.kind in ["ritual_light","ritual_mark"]:
		if direction<0:
			return perform(actor,"ritual_mark",option.index)
		if option.kind=="ritual_mark":
			return false
	if direction<0 and option.kind=="clock_confirm":
		return perform(actor,"clock_preview")
	if direction < 0 and option.kind == "strings_cut":
		perform(actor,"strings_mark",option.index)
		return true
	if direction < 0 and option.kind == "chimes_read" and game.director.is_practice():
		return perform(actor,"chimes_auto")
	if direction < 0 and option.kind == "chimes_strike":
		perform(actor,"chimes_damp",option.index)
		return true
	if direction < 0 and option.kind != "clock_turn":
		return false
	perform(actor,option.kind,option.index,direction)
	return true

func perform(actor: EyesSurvivor, kind: String, index: int = 0, direction: int = 1) -> bool:
	if not _valid(actor):
		return false
	var id = actor.get_instance_id()
	if kind.begins_with("light_") or kind.begins_with("strings_") or kind.begins_with("chimes_"):
		return third.perform(actor,kind,index)
	match kind:
		"vault_read":
			if not _within(actor,Props.VAULT_DESK,2.7) or not state.read_vault():
				return false
			apparatus.refresh(0.)
			return true
		"vault_note":
			return _within(actor,Props.VAULT_DESK,2.7) and state.mark_cradle(id)
		"vault_inspect":
			return state.weigh_relic(id)
		"vault_pickup":
			if index < 0 or index >= 6 or actor.carrying >= 0 or third.has_cargo(actor) or not _within(actor,shelf(index),1.9):
				return false
			return state.pickup_relic(id,index)
		"vault_deposit":
			if index < 0 or index >= 4 or not _within(actor,Props.CRADLE_POSITIONS[index],1.85):
				return false
			return state.deposit_relic(id,index)
		"ember_pickup":
			if actor.carrying >= 0 or third.has_cargo(actor) or not _within(actor,Props.EMBER_POSITION,1.8):
				return false
			return state.take_ember(id)
		"ritual_ward":
			if not game.director.is_practice() or state.vigil.approach<=0. or not _within(actor,Props.RITUAL_CENTER,2.4):
				return false
			state.vigil.approach = 0.
			return true
		"ritual_read":
			return _within(actor,Props.RITUAL_CENTER,2.4) and state.read_tablet()
		"ritual_mark":
			return index>=0 and index<5 and _within(actor,Props.VESSEL_POSITIONS[index],1.8) and state.mark_vessel(id,index)
		"ritual_light":
			if index < 0 or index >= 5 or not _within(actor,Props.VESSEL_POSITIONS[index],1.8):
				return false
			return state.light_vessel(id,index)
		"clock_turn":
			if index < 0 or index >= 3 or not _within(actor,Props.CLOCK_LEVERS[index],1.9):
				return false
			return state.turn_clock(index,direction,id)
		"clock_latch":
			return index>=0 and index<3 and _within(actor,Props.CLOCK_LEVERS[index],1.9) and state.latch_clock(id,index)
		"clock_preview":
			return _within(actor,Props.CLOCK_CENTER,2.7) and state.preview_clock()
		"clock_reset":
			if not _within(actor,Props.CLOCK_CENTER,2.7):
				return false
			return state.reset_clock()
		"clock_confirm":
			if not _within(actor,Props.CLOCK_CENTER,2.7):
				return false
			return state.confirm_clock()
	return false

func step(delta: float) -> void:
	third.step(delta)
	if state.live and not game.get_tree().paused and not state.vault_carriers.is_empty():
		for id in state.vault_carriers.keys():
			var found := false
			for member: EyesSurvivor in game.actors:
				if member.get_instance_id()!=id or not _valid(member):
					continue
				var at := member.global_position
				found = at.is_finite() and absf(at.x)<=27. and absf(at.z)<=24. and at.y>=-2. and at.y<=10.
				break
			if not found:
				state.release_actor(id)
	if state.trial_for_slot("echoes") != "ritual":
		return
	if not state.live or game.get_tree().paused or game.director.seals.echoes:
		return
	var occupied := false
	var carrier: EyesSurvivor
	for actor: EyesSurvivor in game.actors:
		if not _valid(actor):
			continue
		var at := actor.global_position
		if not at.is_finite() or absf(at.x)>27. or absf(at.z)>24. or at.y< -2. or at.y>10.:
			continue
		if actor.get_instance_id()==state.ember_owner:
			carrier = actor
		if inside_ritual(at):
			occupied = true
	if carrier==null and state.ember_owner!=0:
		state.release_actor(state.ember_owner)
	state.charge_ritual(delta,occupied)
	if apparatus.candles!=null:
		apparatus.candles.procession(game,carrier,delta)


static func inside_ritual(at: Vector3) -> bool:
	return absf(at.y)<=.5 and (at-Props.RITUAL_CENTER).slide(Vector3.UP).length_squared()<=RITUAL_RADIUS*RITUAL_RADIUS


func shelf(id: int) -> Vector3:
	return Props.RELIC_POSITIONS[state.cards.rack.find(id)]


func shelf_hint(id: int) -> String:
	if state.cards.covered==state.cards.rack.find(id):
		return "[ E ]  Carry object   /   Label obscured. Inspect in hand."
	return "[ E ]  Carry %s      [ G ]  Return to shelf"%state.cards.describe(id)


# Produce the same authorized reading for a local or a remote survivor.
# Range, active orders, possessions and visible rows are all host facts.
func readout(actor: EyesSurvivor) -> Dictionary:
	if not _valid(actor) or actor.carrying>=0 or third.has_cargo(actor):
		return {}
	var seals: Dictionary = game.director.seals
	var id := actor.get_instance_id()
	var text := ""
	if state.trial_for_slot("silent")=="vault" and not seals.silent and state.ember_owner!=id:
		text = vault_display(actor)
	if state.trial_for_slot("echoes")=="ritual" and not seals.echoes and state.carried_relic(id)<0:
		var tablet := vigil_display(actor)
		if not tablet.is_empty():
			text = tablet
	if not has_cargo(actor):
		if state.trial_for_slot("relay")=="chimes" and not seals.relay and third.keeper.nearby(actor):
			text = third.keeper.score(id if actor.remote else 0)
		if state.trial_for_slot("echoes")=="strings" and not seals.echoes:
			var evidence: String = third.evidence(actor)
			if not evidence.is_empty():
				return {"board":evidence,"score":false}
		if state.trial_for_slot("relay")=="clock" and not seals.relay:
			var face := clock_display(actor)
			if not face.is_empty():
				text = face
	return {"board":text,"score":true} if not text.is_empty() else {}


func sees_desk(actor: EyesSurvivor) -> bool:
	return _valid(actor) and actor.global_position.distance_squared_to(Props.VAULT_DESK)<=6.4*6.4 and game.has_sight(actor.target_point(),Props.VAULT_DESK+Vector3.UP*2.)


func vault_display(actor: EyesSurvivor) -> String:
	if not _valid(actor):
		return ""
	var id := actor.get_instance_id()
	var held: int = state.carried_relic(id)
	var cards: TrialSet.CardIndex = state.cards
	var nearby := actor.global_position.distance_squared_to(Props.VAULT_DESK)<=6.4*6.4
	var note := cards.compare(id,held,state.vault_targets)
	if held<0 and not nearby and note.is_empty():
		return ""
	var word := "VAULT    %d / 4"%(4-state.vault_cradles.count(-1))
	if held>=0:
		word = cards.describe(held)
	if cards.left>0.:
		word += "    %ds"%ceili(cards.left)
	if cards.shown>0. and sees_desk(actor):
		var rows := PackedStringArray()
		for i in 4:
			if cards.seen(i):
				rows.append("%d %s"%[i+1,Props.RELIC_NAMES[state.vault_targets[i]]])
		return word+"     %.1fs"%cards.shown+"\n"+"    ".join(rows)
	if not note.is_empty():
		return word+"\n"+note
	if held>=0:
		return word+"\nR  Inspect    /    G  Return to shelf"
	return word+"\nE   View the desk. R   Pin one row."


# Beam range belongs to the lamp, even if a different player or the
# Eye is watching. Check the same walls, tablet and shroud as interaction.
func illuminated(point: Vector3) -> bool:
	for actor: EyesSurvivor in game.actors:
		if actor.downed or actor.eliminated:
			continue
		var beam := actor.lamp
		if beam!=null and beam.visible:
			var ray := point-beam.global_position
			if ray.length_squared()<=beam.spot_range*beam.spot_range and ray.normalized().dot(-beam.global_basis.z)>cos(deg_to_rad(beam.spot_angle)):
				if game.has_sight(beam.global_position,point):
					return true
	return false


func flame_guard(id: int) -> bool:
	if id<0 or id>=5 or not state.live or game.get_tree().paused:
		return false
	return illuminated(Props.VESSEL_POSITIONS[id]+Vector3.UP*1.53)


func vigil_display(actor: EyesSurvivor) -> String:
	if not _valid(actor):
		return ""
	var held: bool = state.ember_owner==actor.get_instance_id()
	var watch: TrialSet.Vigil = state.vigil
	if not held and actor.global_position.distance_squared_to(Props.RITUAL_CENTER)>7.8*7.8:
		return ""
	var note := "EMBER     " if held else "VIGIL     "
	note += "%d / 5    BANK  %d"%[state.ritual_index,state.ritual_bank]
	if watch.left>0.:
		note += "      %ds"%ceili(watch.left)
	if watch.threatened>=0:
		return note+"\nProtect "+watch.label(watch.threatened)+" with a lamp or bank the pair."
	if state.ritual_index>=5:
		var lane := "West" if game.director.is_practice() else "West & east"
		if watch.approach>watch.PROCESSION:
			return note+"\n"+lane+"   /   footsteps in %.1fs"%(watch.approach-watch.PROCESSION)
		return note+"\nWalk inside the brass circle     %.1f / 8s"%state.ritual_hold
	if watch.marked>=0:
		note += "    TAG  %d"%(watch.marked+1)
	if watch.read_left>0.:
		var steps := PackedStringArray()
		for id in state.ritual_sequence:
			steps.append(str(id+1))
		return note+"\n"+"   ›   ".join(steps)+"    /    %ds"%ceili(watch.read_left)
	for i in 5:
		var pos := Props.VESSEL_POSITIONS[i]
		if _within(actor,pos,2.25):
			return note+"\n"+watch.label(i)+"   /   "+watch.inscription(state.ritual_sequence,i)
	return note+"\nRead the centre tablet. The brass pairs hold."

func hint(actor: EyesSurvivor) -> String:
	var third_hint: String = third.hint(actor)
	if not third_hint.is_empty():
		return third_hint
	if state.trial_for_slot("echoes") == "ritual" and state.ritual_index >= 5 and not game.director.seals.echoes and actor.global_position.distance_to(Props.RITUAL_CENTER) < 4.5:
		if game.director.is_practice() and state.vigil.approach>0. and _within(actor,Props.RITUAL_CENTER,2.4):
			return "Keep moving   /   [ E ]   Dismiss the west procession"
		return "RITUAL  /  Keep moving inside the ring  /  %.1f of 8 seconds" % state.ritual_hold
	var option = nearest(actor)
	return option.title if not option.is_empty() else ""

func _assign(data: Dictionary, task: String, point: Vector3, index: int = 0, direction: int = 1) -> bool:
	data.task = task
	data.target = point
	data.trial_index = index
	data.trial_direction = direction
	data.mote = -1
	return true

func cargo_goal(data: Dictionary) -> bool:
	if third.cargo_goal(data):
		return true
	var actor: EyesSurvivor = data.actor
	var id = actor.get_instance_id()
	var relic: int = state.carried_relic(id)
	if relic >= 0:
		var cradle: int = state.vault_targets.find(relic)
		if cradle >= 0 and state.vault_cradles[cradle] < 0:
			return _assign(data,"vault_deposit",Props.CRADLE_POSITIONS[cradle]+Vector3(0,0,1.0),cradle)
		state.release_actor(id)
	if state.ember_owner == id:
		if state.ritual_index < 5:
			var next: int = state.ritual_sequence[state.ritual_index]
			return _assign(data,"ritual_light",Props.VESSEL_POSITIONS[next]+Vector3(0,0,0.85),next)
	return false

func assign_slot(data: Dictionary, slot: String) -> bool:
	if state.trial_for_slot(slot) in ["light","strings","chimes"]:
		return third.assign_slot(data,slot)
	var actor: EyesSurvivor = data.actor
	var id = actor.get_instance_id()
	match state.trial_for_slot(slot):
		"vault":
			if not bool(data.get("vault_seen",false)):
				return _assign(data,"vault_observe",Props.VAULT_DESK+Vector3(0,0,2.1))
			var nearest_relic: int = -1
			var distance: float = INF
			for i in range(4):
				var relic: int = state.vault_targets[i]
				if state.vault_cradles[i] >= 0 or not state.relic_available(relic):
					continue
				var reserved = false
				for other in game.bots:
					if other != data and other.task == "vault_pickup" and other.get("trial_index",-1) == relic and not other.actor.eliminated and not other.actor.downed:
						reserved = true
				if reserved:
					continue
				var d = actor.global_position.distance_to(shelf(relic))
				if d < distance:
					distance = d
					nearest_relic = relic
			if nearest_relic < 0:
				return false
			return _assign(data,"vault_pickup",shelf(nearest_relic)+Vector3(0,0,1.0),nearest_relic)
		"ritual":
			if state.ritual_index >= 5:
				return _assign(data,"ritual_hold",Props.RITUAL_CENTER+Vector3(0,0,2.0))
			if state.ember_owner == 0 and not has_cargo(actor):
				return _assign(data,"ember_pickup",Props.EMBER_POSITION+Vector3(0,0,0.9))
			return false
		"clock":
			if clock_operator != 0 and clock_operator != id:
				var alive = false
				for candidate in game.actors:
					if candidate.get_instance_id() == clock_operator and not candidate.eliminated and not candidate.downed:
						alive = true
				if alive:
					return false
			clock_operator = id
			data.clock_version = state.gears.version
			if state.clock_hands == state.clock_target:
				return _assign(data,"clock_confirm",Props.CLOCK_CENTER+Vector3(0,0,2.1))
			var solution: Array[Vector2i] = state.clock_solution()
			if solution.is_empty():
				return false
			var move: Vector2i = solution[0]
			return _assign(data,"clock_turn",Props.CLOCK_LEVERS[move.x]+Vector3(0,0,0.8),move.x,move.y)
	return false

func bot_arrived(data: Dictionary, delta: float) -> void:
	var actor: EyesSurvivor = data.actor
	var task: String = data.task
	if task.begins_with("light_") or task.begins_with("strings_") or task.begins_with("chimes_"):
		third.bot_arrived(data,delta)
		return
	if task in ["clock_turn","clock_confirm"] and int(data.get("clock_version",-1))!=state.gears.version:
		# A human, clutch release or offset changed the result en route.
		data.think = 0.
		data.action_time = 0.
		return
	if task == "vault_observe":
		if not bool(data.get("vault_observing",false)):
			data.vault_observing = perform(actor,"vault_read")
		if data.action_time >= 8.0 and bool(data.get("vault_observing",false)):
			data.vault_seen = true
			data.think = 0.0
			data.action_time = 0.0
		return
	if task in ["vault_pickup","vault_deposit","ember_pickup","ritual_light","clock_turn","clock_confirm"]:
		if data.action_time >= 0.4:
			if perform(actor,task,int(data.get("trial_index",0)),int(data.get("trial_direction",1))):
				data.think = 0.0
			data.action_time = 0.0

var _advice_state: String = ""
var _advice_text: String = ""

func clock_display(actor: EyesSurvivor) -> String:
	if actor.global_position.distance_squared_to(Props.CLOCK_CENTER)>6.8*6.8 or not _valid(actor):
		return ""
	var note := "NOW  %d %d %d"%state.clock_hands+"    SET  %d %d %d"%state.clock_target
	if state.gears.left>0.:
		note += "   %ds"%ceili(state.gears.left)
	if state.gears.example>=0:
		return note+"\n"+state.clock_example()
	if state.clock_target==state.clock_hands:
		return note+"\nAligned   /   E at the centre to seal."
	return note+"\n"+state.gears.status()


func clock_hint() -> String:
	var key = str(state.clock_hands)+str(state.clock_target)+str(state.gears.version)
	if key != _advice_state:
		_advice_state = key
		if state.clock_hands == state.clock_target:
			_advice_text = "Aligned. Press E at the central seal."
		else:
			var solution: Array[Vector2i] = state.clock_solution()
			_advice_text = "Read the gear diagram." if solution.is_empty() else "Next lever %s / %s" % [["A","B","C"][solution[0].x],"E forward" if solution[0].y > 0 else "R reverse"]
	return _advice_text
