extends RefCounted
## Existing cover footprints carry the castings, ray blockers and occluders.
## Scene dressing never moves a collision plane.

const LOW := [Vector3(-18,0,-3),Vector3(18,0,-3),Vector3(-7,0,17),Vector3(7,0,17),Vector3(-7,0,-17),Vector3(7,0,-17)]
var tower: MeshInstance3D
var cards := {}
var moving := {}
var glass := QuadMesh.new()
var panes: Array[MeshInstance3D] = []
var screens: Array[MeshInstance3D] = []
var cabinets: Array[MeshInstance3D] = []


func build(arena) -> void:
	_tower(arena)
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
	_core(wall,Vector3(7.10,4.32,0.37))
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


func _core(body: MeshInstance3D, size: Vector3) -> void:
	# Leave recessed panes and sliding cards outside the occlusion volume.
	var blocker := body.find_children("*","OccluderInstance3D",false,false)[0] as OccluderInstance3D
	(blocker.occluder as BoxOccluder3D).size = size


func _tower(arena) -> void:
	tower = arena.box(Vector3.UP*3.3,Vector3(5.3,6.6,5.3),arena.mats.stone,true)
	tower.name = "Ledger"
	tower.mesh = preload("res://assets/works/ledger.res")
	tower.material_override = arena.workshop.cast
	_core(tower,Vector3(4.62,6.27,4.62))
	arena.observance_mark = arena.inscription("THE FIRST\nOBSERVANCE",Vector3(0,4.234,2.724),Color("c9be9e"),42)
	arena.observance_mark.font = preload("res://assets/fonts/ObservanceSerif.ttf")
	arena.observance_mark.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	arena.observance_mark.pixel_size = 0.008
	arena.observance_mark.outline_size = 0
	# All four faces of a seal are driven by one draw call and one transform.
	for index in 3:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = preload("res://assets/works/shutter_card.res")
		batch.instance_count = 4
		for side in 4:
			var turn := Basis(Vector3.UP,side*PI/2.0)
			var slot := Vector3((index-1)*1.043,2.524,2.528)
			batch.set_instance_transform(side,Transform3D(turn,turn*slot))
		var key: String = arena.STATIONS.keys()[index]
		var flags: MultiMeshInstance3D = arena._place_batch(arena,"Ledger_"+key,Vector3.ZERO,batch,arena.workshop.cast)
		flags.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cards[key] = flags


func set_seal(key: String, banked: bool, instant: bool) -> void:
	var flag: MultiMeshInstance3D = cards[key]
	if not banked or instant:
		moving.erase(key)
		flag.position.y = 0.0
		flag.visible = not banked
	elif flag.visible and not moving.has(key):
		moving[key] = 0.0


func step(delta: float, steady: bool) -> void:
	if moving.is_empty():
		return
	for key in moving.keys():
		var age: float = moving[key]+delta
		if steady or age>=0.76:
			set_seal(key,true,true)
		else:
			moving[key] = age
			cards[key].position.y = smoothstep(0.0,0.76,age)*1.53
