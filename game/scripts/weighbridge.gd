extends "res://scripts/hall_works.gd"
## Nine real pits share an instanced iron frame. Each bed, weight, reflected
## weight and lift follows the same clock, including after a handover.
const Span = preload("res://scripts/span_record.gd")
const Plate = preload("res://scripts/plate_view.gd")
enum { BED, HOIST, WEIGHT, DIAL, HANDLE, SUN, STAR, MOON }
const CASTINGS := ["span_bed","span_hoist","plummet","span_dial","span_handle","span_sun","span_star","span_moon"]
const BOB := Vector3(.884,2.992,-.70)
var span: Span
var beds: Array[Node3D] = []
var tokens: Array[MeshInstance3D] = []
var notices: Array[Label3D] = []
var rings: Array[MeshInstance3D] = []
var weights: Array[MeshInstance3D] = []
var cables: Array[MeshInstance3D] = []
var veins: MultiMeshInstance3D
var fissure_count := 0
var rusty: StandardMaterial3D
var winch: MeshInstance3D
var lever: MeshInstance3D
var lamp: OmniLight3D
var low := -1
var scout: EyesSurvivor
var waiting := 0.
var tracing := 0.
var clock := 0.


func configure() -> void:
	span = rules.span
	var braces := Fittings.new()
	var brass := Fittings.new()
	var cable := CylinderMesh.new()
	cable.top_radius = .014
	cable.bottom_radius = .014
	cable.radial_segments = 7
	cable.height = 1.
	for key in 9:
		var at := Span.centre(key)
		var label := "%d%d"%[1+floori(key/3.),key%3+1]
		braces.block(at,Vector3.ONE)
		for edge: int in [-1,1]:
			var foot := at+Vector3(edge*2.045,0,-.7)
			cabinet(foot,Vector3(.171,3.16,.19))
			brass.block(at+Vector3(edge*1.877,-1.34,-1.508),Vector3(.062,2.63,.068))
			for j in 9:
				brass.block(at+Vector3(edge*1.522,-.27*j-.14,-1.549),Vector3(.432,.038,.045))
		var bed := Node3D.new()
		bed.name = "Bed"+label
		bed.position = at
		root.add_child(bed)
		beds.append(bed)
		solid(bed,Vector3.DOWN*.16,Vector3(Span.HALF.x*2.,.32,Span.HALF.y*2.))
		mount(models[BED],"Frame",Vector3.ZERO,bed)
		Plate.plate(bed,"Silver"+label,Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3.UP*.027),Vector2(2.4,1.88))
		tokens.append(mount(models[SUN+span.marks[key]],"Mark"+label,Vector3.UP*.081,bed))
		var ring := arena.ring(Vector3.UP*.092,.69,.723,arena.mats.brass,bed)
		rings.append(ring)
		notices.append(stamp(root,"",at+Vector3(0,2.876,-.448),.151))
		for reflected in 2:
			var bob := mount(models[WEIGHT],("Echo" if reflected else "Plumb")+label,at+BOB)
			bob.layers = 1<<((Plate.DOUBLE if reflected else Plate.MIRROR)-1)
			if reflected:
				bob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var line := MeshInstance3D.new()
			line.mesh = cable
			line.position = at+BOB
			line.material_override = arena.mats.iron
			line.layers = bob.layers
			line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(line)
			weights.append(bob)
			cables.append(line)
	braces.mount(arena,root,"NineHoists",arena.workshop.cast,true,models[HOIST])
	brass.mount(arena,root,"VerticalTracks",arena.mats.brass)
	var cracks := Fittings.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 604
	# Fine, uneven branches catch the oblique lamp. Separate splinters
	# emerge at different radii so a crack grows out of the bearing.
	var angles := PackedFloat32Array()
	var tips := PackedVector3Array()
	rusty = arena.material(Color("98513a"),.43,.69,.072)
	for j in 8:
		var theta := j*TAU/8.+rng.randf_range(-.24,.24)
		angles.append(theta)
		tips.append(Vector3(.666*cos(theta),.044,.666*sin(theta)))
	for i in 10:
		for j in 8:
			var start := tips[j]
			if absf(start.x)>1.16 or absf(start.z)>.898:
				continue
			var angle := angles[j]+rng.randf_range(-.76,.76)
			var line := Vector3(cos(angle),0,sin(angle))*rng.randf_range(.047,.105)
			var width := rng.randf_range(.004,.012)
			cracks.block(start+line*.5,Vector3(line.length()+.01,width*.63,width),Basis(Vector3.UP,-angle))
			tips[j] = start+line
			if rng.randf()<.52:
				angle += rng.randf_range(.55,1.21)
				line = Vector3(.057*cos(angle),0,.057*sin(angle))
				cracks.block(start+line*.5,Vector3(.059,.003,.004),Basis(Vector3.UP,-angle))
	fissure_count = cracks.pieces.size()
	veins = cracks.mount(arena,root,"Split",arena.material(Color("bfc8bc"),.22,.51,.18))
	winch = mount(models[DIAL],"Recovery",Vector3.ZERO)
	lever = mount(models[HANDLE],"Crank",Vector3.BACK*.23,winch)
	for i in 3:
		var a := i*TAU/3.
		stamp(winch,Rules.RUNES[i],Vector3(.464*sin(a),.404*cos(a),.237),.059)
	lamp = arena.light(Vector3.ZERO,Color("efb782"),1.4,3.6,root)
	lamp.shadow_enabled = false


