extends Node3D
## Shared, validated surface commands for a seated or automated Eye.
## Timed station effects are bound to the mechanism visible when aimed.

const Witness = preload("res://scripts/false_witness.gd")
const RADIUS := 7.5
const WARNING := 2.4
const RIGGING_REACH := 6.
const OUTAGE := 7.0
const LIFE := 10.0
var game
var witness: Witness
var warned := 0.0
var dark_left := 0.0
var amount := 0.0
var zone := Vector3.ZERO
var rim: MeshInstance3D
var fixtures := {}
var spare: OmniLight3D
var count := 0
var next_attempt := 0.0
var commands := 0
var attention := {}


func configure(controller) -> void:
	game = controller
	next_attempt = float(game.director.grace_left)+14.0
	rim = game.arena.ring(Vector3.ZERO,RADIUS-0.058,RADIUS,game.arena.mats.amber,self)
	rim.name = "Circuit"
	rim.hide()
	# Battery-backed floor tell, never disabled with the overhead fixtures.
	spare = game.arena.light(Vector3.ZERO,Color("c69f72"),0.84,5.5,self)
	spare.shadow_enabled = false
	spare.hide()


func status(power: String, at: Vector3) -> String:
	if power not in ["witness","blackout"] or not at.is_finite() or not game.director.is_live() or game.director.training:
		return "locked"
	if game.socket_warning_left>0.0:
		return "opening"
	if (power=="witness" and witness!=null) or (power=="blackout" and maxf(warned,dark_left)>0.0):
		return "busy"
	if game.eye_origin().distance_to(at)>48.0:
		return "range"
	if not game.eye_sees(at+Vector3.UP*0.12):
		return "blocked"
	var space := get_world_3d().direct_space_state
	var base := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.22,at-Vector3.UP*0.32,1))
	if base.is_empty() or base.normal.y<0.92 or absf(base.position.y-at.y)>0.2:
		return "floor"
	var cell := Vector2i(roundi(at.x),roundi(at.z))
	if not game.navigation.is_in_boundsv(cell) or game.navigation.is_point_solid(cell):
		return "blocked"
	var spawn: Vector3 = game.hall.to_global(TrialSet.Annex.SPAWN) if game.hall!=null else EyesArena.SPAWN
	var exit: Vector3 = game.inspection.exit_point if game.inspection!=null else EyesArena.EXIT_POSITION
	if at.distance_to(spawn)<4.0 or at.distance_to(exit)<3.0:
		return "protected"
	if power=="witness":
		if game.hall!=null and game.hall.occupies_floor(at):
			return "blocked"
		if not game.player.can_stand(at) or not game.eye_sees(at+Vector3.UP):
			return "blocked"
	return "ready"


const Orders = preload("res://scripts/hall_orders.gd")


func preview(power: String, at: Vector3) -> String:
	var state := status(power,at)
	if state!="ready":
		return state
	var local := Orders.target(game,power,at)
	if not local.is_empty():
		return local
	if power=="blackout" and tile_at(at)>=0:
		return "switch"
	if power=="blackout" and frame_at(at)>=0:
		return "double"
	if power=="blackout" and near_shuttle(at):
		return "sweep"
	if power=="blackout" and mask_at(at)>=0:
		return "crack"
	if power=="blackout" and near_index(at):
		return "early"
	var shelf := shelf_at(at)
	if shelf>=0:
		if power=="blackout":
			return "aisle"
		if game.director.trial_set.relic_available(game.director.trial_set.cards.rack[shelf]):
			return "forgery"
	if power=="blackout" and flame_at(at)>=0:
		return "snuff"
	if power=="witness" and near_tablet(at):
		return "veil"
	if near_rigging(at):
		if power=="blackout":
			return "shutter"
		if game.director.trial_set.third.strings_cooldown<=0.:
			return "shake"
	if power=="witness" and near_register(at):
		return "register"
	if power=="witness" and bell_rail(at)>=0:
		return "rail"
	if power=="blackout" and near_score(at):
		return "mute"
	if power=="witness" and clock_lever(at)>=0:
		return "invert"
	if power=="blackout" and near_clock(at):
		return "diagram"
	return state


