extends RefCounted
## Assemble from an allowlist for a single recipient. Never serialize the
## director, AI memory, hold target IDs or a raw physics query.
const Stations = preload("res://scripts/direct/stations.gd")
const Room = preload("res://scripts/direct/room.gd")
const Referee = preload("res://scripts/direct/referee.gd")
const Hunter = preload("res://scripts/hunter.gd")
const Kit = preload("res://scripts/field_kit.gd")
const Hazard = preload("res://scripts/hazard_array.gd")
const PHASES := ["preparation","hunt","escape","ended"]
const PLATES := ["idle","warning","active","cooling"]
const SEALS := ["silent","echoes","relay"]
const FPS := 12.0
const MAX_BYTES := 8192
var referee: Referee
var game
var stamp := 0
var sounds := Stations.Sounds.new()


func configure(authority: Referee) -> void:
	referee = authority
	game = authority.game
	if authority.room.contract!="first":
		game.director.event_raised.connect(_audible)


func _audible(kind: String, data: Dictionary) -> void:
	if kind=="light_shiver":
		# Match the imprecise six-metre sound sector on the server. No
		# position, owner, direction or health is copied for this cue.
		for actor: EyesSurvivor in game.actors:
			if actor.get_instance_id()==data.actor_id and not actor.eliminated and not actor.downed:
				var p := actor.target_point()/6.
				sounds.record(kind,{"x":clampi(roundi(p.x),-5,5),"z":clampi(roundi(p.z),-4,4)},game.elapsed)
				return
		return
	sounds.record(kind,data,game.elapsed)


static func identity(actor: EyesSurvivor) -> int:
	return EyesSurvivor.ARCHETYPES.keys().find(actor.archetype)+(4 if actor.display_name!=actor.params.name else 0)


func roster() -> PackedByteArray:
	var roster_ids := PackedByteArray()
	for actor in game.actors:
		roster_ids.append(identity(actor))
	return roster_ids


func _eye() -> Dictionary:
	var d: TrialDirector = game.director
	var plate: int = game._aimed_trap()
	var floor_hit: Dictionary = game._aimed_floor()
	var visible: bool = game.socket_warning_left<=0.0
	var commands := {
		"phase":d.phase,"cooldowns":d.cooldowns.duplicate(),"species":Hunter.KINDS[game.summon_kind],
		"recovery":maxf(game.socket_warning_left,d.command_left),
		"kind":game.hazards.types[plate] if plate>=0 else "","rewind":d.can_rewind(),
		"trap":game.traps[plate].state if plate>=0 else "none","mark":visible and game._aimed_actor()!=null,
		"summon":game._summon_status(floor_hit.position,true) if visible and not floor_hit.is_empty() else "floor",
	}
	for name in ["witness","blackout"]:
		commands[name] = game.powers.preview(name,floor_hit.position) if visible and not floor_hit.is_empty() else "floor"
	return {"energy":d.energy,"terror":d.terror,"rage":d.rage,"commands":commands,"motes":_motes(true)}


func _self(slot: int, now: float) -> Dictionary:
	var actor: EyesSurvivor = game.actors[slot]
	var own: Dictionary = game.squad_world.state.member(actor.get_instance_id())
	var held: Dictionary = referee.leases.get(slot,{})
	var tools: Kit = referee.kits[slot]
	var gear := {"light":tools.beam.visible,"battery":tools.battery,"supply":tools.bandages,"dressing":tools.dressing,
		"utility":Kit.TOOLS.keys().find(tools.utility),"ready":tools.thrower.ready_left,"flying":tools.thrower.flying,
		"mask":actor.mask_left,"recharge":tools.recharge}
	var state := {"meter":game.whispers.clock.view(actor.carrying) if game.director.trial_for_slot("silent")=="silent" else [],"gear":gear,"seen":game.director.is_live() and actor.respawn_shield<=0.0 and game.socket_warning_left<=0.0 and game.eye_sees(actor.target_point()),
		"hp":actor.health,"stamina":actor.stamina,"winded":actor.winded,"gaze":actor.gaze,"cargo":actor.carrying,
		"ability":actor.ability_cooldown,"power":actor.ability_left,"protected":actor.respawn_shield,
		"siphon":actor.siphon_left,"thread":actor.thread_left,
		"marked":maxf(0.0,game.marked_until.get(actor.get_instance_id(),0.0)-now),
		"bleed":float(own.bleed_left),"rescue":float(own.revive_progress),
		"lease":held.get("id",0),"work":held.get("kind",""),"seconds":held.get("work",0.0),
		"echo":referee.cue(slot,now),"signal":maxf(0.0,referee.signal_at.get(slot,0.0)-now),
		"alarm":game._trap_alert(actor),"hunter":game._hunter_alert(actor)}
	return state


func _poses(eye: bool) -> Array:
	var entries := []
	for i in game.actors.size():
		var a: EyesSurvivor = game.actors[i]
		if eye and (a.eliminated or game.socket_warning_left>0.0 or not game.eye_sees(a.target_point())):
			continue
		var bits := int(a.crouching) | int(a.downed)<<1 | int(a.eliminated)<<2 | int(a.guarding)<<3 | int(a.carrying>=0)<<4 | int(a.under_care)<<5
		if is_instance_valid(a.lamp) and a.lamp.visible:
			bits |= 64
		var entry := [i,a.global_position,a.velocity,Vector2(a.rotation.y,a.pitch),bits]
		if not eye:
			var member: Dictionary = game.squad_world.state.member(a.get_instance_id())
			entry.append(Vector3(a.health,member.bleed_left,member.revive_progress))
		entries.append(entry)
	return entries


