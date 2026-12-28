extends RefCounted
## Two chapter rings share the same order. The face, ratio tickets, floor
## indicators and test readout all use the discrete gear train.

const H := 3.686
const BEARING := 1.601
const MOTION := .34
const ARMS := [preload("res://assets/works/hand0.res"),preload("res://assets/works/hand1.res"),preload("res://assets/works/hand2.res")]
const TRACK := [preload("res://assets/works/cursor0.res"),preload("res://assets/works/cursor1.res"),preload("res://assets/works/cursor2.res")]
const ENAMEL := [Color("f1ddb0"),Color("ffd177"),Color("89b5af")]
const Gears = preload("res://scripts/gear_train.gd")
var reverse: Array[Node3D] = []
var indicators: Array[MeshInstance3D] = []
var levers: Array[MeshInstance3D] = []
var idlers: Array[MeshInstance3D] = []
var stops: Array[MeshInstance3D] = []
var ratio: Array[Label3D] = []
var plates: Array[Label3D] = []
var ratios: Array[Label3D] = []
var rear: Label3D
var obscurer: MeshInstance3D
var throw := [0.,0.,0.]
var spin := [0.,0.,0.]
var goal := [0.,0.,0.]
var slots := [-1,-1,-1]
var first := true
var last_version := -1
var last_warn := -1
var last_seal := false
var previous := ""


func build(props) -> void:
	var arena: EyesArena = props.arena
	var shop = arena.workshop
	var station: Node3D = props._root_at(props.CLOCK_CENTER)
	station.name = "Regulator"
	shop.mount(station,preload("res://assets/works/regulator.res"),"Case")
	shop.mount(station,preload("res://assets/works/chapter.res"),"Track").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in 2:
		var angle := side*PI
		var point := Vector3(0,H,.19).rotated(Vector3.UP,angle)
		var dial: MeshInstance3D = shop.mount(station,preload("res://assets/works/clock_dial.res"),"Dial%d"%side,point)
		dial.rotation.y = angle
		for i in 3:
			var hand: MeshInstance3D = shop.mount(dial,ARMS[i],"Hand%d"%i,Vector3(0,0,.187+i*.102))
			if side==0:
				props.clock_hands.append(hand)
			else:
				reverse.append(hand)
			var x := (i-1)*.753
			plates.append(shop.legend(station,Vector3(x+.032,2.044,.355),"",.111,angle))
			ratios.append(shop.legend(station,Vector3(x,1.784,.335),"",.084,angle))
		var status: Label3D = shop.legend(station,Vector3(0,1.528,.378),"",.083,angle)
		if side==0:
			props.clock_readout = status
		else:
			rear = status
		var lamp := arena.light(Vector3(.29,3.54,1.846).rotated(Vector3.UP,angle),Color("ebccab"),1.41,4.1,station)
		lamp.omni_attenuation = .71
	obscurer = shop.mount(station,preload("res://assets/works/ratio_shutter.res"),"Cover",Vector3(0,1.784,.371))
	for i in 3:
		var lever: Node3D = props._root_at(props.CLOCK_LEVERS[i])
		lever.name = "Winder"+Gears.LETTER[i]
		indicators.append(shop.mount(station,TRACK[i],"Pointer"+Gears.LETTER[i]))
		shop.mount(lever,preload("res://assets/works/pillar.res"),"Body")
		levers.append(shop.mount(lever,preload("res://assets/works/winder.res"),"Crank",Vector3.UP*BEARING))
		for side in 2:
			var angle := side*PI
			var axis := Vector3(.116,.89,.356).rotated(Vector3.UP,angle)
			var idle: MeshInstance3D = shop.mount(lever,preload("res://assets/works/idler.res"),"Gear%d"%side,axis)
			idle.rotation.y = angle
			idlers.append(idle)
			ratio.append(shop.legend(lever,Vector3(0,1.284,.327),"",.086,angle))
			shop.legend(lever,Vector3(-.257,1.068,.321),Gears.LETTER[i],.147,angle).modulate = ENAMEL[i]
			var bulb := arena.sphere(Vector3(-.257,.894,.325).rotated(Vector3.UP,angle),.047,arena.mats.iron,lever)
			bulb.scale.z = .56
			(bulb.mesh as SphereMesh).radial_segments = 12
			(bulb.mesh as SphereMesh).rings = 6
			stops.append(bulb)
		var shine := arena.light(Vector3(.34,1.94,.97),Color("ecb478"),.87,2.67,lever)
		shine.omni_attenuation = .74
	read(props,0.)


