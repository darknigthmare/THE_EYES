extends RefCounted
## Existing cover footprints carry the castings, ray blockers and occluders.
## Scene dressing never moves a collision plane.

const LOW := [Vector3(-18,0,-3),Vector3(18,0,-3),Vector3(-7,0,17),Vector3(7,0,17),Vector3(-7,0,-17),Vector3(7,0,-17)]
var glass := QuadMesh.new()
var panes: Array[MeshInstance3D] = []
var screens: Array[MeshInstance3D] = []
var cabinets: Array[MeshInstance3D] = []


func build(arena) -> void:
	glass.size = Vector2(6.23,1.88)
	for x in [-9,9]:
		for z in [-6.5,6.5]:
			_screen(arena,x,z)
	for p: Vector3 in LOW:
		var low: MeshInstance3D = arena.box(p+Vector3.UP*0.8,Vector3(2.5,1.6,1.3),arena.mats.dark,true)
		low.name = "Cabinet%d"%cabinets.size()
		low.mesh = preload("res://assets/works/drawers.res")
		low.material_override = arena.workshop.cast
		if p.z<0.0:
			low.rotation.y = PI
		cabinets.append(low)


func _screen(arena, x: float, z: float) -> void:
	var wall: MeshInstance3D = arena.box(Vector3(x,2.2,z),Vector3(7.2,4.4,0.8),arena.mats.stone,true)
	wall.name = "Observation%d"%screens.size()
	wall.mesh = preload("res://assets/works/screen.res")
	wall.material_override = arena.workshop.cast
	screens.append(wall)
	for side in [-1,1]:
		# The pair of piers is part of the one visual mesh, with separate
		# solid end stops that still block movement and sight.
		arena.box(Vector3(side*3.6,0.15,0),Vector3(0.65,4.7,1.2),arena.mats.dark,true,wall).hide()
		var pane := MeshInstance3D.new()
		pane.mesh = glass
		pane.name = "Glass%d"%panes.size()
		wall.add_child(pane)
		pane.position = Vector3(0,0.288,0.314*side)
		if side<0:
			pane.rotation.y = PI
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var frost := ShaderMaterial.new()
		frost.shader = preload("res://assets/materials/wired.gdshader")
		frost.set_shader_parameter("mark",float(panes.size()))
		frost.set_shader_parameter("presence",0.0)
		frost.set_shader_parameter("aperture",0.0)
		frost.set_shader_parameter("phase",0.0)
		frost.set_shader_parameter("dirt",arena.mats.iron.ao_texture)
		frost.set_shader_parameter("relief",arena.mats.stone.normal_texture)
		pane.material_override = frost
		panes.append(pane)