func issue(power: String, at: Vector3) -> bool:
	if not is_inside_tree() or get_tree().paused or game.punishment or status(power,at)!="ready":
		return false
	var local := Orders.target(game,power,at)
	if not game.director.try_use(power,true):
		return false
	if not local.is_empty():
		game.hall.works.order(local,game.hall.to_local(at))
	if power=="witness":
		attention.clear()
		witness = Witness.new()
		add_child(witness)
		var index: int = posmod(game.seed_value+count,8)
		var role: String = EyesSurvivor.ARCHETYPES.keys()[index%4]
		witness.appear(at,role,index>=4,LIFE,0.93+count*1.41)
		count += 1
		if near_rigging(at):
			game.director.trial_set.third.rattle()
		elif near_register(at):
			game.recital.plant(game.elapsed,LIFE,posmod(game.seed_value+count*3,4))
		var shelf := shelf_at(at)
		if shelf>=0:
			var rules: TrialSet = game.director.trial_set
			var id := rules.cards.rack[shelf]
			if rules.relic_available(id):
				witness.carry_copy(game.apparatus.relic_nodes[id])
				rules.warn_decoy(id)
		if near_tablet(at):
			var radial := at-EyesTrialApparatus.RITUAL_CENTER
			game.director.trial_set.warn_veil(atan2(radial.x,radial.z))
		var rail := bell_rail(at)
		if rail>=0:
			game.director.trial_set.third.mark_rail(rail)
		var lever := clock_lever(at)
		if lever>=0:
			game.director.trial_set.warn_clock(lever)
		game.soundscape.play_at("witness",at,0.92,-13)
	else:
		warn(at)
	return true


func frame_at(at: Vector3) -> int:
	if game.hall==null or game.inspection==null or game.inspection.travelling or game.director.phase!="hunt":
		return -1
	var rules = game.hall.rules
	if rules!=game.director.annex or rules.gallery==null or rules.completed:
		return -1
	var local: Vector3 = game.hall.to_local(at)
	for i in 3:
		if not rules.gallery.accepts(i) or i==rules._selected:
			continue
		var feet: Vector3 = rules._lane(i,rules._z())
		if local.distance_to(feet)<=rules.Glass.AIM and game.has_sight(at+Vector3.UP,game.hall.to_global(feet+Vector3.UP)):
			return i
	return -1


func tile_at(at: Vector3) -> int:
	if game.hall==null or game.inspection==null or game.inspection.travelling or game.director.phase!="hunt":
		return -1
	var rules = game.hall.rules
	if rules!=game.director.annex or rules.span==null or rules.completed or rules.stage>=2:
		return -1
	var local: Vector3 = game.hall.to_local(at)
	for key in range((rules.stage+1)*3,9):
		if local.distance_to(rules.Span.centre(key))<=rules.Span.AIM and rules.Span.contains(key,local):
			game.hall.works.occupancy()
			if rules.span.destination(key)>=0:
				return key
	return -1


func near_shuttle(at: Vector3) -> bool:
	if game.hall==null or game.inspection==null or game.inspection.travelling or game.director.phase!="hunt":
		return false
	var rules = game.hall.rules
	if rules!=game.director.annex or rules.tow==null or rules.completed or rules.tow.sweep_used:
		return false
	var local: Vector3 = game.hall.to_local(at)
	return absf(local.z-rules.tow.middle().z)<=rules.Line.REACH and absf(local.x)<rules.Line.HALF


func mask_at(at: Vector3) -> int:
	if game.hall==null or game.inspection==null or game.inspection.travelling or game.director.phase!="hunt":
		return -1
	var rules = game.hall.rules
	if rules!=game.director.annex or rules.faces==null or rules.completed or rules._passed or not rules.faces.can_mark():
		return -1
	var local: Vector3 = game.hall.to_local(at)
	for i in 3:
		if not rules.wearing(i) and local.distance_to(rules._lane(i,7))<=rules.Faces.REACH:
			return i
	return -1


func near_index(at: Vector3) -> bool:
	if game.hall==null or game.inspection==null or game.inspection.travelling:
		return false
	var rules = game.hall.rules
	if rules!=game.director.annex or rules.cycle==null or rules.stage>=3 or rules._passed or not rules.cycle.can_advance():
		return false
	var local: Vector3 = game.hall.to_local(at)
	return absf(local.z-rules._z())<=2.6 and absf(local.x)<7.5


