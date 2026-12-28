extends RefCounted
## The same production entry point is used by old and new gameplay.
## The CPU path keeps a reduced particle budget for the smallest preset.
const SHADER = preload("res://assets/materials/splinters.gdshader")
const LIMIT := 6
var tier := 2


func _plane(parent: Node3D, at: Vector3) -> Vector4:
	var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.1,at+Vector3.DOWN*5.,1)
	var hit := parent.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y<.46:
		return Vector4(0.,1.,0.,6.)
	var n: Vector3 = hit.normal
	return Vector4(n.x,n.y,n.z,(at-hit.position).dot(n))


func emit(parent: Node3D, at: Vector3, tint: Color, radius: float, debris: bool) -> void:
	if parent.get_child_count()>=LIMIT or not at.is_finite() or not is_finite(radius):
		return
	radius = clampf(radius,0.,2.)
	var particles
	if tier>=2 and DisplayServer.get_name()!="headless":
		particles = gpu(tint,radius,debris,_plane(parent,at))
	else:
		particles = _cpu(tint,radius,debris)
	particles.position = parent.to_local(at)
	parent.add_child(particles)
	particles.finished.connect(particles.queue_free)
	particles.emitting = true


func gpu(tint: Color, radius: float, debris: bool, surface: Vector4) -> GPUParticles3D:
	var sparks := GPUParticles3D.new()
	sparks.emitting = false
	sparks.one_shot = true
	sparks.local_coords = true
	sparks.amount = 56 if tier==3 else 36
	sparks.lifetime = .86
	sparks.explosiveness = .89
	sparks.fixed_fps = 60
	sparks.visibility_aabb = AABB(Vector3(-6.,-6.,-6.),Vector3.ONE*12.)
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var motion := ShaderMaterial.new()
	motion.shader = SHADER
	motion.set_shader_parameter("aperture",radius)
	motion.set_shader_parameter("floor_plane",surface)
	motion.set_shader_parameter("wood",debris)
	sparks.process_material = motion
	var shard := CylinderMesh.new()
	shard.top_radius = .0037 if debris else .002
	shard.bottom_radius = .012 if debris else .015
	shard.radial_segments = 5
	shard.rings = 0
	shard.height = .137 if debris else .113
	var surface_mat := EyesArena.material(tint,.82 if debris else .32,.0 if debris else .1,0. if debris else 1.86)
	surface_mat.vertex_color_use_as_albedo = true
	shard.material = surface_mat
	sparks.draw_pass_1 = shard
	return sparks


func _cpu(tint: Color, radius: float, debris: bool) -> CPUParticles3D:
	var sparks := CPUParticles3D.new()
	sparks.emitting = false
	sparks.one_shot = true
	sparks.amount = 14 if tier==0 else 24
	sparks.lifetime = 0.72
	sparks.explosiveness = 0.88
	sparks.lifetime_randomness = 0.35
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = radius
	sparks.direction = Vector3.UP
	sparks.spread = 56.0
	sparks.initial_velocity_min = 1.6
	sparks.initial_velocity_max = 4.0
	sparks.gravity = Vector3.DOWN * 7.5
	sparks.particle_flag_align_y = true
	sparks.scale_amount_min = 0.45
	sparks.scale_amount_max = 1.0
	sparks.scale_amount_curve = Curve.new()
	sparks.scale_amount_curve.add_point(Vector2(0,1))
	sparks.scale_amount_curve.add_point(Vector2(1,0))
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shard := BoxMesh.new()
	shard.size = Vector3(0.045,0.135,0.045)
	if debris:
		shard.size = Vector3(0.019,0.124,0.012)
		shard.material = EyesArena.material(tint,0.82)
		sparks.angular_velocity_min = -360.0
		sparks.angular_velocity_max = 360.0
		sparks.particle_flag_align_y = false
		sparks.gravity = Vector3.DOWN*9.81
	else:
		shard.material = EyesArena.material(tint,0.3,0.1,1.5)
	sparks.mesh = shard
	return sparks