func pull(i: int, direction: int) -> void:
	# Positive control pulls the lever toward the front of the bench.
	throw[i] = direction*MOTION


func _wind(props, delta: float, i: int) -> void:
	var rest: bool = props.arena.reduced_motion or first
	var hand: Node3D = props.clock_hands[i]
	if throw[i]!=0.:
		var side := signf(throw[i])
		var t := move_toward(float(throw[i]),0.,delta)
		throw[i] = t
		levers[i].rotation.x = 0. if rest else sin(PI*absf(t)/MOTION)*side*.672
	var index: int = props.state.clock_hands[i]
	if slots[i]!=index:
		goal[i] = -index*TAU/6.
		if slots[i]>=0:
			spin[i] += angle_difference(hand.rotation.z,goal[i])*(-1.5)
		else:
			spin[i] = goal[i]*(-1.5)
		slots[i] = index
	var gear: MeshInstance3D = idlers[i*2]
	if not first and is_zero_approx(angle_difference(hand.rotation.z,goal[i])) and is_zero_approx(angle_difference(gear.rotation.z,spin[i])):
		return
	var diff := angle_difference(hand.rotation.z,goal[i])
	hand.rotation.z = goal[i] if rest else hand.rotation.z+clampf(diff,-delta*9.18,delta*9.18)
	indicators[i].rotation.y = hand.rotation.z
	reverse[i].rotation.z = hand.rotation.z
	var tooth := angle_difference(gear.rotation.z,spin[i])
	gear.rotation.z = spin[i] if rest else gear.rotation.z+clampf(tooth,-delta*13.77,delta*13.77)
	# Opposite ends of the same horizontal shaft.
	idlers[i*2+1].rotation.z = -gear.rotation.z


func read(props, delta: float) -> void:
	var rules: TrialSet = props.state
	var g := rules.gears
	var sealed: bool = rules.completed.relay
	var refresh := last_version!=g.version or last_warn!=g.warned or sealed!=last_seal
	if obscurer.visible!=g.covered:
		obscurer.visible = g.covered
	var header := "STOPPED   /   SOUTH PLATES ISOLATED" if sealed else g.status()
	if g.example>=0:
		header = rules.clock_example()
	elif g.left>0.:
		header += "    /    %d s"%ceili(g.left)
	if previous!=header:
		previous = header
		props.clock_readout.text = header
		rear.text = header
	for i in 3:
		_wind(props,delta,i)
		if not refresh:
			continue
		var selected := g.pin==i
		var aligned := rules.clock_hands[i]==rules.clock_target[i]
		var text := "%s   %d  →  %d"%[Gears.LETTER[i],rules.clock_hands[i],rules.clock_target[i]]
		var calculation := g.label(i)
		var label := "HELD" if selected else ("REVERSED" if g.reversed_lever==i else calculation)
		if g.warned==i:
			label = "REVERSING"
		for side in 2:
			var plate := plates[i+3*side]
			plate.text = text
			plate.modulate = Color("a4dfbf") if aligned else ENAMEL[i]
			ratios[i+3*side].text = calculation
			ratio[i*2+side].text = label
			var mats = props.arena.mats
			stops[i*2+side].material_override = mats.amber if g.warned==i or g.reversed_lever==i else (mats.cyan if selected or sealed else mats.iron)
	last_version = g.version
	last_warn = g.warned
	last_seal = sealed
	first = false