func _vault() -> bool:
	return game.hall==null and not game.director.seals.silent and game.director.trial_for_slot("silent")=="vault"


func shelf_at(at: Vector3) -> int:
	if not _vault():
		return -1
	var closest := TrialSet.CardIndex.AIM*TrialSet.CardIndex.AIM
	var best := -1
	for i in 6:
		var point := EyesTrialApparatus.RELIC_POSITIONS[i]
		var d := point.distance_squared_to(at)
		if d<closest and game.has_sight(at+Vector3.UP,point+Vector3.UP*1.35):
			best = i
			closest = d
	return best


func _ritual() -> bool:
	return game.hall==null and not game.director.seals.echoes and game.director.trial_for_slot("echoes")=="ritual"


func flame_at(at: Vector3) -> int:
	if not _ritual():
		return -1
	var id: int = game.director.trial_set._unbanked()
	if id<0:
		return -1
	var point := EyesTrialApparatus.VESSEL_POSITIONS[id]
	if at.distance_to(point)>TrialSet.Vigil.REACH or not game.has_sight(at+Vector3.UP,point+Vector3.UP*1.53):
		return -1
	return id


func near_tablet(at: Vector3) -> bool:
	var anchor := EyesTrialApparatus.RITUAL_CENTER
	return _ritual() and at.distance_to(anchor)<=5.7 and game.has_sight(at+Vector3.UP*1.67,anchor+Vector3.UP*1.86)


func _clock() -> bool:
	return game.hall==null and not game.director.seals.relay and game.director.trial_for_slot("relay")=="clock"


func clock_lever(at: Vector3) -> int:
	if not _clock():
		return -1
	var gear: TrialSet.GearTrain = game.director.trial_set.gears
	if gear.warned>=0 or gear.reversed_lever>=0:
		return -1
	var nearest := TrialSet.GearTrain.RADIUS*TrialSet.GearTrain.RADIUS
	var result := -1
	for i in 3:
		var point := EyesTrialApparatus.CLOCK_LEVERS[i]
		var distance := point.distance_squared_to(at)
		if distance<nearest and game.has_sight(at+Vector3.UP,point+Vector3.UP*1.204):
			result = i
			nearest = distance
	return result


func near_clock(at: Vector3) -> bool:
	var anchor := EyesTrialApparatus.CLOCK_CENTER
	return _clock() and at.distance_to(anchor)<=RIGGING_REACH and game.has_sight(at+Vector3.UP,anchor+Vector3.UP*2.03)


func _chimes() -> bool:
	return game.hall==null and not game.director.seals.relay and game.director.trial_for_slot("relay")=="chimes"


func bell_rail(at: Vector3) -> int:
	if not _chimes() or game.director.trial_set.third.chimes_phrase!=0:
		return -1
	var index: int = game.director.trial_set.third.bells.at_rail(at)
	if index<0 or not game.has_sight(at+Vector3.UP,EyesThirdApparatus.BELL_POSITIONS[index]+Vector3.UP*1.77):
		return -1
	return index


func near_score(at: Vector3) -> bool:
	var anchor := EyesThirdApparatus.CHIMES_DESK
	return _chimes() and at.distance_to(anchor)<=RIGGING_REACH and game.has_sight(at+Vector3.UP,anchor+Vector3.UP*2.03)


func near_rigging(at: Vector3) -> bool:
	var anchor := EyesThirdApparatus.STRINGS_DESK
	return game.hall==null and not game.director.seals.echoes and game.director.trial_for_slot("echoes")=="strings" and (
		at.distance_to(anchor)<=RIGGING_REACH and game.has_sight(at+Vector3.UP,anchor+Vector3.UP*2.03))


func near_register(at: Vector3) -> bool:
	return game.hall==null and not game.director.seals.echoes and game.director.trial_for_slot("echoes")=="echoes" and (
		at.distance_to(EyesArena.STATIONS.echoes)<=game.Reel.REACH and
		game.has_sight(at+Vector3.UP,EyesArena.STATIONS.echoes+Vector3.UP*2.15))


