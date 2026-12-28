extends RefCounted
## Physical readback for the three independently lowered transport boxes.
## Marking, turning a knife and casting a shadow never resolve a cut.

const BADGES := [preload("res://assets/works/badge0.res"),preload("res://assets/works/badge1.res"),
	preload("res://assets/works/badge2.res"),preload("res://assets/works/badge3.res")]
const HIGH := 3.64
const LOW := 2.49
const FALL := .71
const PULLEY := 6.154
const EDGE := 1.132
const RECOIL := .76

var boxes: Array[MeshInstance3D] = []
var falls: Array[MeshInstance3D] = []
var lettering := []
var jaws: Array[MeshInstance3D] = []
var marked: Array[MeshInstance3D] = []
var shutter: MeshInstance3D
var obscurer: Label3D
var rear: Label3D
var legends: Array[Label3D] = []
var ropes := ShaderMaterial.new()
var release := [0.,0.,0.]
var snap := [0.,0.,0.,0.]
var last_text := ""
var last_status := ""
var last_stage := -1
var last_chalk := -2
var moving := true
var torque := [0.,0.,0.,0.]


func _wire(arena: EyesArena, parent: Node3D, oiled: bool) -> MeshInstance3D:
	var finish := ropes
	if oiled:
		finish = ropes.duplicate()
		finish.set_shader_parameter("oiled",true)
		finish.set_shader_parameter("height",1.)
	return arena.cylinder(Vector3.ZERO,.036,1.,finish,parent)


func _length(wire: MeshInstance3D, from: float) -> void:
	wire.position.y = (from+PULLEY)*.5
	wire.scale.y = PULLEY-from


func build(props) -> void:
	ropes.shader = preload("res://assets/materials/hemp.gdshader")
	ropes.set_shader_parameter("grease",preload("res://assets/materials/oxide_base.png"))
	var anchor: Node3D = props._root(props.STRINGS_DESK,"TransportService")
	var arena: EyesArena = props.arena
	var works = arena.workshop
	works.mount(anchor,preload("res://assets/works/gantry.res"),"Gantry")
	var desk: MeshInstance3D = works.mount(anchor,preload("res://assets/works/evidence.res"),"Evidence",Vector3.UP*1.425)
	for i in 2:
		var angle := PI*i
		legends.append(works.legend(desk,Vector3(0,.82,.191),"",.092,angle))
		var note: Label3D = works.legend(desk,Vector3(0,.531,.195),"",.116,angle)
		if i==0:
			props.strings_board = note
		else:
			rear = note
		var order := "LEFT   1   2         RIGHT   3   4" if i==0 else "4   3   RIGHT         2   1   LEFT"
		works.legend(desk,Vector3(0,.204,.194),order+"\nCURVED   Circle · Crescent     ANGULAR   Triangle · Diamond",.081,angle)
		var reading: OmniLight3D = arena.light(Vector3(0,1.09,(1-2*i)*.67),Color("ffdda5"),1.18,2.4,desk)
		reading.omni_attenuation = .71
	shutter = works.mount(desk,preload("res://assets/works/obscurer.res"),"Shutter",Vector3(0,.542,.267))
	obscurer = works.legend(shutter,Vector3(0,0,.066),"",.101)
	shutter.hide()
	for i in 3:
		var x := 2.53*(i-1)
		var cage: MeshInstance3D = works.mount(anchor,preload("res://assets/works/transfer.res"),"Box%d"%(i+1),Vector3(x,HIGH,-1.048))
		boxes.append(cage)
		works.legend(cage,Vector3(0,.37,.669),"0%d"%(i+1),.213)
		var cable := _wire(arena,anchor,true)
		cable.position = Vector3(x,0,-1.048)
		_length(cable,HIGH+2.17)
		falls.append(cable)
		var bulb := arena.light(Vector3(0,1.607,.35),Color("ffc892"),1.032,2.73,cage)
		bulb.omni_attenuation = .63
		var jewel := arena.sphere(Vector3(.794,.965,.719),.052,arena.mats.iron,cage)
		jewel.scale.z = .56
		(jewel.mesh as SphereMesh).radial_segments = 12
		(jewel.mesh as SphereMesh).rings = 6
		props.catches.append(jewel)
	for i in 4:
		var control: Node3D = props._root(props.ROPE_POSITIONS[i],"Knife%d"%(i+1))
		works.mount(control,preload("res://assets/works/cutter.res"),"Shear")
		var rope := _wire(arena,control,false)
		_length(rope,EDGE)
		props.ropes.append(rope)
		var tag: MeshInstance3D = works.mount(control,BADGES[0],"Badge",Vector3(0,1.661,0))
		props.rope_tags.append(tag)
		var words := []
		for side in 2:
			var angle := PI*side
			var legend: Label3D = works.legend(tag,Vector3(0,-.213,.085),"",.087,angle)
			words.append(legend)
			works.legend(control,Vector3(0,.604,.351),"ROPE   0%d"%(i+1),.069,angle)
			works.legend(control,Vector3(0,.461,.351),"LEFT" if i<2 else "RIGHT",.113,angle)
			var blade: MeshInstance3D = works.mount(control,preload("res://assets/works/jaw.res"),"Jaw%d"%side,Vector3(0,EDGE,.014*(1-2*side)))
			blade.rotation.y = angle
			jaws.append(blade)
		lettering.append(words)
		var card := arena.box(Vector3(0,2.152,0),Vector3(.581,.211,.106),arena.mats.iron,false,control)
		for side in 2:
			works.legend(card,Vector3(0,0,.058),"MARKED",.103,PI*side)
		marked.append(card)
		var task := arena.light(Vector3(.39,1.829,.658),Color("ded1ba"),.69,2.19,control)
		task.omni_attenuation = .68
	_index(props)


