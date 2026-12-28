extends MultiMeshInstance3D
## The lit surface follows the same fixture energy as the light on the wall.
## Steady lamps do not upload any new instance data.
var sources: Array[Light3D] = []
var rest := PackedFloat32Array()
var levels := PackedFloat32Array()
var shapes: Array[Transform3D] = []


func bind(fixture: Light3D, at: Vector3, size: Vector3) -> void:
	sources.append(fixture)
	rest.append(fixture.light_energy)
	levels.append(-1.0)
	shapes.append(Transform3D(Basis.from_scale(size),at))


func install(parent: Node3D, arena: EyesArena, color: Color) -> void:
	name = "Fluorescents"
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/materials/diffuser.gdshader")
	material.set_shader_parameter("glass",color)
	material.set_shader_parameter("dirt",arena.mats.iron.roughness_texture)
	material_override = material
	var batch := MultiMesh.new()
	batch.mesh = BoxMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.instance_count = shapes.size()
	for i in shapes.size():
		batch.set_instance_transform(i,shapes[i])
	shapes.clear()
	multimesh = batch
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(self)
	add_to_group("Diffusers")
	refresh()


func refresh() -> void:
	for i in sources.size():
		var lamp := sources[i]
		var power := clampf(lamp.light_energy/rest[i],0.0,1.0) if lamp.visible else 0.0
		if absf(levels[i]-power)>0.003:
			levels[i] = power
			multimesh.set_instance_color(i,Color(power,power,power))
