extends SceneTree
## Deterministic motion and ownership checks. Native shots cover the shaders.

var failures := 0
var assertions := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",label)

func _run() -> void:
	var arena := EyesArena.new()
	root.add_child(arena)
	_check(arena.eyes.size() == 4,"four eye sockets")
	var eye = arena.eyes[1]
	_check(eye.lids.size() == 2 and eye.lids[0] != eye.lids[1],"independent upper and lower lid surfaces")
	arena.set_socket(1)
	_check(eye.aperture == 0.0,"socket change starts closed")
	eye.animate(0.55,false)
	_check(eye.aperture > 0.9,"new socket opens before reacquisition")
	var width: float = eye.pupil.scale.x
	arena.pulse_iris(1)
	eye.animate(0.18,false)
	_check(eye.pupil.scale.x < width and eye.aperture > 0.75,"contraction keeps active eye open")
	arena.reduced_motion = true
	arena.set_socket(0)
	arena.set_socket(1)
	arena.pulse_iris(1)
	eye.animate(0.2,true)
	_check(eye.aperture == 1.0 and eye.contraction == 0.0,"reduced motion skips lid and pupil pulses")
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.current = true
	var distant := EyesSurvivor.new()
	root.add_child(distant)
	distant.reset_body(Vector3.FORWARD*35.0,"Keeper",true)
	var phase := distant.rig.breath
	distant._process(1.0/60)
	_check(distant.rig.breath == phase,"distant costume skips a single visual tick")
	distant._process(1.0/60)
	_check(distant.rig.breath > phase,"distant costume catches up after two ticks")
	phase = distant.rig.breath
	camera.position = Vector3.FORWARD*28.0
	distant._process(1.0/60)
	_check(distant.rig.breath > phase,"nearby costume updates every frame")
	camera.queue_free()
	distant.queue_free()
	for role in EyesSurvivor.ARCHETYPES:
		_test_costume(role)
	await _test_jump()
	arena.queue_free()
	await process_frame
	print("Anatomy: %d assertions, %d failures" % [assertions,failures])
	quit(1 if failures else 0)

func _test_costume(role: String) -> void:
	var actor := EyesSurvivor.new()
	root.add_child(actor)
	actor.reset_body(Vector3.ZERO,role,true)
	var rig := actor.rig
	var collision := actor.collider.transform
	var shapes := rig.find_children("*","MeshInstance3D",true,false)
	_check(shapes.size() == 1,role+" one visible costume mesh")
	var suit := shapes[0] as MeshInstance3D
	_check(suit.mesh.get_surface_count() == 1 and suit.skin.get_bind_count() == rig.skeleton.get_bone_count(),role+" one surface bound to the articulated skeleton")
	var second := EyesSurvivor.new()
	root.add_child(second)
	second.reset_body(Vector3.ZERO,role,true)
	var duplicate := second.rig.skeleton.get_node("Costume") as MeshInstance3D
	_check(duplicate.mesh == suit.mesh and duplicate.skin != suit.skin,role+" shares neutral geometry but owns the pose")
	second.queue_free()
	_check(rig.skull.global_position.y > 1.5,role+" standing")
	actor.velocity = Vector3.FORWARD*5.0
	actor.bob_time = 1.2
	rig.pose(actor,1.0/60)
	_check(rig.hem_speed[0].length() > 0.1 and absf(rig.hems[0].rotation.x) < 0.1,role+" fabric responds with inertia")
	rig.pose(actor,0.2)
	_check(rig.hems[0].rotation.x != rig.hems[1].rotation.x,role+" hems move independently")
	_check(rig.thighs[0].rotation.x < rig.thighs[1].rotation.x and rig.arms[0].rotation.x > rig.arms[1].rotation.x,role+" opposing arm and leg swing")
	actor.velocity = Vector3.ZERO
	actor.carrying = 0
	rig.pose(actor,0.2)
	_check(absf(rig.wrists[0].rotation.y) > 0.3 and rig.wrists[0].rotation.y*rig.wrists[1].rotation.y < 0.0,role+" two-handed grip")
	actor.carrying = -1
	actor.respawn_shield = 0.0
	actor.damage(10.0)
	rig.pose(actor,0.07)
	_check(rig.recoil > 0.0 and rig.spine.rotation.y > 0.1,role+" reacts to actual damage")
	actor.crouching = true
	rig.pose(actor,0.2)
	_check(rig.skull.global_position.y < 1.0 and rig.shins[0].rotation.x < -1.0,role+" crouching")
	actor.set_downed(true)
	rig.pose(actor,0.2)
	_check(rig.skull.global_position.y < 0.7 and actor.body_mesh.scale == Vector3.ONE,role+" downed at full body scale")
	_check(collision == actor.collider.transform and rig.find_children("*","CollisionObject3D",true,false).is_empty(),role+" cosmetic joints only")
	actor.motion_reduced = true
	rig.pose(actor,0.2)
	var previous := rig.skull.global_transform
	rig.pose(actor,0.5)
	_check(rig.skull.global_transform == previous,role+" reduced idle motion")
	_check(rig.hem_speed[0] == Vector2.ZERO and rig.hems[0].rotation == Vector3.ZERO and rig.recoil == 0.0,role+" reduced motion clears spring and recoil state")
	actor.queue_free()

func _test_jump() -> void:
	var actor := EyesSurvivor.new()
	root.add_child(actor)
	actor.bot_jump = true
	actor.reset_body(EyesArena.SPAWN,"Runner",true)
	_check(not actor.bot_jump,"reset clears queued jump")
	for i in 12:
		await physics_frame
		if actor.is_on_floor():
			break
	_check(actor.is_on_floor(),"jump starts grounded")
	actor.stamina = 0.0
	actor.bot_jump = true
	await physics_frame
	_check(not actor.bot_jump and actor.is_on_floor(),"failed jump is consumed with no impulse")
	actor.stamina = 50.0
	actor.bot_jump = true
	await physics_frame
	_check(actor.velocity.y > 5.0 and not actor.bot_jump,"single jump impulse")
	var impulse := actor.velocity.y
	actor.bot_jump = true
	await physics_frame
	_check(actor.velocity.y < impulse and not actor.bot_jump,"no second impulse in midair")
	actor.rig.pose(actor,0.15)
	_check(actor.rig.airborne > 0.9 and actor.rig.shins[0].rotation.x != actor.rig.shins[1].rotation.x,"asymmetric leg tuck in flight")
	actor.queue_free()