func warn(at: Vector3) -> void:
	zone = at
	var tile := tile_at(at)
	if tile>=0:
		game.hall.rules.shift_span(tile)
	var frame := frame_at(at)
	if frame>=0:
		game.hall.rules.false_witness(frame)
	if near_shuttle(at):
		game.hall.rules.warn_sweep(game.hall.to_local(at).x)
	var face := mask_at(at)
	if face>=0:
		game.hall.rules.crack_face(face)
	if near_index(at):
		game.hall.rules.early_shift()
	var id := flame_at(at)
	if id>=0:
		game.director.trial_set.warn_flame(id)
	rim.global_position = zone+Vector3.UP*0.04
	rim.material_override = game.arena.mats.amber
	rim.show()
	spare.global_position = zone+Vector3.UP*0.52
	spare.show()
	warned = WARNING
	game.soundscape.play_at("tension",zone,0.76,-12)


func consider(observed: EyesSurvivor) -> bool:
	# A decision tick, never a continuous tracker. The caller has seen this
	# contact previously. Verify it again in case the current socket changed.
	if not game.director.extended or game.mode!="survivor" or game.elapsed<next_attempt:
		return false
	if game.socket_warning_left>0.0 or observed==null or observed.downed or observed.eliminated or not game.eye_sees(observed.target_point()):
		return false
	if game.director.terror<4 or not game._away_from_start(observed) or observed.respawn_shield>0:
		return false
	if not game._trap_alert(observed).is_empty() or not game._hunter_alert(observed).is_empty():
		return false
	var power := "witness" if commands%2==0 else "blackout"
	if not game.director.can_use(power):
		return false
	var center := observed.global_position
	var travel: Vector3 = game.tracking.motion.slide(Vector3.UP)
	if travel.length_squared()<0.5:
		travel = -observed.global_basis.z
	var step_out := 4.65 if power=="witness" else 2.0
	# Aim from visible movement, with no access to private recital state.
	if power=="witness" and near_register(center):
		step_out = 1.65
		travel = EyesArena.STATIONS.echoes-center
		if travel.length_squared()<.2:
			travel = Vector3.BACK
	for turn in [0.24,-0.41,1.15,-1.43]:
		var aim := center+travel.normalized().rotated(Vector3.UP,turn)*step_out
		var floor_hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(aim+Vector3.UP*0.68,aim-Vector3.UP*1.12,1))
		if floor_hit.is_empty() or not issue(power,floor_hit.position):
			continue
		commands += 1
		next_attempt = game.elapsed+{"story":41.0,"standard":30.0,"ruthless":24.0}[game.director.difficulty]
		return true
	next_attempt = game.elapsed+2.25
	return false


func input(power: String) -> void:
	var hit: Dictionary = game._aimed_floor()
	var reason := "floor" if hit.is_empty() else preview(power,hit.position)
	if not hit.is_empty() and issue(power,hit.position):
		if Orders.EFFECTS.has(reason):
			game.ui.toast(Orders.EFFECTS[reason][1],2.65)
			return
		if reason in ["rail","invert","snuff","veil"]:
			return # The station identifies the affected mechanism for both roles.
		elif reason=="switch":
			game.ui.toast("Blackout    /    The supports move in 3s if both stay clear.",2.2)
		elif reason=="double":
			game.ui.toast("Blackout    /    The figure arrives in 2.4s. Etchings stay true.",2.2)
		elif reason=="sweep":
			game.ui.toast("Blackout    /    The shuttle moves in 2.4s. Low crossings clear it.",2.2)
		elif reason=="crack":
			game.ui.toast("Blackout    /    The cradle splits in 2.4s if still occupied.",2.2)
		elif reason=="early":
			game.ui.toast("Blackout    /    Early shift in 2.4s. Crossings still lock.",2.2)
		elif reason=="aisle":
			game.ui.toast("Blackout    /    The shelf name will close.",2.2)
		elif reason=="forgery":
			if game.director.trial_set.cards.requested<0:
				game.ui.toast("False Witness    /    An imitation in its hands.",2.3)
		elif reason=="diagram":
			game.ui.toast("Blackout    /    The front ratio diagram will close.",2.2)
		elif reason=="mute":
			game.ui.toast("Blackout    /    The score will fall silent. Numbers stay visible.",2.2)
		elif power=="witness" and near_rigging(hit.position) and game.director.trial_set.third.shake_warning>0.:
			game.ui.toast("False Witness    /    Cage jolt in 2.4s.",2.2)
		elif power=="blackout" and near_rigging(hit.position):
			game.ui.toast("Blackout    /    The desk shutter will fall.",2.2)
		elif power=="witness" and near_register(hit.position):
			game.ui.toast("False Witness    /    A crossed sign at the register.",2.2)
		else:
			game.ui.toast("False Witness    /    A shadowless double, 10s." if power=="witness" else "Blackout    /    Sector warned for 2.4s.",2.2)
		return
	var prompt: String = {"floor":"Aim at open ground.","protected":"The entrance and exit are protected.",
		"blocked":"The floor is obstructed.","range":"Choose a sector within 48m.","locked":"This power is locked.",
		"busy":"Finish the active command first.","opening":"Wait for the eyelid to open."}.get(reason,"")
	if prompt.is_empty():
		var cost := int(TrialDirector.POWER_SPECS[power].cost)
		prompt = "Need %d energy."%cost if game.director.energy<cost else "Wait for the command to recharge."
	game.ui.toast(prompt,1.9)


