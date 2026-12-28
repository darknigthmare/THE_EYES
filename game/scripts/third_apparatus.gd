class_name EyesThirdApparatus
extends Node3D
## Readable physical apparatus for the Third Observance prototype subsets.
## Meshes display domain state; they never award objective progress.

const BASE_REFUGE: Vector3 = Vector3(-17, 0, -13)
const CELL_POSITIONS: Array[Vector3] = [Vector3(-22, 0, -17), Vector3(-21, 0, 4), Vector3(-14, 0, 14)]
const LAMP_POSITIONS: Array[Vector3] = [Vector3(-23, 0, -10), Vector3(-23, 0, 2), Vector3(-21, 0, 12)]
const STRINGS_DESK: Vector3 = Vector3(17, 0, -13)
const ROPE_POSITIONS: Array[Vector3] = [Vector3(13.5, 0, -10), Vector3(15.8, 0, -9), Vector3(18.2, 0, -9), Vector3(20.5, 0, -10)]
const CHIMES_DESK: Vector3 = Vector3(0, 0, 14)
const BELL_POSITIONS = ThirdTrials.Bells.ORIGINS
const TAG_NAMES: Array[String] = ["CIRCLE", "CRESCENT", "TRIANGLE", "DIAMOND"]
const BELL_NAMES = ThirdTrials.Bells.NAMES

const PARTS = ["hurricane","cell_dock","lamp_post","lantern","boundary"]
var models: Dictionary[String,ArrayMesh] = {}
var arena: EyesArena
var state
var selection
var cell_nodes: Array[Node3D] = []
var lamp_cores: Array[MeshInstance3D] = []
var lamp_rings: Array[MultiMeshInstance3D] = []
var lamp_lights: Array[OmniLight3D] = []
var lamp_labels: Array[Label3D] = []
var legends: Array = []
var levels := [-1.,-1.,-1.]
var lamp_levels := [-1.,-1.,-1.]
var light_board: Label3D
var strings_board: Label3D
var ropes: Array[MeshInstance3D] = []
var rope_tags: Array[Node3D] = []
const Rigging = preload("res://scripts/rigging.gd")
var rigging = Rigging.new()
var last_rope_layout: Array[int] = []
var catches: Array[MeshInstance3D] = []
var chimes_board: Label3D
var bell_pivots: Array[Node3D] = []
var bell_shutters: Array[Node3D] = []
const Belfry = preload("res://scripts/belfry.gd")
var belfry := Belfry.new()
var bell_swing: Array[float] = [0.0, 0.0, 0.0, 0.0]
var carry_nodes: Dictionary = {}


func configure(p_arena: EyesArena, p_selection, supply) -> void:
	arena = p_arena
	selection = p_selection
	state = p_selection.third
	name = "ThirdObservanceApparatus"
	if selection.trial_for_slot("silent") == "light":
		models = supply.collect(PARTS)
		_build_light()
	if selection.trial_for_slot("echoes") == "strings":
		rigging.models = supply.collect(Rigging.PARTS)
		rigging.build(self)
	if selection.trial_for_slot("relay") == "chimes":
		belfry.models = supply.collect(Belfry.PARTS)
		belfry.build(self)


func _root(point: Vector3, label_name: String = "") -> Node3D:
	var node: Node3D = Node3D.new()
	node.position = point
	if not label_name.is_empty():
		node.name = label_name
	add_child(node)
	return node


func _chimney(parent: Node3D, portable: bool) -> MeshInstance3D:
	var height := .36 if portable else .695
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://assets/materials/hurricane.gdshader")
	glass.set_shader_parameter("patina",preload("res://assets/materials/oxide_base.png"))
	glass.set_shader_parameter("relief",preload("res://assets/materials/oxide_normal.png"))
	glass.set_shader_parameter("height",height)
	glass.set_shader_parameter("portable",portable)
	var part := arena.cylinder(Vector3.ZERO if portable else Vector3.UP*1.117,.174 if portable else .343,height,glass,parent)
	(part.mesh as CylinderMesh).radial_segments = 48
	part.name = "Chimney"
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


func _lantern(parent: Node3D, index: int, height: float) -> Node3D:
	var lantern := Node3D.new()
	lantern.name = "CellLantern"
	lantern.position.y = height
	parent.add_child(lantern)
	arena.workshop.mount(lantern,models.hurricane,"Burner")
	var globe := _chimney(lantern,true)
	globe.material_override.set_shader_parameter("charge",1.)
	var identity: Label3D = arena.workshop.legend(lantern,Vector3(0,-.224,.242),str(index+1),.115)
	identity.name = "CellIdentity"
	var bulb := arena.light(Vector3.UP*.13,Color("ffb16b"),.87,2.41,lantern)
	bulb.name = "Flame"
	bulb.omni_attenuation = .75
	return lantern