func _index(props) -> void:
	var layout: Array = props.state.strings_layout
	for i in 4:
		var type: int = layout[i]
		var plate: MeshInstance3D = props.rope_tags[i]
		plate.mesh = BADGES[type]
		for face: Label3D in lettering[i]:
			face.text = props.TAG_NAMES[type]
	props.last_rope_layout.assign(layout)


func _evidence(props, state: ThirdTrials) -> void:
	var text := state.strings_clue()
	var status := "SAFETY   /   %d OF 3 LOWERED"%state.strings_stage
	if state.descent_left>0.:
		status += "      %02d s"%ceili(state.descent_left)
	if state.shake_warning>0.:
		status = "STAND CLEAR    /    JOLT IN %.1f s"%state.shake_warning
	elif state.strings_cooldown>0.:
		status = "CATCH ENGAGED    /    %.1f s"%state.strings_cooldown
	if last_text!=text:
		last_text = text
		props.strings_board.text = text
		rear.text = text
	if last_status!=status:
		last_status = status
		for legend in legends:
			legend.text = status
	shutter.visible = state.clue_cover>0.
	if shutter.visible:
		obscurer.text = "READ OTHER SIDE     /     %d s"%ceili(state.clue_cover)


func strike(index: int) -> void:
	if index>=0 and index<4:
		snap[index] = RECOIL
		moving = true


func read(props, delta: float) -> void:
	var state: ThirdTrials = props.state
	var still: bool = props.arena.reduced_motion
	var dt := maxf(delta,0.)
	_evidence(props,state)
	if props.last_rope_layout!=state.strings_layout:
		_index(props)
	var shake := 0. if still else state.swing/ThirdTrials.SHAKE_TIME
	if state.chalk!=last_chalk:
		last_chalk = state.chalk
		for i in 4:
			marked[i].visible = last_chalk==i
	var active := shake>0. or not state.strings_holds.is_empty()
	if not (active or moving) and last_stage==state.strings_stage:
		return
	last_stage = state.strings_stage
	moving = active
	for i in 3:
		var lowered := i<state.strings_stage
		var progress := 1. if still else minf(1.,release[i]+dt/FALL)
		release[i] = progress if lowered else 0.
		var drop := float(release[i])
		moving = moving or (lowered and drop<1.)
		var cage := boxes[i]
		var offset := 0. if still else sin(PI*drop)*sin(2.*PI*drop)*.012
		cage.position.y = lerpf(HIGH,LOW,smoothstep(.04,.94,drop))
		cage.rotation.z = offset+shake*sin(shake*19.+i*.65)*.031
		_length(falls[i],cage.position.y+2.17)
		props.catches[i].material_override = props.arena.mats.cyan if lowered else props.arena.mats.iron
	torque.fill(0.)
	for entry: Dictionary in state.strings_holds.values():
		var rope: int = entry.index
		torque[rope] = maxf(torque[rope],entry.progress/ThirdTrials.STRINGS_HOLD_SECONDS)
	for i in 4:
		snap[i] = 0. if still else maxf(0.,snap[i]-dt)
		moving = moving or snap[i]>0.
		var recoil: float = snap[i]/RECOIL
		var pull := maxf(torque[i],smoothstep(.59,.91,recoil))
		for k in 2:
			jaws[2*i+k].position.x = lerpf(.134,-.008,pull)*(1-2*k)
		var loose := sin(PI*recoil)*(.31+.09*recoil)
		_length(props.ropes[i],EDGE+loose)
		props.rope_tags[i].rotation.z = (-.056*recoil+.032*shake)*sin(23.*recoil+shake*18.)
