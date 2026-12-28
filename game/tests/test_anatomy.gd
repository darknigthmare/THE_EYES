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
	for i in 4:
		var socket = arena.eyes[i]
		var globe: MeshInstance3D = socket.get_node("Sclera")
		_check(globe.mesh is ArrayMesh and globe.material_override.albedo_texture==preload("res://assets/materials/ocular_sclera.png"),"vessels share a continuous globe")
		_check(socket.iris.get_shader_parameter("stroma")==preload("res://assets/materials/ocular_iris.png"),"polar iris texture")
		_check(socket.cornea.custom_aabb.has_point(Vector3(0,0,-1.62)),"moving patch stays within culling bounds")
		_check(socket.lids[0].get_shader_parameter("hide")==preload("res://assets/materials/ocular_lid.png") and socket.lids[0].get_shader_parameter("side")!=socket.lids[1].get_shader_parameter("side"),"wet opposing surfaces")
		if i>0:
			_check(socket.filament!=arena.eyes[0].filament and socket.iris!=arena.eyes[0].iris,"socket intensity is independent")
	arena.set_socket(1)
	_check(eye.aperture == 0.0,"socket change starts closed")
	eye.animate(0.55,false)
	_check(eye.aperture > 0.9,"new socket opens before reacquisition")
	var width: float = eye.diameter
	arena.pulse_iris(1)
	eye.animate(0.18,false)
	_check(eye.diameter < width and eye.aperture > 0.75,"contraction keeps active eye open")
	arena.reduced_motion = true
	arena.set_socket(0)
	arena.set_socket(1)
	arena.pulse_iris(1)
	eye.animate(0.2,true)
	_check(eye.aperture == 1.0 and eye.contraction == 0.0,"reduced motion skips lid and pupil pulses")
	arena.pulse_iris(1,true)
	_check(eye.charge>0.0 and eye.contraction==0.0 and eye.aperture==1.0,"reduced motion retains the static ring")
	_check(eye.filament.emission_energy_multiplier>3.0 and arena.eyes[0].charge==0.0,"expensive commands energize the current socket only")
	eye.animate(EyesArena.Ocular.CHARGE,true)
	_check(eye.charge==0 and eye.filament.emission_energy_multiplier<1.0,"ring discharges")
	arena.reduced_motion = false
	arena.pulse_iris(1,true,0.31)
	_check(eye.charge<0.62 and eye.contraction<0.51 and eye.contraction>0.49,"late frames join mid-contraction")
	arena.set_socket(2)
	_check(eye.charge==0 and eye.contraction==0 and eye.aperture==0 and arena.eyes[2].aperture==0,"transfer clears effort on both sockets")
	arena.set_socket(1,0.0)
	_check(eye.aperture>0.95 and eye.transfer==0,"restoring a paid sight line never blinks it closed again")
	arena.set_socket(3,TrialDirector.OPENING-0.2)
	_check(is_equal_approx(eye.transfer,0.35) and is_equal_approx(arena.eyes[3].transfer,0.35),"both sockets resume part of a transfer")
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.current = true
	var distant := EyesSurvivor.new()
	root.add_child(distant)
	distant.reset_body(Vector3.FORWARD*35.0,"Keeper",true)
	var phase := distant.rig.breath
	distant._process(1.0/60)
	_check(distant.rig.breath == phase,"distant costume skips a single visual tick")
	_check(distant.rig.detail == 2 and distant.rig.costume.mesh == distant.rig.meshes[2],"distant mesh selected before the pose tick")
	distant.rig.choose_detail(14.0**2,90.0)
	_check(distant.rig.detail == 2,"distance dead band retains low detail")
	distant.rig.choose_detail(10.0**2,90.0)
	_check(distant.rig.detail == 1,"middle-distance silhouette")
	distant.rig.choose_detail(10.0**2,40.0)
	_check(distant.rig.detail == 0,"narrow field of view restores facial detail")
	distant._process(1.0/60)
	_check(distant.rig.breath > phase,"distant costume catches up after two ticks")
	phase = distant.rig.breath
	camera.position = Vector3.FORWARD*28.0
	distant._process(1.0/60)
	_check(distant.rig.breath > phase,"nearby costume updates every frame")
	camera.rotation.y = PI
	phase = distant.rig.breath
	for frame in 3:
		distant._process(1.0/60)
	_check(distant.rig.breath == phase,"off-camera poses defer three visual ticks")
	distant._process(1.0/60)
	_check(distant.rig.breath > phase,"off-camera shadows update on the fourth tick")
	phase = distant.rig.breath
	distant._process(1.0/60)
	camera.rotation.y = 0.0
	distant._process(1.0/60)
	_check(distant.rig.breath > phase,"turning back catches up immediately")
	camera.queue_free()
	distant.queue_free()
	for role in EyesSurvivor.ARCHETYPES:
		_test_costume(role)
	await _test_jump()
	await _test_contact()
	arena.queue_free()
	await process_frame
	print("Anatomy: %d assertions, %d failures" % [assertions,failures])
	quit(1 if failures else 0)