func _lower() -> void:
	game.picture._repair()
	for light: Light3D in game.picture.fixtures:
		if not is_instance_valid(light) or not light.is_visible_in_tree():
			continue
		var distance := Vector2(light.global_position.x-zone.x,light.global_position.z-zone.z).length()
		if distance<=RADIUS+1.5 and game.has_sight(zone+Vector3.UP*0.75,light.global_position):
			fixtures[light] = light.light_energy
	# At most one idle cell loses its throw. The number, lit refuges and
	# carried lights run on a different circuit and are never switched.
	if game.director.trial_for_slot("silent")=="light":
		var nearest := RADIUS*RADIUS
		var candidate: OmniLight3D
		for cell: Node3D in game.apparatus.third.cell_nodes:
			if not cell.is_visible_in_tree():
				continue
			var distance := cell.global_position.slide(Vector3.UP).distance_squared_to(zone.slide(Vector3.UP))
			if distance<nearest and game.has_sight(zone+Vector3.UP*.75,cell.global_position):
				candidate = cell.get_node("Flame")
				nearest = distance
		if candidate!=null:
			fixtures[candidate] = candidate.light_energy
	if _vault():
		game.director.trial_set.cards.covered = shelf_at(zone)
	if _ritual():
		var victim: int = game.director.trial_set.vigil.threatened
		game.director.trial_set.extinguish(game.trial_world.flame_guard(victim))
	if near_rigging(zone):
		game.director.trial_set.third.clue_cover = ThirdTrials.SHUTTER_TIME
	if near_clock(zone):
		game.director.trial_set.gears.covered = true
	if near_score(zone):
		game.director.trial_set.third.bells.muted = OUTAGE
	dark_left = OUTAGE
	rim.material_override = game.arena.mats.brass
	game.soundscape.play_at("switchgear",zone,0.97,-9)


func _restore() -> void:
	for light in fixtures:
		if is_instance_valid(light):
			light.light_energy = fixtures[light]
	fixtures.clear()
	if game.director!=null and _vault():
		game.director.trial_set.cards.covered = -1
	if game.director!=null and _ritual() and game.director.trial_set.vigil.threatened>=0:
		game.director.trial_set.vigil.change()
	if game.director!=null and _clock():
		game.director.trial_set.gears.covered = false
	if game.director!=null and _chimes():
		game.director.trial_set.third.bells.muted = 0.
	dark_left = 0.0
	warned = 0.0
	amount = 0.0
	spare.hide()
	rim.hide()


func reset() -> void:
	_restore()
	attention.clear()
	if game.director!=null and _vault():
		game.director.trial_set.cards.stop_swap()
	if game.director!=null and _ritual():
		game.director.trial_set.vigil.opening = 0.
		game.director.trial_set.vigil.turning = 0.
	if witness!=null:
		witness.hide()
		witness.queue_free()
		witness = null


func shutdown() -> void:
	reset()
	hide()
	queue_free()


