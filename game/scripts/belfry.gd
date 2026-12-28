extends RefCounted
## Bronze profiles, eccentric suspension, articulated felt pads and the
## double-sided demonstration rack. All motion is a read of admitted events.

const CASTINGS := [preload("res://assets/works/bell0.res"),preload("res://assets/works/bell1.res"),
	preload("res://assets/works/bell2.res"),preload("res://assets/works/bell3.res")]
const KEYS := [preload("res://assets/works/key0.res"),preload("res://assets/works/key1.res"),
	preload("res://assets/works/key2.res"),preload("res://assets/works/key3.res")]
const AXLE := 3.42
const DROP := [1.518,1.634,1.274,1.591]
const RADIUS := [.535,.376,.524,.591]
const PACE := [6.8,8.6,7.8,5.6]
const DRY := 2.8
const WET := .59

var trucks: Array[Node3D] = []
var strikers: Array[Node3D] = []
var legends: Array[Label3D] = []
var stops: Array[MeshInstance3D] = []
var rear: Label3D
var keys: Array[MeshInstance3D] = []
var pilots: Array[MeshInstance3D] = []
var distance := [0.,0.,0.,0.]
var soft := [false,false,false,false]
var last_header := ""
var last_phrase := -1
var last_note := -1
var last_preview := -2
var last_damper := -2
var last_mark := -2
var last_locked := false
var last_auto := false


func _jewel(arena: EyesArena, parent: Node3D, at: Vector3) -> MeshInstance3D:
	var jewel := arena.sphere(at,.045,arena.mats.iron,parent)
	jewel.scale.z = .61
	(jewel.mesh as SphereMesh).radial_segments = 12
	(jewel.mesh as SphereMesh).rings = 6
	return jewel


func build(props) -> void:
	var arena: EyesArena = props.arena
	var shop = arena.workshop
	var desk: Node3D = props._root(props.CHIMES_DESK,"Carillon")
	shop.mount(desk,preload("res://assets/works/score.res"),"Switchboard",Vector3.UP*1.425)
	for side in 2:
		var angle := PI*side
		var sign_z := 1-2*side
		var header: Label3D = shop.legend(desk,Vector3(0,2.363,.279),"",.083,angle)
		if side==0:
			props.chimes_board = header
		else:
			rear = header
		# Each side is read left to right, regardless of which way the
		# player approached the score. One set of IDs drives both faces.
		for i in 4:
			var x := (i-1.5)*.443
			var key: MeshInstance3D = shop.mount(desk,KEYS[0],"Stop%d"%(side*4+i),Vector3(x*sign_z,2.014,.329*sign_z))
			key.rotation.y = angle
			keys.append(key)
			pilots.append(_jewel(arena,desk,Vector3(x*sign_z,1.716,.322*sign_z)))
		var glow := arena.light(Vector3(0,2.485,sign_z*.923),Color("ffdcad"),1.234,2.41,desk)
		glow.omni_attenuation = .63
	for i in 4:
		var at: Vector3 = props.BELL_POSITIONS[i]
		var rail: Node3D = props._root(at,"Rail%d"%(i+1))
		var track: Node3D = shop.mount(rail,preload("res://assets/works/runner.res"),"Track")
		if at.x<0.:
			track.rotation.y = PI
		var truck: Node3D = props._root(at,"Bell%d"%(i+1))
		trucks.append(truck)
		shop.mount(truck,preload("res://assets/works/truck.res"),"Carriage")
		var pivot: MeshInstance3D = shop.mount(truck,CASTINGS[i],"Casting",Vector3.UP*AXLE)
		props.bell_pivots.append(pivot)
		var pin: MeshInstance3D = shop.mount(pivot,preload("res://assets/works/tongue.res"),"Tongue",Vector3.DOWN*.361)
		pin.scale.y = (DROP[i]-.447)/.98
		strikers.append(pin)
		for side in 2:
			var angle := PI*side
			var z := 1-2*side
			var brace := angle-.76
			var pad: MeshInstance3D = shop.mount(truck,preload("res://assets/works/cheek.res"),
				"Felt%d"%side,Vector3(0,AXLE-DROP[i]-.59,.57).rotated(Vector3.UP,brace))
			pad.rotation.y = brace
			pad.rotation.x = _cheek(i,0.)
			props.bell_shutters.append(pad)
			var rod := arena.cylinder(Vector3(0,pad.position.y-.092,.445).rotated(Vector3.UP,brace),.035,.371,arena.mats.iron,truck)
			rod.rotation = Vector3(.94,brace,0.)
			shop.legend(truck,Vector3(0,1.182,.341),str(i+1),.341,angle)
			shop.legend(truck,Vector3(0,.92,.341),props.BELL_NAMES[i],.115,angle)
			legends.append(shop.legend(truck,Vector3(0,.656,.351),"",.077,angle))
			stops.append(_jewel(arena,truck,Vector3(.68*z,3.407,.126*z)))
		var worklight := arena.light(Vector3(.34,2.464,1.34),Color("edc292"),1.395,3.76,truck)
		worklight.omni_attenuation = .91
	read(props,0.)


