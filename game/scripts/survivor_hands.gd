extends "res://scripts/survivor_rig.gd"
## First-person view of the same glove pattern and four identity-specific
## cuffs. The view rig is cosmetic. It cannot reach, collide or cast a shadow.

var action_left := 0.0
var injury_left := 0.0
var last_health := 100.0
var last_ability := 0.0
var display_pose := ""
var gripping := false
var extension := Vector2.ZERO
var cargo := Node3D.new()
var held_source: Node3D


func fit(actor: EyesSurvivor) -> void:
	name = "FieldGloves"
	set_physics_process(false)
	var role := actor.archetype
	secondary = actor.display_name != actor.params.name
	identity = PALETTE.keys().find(role)+(4 if secondary else 0)
	cloth = EyesArena.material(Color(ALTERNATE[role] if secondary else PALETTE[role]),0.88)
	trim = EyesArena.material(actor.params.color.lerp(Color("715643"),0.54),0.77)
	var key := "hands_%d" % identity
	if not _costumes.has(key):
		builders.append(CostumeMesh.new(joints,0))
	# Keep both hands in one draw. A uniformly smaller camera-space model
	# fits ahead of the near plane and inside the standing capsule.
	scale = Vector3.ONE*0.49
	var base := _joint(self,Vector3.ZERO)
	for side in [-1,1]:
		var forearm := _joint(base,Vector3.ZERO)
		elbows.append(forearm)
		_sew(forearm,[[-0.229,0.043,0.046],[-0.211,0.054,0.056],
			[-0.19,0.052,0.053],[-0.16,0.059,0.058],[-0.148,0.053,0.054],
			[-0.108,0.063,0.065],[-0.042,0.068,0.068],[0.012,0.064,0.066]],cloth,0.05)
		_sew(forearm,[[-0.198,0.056,0.058],[-0.184,0.056,0.059]],trim)
		if side < 0:
			_cuff(forearm,role)
			_oval(forearm,Vector3(0,-0.23,-0.048),Vector3(0.012,0.012,0.005),EyesArena.material(Color(actor.params.color,0.82),0.4,0.31))
		_glove(forearm,side)
	_bind_costume(key)
	add_child(cargo)
	expression.set_shader_parameter(&"view_model",true)
	costume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()


func _cuff(arm: Node3D, role: String) -> void:
	if secondary:
		_sew(arm,[[-0.22,0.052,0.054],[-0.195,0.058,0.059]],edging)
		for i in identity-3:
			_oval(arm,Vector3(i*0.008,-0.207,-0.056+0.0015*i),Vector3(0.003,0.004,0.003),brass)
	elif role == "Veil":
		for i in 3:
			_sew(arm,[[-0.22+i*0.008,0.053,0.055],[-0.214+i*0.008,0.054,0.056]],bone)
	elif role == "Tinker":
		_oval(arm,Vector3(0,-0.181,-0.059),Vector3(0.029,0.029,0.01),brass)
		_oval(arm,Vector3(0,-0.181,-0.066),Vector3(0.023,0.023,0.008),dark)
		_welt(arm,Vector3(0,-0.181,-0.075),Vector3(-0.012,-0.17,-0.074),0.004,bone)
	else:
		var cover := bone if role == "Keeper" else trim
		_sew(arm,[[-0.211,0.056,0.058],[-0.162,0.062,0.063]],cover)
		if role == "Keeper":
			_strip(arm,Vector3(0,-0.189,-0.062),Vector3(0.031,0.009,0.003),cloth)
			_strip(arm,Vector3(0,-0.189,-0.062),Vector3(0.009,0.031,0.003),cloth)