func lay_deck() -> bool:
	var edge: float = hall.floor_span*.5
	var south := 16.
	for row in 3:
		var z := Span.centre(3*row).z
		var north := z+Span.HALF.y
		_slab(-edge,edge,north,south)
		south = z-Span.HALF.y
		var west := -edge
		for i in 3:
			var x := Span.centre(3*row+i).x
			_slab(west,x-Span.HALF.x,south,north)
			west = x+Span.HALF.x
		_slab(west,edge,south,north)
	_slab(-edge,edge,-16.,south)
	return true


func _slab(west: float, east: float, north: float, south: float) -> void:
	var slab := arena.box(Vector3((west+east)*.5,-1.62,(north+south)*.5),Vector3(east-west,3.24,south-north),hall.finish,true,root)
	EyesArena.Radiance.fixed(slab)


func replaces(kind: String) -> bool:
	return kind=="plate"


func occupancy() -> int:
	var bits := 0
	for actor: EyesSurvivor in game.actors:
		if actor.active and not actor.eliminated:
			var pos: Vector3 = hall.to_local(actor.global_position)
			for key in range((span.row+1)*3,9):
				if Span.contains(key,pos,.42):
					bits |= 1<<key
	span.occupied = bits
	return bits


func sample(_actor: EyesSurvivor, _delta: float) -> void:
	if span.swapping>=0:
		occupancy()


func hint(index: int) -> String:
	if span.fallen>=0:
		if span.rising>0.:
			return "Winch engaged"
		return "[ R ]  Turn dial     [ E ]  Raise" if index==0 and span.at_shelf else "Stand by the winch"
	if index<0:
		return ""
	if hall.points[index].danger:
		return "HOLLOW    /    Move off"
	if hall.points[index].lit:
		return "SOLID    /    Hold still"
	return "[ E ]  Probe    [ R ]  %s"%("Unmark" if span.chalk==index else ("Mark" if game.squad_world==null else "Send scout"))


func alternate(actor: EyesSurvivor, index: int) -> bool:
	if index<0:
		return false
	if span.fallen>=0:
		return rules.turn_winch()
	span.chalk = -1 if span.chalk==index else index
	scout = null
	tracing = 0.
	rules.feedback = "Route marked." if span.chalk>=0 else "Route cleared."
	if span.chalk>=0 and game.squad_world!=null and actor==game.player and not span.known(3*span.row+index):
		scout = partner(hall.points[index].position)
		if scout!=null:
			waiting = 12.
			rules.feedback = "%s will test that tile."%scout.display_name
	rules.cue.emit("chalk",hall.points[index].position)
	return true


func assist(data: Dictionary, delta: float) -> bool:
	var mate: EyesSurvivor = data.actor
	if mate!=scout or not _eligible(mate) or mate==game.inspection.operator or span.chalk<0 or span.fallen>=0 or rules.completed:
		return false
	var at: Vector3 = hall.to_global(hall.points[span.chalk].position)
	if data.task!="probing":
		data.repath = 0.
		data.task = "probing"
	game.squad_world._move(data,at,delta,mate.global_position.distance_to(at)>4.)
	if hall._nearest(mate)!=span.chalk or mate.velocity.length()>.23:
		tracing = 0.
		return true
	tracing += delta
	mate.bot_crouch = true
	if tracing>.48:
		rules.interact(span.chalk)
		rules.feedback = "%s  /  %s"%[mate.display_name,rules.feedback]
		scout = null
	return true