func _hazards(eye: bool) -> Array:
	var entries := []
	for index in game.traps.size():
		var trap: Dictionary = game.traps[index]
		if trap.state=="idle":
			continue
		var kind: String = trap.get("kind",game.hazards.types[index])
		if not eye and trap.state=="cooling":
			continue
		entries.append([index,PLATES.find(trap.state),maxf(0.0,trap.left),Hazard.ORDER.find(kind)])
	return entries


func _hunters() -> Array:
	var entries := []
	for data in game.shadows:
		var actor = data.node
		var pins := []
		if is_instance_valid(actor.snare):
			pins = [actor.snare.left,actor.snare.right,actor.snare.armed]
		# The body is a world event. Its target, plan and last evidence stay private.
		entries.append([Hunter.KINDS.find(actor.kind),actor.global_position,actor.rotation.y,
			actor.velocity.length(),actor.state,actor.left,actor.duration,pins,data.get("cast",entries.size()+1)])
	return entries


func _illusions() -> Dictionary:
	var powers = game.powers
	var effects := {}
	# One timestamp and a cost band. The public socket and its bracket
	# never need a target, a projectile destination or a power ID.
	var flash: Array = game.iris_signal()
	if not flash.is_empty():
		effects.iris = flash
	if game.whispers.clock.ringing>0.0:
		effects.bell = game.whispers.clock.pulse()
	if powers.witness!=null:
		var puppet = powers.witness
		effects.witness = [puppet.global_position,puppet.rotation.y,puppet.age,puppet.life,puppet.identity,puppet.exposed]
	if powers.warned>0.0 or powers.dark_left>0.0:
		effects.dark = [powers.zone,powers.warned,powers.dark_left]
	# Impacts are audible world events. They carry no thrower or origin.
	var impacts := []
	for gear in [game.kit]+referee.kits.values():
		var projectile: Kit.Throw = gear.thrower
		if projectile.last_impact.is_finite() and projectile.ready_left>(2.2 if projectile.probe else 9.2):
			impacts.append([projectile.last_impact,projectile.probe])
	if not impacts.is_empty():
		effects.impacts = impacts
	return effects


func _motes(eye: bool) -> Array:
	var motes := []
	if game.director.trial_for_slot("silent")!="silent" or game.director.seals.silent or (eye and game.socket_warning_left>0.0):
		return motes
	for i in 3:
		if game.motes_state[i]!=game.whispers.AVAILABLE:
			continue
		if eye and not game.eye_sees(game.arena.motes[i].global_position):
			continue
		motes.append([i,game._mote_position(i)])
	return motes


func _team() -> Dictionary:
	var signals := []
	for id in referee.signals:
		var data: Dictionary = referee.signals[id]
		signals.append([id,data.point,data.index,data.until])
	if game.kit!=null and game.kit.ping_left>0.0:
		var index: int = 1 if game.player.downed else game.kit.ping_index
		signals.append([0,game.kit.last_ping,index,game.elapsed+game.kit.ping_left])
	var weights := []
	for id in [0]+referee.kits.keys():
		var projectile: Kit.Throw = game.kit.thrower if id==0 else referee.kits[id].thrower
		if projectile.flying:
			weights.append([id,projectile.weight.global_position,projectile.probe])
	var humans := 1
	for slot in referee.room.seats:
		if slot>0 and referee.room.online(slot):
			humans |= 1<<slot
	return {"order":game.squad_world.order,"signals":signals,"motes":_motes(false),"humans":humans,
		"weights":weights,"brace":game.director.brace_left}


func for_peer(peer: int) -> Dictionary:
	var slot := referee.room.slot_of(peer)
	if not referee.room.online(slot) or not referee.room.locked:
		return {}
	var d: TrialDirector = game.director
	var now: float = game.elapsed
	var remaining: float = {"preparation":d.grace_left,"hunt":d.time_left,"escape":d.escape_left,"ended":0.0}[d.phase]
	var eye := slot==Room.EYE
	stamp += 1
	var mask := 0
	var progress := PackedFloat32Array()
	for i in 3:
		if d.seals[SEALS[i]]:
			mask |= 1<<i
		progress.append(d.progress_for_slot(SEALS[i]))
	var result := {"rev":stamp,"epoch":referee.room.seats[slot].epoch,"time":now,"deadline":now+remaining,
		"phase":d.phase,"winner":d.winner,"reason":d.outcome_reason,"seals":mask,"progress":progress,"levers":d.levers,"alive":d.alive_count,
		"socket":d.eye_socket,"aim":Vector2(game.eye_camera.rotation.y,game.eye_camera.rotation.x),"opening":game.socket_warning_left,
		"actors":_poses(eye),"traps":_hazards(eye),"hunters":_hunters(),"effects":_illusions()}
	if referee.room.contract!="first":
		result.devices = Stations.pack(game,slot,result.actors,sounds)
	if eye:
		result.eye = _eye()
	else:
		result.own = _self(slot,now)
		result.team = _team()
	return result