func show_cargo(source: Node3D) -> void:
	if source == held_source:
		return
	held_source = source
	for child in cargo.get_children():
		child.hide()
		child.queue_free()
	if source == null:
		return
	# Copy render instances only. An interaction body, animation, light or
	# script attached to the original prop never enters the camera rig.
	var pieces: Array = [source] if source is MeshInstance3D else source.get_children()
	var bounds := AABB()
	var copies: Array[MeshInstance3D] = []
	for part in pieces:
		if not part is MeshInstance3D:
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = part.mesh
		copy.material_override = part.material_override
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copy.transform = part.transform if part != source else Transform3D.IDENTITY
		var box: AABB = copy.transform*copy.get_aabb()
		bounds = box if copies.is_empty() else bounds.merge(box)
		copies.append(copy)
		cargo.add_child(copy)
	for copy in copies:
		copy.position -= bounds.get_center()
	cargo.scale = Vector3.ONE*(0.148/maxf(0.1,bounds.get_longest_axis_size()))


func step(actor: EyesSurvivor, delta: float, carrying_item: bool, reviving: bool, blocked: bool) -> void:
	var reduced := actor.motion_reduced
	action_left = maxf(0.0,action_left-delta)
	injury_left = maxf(0.0,injury_left-delta)
	if actor.health < last_health:
		injury_left = 0.47
	if actor.ability_left > last_ability:
		action_left = 0.64
	last_health = actor.health
	last_ability = actor.ability_left
	var aim := Vector2.ZERO
	if blocked or actor.eliminated or (actor.downed and not actor.can_crawl) or not actor.active:
		extension = Vector2.ZERO
		display_pose = ""
		hide()
		return
	if actor.downed:
		display_pose = "crawl"
		var crawl := 0.0 if reduced or actor.under_care else sin(actor.bob_time*1.38)*0.25
		aim = Vector2(0.65+crawl,0.65-crawl)
	elif not reduced and actor.rescued_left>0.0:
		display_pose = "rise"
		aim = Vector2(0.88,0.69)*smoothstep(0.0,1.05,actor.rescued_left)
	elif actor.guarding:
		display_pose = "shield"
		aim = Vector2(1.0,1.0)
	elif reviving:
		display_pose = "rescue"
		aim = Vector2(0.93,0.86)
	elif carrying_item:
		display_pose = "carry"
		aim = Vector2(0.78,0.78)
	elif not reduced and injury_left > 0.0:
		display_pose = "brace"
		aim = Vector2(1.0,0.28)
	elif gripping:
		display_pose = "aim"
		aim = Vector2(0.31,1.06)
	elif action_left > 0.0:
		display_pose = "use"
		aim = Vector2(0.64,1.0)
	elif not reduced and actor.velocity.length_squared()>32.0 and actor.is_on_floor():
		display_pose = "run"
		aim = Vector2(0.38,0.38)
	extension = aim if reduced else extension.lerp(aim,1.0-exp(-14.0*delta))
	visible = extension.length_squared()>0.008
	if not visible:
		display_pose = ""
		return
	var f := tan(deg_to_rad(actor.camera.fov)*0.5)/0.828
	scale = Vector3(f,f,1.0)*0.49
	cargo.visible = carrying_item and display_pose == "carry"
	cargo.position = Vector3(0,-0.228-0.18*(0.78-extension.x),-0.427)
	var holding := display_pose in ["carry","rescue","aim"]
	for i in 2:
		var side := -1. if i == 0 else 1.
		var amount := extension[i]
		var sway := 0.0 if reduced else sin(actor.bob_time*1.38)*side
		var pump := 0.14*sway if display_pose == "run" else 0.014*sway
		var arm := elbows[i]
		arm.position = Vector3(side*(0.226+0.014*sway),-(0.418-0.158*amount),-0.055)
		arm.rotation = Vector3(1.56+amount*0.32+pump,-side*0.073,-side*(0.12+amount*0.22))
		if display_pose=="shield":
			arm.position = Vector3(side*0.252,-0.202,-0.075)
			arm.rotation = Vector3(1.94,-side*0.12,side*0.05)
		wrists[i].rotation = Vector3(0.08+0.28*amount,side*0.22,-side*(0.26 if holding else 0.13))
		fingers[i].rotation.z = -side*(0.64 if holding else (0.78 if display_pose == "run" else 0.17))
		thumbs[i].rotation.y = -side*0.39*amount
		skeleton.set_bone_pose_position(joints.find(arm),arm.position)
	for j in joints.size():
		skeleton.set_bone_pose_rotation(j,joints[j].quaternion)