func _load_hoist(key: int, level: float) -> void:
	var bed := beds[key]
	if bed.position.y<level:
		for actor: EyesSurvivor in game.actors:
			var local: Vector3 = hall.to_local(actor.global_position)
			if not actor.eliminated and local.y<level+.025 and Span.contains(key,local,.08):
				actor.global_position.y = root.global_position.y+level+.002
				actor.velocity.y = maxf(0.,actor.velocity.y)
	bed.position.y = level


func _lift() -> void:
	if low>=0 and span.fallen!=low:
		_load_hoist(low,0.)
	low = span.fallen
	winch.visible = low>=0
	lamp.visible = low>=0
	if low<0:
		return
	var at := Span.centre(low)
	winch.position = at+Vector3(0,-1.42,-1.396)
	lever.rotation.z = -TAU*span.wheel/3.-span.rising*TAU/Span.RISE
	lamp.position = at+Vector3(.28,-.43,.49)
	_load_hoist(low,span.level())


func _weight(key: int) -> void:
	var delayed := not span.correct(key) and key!=span.glare
	var period := fposmod(clock+key*.471,3.98)
	for reflected in 2:
		var i := 2*key+reflected
		var lag := Span.LAG if delayed and reflected!=0 else .0
		var idle := .0 if arena.reduced_motion else .29*smoothstep(.35,1.34,period-lag)*(1.-smoothstep(1.34,2.1,period-lag))
		var t := span.drops[key]-lag
		var stroke := smoothstep(-.012,.253,t)*(1.-smoothstep(.31,.746,t))
		var y := lerpf(2.08-idle,.089 if not arena.reduced_motion else 1.8,stroke)
		weights[i].position.y = y
		cables[i].position.y = (BOB.y+y+.523)*.5
		cables[i].scale.y = BOB.y-y-.523


func _read(key: int) -> void:
	var symbol: String = Rules.RUNES[span.marks[key]]
	var colour := PAPER
	var mat: Material = arena.mats.brass
	var label := symbol
	var tile := span.state(key)
	var moving := key==span.swapping or key==span.offset
	var active := key>=span.row*3 and key<(span.row+1)*3
	var token := tokens[key]
	var bob := span.marks[key]
	if token.mesh!=models[SUN+bob]:
		token.mesh = models[SUN+bob]
	token.position = Vector3.UP*.081
	if moving:
		label = "SWITCH"
		colour = STOP
		mat = arena.mats.amber
		if span.wait<Span.SWAP and not arena.reduced_motion:
			var to := span.offset if key==span.swapping else span.swapping
			var fraction := smoothstep(0.,Span.SWAP,Span.SWAP-span.wait)
			token.position.x = (Span.centre(to).x-Span.centre(key).x)*fraction
			token.position.z = sin(PI*fraction)*(.93 if key==span.swapping else -.93)
			token.position.y += sin(PI*fraction)*.162
	elif tile==Span.State.LOCKED:
		if span.recorded[floori(key/3.)]==key%3:
			label = "LOCKED"
			mat = arena.mats.cyan
			colour = READY
	elif tile==Span.State.WARNING or tile==Span.State.COLLAPSED or (span.known(key) and not span.correct(key)):
		label = "CRACK" if tile==Span.State.WARNING else "HOLLOW"
		colour = STOP
		mat = rusty
	elif tile==Span.State.CERTIFIED:
		label = "SOLID"
		mat = arena.mats.cyan
		colour = READY
	elif active and span.chalk==key%3:
		label = "* "+symbol+" *"
		mat = arena.mats.amber
	if notices[key].text!=label:
		notices[key].text = label
		notices[key].modulate = colour
	if rings[key].material_override!=mat:
		rings[key].material_override = mat
	rings[key].visible = active or moving or mat==arena.mats.cyan
	var distortion := .0
	if tile==Span.State.WARNING and not arena.reduced_motion:
		distortion = .038*smoothstep(0.,Span.HOLD,rules._hold)
	beds[key].rotation.z = distortion


func sync(delta: float) -> void:
	if scout!=null:
		waiting -= delta
		if span.chalk<0 or span.fallen>=0 or waiting<=0. or not _eligible(scout):
			scout = null
	clock += delta
	_lift()
	veins.visible = span.warning>=0
	if veins.visible:
		veins.multimesh.visible_instance_count = fissure_count if arena.reduced_motion else clampi(ceili(fissure_count*rules._hold/Span.HOLD),2,fissure_count)
	for key in 9:
		_read(key)
		_weight(key)
	if veins.visible:
		veins.transform = beds[span.warning].transform
