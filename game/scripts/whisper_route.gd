extends RefCounted
## Authoritative custody of the three glass whispers. No dropped capsule
## carries its numbered intake or inherits its height above the ground.

enum { AVAILABLE, CARRIED, DELIVERED, RETURNING }
const REACH := 2.8
const RETURN_TIME := 2.0
const FLOOR_LIMIT := Vector2(26.5,23.5)

const Clock = preload("res://scripts/whisper_clock.gd")
var clock := Clock.new()
var owner := PackedInt64Array([0,0,0])
var delay := PackedFloat32Array([0.,0.,0.])
var approach: Array[Vector3] = []
var piece := SphereShape3D.new()


func reset(game) -> void:
	clock.reset()
	piece.radius = 0.281
	owner.fill(0)
	delay.fill(0.0)
	approach.clear()
	game.motes_state.fill(AVAILABLE)
	for i in 3:
		var start := EyesArena.MOTE_POSITIONS[i]
		game.arena.place_mote(i,start)
		approach.append(start+Vector3.BACK*1.7)


func reachable(game, actor: EyesSurvivor, index: int) -> bool:
	if index<0 or index>=3 or actor.carrying>=0 or game.motes_state[index]!=AVAILABLE:
		return false
	var base: Vector3 = game._mote_position(index)
	if not _inside(base) or base.y!=0.0 or actor.global_position.distance_squared_to(base)>REACH*REACH:
		return false
	return game.has_sight(actor.target_point(),base+Vector3.UP*game.arena.mote_heights[index])


func take(game, actor: EyesSurvivor, index: int) -> bool:
	if not game.trial_world._valid(actor) or actor.guarding or game.trial_world.has_cargo(actor) or not reachable(game,actor,index):
		return false
	actor.carrying = index
	owner[index] = actor.get_instance_id()
	game.motes_state[index] = CARRIED
	game.arena.motes[index].hide()
	if game.director.extended and clock.remaining<=0.0:
		clock.remaining = Clock.CYCLE
	game.soundscape.play("pickup",1.15,-12)
	return true


func _held(game, actor: EyesSurvivor) -> bool:
	var index := actor.carrying
	return index>=0 and index<3 and game.motes_state[index]==CARRIED and owner[index]==actor.get_instance_id()


func deliver(game, actor: EyesSurvivor) -> bool:
	if not _held(game,actor) or actor.guarding or not game.trial_world._within(actor,EyesArena.STATIONS.silent,3.0):
		return false
	var index := actor.carrying
	# A synchronous cue or completion listener cannot repeat this transaction.
	actor.carrying = -1
	owner[index] = 0
	game.motes_state[index] = DELIVERED
	if game.director.deliver_mote():
		clock.release(index)
		if game.director.seals.silent:
			clock.reset()
		return true
	actor.carrying = index
	owner[index] = actor.get_instance_id()
	game.motes_state[index] = CARRIED
	return false


func _inside(point: Vector3) -> bool:
	return point.is_finite() and absf(point.x)<FLOOR_LIMIT.x and absf(point.z)<FLOOR_LIMIT.y and point.y>=-0.35 and point.y<3.7


func _landing(game, index: int, from: Vector3) -> Vector3:
	if not _inside(from):
		return Vector3.INF
	var cast := PhysicsShapeQueryParameters3D.new()
	cast.collision_mask = 1
	cast.shape = piece
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var base := Vector3(from.x,0,from.z)
	# Nine bounded alternatives include a group dropping onto one another.
	for n in 9:
		var point := base
		if n>0:
			point += Vector3.RIGHT.rotated(Vector3.UP,TAU*(n-1)/8.0)*0.72
		if not _inside(point):
			continue
		var clear := true
		for cradle in EyesArena.MOTE_POSITIONS:
			if point.distance_squared_to(cradle)<0.54:
				clear = false
				break
		if not clear:
			continue
		for i in 3:
			if i!=index and game.motes_state[i]==AVAILABLE and point.distance_squared_to(game._mote_position(i))<0.37:
				clear = false
				break
		if not clear:
			continue
		var mid := point+Vector3.UP*0.327
		cast.transform = Transform3D(Basis.IDENTITY,mid)
		if not space.intersect_shape(cast,1).is_empty():
			continue
		var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(mid,point-Vector3.UP*0.16,1))
		if floor_hit.is_empty() or absf(floor_hit.position.y)>0.015 or not game.has_sight(base+Vector3.UP*0.6,mid):
			continue
		var cell: Vector2i = game._nearest_cell(point)
		var walk := Vector3(cell.x,0,cell.y)
		if walk.distance_squared_to(point)>2.35*2.35 or not game.has_sight(walk+Vector3.UP*0.6,mid):
			continue
		approach[index] = walk
		return point
	return Vector3.INF


