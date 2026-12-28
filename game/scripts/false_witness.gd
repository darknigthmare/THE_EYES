extends Node3D
## Only the clothes remember. This figure has bones, no body, marker, name,
## minimap point or shadow. An inspection lamp exposes the ash underneath.

const Rig = preload("res://scripts/survivor_rig.gd")
var puppet := Rig.new()
var age := 0.0
var life := 0.0
var exposed := 0.0
var face := 0.0
var identity := 0
var sample := {"motion_reduced":false,"active":false,"velocity":Vector3.ZERO,"downed":false,
	"crouching":false,"carrying":-1,"health":100.0,"global_basis":Basis.IDENTITY,
	"stamina":100.0,"params":{"stamina":100.0},"bob_time":0.0}


func appear(point: Vector3, role: String, other: bool, duration: float, heading: float) -> void:
	identity = EyesSurvivor.ARCHETYPES.keys().find(role)+(4 if other else 0)
	global_position = point
	rotation.y = heading
	life = duration
	age = 0.0
	exposed = 0.0
	face = 0.0
	add_child(puppet)
	puppet.build(role,EyesSurvivor.ARCHETYPES[role].color,other)
	puppet.costume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puppet.set_physics_process(false)
	puppet.expression.set_shader_parameter("witness",true)
	puppet.pose(sample,0.0)
	scale = Vector3(0.94,1.06,0.94)


func step(delta: float, camera: Camera3D, beam: SpotLight3D, reduced: bool) -> bool:
	age += delta
	if age >= life:
		return false
	var chest := global_position+Vector3.UP*1.17
	var to_view := camera.global_position-chest
	puppet.choose_detail(to_view.length_squared(),camera.fov)
	var lit := false
	if beam!=null and beam.visible and to_view.length()<beam.spot_range:
		var ray := chest-beam.global_position
		if ray.normalized().dot(-beam.global_basis.z)>cos(deg_to_rad(beam.spot_angle)):
			var check := PhysicsRayQueryParameters3D.create(beam.global_position,chest,1)
			lit = get_world_3d().direct_space_state.intersect_ray(check).is_empty()
	exposed = move_toward(exposed,1.0 if lit else 0.0,delta*(1.9 if lit else 0.8))
	if exposed >= 0.99:
		life = minf(life,age+0.9)
	var dissolve := maxf(1.0-smoothstep(0.0,0.44,age),1.0-smoothstep(0.0,0.89,life-age))
	puppet.expression.set_shader_parameter("sift",dissolve)
	puppet.expression.set_shader_parameter("ash",exposed)
	if reduced:
		return true
	# A person would turn their shoulders. This neck keeps going.
	var turned := wrapf(atan2(-to_view.x,-to_view.z)-rotation.y,-PI,PI)
	face = move_toward(face,clampf(turned,-2.14,2.14),delta*0.68)
	puppet.pose(sample,delta)
	puppet.skull.rotation += Vector3(-0.15-0.18*exposed,face,0.17+0.17*sin(age*0.54))
	puppet.skeleton.set_bone_pose_rotation(puppet.joints.find(puppet.skull),puppet.skull.quaternion)
	return true
