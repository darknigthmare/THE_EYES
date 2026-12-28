extends RefCounted
## Compact grounding for station bases and records. Authored static
## footprints only. Never shade the swept volume of a gate or bridge.
const SKIN := preload("res://assets/materials/contact.gdshader")
const QUAD := [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]
var surface := SurfaceTool.new()
var count := 0


func _init() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)


func footprint(rect: Rect2, height := 0.0) -> void:
	var size := rect.size*0.5
	for point: Vector2 in QUAD:
		var offset := point*(size+Vector2.ONE*0.53)
		var pos := rect.get_center()+offset
		surface.set_normal(Vector3.UP)
		surface.set_uv(offset)
		surface.set_uv2(size)
		surface.add_vertex(Vector3(pos.x,height+0.006,pos.y))
	count += 1


func build(parent: Node3D, arena: EyesArena) -> void:
	if count==0:
		return
	var shade := MeshInstance3D.new()
	shade.name = "FloorContacts"
	shade.mesh = surface.commit()
	var mat := ShaderMaterial.new()
	mat.shader = SKIN
	mat.set_shader_parameter("wear",arena.mats.stone.ao_texture)
	mat.set_shader_parameter("strength",0.51 if RenderingServer.get_current_rendering_method()=="forward_plus" else 0.77)
	shade.material_override = mat
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shade)