func drop(game, actor: EyesSurvivor) -> void:
	if not _held(game,actor):
		return
	var index := actor.carrying
	game.ledger.drops += 1
	clock.release(index)
	actor.carrying = -1
	owner[index] = 0
	var point := _landing(game,index,actor.global_position)
	if point.is_finite():
		game.motes_state[index] = AVAILABLE
		game.arena.place_mote(index,point)
	else:
		_recall(game,index)


func _recall(game, index: int) -> void:
	game.motes_state[index] = RETURNING
	game.arena.motes[index].hide()
	delay[index] = RETURN_TIME


func step(game, delta: float) -> void:
	if game.director.trial_for_slot("silent")!="silent" or game.director.seals.silent or not game.director.is_live() or game.get_tree().paused:
		return
	for i in 3:
		match game.motes_state[i]:
			AVAILABLE:
				var base: Vector3 = game._mote_position(i)
				if not _inside(base) or base.y!=0.0:
					_recall(game,i)
			RETURNING:
				delay[i] = maxf(0.0,delay[i]-delta)
				if delay[i]>0.0:
					continue
				var point := EyesArena.MOTE_POSITIONS[i]
				game.arena.place_mote(i,point)
				approach[i] = point+Vector3.BACK*1.7
				game.motes_state[i] = AVAILABLE
				if game.mode=="survivor":
					game.ui.toast("Whisper %02d returned to its cradle."%(i+1),2.6)
					game.soundscape.play_at("drop",point+Vector3.UP*1.49,0.87,-13)
					game.arena.spray(point+Vector3.UP*1.49,Color("98cbbd"),0.26)
	if clock.remaining>0.0:
		var trigger := clock.advance(delta)
		if trigger!=Clock.NONE:
			_ring(game,trigger)


func footstep(game, actor: EyesSurvivor, loudness: float) -> void:
	if actor.carrying<0 or clock.remaining<=0.0 or not _held(game,actor) or not game.trial_world._valid(actor):
		return
	if clock.footstep(actor.carrying,loudness) and actor==game.player:
		game.soundscape.play("crazing",1.0,-7.0)


func _ring(game, trigger: int) -> void:
	var source: Vector3 = EyesArena.STATIONS.silent+Vector3.UP*1.6
	if trigger!=Clock.TIMEOUT:
		# A loud carrier creates an acoustic clue, never an exact transform,
		# actor handle, damage event or line-of-sight exemption.
		var actor := instance_from_id(owner[trigger]) as EyesSurvivor
		if actor==null or not _held(game,actor):
			clock.release(trigger)
			return
		var point := actor.global_position
		source = Vector3(snappedf(point.x,6.),1.2,snappedf(point.z,6.))
	clock.strike(source)
	game.last_noise = source
	game.noise_memory = maxf(game.noise_memory,clock.RING)
	game._report_noise(source,1.0)
	game.soundscape.play_at("clapper",source,1.0,-6.0)
	# At most one loose capsule returns. An undisturbed cradle and an
	# object already in a survivor's hands are always safe.
	var nearest := INF
	for i in 3:
		if game.motes_state[i]!=AVAILABLE or game.arena.mote_heights[i]>0.4:
			continue
		var offset: float = game._mote_position(i).distance_squared_to(source)
		if offset<nearest:
			nearest = offset
			clock.recalled = i
	if clock.recalled>=0:
		_recall(game,clock.recalled)
	if game.mode=="survivor":
		notify(game,clock.recalled)


func notify(game, index: int) -> void:
	if index>=0:
		game.ui.toast("The basin rang. Whisper %02d is returning."%(index+1),2.0)
	else:
		game.ui.toast("The basin rang. Leave the sound behind.",2.6)