func step(delta: float) -> void:
	if not game.director.is_live() or get_tree().paused:
		return
	if witness!=null:
		var camera: Camera3D = game.get_viewport().get_camera_3d()
		var lit: bool = game.trial_world.illuminated(witness.global_position+Vector3.UP*1.17)
		if camera!=null and not witness.step(delta,camera,lit,game.arena.reduced_motion):
			witness.queue_free()
			witness = null
			attention.clear()
	if warned>0:
		var used := minf(warned,delta)
		warned -= used
		delta -= used
		if warned<=0.0:
			_lower()
	if dark_left>0:
		dark_left = maxf(0.0,dark_left-delta)
		if dark_left<=0.0:
			_restore()
			game.soundscape.play_at("ratchet",zone,0.72,-17)
			return
		amount = smoothstep(0.0,0.84,OUTAGE-dark_left)*smoothstep(0.0,1.2,dark_left)
		for light in fixtures:
			if is_instance_valid(light):
				light.light_energy = fixtures[light]*(1.0-0.84*amount)


func distracted(actor: EyesSurvivor, delta: float) -> bool:
	# A short hesitation, once per bot per double. Never displace a rescuer,
	# walker carrying a task, someone in danger, or anyone at the exit.
	if witness==null or game.director.phase!="hunt" or not actor.is_bot or actor.aiding:
		return false
	var id := actor.get_instance_id()
	if actor.carrying>=0 or game.trial_world.has_cargo(actor) or actor.gaze>10 or actor.invulnerability>0 or actor.respawn_shield>0:
		attention[id] = 0.0
		return false
	var chest := witness.global_position+Vector3.UP*1.17
	var ray := chest-actor.target_point()
	if ray.length()>6.2 or not game.has_sight(actor.target_point(),chest):
		return false
	if not attention.has(id):
		if witness.age<0.4 or ray.normalized().dot(-actor.global_basis.z)<0.48:
			return false
		attention[id] = 1.15
	if attention[id]<=0.0 or not game._trap_alert(actor).is_empty() or not game._hunter_alert(actor).is_empty():
		return false
	attention[id] -= delta
	actor.move_target = actor.global_position
	actor.rotation.y = lerp_angle(actor.rotation.y,atan2(-ray.x,-ray.z),minf(delta*4.0,1.0))
	return true


func view(actor: EyesSurvivor, seated: bool) -> Dictionary:
	var info := {"fade":0.0,"notice":""}
	if game.punishment:
		return info
	if _ritual() and (seated or actor.global_position.distance_squared_to(EyesTrialApparatus.RITUAL_CENTER)<9.*9.):
		var watch: TrialSet.Vigil = game.director.trial_set.vigil
		if watch.threatened>=0:
			info.notice = "SNUFF   %s     /     %.1fs"%[watch.label(watch.threatened),warned]
			return info
		if watch.opening>0.:
			info.notice = "VEIL TURNS IN   %.1fs     /     PASS THROUGH"%watch.opening
		elif watch.turning>0.:
			info.notice = "VEIL     /     %.1fs     WALK THROUGH"%watch.turning
		if not info.notice.is_empty() and dark_left<=0. and warned<=0.:
			return info
	if seated:
		if dark_left>0:
			info.notice = "SECTOR DARK    /    %.1fs"%dark_left
		elif warned>0:
			info.notice = "DARK IN    /    %.1fs"%warned
		elif witness!=null:
			info.notice = "FALSE WITNESS    /    %.1fs"%(LIFE-witness.age)
		return info
	if actor.eliminated or (dark_left<=0 and warned<=0):
		return info
	var distance := actor.global_position.distance_to(zone)
	if distance>RADIUS+1.4 or not game.has_sight(actor.target_point(),zone+Vector3.UP*0.72):
		return info
	if warned>0:
		info.notice = "BLACKOUT IN %.1fs     /     LEAVE THE BRASS RING"%warned
	else:
		info.notice = "BLACKOUT    /    %.1fs     L   LAMP"%dark_left
		info.fade = amount*(1.0-smoothstep(RADIUS-1.6,RADIUS+0.35,distance))
		if game.trial_world.third.in_refuge(actor):
			info.notice = "REFUGE   /   LIGHT HOLDS"
			info.fade *= .12
		elif actor.lamp!=null and actor.lamp.visible:
			info.fade *= .29
	return info
