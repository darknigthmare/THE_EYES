extends Node3D
## A private staging area. A glance and a look away commit a change to the
## scenery. No information flows back to enemies, the trial RNG or navigation.
const Art = preload("res://scripts/manifestation_art.gd")
const CUES := {"archive":"escapement","carnival":"ratchet","dollhouse":"porcelain","void":"slate"}
var game
var actor: EyesSurvivor
var rng := RandomNumberGenerator.new()
var prop: Art
var age := 0.0
var attention := 0.0
var unseen := 0.0
var next := 0.0
var changed := false
var pressure := 0.0
var episodes := 0
var revisions := 0
var residual := 0.0
var ember: OmniLight3D
var fit := BoxShape3D.new()


func configure(controller) -> void:
	game = controller
	actor = game.player
	rng.seed = game.seed_value*617+1201
	next = rng.randf_range(14.5,26.0)
	fit.size = Vector3(1.95,2.52,1.53)
	ember = game.arena.light(Vector3.ZERO,Color("d4a579"),0.84,3.8,self)
	hide()


func _quiet() -> bool:
	if not game.director.is_live() or game.director.phase!="hunt" or game.director.time_left<14.0:
		return false
	if not actor.active or actor.eliminated or actor.downed or actor.respawn_shield>0.0 or actor.invulnerability>0:
		return false
	if game.arena.reduced_motion or game.punishment or game.echo_open or game.player_seen or actor.gaze>10.0 or actor.aiding:
		return false
	if game.powers!=null and (game.powers.witness!=null or game.powers.dark_left>0.0 or game.powers.warned>0.0):
		return false
	if game.kit!=null and (game.kit.thrower.aiming or game.kit.dressing>0.0):
		return false
	if game.inspection!=null and game.inspection.travelling:
		return false
	return game._trap_alert(actor).is_empty() and game._hunter_alert(actor).is_empty()


func _behind(point: Vector3) -> bool:
	# A play prop must not pop into the edge of a wide or ultrawide view.
	var camera := actor.camera
	for dx in [-0.95,0.0,0.95]:
		for y in [0.2,1.36,2.49]:
			if camera.is_position_in_frustum(point+Vector3.UP*y+camera.global_basis.x*dx):
				return false
	return true


func _seek() -> bool:
	var eye := actor.camera.global_position
	var space := get_world_3d().direct_space_state
	var first := -1.0 if rng.randf()<0.5 else 1.0
	var check := PhysicsShapeQueryParameters3D.new()
	check.shape = fit
	check.collision_mask = 3
	for i in 8:
		var side := first if i%2==0 else -first
		var yaw := rng.randf_range(1.33,2.39)*side
		var radius := rng.randf_range(3.9,7.8)
		var aim := eye-actor.global_basis.z.rotated(Vector3.UP,yaw)*radius
		var drop := space.intersect_ray(PhysicsRayQueryParameters3D.create(aim,aim-Vector3.UP*2.7,1))
		if drop.is_empty() or drop.normal.y<0.97:
			continue
		var point: Vector3 = drop.position
		if absf(actor.global_position.y-point.y)>0.21 or not _behind(point):
			continue
		if not game.has_sight(eye,point+Vector3.UP*1.35):
			continue
		var basis_at := Basis.looking_at(Vector3(eye.x-point.x,0,eye.z-point.z).normalized(),Vector3.UP,true)
		check.transform = Transform3D(basis_at,point+Vector3.UP*1.31)
		if not space.intersect_shape(check,1).is_empty():
			continue
		if game.hall!=null and game.hall.occupies_floor(point):
			continue
		var conflict := false
		for plate in game.trap_points:
			if point.distance_squared_to(plate)<11.0:
				conflict = true
				break
		if not conflict:
			stage_at(point,basis_at)
			return true
	return false


func stage_at(point: Vector3, basis_at: Basis) -> void:
	if prop==null:
		prop = Art.new()
		prop.build_tableau(self,game.contract)
	global_transform = Transform3D(basis_at,point)
	age = 0.0
	unseen = 0.0
	attention = 0.0
	changed = false
	episodes += 1
	ember.position = Vector3(-0.74,2.42,1.34)
	ember.light_energy = 0.91
	prop.pose(0.0,0.0,0.0)
	show()
	var sound = game.soundscape
	sound.play_at(CUES.get(game.contract,"creak"),to_global(Vector3.UP*1.4),rng.randf_range(0.66,0.84),-17)
	sound.reserve_attention(18.5)


func end_episode() -> void:
	hide()
	next = rng.randf_range(44.0,79.0)
	age = 0.0
	attention = 0.0
	unseen = 0.0
	changed = false


func step(delta: float) -> void:
	if get_tree().paused:
		return
	if not _quiet():
		if visible:
			end_episode()
		next = maxf(next,3.4)
		return
	pressure = game.soundscape.local_pressure()
	if not visible:
		next = maxf(0.0,next-delta*(1.0+1.36*pressure))
		if next<=0.0 and game.soundscape.available_for_illusion():
			if not _seek():
				next = rng.randf_range(2.0,4.0)
		return
	age += delta
	var eye := actor.camera.global_position
	var target := to_global(Vector3(0,1.47,0))
	var range_sq := eye.distance_squared_to(target)
	if range_sq<2.22 or range_sq>256.0 or age>=17.0:
		end_episode()
		return
	var watched: bool = -actor.camera.global_basis.z.dot(eye.direction_to(target))>0.77 and game.has_sight(eye,target)
	if watched:
		attention += delta
		unseen = 0.0
	elif attention>0.28 and _behind(global_position):
		unseen += delta
		if not changed and unseen>0.16:
			changed = true
			revisions += 1
			residual = 0.0
			game.soundscape.play_at("scrape",target,0.67,-17)
	if changed:
		residual += delta
		if residual>4.0 and unseen>1.0:
			end_episode()
			return
	var breath := sin(age*1.98)+0.4*cos(age*2.14)
	ember.light_energy = 0.84+0.043*breath + (0.28 if changed else 0.0)
	prop.pose(age,1.0 if changed else 0.0,breath)