func _valid_normals(garments: Array[ArrayMesh]) -> bool:
	for mesh in garments:
		for normal: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]:
			if not normal.is_finite() or normal.length_squared() < 0.91:
				return false
	return true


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
	var vertices: Array[int] = []
	var indices: Array[int] = []
	var one_surface := true
	for mesh in rig.meshes:
		vertices.append(mesh.surface_get_array_len(0))
		indices.append(mesh.surface_get_array_index_len(0))
		one_surface = one_surface and mesh.get_surface_count() == 1 and mesh.surface_get_material(0) is ShaderMaterial
	print("LOD ",role," vertices ",vertices," triangles ",[indices[0]/3,indices[1]/3,indices[2]/3])
	_check(one_surface and vertices[2] > 0 and vertices[2]*2 < vertices[1] and vertices[1] < vertices[0],role+" three single-surface vertex budgets")
	_check(indices[2] > 0 and indices[2]*3 < indices[0],role+" distant mesh removes more than two thirds of triangles")
	var second := EyesSurvivor.new()
	root.add_child(second)
	second.reset_body(Vector3.ZERO,role,true)
	var duplicate := second.rig.skeleton.get_node("Costume") as MeshInstance3D
	_check(duplicate.mesh == suit.mesh and duplicate.skin != suit.skin,role+" shares neutral geometry but owns the pose")
	actor.gaze = 55.0
	rig.pose(actor,0.5)
	var response := float(rig.expression.get_shader_parameter(&"alarm"))
	_check(response > 0.0 and response < 1.0 and float(second.rig.expression.get_shader_parameter(&"alarm")) == 0.0,role+" pupil response is individual")
	rig.choose_detail(35.0**2,90.0)
	_check(rig.detail == 2 and suit.get_active_material(0) == rig.expression,role+" gaze response survives a detail change")
	rig.choose_detail(0.0,90.0)
	actor.gaze = 0.0
	rig.pose(actor,1.3)
	_check(float(rig.expression.get_shader_parameter(&"alarm")) == 0.0,role+" pupil relaxes behind cover")
	second.set_character_name("Alternate")
	_check(second.rig.meshes[0] != suit.mesh and second.rig.meshes[2].get_surface_count() == 1,role+" alternate identity has its own costume and LODs")
	_check(_valid_normals(rig.meshes) and _valid_normals(second.rig.meshes),role+" finite normals across folds and faces")
	_check(rig.identity != second.rig.identity and rig.eyelids[0] != second.rig.eyelids[0],role+" two independent facial rigs")
	_check(rig.skull.global_position.y > 1.5,role+" standing")
	actor.velocity = Vector3.FORWARD*5.0
	actor.bob_time = 1.2
	rig.pose(actor,1.0/60)
	_check(rig.locks.size() == 3 and rig.hair_speed.length() > 0.1 and rig.hair_offset.length() < 0.14,role+" damped lock limits")
	_check(rig.locks[0].rotation != rig.locks[1].rotation and rig.locks[0].rotation != rig.locks[2].rotation,role+" independent temples and knot")
	_check(rig.hem_speed[0].length() > 0.1 and absf(rig.hems[0].rotation.x) < 0.1,role+" fabric responds with inertia")
	rig.pose(actor,0.2)
	_check(rig.hems[0].rotation.x != rig.hems[1].rotation.x,role+" hems move independently")
	_check(rig.thighs[0].rotation.x < rig.thighs[1].rotation.x and rig.arms[0].rotation.x > rig.arms[1].rotation.x,role+" opposing arm and leg swing")
	actor.velocity = Vector3.ZERO
	actor.carrying = 0
	rig.pose(actor,0.2)
	_check(absf(rig.wrists[0].rotation.y) > 0.3 and rig.wrists[0].rotation.y*rig.wrists[1].rotation.y < 0.0,role+" two-handed grip")
	actor.carrying = -1
	actor.gaze = 90.0
	rig.pose(actor,0.07)
	_check(rig.flinch > 0.0 and rig.eyelids[0].scale.y < 0.8,role+" startle and blink at first exposure")
	rig.pose(actor,0.45)
	_check(rig.fear > 0.95 and maxf(rig.elbows[0].rotation.x,rig.elbows[1].rotation.x) > 2.0 and absf(rig.skull.rotation.y) > 0.2,role+" covers face and turns away")
	_check(rig.jaw.rotation.x < -0.07 and rig.brows[0].position.y > 0.032,role+" gasp opens jaw and lifts the brows")
	_check(rig.pupils[0].rotation.x > 0.07 and rig.eyelids[0].scale.y > 1.,role+" eye opens after the flinch")
	_check(rig.lip_corners[0].position.x < -0.02 and rig.lip_corners[1].position.x > 0.02,role+" lips pull apart while gasping")
	_check(rig.exertion > 0.0 and rig.exertion == float(rig.expression.get_shader_parameter(&"exertion")) and second.rig.exertion == 0.0,role+" individual sweat response")
	_check(second.rig.jaw.rotation.x == 0.0 and second.rig.fear == 0.0,role+" no expression leakage")
	second.queue_free()
	actor.carrying = 0
	rig.pose(actor,0.2)
	_check(maxf(rig.elbows[0].rotation.x,rig.elbows[1].rotation.x) < 1.4,role+" carrying retains the two-handed pose under exposure")
	actor.carrying = -1
	actor.gaze = 0.0
	rig.pose(actor,1.3)
	_check(rig.fear == 0.0 and rig.elbows[1].rotation.x < 0.5,role+" recovers behind cover")
	actor.respawn_shield = 0.0
	actor.damage(10.0)
	rig.pose(actor,0.07)
	_check(absf(rig.lip_corners[0].position.y-rig.lip_corners[1].position.y)>0.0001 and is_equal_approx(rig.injury,0.1),role+" asymmetric wince follows damage")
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
	_check(rig.jaw.rotation.x == 0.0 and rig.eyelids[0].scale.y == 1.0,role+" no involuntary blink or gasp with reduced motion")
	_check(rig.focus == Vector2.ZERO and rig.hair_speed == Vector3.ZERO and rig.hair_offset == Vector3.ZERO,role+" no saccades or free hair motion in reduced mode")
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

