extends RefCounted
## One off-axis render target per local view, shared by every silvered surface.
## The panel itself is the near clip. Anything behind its wall is outside
## the reflected frustum. Local X reverses once in the glass shader.
const SILVER = preload("res://assets/materials/silver.gdshader")
const PERSON = preload("res://scripts/survivor_rig.gd")
const MIRROR := 17
const DOUBLE := 18
const FOREGROUND := 19
const EXCLUDE := (1<<(MIRROR-1))|(1<<(FOREGROUND-1))|2
const RESOLUTION := [0,192,352,544]
const FPS := [0.,12.,24.,30.]
const FAR := [0.,5.8,9.5,12.5]
const SKIN := .009
var quality := 0
var still := false
var panel: Reflector
var target: SubViewport
var lens: Camera3D
var likeness: PERSON
var prior: Transform3D
var elapsed := 0.
var passes := 0
var idle := 0.


# Group membership follows the surface into and out of a streamed room.
# A batched floor carries one small marker per pool and retains one draw.
class Reflector extends Node3D:
	var span: Vector2
	var coating: ShaderMaterial
	var pool := -1

	func extent() -> Vector2:
		return span*Vector2(global_basis.x.length(),global_basis.y.length())


static func register(parent: Node3D, id: String, placement: Transform3D, size: Vector2, coating: ShaderMaterial, pool := -1) -> Reflector:
	var site := Reflector.new()
	site.name = id
	site.transform = placement
	site.span = size
	site.coating = coating
	site.pool = pool
	parent.add_child(site)
	site.add_to_group("Silver")
	return site


static func plate(parent: Node3D, id: String, placement: Transform3D, size: Vector2, water: ShaderMaterial = null) -> Reflector:
	var coating := water
	if coating==null:
		coating = ShaderMaterial.new()
		coating.shader = SILVER
		coating.set_shader_parameter("decay",preload("res://assets/materials/oxide_orm.png"))
		coating.set_shader_parameter("pits",preload("res://assets/materials/oxide_normal.png"))
		coating.set_shader_parameter("span",size)
	var site := register(parent,id,placement,size,coating,-1 if water==null else 0)
	var surface := MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = size
	surface.mesh = pane
	surface.layers = 1<<(MIRROR-1)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.material_override = coating
	site.add_child(surface)
	return site


static func set_lens(camera: Camera3D, surface: Reflector, eye: Vector3) -> void:
	var basis := surface.global_basis.orthonormalized()
	var at := surface.global_position
	var local := (eye-at)*basis
	var span := surface.extent()
	var near := local.z+SKIN
	var scale := near/local.z
	camera.global_transform = Transform3D(Basis(-basis.x,basis.y,-basis.z),eye-2.*basis.z*local.z)
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.set_frustum(span.y*scale,Vector2(local.x,-local.y)*scale,near,near+56.)


func _choose(view: Camera3D) -> Reflector:
	var best := .0
	var pick: Reflector
	var eye := view.global_position
	var axis := -view.global_basis.z
	var reach: float = FAR[quality]
	if quality==0 or not view.get_cull_mask_value(MIRROR):
		return null
	for surface: Reflector in view.get_tree().get_nodes_in_group("Silver"):
		var pool := surface.pool>=0
		if pool and (quality<2 or axis.y>.07):
			continue
		var to := surface.global_position-eye
		var d2 := to.length_squared()
		if d2>(reach*reach*(.32 if pool else 1.)) or not surface.is_visible_in_tree() or surface.get_world_3d()!=view.get_world_3d():
			continue
		var incidence := -to.dot(surface.global_basis.z.normalized())
		if incidence<.075 or axis.dot(to)<-.15:
			continue
		var span := surface.extent()
		var forward := axis.dot(to)/sqrt(d2)
		if not view.is_position_in_frustum(surface.global_position):
			# Retain a large cropped plate while looking near its edge.
			if forward<.1 or d2>span.length_squared()*2.5:
				continue
		var score := span.x*span.y*(.32+.68*forward)*incidence/(d2*sqrt(d2))
		if pool:
			score *= .31
		if surface==panel:
			score *= 1.24
		if score>best:
			best = score
			pick = surface
	return pick


