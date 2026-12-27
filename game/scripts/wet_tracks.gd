extends MultiMeshInstance3D
## Cosmetic water transfer. Contacts come from the same local actors
## as audible footfalls. Stamps never generate new movement or noise events.
const STEPS := 4
const CAPACITY := STEPS*5
const DRY_SECONDS := 6.0

var _boots := {}
var _ink := PackedColorArray()
var _next := 0


func build(grain: Texture2D) -> void:
	name = "WetTracks"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sole := PlaneMesh.new()
	sole.size = Vector2(0.16,0.33)
	var rubber := ShaderMaterial.new()
	rubber.shader = preload("res://assets/materials/sole.gdshader")
	rubber.set_shader_parameter(&"grain",grain)
	material_override = rubber
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = sole
	multimesh.instance_count = CAPACITY
	_ink.resize(CAPACITY)
	clear()


func clear() -> void:
	_boots.clear()
	_ink.fill(Color(0,0,0,0))
	_next = 0
	multimesh.visible_instance_count = 0
	hide()


func soak(actor: EyesSurvivor) -> void:
	_boots[actor] = {"point":actor.global_position,"travel":0.0,"age":0.0,"step":0}


func advance(delta: float) -> void:
	if visible:
		var remaining := false
		for i in multimesh.visible_instance_count:
			if _ink[i].r <= 0.0:
				continue
			_ink[i].r = maxf(0.0,_ink[i].r-delta/DRY_SECONDS)
			multimesh.set_instance_custom_data(i,_ink[i])
			remaining = remaining or _ink[i].r > 0.0
		if not remaining:
			hide()
			multimesh.visible_instance_count = 0
			_next = 0
	if _boots.is_empty():
		return
	for actor in _boots.keys():
		if not is_instance_valid(actor) or not actor.is_inside_tree() or not actor.active or actor.eliminated or actor.downed:
			_boots.erase(actor)
			continue
		var boot: Dictionary = _boots[actor]
		var distance: float = actor.global_position.distance_to(boot.point)
		if distance > 1.25:
			_boots.erase(actor)
			continue
		boot.point = actor.global_position
		if actor.is_on_floor() and get_parent().contains_water(boot.point):
			boot.age = 0.0
			boot.step = 0
			boot.travel = 0.0
			continue
		boot.age += delta
		if boot.age >= DRY_SECONDS:
			_boots.erase(actor)
			continue
		if not actor.is_on_floor():
			boot.travel = 0.0
			continue
		boot.travel += distance
		var stride := 0.38 if actor.crouching else clampf(actor.velocity.length()*0.13,0.54,0.85)
		if boot.travel < stride:
			continue
		boot.travel -= stride
		# A capsule rests slightly above its centreline on a slope.
		# Sample the deck once per print to prevent a floating heel.
		var foot: Transform3D = actor.global_transform
		var point := foot.origin
		var ground := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.1,point+Vector3.DOWN*0.25,1))
		if ground.is_empty() or ground.normal.y < 0.7:
			continue
		foot.origin = ground.position
		_stamp(foot,ground.normal,boot.step)
		boot.step += 1
		if boot.step == STEPS:
			_boots.erase(actor)


func _stamp(foot: Transform3D, up: Vector3, step: int) -> void:
	# Project the shoe onto the physical surface, including gallery ramps.
	var right := foot.basis.x.slide(up).normalized()
	var side := 1.0 if step%2 == 0 else -1.0
	var frame := Basis(right,up,right.cross(up)).rotated(up,-0.09*side)
	var point := foot.origin+up*0.006+right*0.094*side
	multimesh.set_instance_transform(_next,global_transform.affine_inverse()*Transform3D(frame,point))
	_ink[_next] = Color(1.0,0.5+0.5*side,1.0-0.18*step,float(_next)/CAPACITY)
	multimesh.set_instance_custom_data(_next,_ink[_next])
	multimesh.visible_instance_count = mini(CAPACITY,multimesh.visible_instance_count+1)
	_next = (_next+1)%CAPACITY
	show()