func _test_contact() -> void:
	var actor := EyesSurvivor.new()
	root.add_child(actor)
	actor.reset_body(Vector3(90,0,0),"Veil",true)
	actor.active = false
	actor.set_process(false)
	var rig := actor.rig
	rig.set_physics_process(false)
	var start := actor.global_transform
	# Move the animated leg into the panel without changing the gameplay body.
	rig.thighs[0].rotation.x = -0.28
	rig.tails[0].rotation.x = 0.0
	await physics_frame
	var rest := rig.tips[0].global_position
	rig._physics_process(0.0)
	_check(rig.tips[0].global_position.z > rest.z+0.03,"thigh physically pushes the loose coat out")
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2,2,0.12)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(90,1,0.41)
	root.add_child(wall)
	await physics_frame
	rig.pose(actor,1.0)
	rig.tails[0].rotation.x = -1.05
	rig._physics_process(0.0)
	var contact := rig.tips[0].global_position.z
	_check(contact > 0.28 and contact < 0.35,"capsule sweep stops the hem before the wall")
	_check(actor.global_transform == start and actor.velocity == Vector3.ZERO,"cloth contact cannot move the player")
	wall.queue_free()
	await process_frame
	await physics_frame
	rig.pose(actor,1.0)
	rig.tails[0].rotation.x = -1.05
	rig._physics_process(0.0)
	_check(rig.tips[0].global_position.z > contact+0.08,"removed obstacle releases the hem")
	actor.queue_free()
