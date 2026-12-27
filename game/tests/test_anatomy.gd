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
	_check(rig.skull.global_position.y > 1.5,role+" standing")
	actor.velocity = Vector3.FORWARD*5.0
	actor.bob_time = 1.2
	rig.pose(actor,0.2)
	_check(rig.thighs[0].rotation.x < rig.thighs[1].rotation.x and rig.arms[0].rotation.x > rig.arms[1].rotation.x,role+" opposing arm and leg swing")
	actor.velocity = Vector3.ZERO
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
	actor.queue_free()