func _markers() -> MultiMesh:
	var model := BoxMesh.new()
	model.size = Vector3(.054,.012,.102)
	var marks := MultiMesh.new()
	marks.mesh = model
	marks.transform_format = MultiMesh.TRANSFORM_3D
	marks.instance_count = 12
	for i in 12:
		var basis := Basis(Vector3.UP,i*TAU/12.)
		marks.set_instance_transform(i,Transform3D(basis,basis*Vector3(0,.048,2.861)))
	return marks


func _build_light() -> void:
	var works = arena.workshop
	var band := _markers()
	for index: int in range(-1,3):
		var home := index==-1
		if not home:
			var shelf := _root(CELL_POSITIONS[index],"PowerCell%d"%(index+1))
			works.mount(shelf,models.cell_dock,"Dock")
			for side in 4:
				works.legend(shelf,Vector3(0,.516,.378),"CELL\n0%d"%(index+1),.115,side*PI/2.)
			cell_nodes.append(_lantern(shelf,index,1.252))
		var lamp := _root(BASE_REFUGE if home else LAMP_POSITIONS[index],"PermanentRefuge" if home else "RefugeLamp%d"%(index+1))
		if not home:
			works.mount(lamp,models.lamp_post,"Post")
		var case: MeshInstance3D = works.mount(lamp,models.lantern,"Refuge",Vector3.UP*1.425)
		var core := _chimney(case,false)
		var labels: Array[Label3D] = []
		for side in 4:
			labels.append(works.legend(case,Vector3(0,.274,.524),"RECHARGE\nSAFE LIGHT" if home else "",.078 if home else .072,side*PI/2.))
		works.mount(lamp,models.boundary,"Threshold").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pins := MultiMeshInstance3D.new()
		pins.multimesh = band
		pins.material_override = arena.mats.cyan
		pins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.add_child(pins)
		var light := arena.light(Vector3.UP*2.489,Color("c0dfc1"),2.04,5.7,lamp)
		light.name = "Beacon"
		light.omni_attenuation = .9
		if home:
			light_board = labels[0]
			continue
		lamp_cores.append(core)
		lamp_rings.append(pins)
		lamp_lights.append(light)
		lamp_labels.append(labels[0])
		legends.append(labels)
	_show_light()


func _show_light() -> void:
	for i in 3:
		var cell := cell_nodes[i]
		var owner = state.light_cells.find_key(i)
		cell.visible = state.cell_available(i)
		var fill: float = state.charge_for(owner)/ThirdTrials.LIGHT_CAPACITY if owner!=null else 1.
		if levels[i]!=fill:
			levels[i] = fill
			cell.get_node("Chimney").material_override.set_shader_parameter("charge",fill)
		var lit: bool = state.light_lit[i]
		var fraction := 0.
		if owner!=null and state.light_holds.has(owner):
			fraction = float(state.light_holds[owner].progress)/ThirdTrials.LIGHT_HOLD_SECONDS
		var reading := 1. if lit else fraction
		if lamp_levels[i]==reading:
			continue
		lamp_levels[i] = reading
		lamp_cores[i].material_override.set_shader_parameter("charge",reading)
		lamp_lights[i].light_energy = 2.04 if lit else (.16+.69*reading)
		lamp_rings[i].visible = lit
		var status := "LIT / REFILL" if lit else ("NEEDS CELL %d"%(i+1) if fraction==0. else "ALIGN   %d%%"%floori(fraction*100.))
		for word: Label3D in legends[i]:
			word.text = "REFUGE   %d\n%s"%[i+1,status]
			word.modulate = Color("c2edd4") if lit else Color("f0dfc0")


func strike(index: int, felt := false) -> void:
	if index >= 0 and index < 4:
		bell_swing[index] = 1.0
		belfry.soft[index] = felt


func show_carry(actor: EyesSurvivor, cell: int) -> void:
	var id: int = actor.get_instance_id()
	if cell < 0:
		if carry_nodes.has(id):
			carry_nodes[id].hide()
		return
	if not carry_nodes.has(id):
		var node: Node3D = _root(Vector3.ZERO, "CarriedLight%d" % id)
		_lantern(node, cell, 0.0)
		node.scale = Vector3.ONE * 0.6
		carry_nodes[id] = node
	var visual: Node3D = carry_nodes[id]
	var identity: Label3D = visual.get_node("CellLantern/CellIdentity")
	var number: String = str(cell + 1)
	if identity.text != number:
		identity.text = number
	var globe: MeshInstance3D = visual.get_node("CellLantern/Chimney")
	globe.material_override = cell_nodes[cell].get_node("Chimney").material_override
	var power := smoothstep(.0,.046,state.charge_for(id)/ThirdTrials.LIGHT_CAPACITY)
	visual.get_node("CellLantern/Flame").light_energy = .84*power
	visual.show()
	visual.global_position = actor.global_position + actor.global_basis * Vector3(0.48, 0.85, -0.4)
	visual.rotation.y = actor.rotation.y


func refresh(delta: float) -> void:
	if light_board != null:
		_show_light()
	if strings_board != null:
		rigging.read(self,delta)
	if chimes_board != null:
		belfry.read(self,delta)
