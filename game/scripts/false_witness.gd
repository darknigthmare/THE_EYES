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
var sample := Silhouette.new()
var forgery: MeshInstance3D


# Use the same articulated stride as a survivor, without joining the
# actor list, requesting a collision body or registering a noise source.
class Silhouette:
	var motion_reduced := false
	var active := false
	var velocity := Vector3.ZERO
	var downed := false
	var crouching := false
	var carrying := -1
	var health := 100.
	var global_basis := Basis.IDENTITY
	var stamina := 100.
	var params := {"stamina":100.}
	var bob_time := 0.
	var gaze := 0.
	var ability_left := 0.
	var aiding := false
	var rescued_left := 0.

	func is_on_floor() -> bool:
		return true


func advance(point: Vector3, forward: Vector3, stride: float) -> void:
	global_position = point
	sample.active = true
	sample.global_basis = global_basis.orthonormalized()
	sample.velocity = forward*1.72
	sample.bob_time = stride*5.12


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


# A shadowless casting follows the animated wrists. There is no inventory
# slot, prompt, actor or deposit path for a false copy.
func carry_copy(source: Node3D) -> void:
	if forgery!=null or source.get_child_count()==0:
		return
	var original := source.get_child(0) as MeshInstance3D
	if original==null or original.mesh==null:
		return
	forgery = MeshInstance3D.new()
	forgery.mesh = original.mesh
	forgery.material_override = original.material_override
	forgery.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	forgery.scale = Vector3.ONE*(.216/maxf(.1,original.get_aabb().get_longest_axis_size()))
	add_child(forgery)
	sample.carrying = 0
	puppet.pose(sample,.12)
	_hold()


func _hold() -> void:
	var palms: Vector3 = (puppet.wrists[0].global_position+puppet.wrists[1].global_position)*.5
	forgery.global_position = palms-global_basis.z*.075-global_basis.y*.029-global_basis*forgery.scale*forgery.get_aabb().get_center()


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
	if forgery!=null:
		forgery.visible = dissolve<.41 and exposed<.6
		_hold()
	puppet.expression.set_shader_parameter("sift",dissolve)
	puppet.expression.set_shader_parameter("ash",exposed)
	sample.motion_reduced = reduced
	if reduced:
		if sample.active:
			puppet.pose(sample,delta)
		return true
	# A person would turn their shoulders. This neck keeps going.
	var turned := wrapf(atan2(-to_view.x,-to_view.z)-rotation.y,-PI,PI)
	face = move_toward(face,clampf(turned,-2.14,2.14),delta*0.68)
	puppet.pose(sample,delta)
	puppet.skull.rotation += Vector3(-0.15-0.18*exposed,face,0.17+0.17*sin(age*0.54))
	puppet.skeleton.set_bone_pose_rotation(puppet.joints.find(puppet.skull),puppet.skull.quaternion)
	return true