func _cheek(i: int, force: float) -> float:
	return asin((RADIUS[i]+.101-.57)/.694)+.336*(1.-force)


func _stroke(props, i: int, delta: float) -> void:
	var duration := WET if soft[i] else DRY
	var left := maxf(0.,props.bell_swing[i]-delta/duration)
	props.bell_swing[i] = left
	var t := (1.-left)*duration
	var omega: float = PACE[i]
	var amplitude := left*left*(.19 if soft[i] else 1.)
	if props.arena.reduced_motion:
		amplitude *= .21
	var swing := sin(omega*t)*amplitude
	props.bell_pivots[i].rotation.z = swing*(.148 if i==1 else .098)
	# The tongue strikes at t=0, bounces and trails the crown. Limit its
	# travel to the actual gap between its ball and the inside of this lip.
	var gap: float = RADIUS[i]-.065-.139
	var reach := atan2(gap,DROP[i]-.449)
	strikers[i].rotation.z = reach*cos(t*omega*1.71)*amplitude


func _board(props) -> void:
	var state: ThirdTrials = props.state
	var b := state.bells
	var header := "TWO PHRASES BANKED"
	if state.chimes_phrase<2:
		header = "PHRASE  %d   /   %d OF 4"%[state.chimes_phrase+1,state.chimes_index]
		if b.muted>0.:
			header += "   /   SILENT"
		elif b.automatic:
			header += "   /   AUTO"
		elif b.remaining>0.:
			header += "   /   %d s"%ceili(b.remaining)
		if b.locked():
			header = "BRAKE   /   %.1f s"%b.rest if b.rest>0. else "CLEAR RAIL  %d"%(b.mark+1)
	if last_header!=header:
		last_header = header
		props.chimes_board.text = header
		rear.text = header
	if last_phrase==state.chimes_phrase and last_note==state.chimes_index and last_preview==b.preview:
		return
	for i in 8:
		var slot := i%4
		var angle := 1 if i<4 else -1
		if last_phrase!=state.chimes_phrase:
			var id: int = state.chimes_sequences[mini(1,state.chimes_phrase)][slot]
			keys[i].visible = id>=0
			if id>=0:
				keys[i].mesh = KEYS[id]
		var selected := b.preview==slot
		var banked := state.chimes_phrase>=2 or slot<state.chimes_index
		var finish = props.arena.mats
		pilots[i].material_override = finish.amber if selected else (finish.cyan if banked else finish.iron)
		keys[i].position.z = angle*(.397 if selected else .329)
	last_phrase = state.chimes_phrase
	last_note = state.chimes_index
	last_preview = b.preview


func read(props, delta: float) -> void:
	_board(props)
	var state: ThirdTrials = props.state
	var b := state.bells
	var lock := b.locked()
	var changed := last_damper!=state.damper or last_mark!=b.mark or last_locked!=lock or last_auto!=b.automatic
	for i in 4:
		if i==b.mark and trucks[i].position!=b.position(i):
			trucks[i].position = b.position(i)
		if props.bell_swing[i]>0.:
			_stroke(props,i,delta)
		var target := 1. if i==state.damper else 0.
		if target!=distance[i]:
			distance[i] = move_toward(distance[i],target,delta*5.7)
			for side in 2:
				props.bell_shutters[2*i+side].rotation.x = _cheek(i,distance[i])
		if not changed:
			continue
		var pending := b.mark==i and (state.chimes_phrase==0 or lock)
		var tag := "FELT" if state.damper==i else ("AUTO" if b.automatic else "OPEN")
		if pending:
			tag = "STEP BACK" if lock else "SHIFT NEXT"
		for side in 2:
			legends[i*2+side].text = tag
			stops[i*2+side].material_override = props.arena.mats.amber if pending else props.arena.mats.iron
	last_damper = state.damper
	last_mark = b.mark
	last_locked = lock
	last_auto = b.automatic
