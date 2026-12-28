extends SceneTree
## The native run compares the same fixture before and after the GPU emits.
## Headless CI can still check the plane, budget, bounds and material inputs.
const Spray = preload("res://scripts/particle_spray.gd")
var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: "+message)


func _sample() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _run() -> void:
	var room := Node3D.new()
	root.add_child(room)
	room.position = Vector3(96,0,0)
	var floor_body := StaticBody3D.new()
	room.add_child(floor_body)
	floor_body.rotation.z = .172
	var shape := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(10.,.21,10.)
	shape.shape = slab
	shape.position.y = -.105
	floor_body.add_child(shape)
	var parent := Node3D.new()
	room.add_child(parent)
	var camera := Camera3D.new()
	room.add_child(camera)
	camera.position = Vector3(0,1.52,4.2)
	camera.look_at(room.global_position+Vector3.UP*.43)
	camera.current = true
	await physics_frame
	await physics_frame
	var job := Spray.new()
	var at := room.global_position+Vector3.UP*.31
	var plane := job._plane(parent,at)
	_check(is_equal_approx(plane.x,-sin(.172)) and is_equal_approx(plane.y,cos(.172)),"inclined support")
	_check(absf(plane.w-.31*cos(.172))<.0002,"distance in emitter space")
	var tint := Color("f6ae57")
	for level in [2,3]:
		job.tier = level
		var burst := job.gpu(tint,.34,level==3,plane)
		var effect := burst.process_material as ShaderMaterial
		_check(burst.amount==(36 if level==2 else 56) and burst.fixed_fps==60,"GPU count and integration rate")
		_check(effect.get_shader_parameter("floor_plane")==plane and effect.get_shader_parameter("wood")==bool(level==3),"per-burst surface and restitution")
		_check(burst.draw_pass_1 is CylinderMesh and burst.local_coords and burst.one_shot and not burst.emitting,"tapered local one-shot")
		_check(burst.visibility_aabb.has_point(Vector3(4.,2.,-3.85)),"bound includes launch")
		burst.free()
	var rendered := DisplayServer.get_name()!="headless"
	var sample: Image
	if rendered:
		sample = await _sample()
	job.tier = 3
	job.emit(parent,at,tint,.31,false)
	var first = parent.get_child(0)
	_check((first is GPUParticles3D)==rendered and first.global_position==at,"native GPU and headless fallback")
	if rendered:
		for i in 12:
			await process_frame
		var second := await _sample()
		var changed := 0
		for y in range(0,sample.get_height(),2):
			for x in range(0,sample.get_width(),2):
				if second.get_pixel(x,y).r-sample.get_pixel(x,y).r>.05:
					changed += 1
		_check(changed>5,"visible native particles")
		print("Bright samples: ",changed)
	for level in [0,1]:
		job.tier = level
		job.emit(parent,at,tint,.04,true)
		var small := parent.get_child(level+1) as CPUParticles3D
		_check(small!=null and small.amount==(14 if level==0 else 24) and small.gravity.y< -9.,"reduced budget with falling chips")
	for i in 15:
		job.emit(parent,at,tint,.55,false)
	_check(parent.get_child_count()==Spray.LIMIT,"bounded event count")
	if rendered:
		for i in 150:
			await process_frame
		_check(parent.get_child_count()==0,"no dormant emitters")
	room.queue_free()
	await process_frame
	print("Particle spray: %s %s, %d checks, %d failures"%[DisplayServer.get_name(),RenderingServer.get_current_rendering_method(),checks,failures])
	quit(1 if failures>0 else 0)
