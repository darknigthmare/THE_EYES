extends RefCounted
## Camera motion only. A single quad, attached to the main view on demand.
## Never run on a planar capture, a portrait or a cut to another player.
const SURFACE = preload("res://assets/materials/shutter.gdshader")
const FOREGROUND := preload("res://scripts/plate_view.gd").FOREGROUND
const PAIRS := [1,2,3,4]
const SPAN := [3.,5.,8.,10.]
const OPEN := 1./120.
var enabled := false
var tier := 0
var plane: MeshInstance3D
var coating: ShaderMaterial
var lens: Camera3D
var prior: Transform3D
var fov := 0.
var size := Vector2.ZERO


func configure(requested: bool, reduced: bool, quality: int) -> void:
	enabled = requested and not reduced
	tier = quality
	cut()


func cut() -> void:
	if is_instance_valid(plane):
		plane.hide()
	fov = 0.


func reset() -> void:
	cut()
	if is_instance_valid(plane):
		plane.queue_free()
	plane = null
	coating = null
	lens = null


func _mount(view: Camera3D) -> void:
	var face := QuadMesh.new()
	face.size = Vector2(2,2)
	coating = ShaderMaterial.new()
	coating.shader = SURFACE
	coating.render_priority = -128
	plane = MeshInstance3D.new()
	plane.name = "Exposure"
	plane.mesh = face
	plane.material_override = coating
	plane.layers = 1<<(FOREGROUND-1)
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	plane.ignore_occlusion_culling = true
	plane.position = Vector3.FORWARD*.47
	view.add_child(plane)


func sample(view: Camera3D, delta: float, obscured := false) -> void:
	if not enabled or obscured or not is_instance_valid(view) or not is_finite(delta) or delta<=0. or delta>.125:
		cut()
		return
	if lens!=view:
		reset()
		lens = view
	var at := view.get_camera_transform()
	var extent := view.get_viewport().get_visible_rect().size
	var relative := prior.affine_inverse()*at
	var turn := relative.basis.get_rotation_quaternion().get_angle()
	var move := relative.origin.length_squared()
	var continuous := absf(fov-view.fov)<.01 and size==extent and turn<.58 and move<1.69
	fov = view.fov
	size = extent
	prior = at
	if not continuous or (turn<.0004 and move<.000004):
		if is_instance_valid(plane):
			plane.hide()
		return
	if not is_instance_valid(plane):
		_mount(view)
	coating.set_shader_parameter("pairs",PAIRS[tier])
	coating.set_shader_parameter("span",SPAN[tier])
	coating.set_shader_parameter("exposure",minf(2.,OPEN/delta))
	coating.set_shader_parameter("previous_view",Projection(relative))
	plane.show()