func _detach() -> void:
	if is_instance_valid(panel):
		panel.coating.set_shader_parameter("reflecting",false)
		panel.coating.set_shader_parameter("reflection",null)
	panel = null
	if is_instance_valid(likeness):
		likeness.hide()


func reset() -> void:
	_detach()
	if is_instance_valid(target):
		target.render_target_update_mode = SubViewport.UPDATE_DISABLED
		target.queue_free()
	if is_instance_valid(likeness):
		likeness.queue_free()
	likeness = null
	target = null
	lens = null
	passes = 0
	elapsed = 0.
	idle = 0.


func configure(level: int, reduced: bool) -> void:
	if quality!=level:
		reset()
	quality = level
	still = reduced
	if is_instance_valid(panel):
		panel.coating.set_shader_parameter("still",still)


func _allocate(view: Camera3D) -> void:
	target = SubViewport.new()
	target.name = "SilverView"
	target.render_target_update_mode = SubViewport.UPDATE_DISABLED
	target.gui_disable_input = true
	target.canvas_cull_mask = 0
	# Compatibility clears the whole return on a shadow-casting local
	# light if no positional atlas exists. Forward+ can omit the pass.
	target.positional_shadow_atlas_size = 512 if RenderingServer.get_current_rendering_method()=="gl_compatibility" else 0
	target.msaa_3d = Viewport.MSAA_DISABLED
	target.mesh_lod_threshold = 2.
	view.add_child(target)
	lens = Camera3D.new()
	lens.name = "SilverLens"
	target.add_child(lens)
	lens.current = true
	var source := view.environment if view.environment!=null else view.get_world_3d().environment
	if source!=null:
		# The main camera performs the final grade. Do not write a second
		# SSR, GI, bloom or volumetric pass into the subview.
		var env := source.duplicate() as Environment
		env.glow_enabled = false
		env.adjustment_enabled = false
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.tonemap_exposure = 1.
		if RenderingServer.get_current_rendering_method()=="forward_plus":
			env.ssao_enabled = false
			env.ssil_enabled = false
			env.ssr_enabled = false
			env.sdfgi_enabled = false
			env.volumetric_fog_enabled = false
		lens.environment = env


func _pose(actor: EyesSurvivor, view: Camera3D) -> void:
	if actor==null or actor.eliminated or actor.is_bot or view!=actor.camera:
		if is_instance_valid(likeness):
			likeness.hide()
		return
	if not is_instance_valid(likeness):
		likeness = PERSON.new()
		likeness.name = "Likeness"
		actor.add_child(likeness)
		likeness.build(actor.archetype,actor.params.color,actor.display_name!=actor.params.name)
		likeness.costume.layers = 1<<(DOUBLE-1)
		likeness.costume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.set_cull_mask_value(DOUBLE,false)
	likeness.show()
	likeness.choose_detail(actor.global_position.distance_squared_to(panel.global_position),view.fov)
	likeness.pose(actor,minf(.1,elapsed))


func refresh(view: Camera3D, actor: EyesSurvivor, delta: float) -> void:
	if quality==0 or DisplayServer.get_name()=="headless":
		return
	elapsed += delta
	var chosen := _choose(view)
	if chosen==null:
		if is_instance_valid(panel):
			_detach()
		if target!=null:
			idle += delta
			if idle>3.:
				reset()
		return
	idle = 0.
	if target==null:
		_allocate(view)
	if chosen!=panel:
		_detach()
		panel = chosen
		var span := panel.extent()
		target.size = Vector2i((span*RESOLUTION[quality]/maxf(span.x,span.y)).round()).maxi(16)
		if panel.pool>0:
			panel.coating.set_shader_parameter("wet_index",float(panel.pool))
		panel.coating.set_shader_parameter("reflection",target.get_texture())
		panel.coating.set_shader_parameter("reflecting",true)
		panel.coating.set_shader_parameter("still",still)
	elif elapsed<(2. if panel.pool>=0 else 1.)/FPS[quality] and prior.origin.distance_squared_to(view.global_position)<.04:
		return
	_pose(actor,view)
	lens.cull_mask = (view.cull_mask & ~EXCLUDE)|(1<<(DOUBLE-1))
	set_lens(lens,panel,view.global_position)
	target.render_target_update_mode = SubViewport.UPDATE_ONCE
	elapsed = 0.
	passes += 1
	prior = view.global_transform
