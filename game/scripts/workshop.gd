extends RefCounted
## Physical indicators. Readbacks only, never producers of trial state.

var cast := ShaderMaterial.new()
var levers := preload("res://scripts/relay_controls.gd").new()
var wheel: MeshInstance3D
var instruments := {}
var needle: Node3D
var reading := -1.0
var paddles: Array[MeshInstance3D] = []
var lit := -1
var release_left := 0.0
var glasses: Array[ShaderMaterial] = []
var water := ShaderMaterial.new()
var height := PackedFloat32Array([0.0,0.0,0.0])
var delivered := 0
var wave := 3.0


func _init() -> void:
	cast.shader = preload("res://assets/materials/casting.gdshader")
	cast.set_shader_parameter("patina",preload("res://assets/materials/oxide_base.png"))
	cast.set_shader_parameter("relief",preload("res://assets/materials/oxide_normal.png"))
	cast.set_shader_parameter("oxide",preload("res://assets/materials/oxide_orm.png"))


func mount(parent: Node3D, model: ArrayMesh, id: String, pivot := Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = id
	part.mesh = model
	part.material_override = cast
	part.position = pivot
	parent.add_child(part)
	return part


func plaque(label: Label3D) -> void:
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.font = preload("res://assets/fonts/Interface.ttf")
	label.outline_size = 0
	var width := label.font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x
	label.pixel_size = minf(0.0018,0.87/maxf(width,1.0))
	# At the spawn point the engraving would cover less than a pixel per stroke.
	label.visibility_range_end = 4.8
	label.visibility_range_end_margin = 0.35


# An unlit enamel face fixed to the casting, sized in physical metres.
func legend(parent: Node3D, at: Vector3, text: String, em: float, angle := 0.) -> Label3D:
	var word := Label3D.new()
	word.text = text
	word.font = preload("res://assets/fonts/Interface.ttf")
	word.font_size = 56
	word.pixel_size = em/56.
	word.outline_size = 0
	word.position = at.rotated(Vector3.UP,angle)
	word.rotation.y = angle
	word.double_sided = false
	word.modulate = Color("f0dfc0")
	word.layers = 2
	word.visibility_range_end = 17.
	word.visibility_range_end_margin = .5
	parent.add_child(word)
	return word


func build(arena) -> void:
	for station: Node3D in arena.stations.values():
		mount(station,preload("res://assets/works/plinth.res"),"Plinth")
		mount(station,preload("res://assets/works/footing.res"),"Footing").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shade := mount(station,preload("res://assets/works/pendant.res"),"Pendant",Vector3(-1.32,5.97,1.95))
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_keyboard(arena)
	_condenser(arena)
	_pump(arena)


func _pump(arena) -> void:
	var relay := mount(arena.stations.relay,preload("res://assets/works/relay.res"),"Pump")
	instruments.relay = relay
	arena.relay_wheel = mount(relay,preload("res://assets/works/handwheel.res"),"Wheel",Vector3(0,1.85,0.741))
	arena.relay_wheel.scale = Vector3(0.85,0.85,0.65)
	wheel = arena.relay_wheel
	levers.build(arena,self,relay)
	needle = Node3D.new()
	needle.name = "Pressure"
	var face := Node3D.new()
	face.name = "Dial"
	relay.add_child(face)
	face.position = Vector3(0,3.015,0.364)
	face.rotation.x = 0.207
	face.add_child(needle)
	needle.position.z = 0.022
	var bar: MeshInstance3D = arena.box(Vector3(0,0.112,0),Vector3(0.019,0.377,0.012),arena.material(Color("701e16")),false,needle)
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena.sphere(Vector3.ZERO,0.033,arena.mats.brass,needle)
	pressure(0.0)


func _keyboard(arena) -> void:
	var organ := mount(arena.stations.echoes,preload("res://assets/works/register.res"),"Register")
	instruments.echoes = organ
	for i in 4:
		var x := (i-1.5)*0.341
		var paddle := mount(organ,preload("res://assets/works/key.res"),"Key%d"%(i+1),Vector3(x,1.862,0.373))
		paddles.append(paddle)
		var enamel: StandardMaterial3D = arena.material(Color("453b48"),0.3,0.05,0.1)
		arena.echo_lights.append(enamel)
		var lens: MeshInstance3D = arena.sphere(Vector3(x,2.249,0.336),0.096,enamel,organ)
		(lens.mesh as SphereMesh).radial_segments = 24
		(lens.mesh as SphereMesh).rings = 12
		lens.scale.z = 0.49
		arena.echo_meshes.append(lens)


func _condenser(arena) -> void:
	var system := mount(arena.stations.silent,preload("res://assets/works/basin.res"),"Condenser")
	instruments.silent = system
	water.shader = preload("res://assets/materials/condensate.gdshader")
	water.set_shader_parameter("stain",arena.mats.iron.ao_texture)
	var pool: MeshInstance3D = arena.cylinder(Vector3(0,1.606,0.341),0.698,0.008,water,system)
	pool.name = "Water"
	pool.scale.z = 0.462
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 3:
		var x := (i-1)*0.462
		var glass := ShaderMaterial.new()
		glass.shader = preload("res://assets/materials/condenser.gdshader")
		glass.set_shader_parameter("wear",arena.mats.iron.ao_texture)
		glasses.append(glass)
		var tube: MeshInstance3D = arena.cylinder(Vector3(x,2.184,-0.223),0.141,1.055,glass,system)
		tube.name = "Tube%d"%(i+1)
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tube.visibility_range_end = 18.0
		(tube.mesh as CylinderMesh).radial_segments = 24
		(tube.mesh as CylinderMesh).cap_top = false
		(tube.mesh as CylinderMesh).cap_bottom = false
		var bob: MeshInstance3D = arena.sphere(Vector3(x,1.827,-0.223),0.106,arena.mats.brass,system)
		(bob.mesh as SphereMesh).radial_segments = 24
		(bob.mesh as SphereMesh).rings = 12
		bob.name = "Float%d"%(i+1)
		arena.receivers.append(bob)


func configure(mapping: Dictionary) -> void:
	levers.reset()
	for key in instruments:
		instruments[key].visible = mapping[key]==key
	pressure(0.0)
	lit = -1
	release_left = 0.0
	for paddle in paddles:
		paddle.rotation.x = 0.0
	delivered = 0
	wave = 3.0
	water.set_shader_parameter("age",wave)
	for i in glasses.size():
		height[i] = 0.0
		glasses[i].set_shader_parameter("charge",0.0)


func pressure(progress: float) -> void:
	if reading!=progress:
		reading = progress
		wheel.rotation.z = progress*TrialDirector.RELAY_SECONDS*2.
		needle.rotation.z = deg_to_rad(126.0-252.0*progress)


func deposit(arena, count: int, snap := false) -> void:
	if count<=delivered:
		return
	delivered = mini(count,3)
	for i in delivered:
		arena.receivers[i].material_override = arena.mats.cyan
		if snap or arena.reduced_motion:
			_set_level(arena,i,1.0)
	if not snap and not arena.reduced_motion:
		water.set_shader_parameter("source",(delivered-2)*0.462)
		wave = 0.0
		water.set_shader_parameter("age",0.0)


func _set_level(arena, index: int, amount: float) -> void:
	height[index] = amount
	var eased := smoothstep(0.0,1.0,amount)
	arena.receivers[index].position.y = 1.827+0.706*eased
	glasses[index].set_shader_parameter("charge",eased)


func step(arena, delta: float) -> void:
	if instruments.silent.visible:
		for i in delivered:
			if height[i]<1.0:
				_set_level(arena,i,1.0 if arena.reduced_motion else minf(1.0,height[i]+delta*1.6))
		if wave<3.0:
			wave = 3.0 if arena.reduced_motion else minf(3.0,wave+delta)
			water.set_shader_parameter("age",wave)
	if not instruments.echoes.visible:
		return
	if release_left>0.0:
		release_left = maxf(0.0,release_left-delta)
		if release_left==0.0:
			arena.show_echo(-1)
	for i in paddles.size():
		var target := 0.21 if i==lit and not arena.reduced_motion else 0.0
		if not is_equal_approx(paddles[i].rotation.x,target):
			paddles[i].rotation.x = move_toward(paddles[i].rotation.x,target,delta*2.7)
