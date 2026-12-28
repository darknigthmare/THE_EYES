extends "res://scripts/hall_works.gd"
## Each leaf has a real underside. First open the new passage, then let
## unoccupied panels descend. A body can delay closure indefinitely.
const Cycle = preload("res://scripts/index_cycle.gd")
const PIER = preload("res://assets/works/index_pier.res")
const PORT = preload("res://assets/works/index_port.res")
const LEAF = preload("res://assets/works/index_leaf.res")
const PRESS = preload("res://assets/works/index_stamp.res")
const LIFT := 2.98
const HALF_WIDTH := 1.66
const THICK := .42
const CLEARANCE := 2.06
const ZONES := ["RECORDS","TRANSIT","AUDIT"]
var leaves: Array[Node3D] = []
var notices: Array[Label3D] = []
var forecasts: Array[Label3D] = []
var pins: Array[MeshInstance3D] = []
var lanes: Array[MeshInstance3D] = []
var blocked := PackedByteArray()
var stopped := PackedByteArray()
var bench: MeshInstance3D
var plate: Label3D
var grid: AStarGrid2D
var last_row := -1


func configure() -> void:
	var piers := Fittings.new()
	var portals := Fittings.new()
	var track := Fittings.new()
	var iron := Fittings.new()
	for row in 3:
		var z := 7.-row*7.
		for x: float in [-3.,3.]:
			var at := Vector3(x,0,z)
			piers.pieces.append(Transform3D(Basis.IDENTITY,at))
			solid(root,at+Vector3.UP*1.65,Vector3(2.4,3.3,3.35))
			hall.cover.append(Rect2(x-1.2,z-1.675,2.4,3.35))
			var label := stamp(root,"",at+Vector3(0,1.993,1.786),.124)
			label.line_spacing = 6.
			forecasts.append(label)
			for j in 3:
				var x_pin := .42*(j-1)
				track.block(at+Vector3(x_pin,1.59,1.792),Vector3(.269,.114,.044))
				var pin := arena.box(at+Vector3(x_pin,1.59,1.82),Vector3(.226,.082,.021),arena.mats.iron,false,root)
				pin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				pins.append(pin)
			iron.block(at+Vector3(0,1.93,1.73),Vector3(2.17,1.04,.086))
			for edge in [-.5,.5]:
				track.block(at+Vector3(0,1.93+edge,1.78),Vector3(2.17,.029,.024))
		for lane in 3:
			var at := Vector3(6.*(lane-1),0,z)
			portals.pieces.append(Transform3D(Basis.IDENTITY,at))
			var leaf := mount(LEAF,"Shutter%d%d"%[row,lane],at)
			leaf.position.y = 0. if row==0 and not rules.cycle.admits(lane) else LIFT
			solid(leaf,Vector3.UP*1.45,Vector3(HALF_WIDTH*2,2.9,THICK))
			leaves.append(leaf)
			for side: int in [1,-1]:
				var sign_text := stamp(root,"",at+Vector3(0,3.21,.457*side),.172)
				sign_text.rotation.y = 0. if side==1 else PI
				notices.append(sign_text)
				track.block(at+Vector3(0,.021,.34*side),Vector3(3.38,.025,.054))
				iron.block(at+Vector3(1.48*side,5.25,.408),Vector3(.1,2.6,.121))
			# One pair of grouted grooves catches the advance signal.
			var border := arena.box(at+Vector3(0,.033,.67),Vector3(3.15,.016,.111),arena.mats.iron,false,root)
			border.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lanes.append(border)
		iron.block(Vector3(0,4.823,z+.419),Vector3(16,.12,.258))
		# The lamps are bound to physical bays. The power system is free
		# to dim them. Admission is also engraved in both directions.
		arena.light(Vector3(0,3.64,z+2.17),Color("ffdaa6"),1.9,8.6,root)
	piers.mount(arena,root,"IndexPiers",arena.workshop.cast,true,PIER)
	portals.mount(arena,root,"IndexPorts",arena.workshop.cast,true,PORT)
	track.mount(arena,root,"FloorGrooves",arena.mats.brass)
	iron.mount(arena,root,"WinchRails",arena.mats.iron,true)
	bench = mount(PRESS,"Press",Vector3.ZERO)
	plate = stamp(bench,"",Vector3(0,1.54,.169),.093)
	blocked.resize(9)
	stopped.resize(9)
	for i in 9:
		_record(i)


func replaces(kind: String) -> bool:
	return kind in ["gate","lever","line"] and rules.stage<3


func _footprint(i: int) -> Rect2:
	var point := leaves[i].position
	return Rect2(point.x-HALF_WIDTH,point.z-THICK*.5,HALF_WIDTH*2,THICK)


func _block(i: int) -> void:
	if grid==null:
		return
	var at: Vector3 = leaves[i].global_position
	for dx in [-1,0,1]:
		var cell := Vector2i(roundi(at.x)+dx,roundi(at.z))
		if grid.is_in_boundsv(cell):
			grid.set_point_solid(cell,blocked[i]!=0)


func link_grid(value: AStarGrid2D) -> void:
	grid = value
	for i in 9:
		_block(i)


func _record(i: int) -> void:
	var closed := int(leaves[i].position.y<CLEARANCE)
	if blocked[i]==closed:
		return
	blocked[i] = closed
	if closed:
		hall.cover.append(_footprint(i))
	else:
		hall.cover.erase(_footprint(i))
	_block(i)
	if grid!=null:
		for data in game.bots:
			data.repath = 0.


func _under(body: Node3D, point: Vector3) -> bool:
	var place: Vector3 = hall.to_local(body.global_position)
	return absf(place.z-point.z)<1.07 and absf(place.x-point.x)<HALF_WIDTH+.57 and place.y>-.6 and place.y<4.


func _occupied(point: Vector3) -> bool:
	for body: EyesSurvivor in game.actors:
		if not body.eliminated and _under(body,point):
			return true
	for item: Dictionary in game.shadows:
		if is_instance_valid(item.node) and _under(item.node,point):
			return true
	return false


func _move(i: int, rise: bool, delta: float) -> void:
	var leaf := leaves[i]
	var y := leaf.position.y
	var target := LIFT if rise else 0.
	if is_equal_approx(y,target):
		if rise:
			stopped[i] = 0
		return
	# Reopen on occupancy. Never sweep a rigid body through a player.
	if not rise and _occupied(leaf.position):
		target = LIFT
		stopped[i] = 1
	else:
		stopped[i] = 0
	leaf.position.y = move_toward(y,target,delta*LIFT/Cycle.TRAVEL)
	if y>0. and leaf.position.y==0. and not arena.reduced_motion:
		arena.spray(leaf.global_position+Vector3(0,.12,.24),Color("a98b69"),.29,true)
	_record(i)


func sync(delta: float) -> void:
	var stage := rules.stage
	var cycle: Cycle = rules.cycle
	var working := stage<3
	var close_to_shift := working and not rules._passed and cycle.left<=Cycle.NOTICE
	var transferred := last_row!=stage
	if transferred:
		last_row = stage
		bench.visible = working
		if working:
			bench.position = rules.stations()[3].position
			plate.text = "INDEX   %d"%(stage+1)
		for pin in pins:
			pin.material_override = arena.mats.iron
		for j in 6:
			var row := j/2
			forecasts[j].text = ZONES[row]+"\n"+("FILED" if row<stage else "STAND BY")
	for i in 9:
		var row := i/3
		var lane := i%3
		var active := row==stage
		var open := active and cycle.admits(lane)
		var lifting := close_to_shift and cycle.left<=Cycle.TRAVEL and cycle.admits(lane,true)
		_move(i,not active or open or lifting,delta)
		if not active and not transferred:
			continue
		var legend: String = ZONES[row]+"   /   "+("FILED" if row<stage else "WAIT")
		var finish: Material = arena.mats.iron
		var shade := PAPER
		if active:
			legend = rules.LANES[lane]+"   /   "
			if open:
				legend += "OPEN" if not rules._passed else "HELD"
				finish = arena.mats.cyan
				shade = READY
			elif close_to_shift and cycle.admits(lane,true):
				legend += "NEXT"
				finish = arena.mats.amber
			else:
				legend += "STOP" if stopped[i] else "CLOSED"
				shade = STOP
		for side in 2:
			var sign_text := notices[2*i+side]
			if sign_text.text!=legend:
				sign_text.text = legend
				sign_text.modulate = shade
		lanes[i].material_override = finish
	if not working:
		return
	var display: String = "OPEN   "+Cycle.LEGENDS[cycle.plan]
	if rules._passed:
		display = ZONES[stage]+"\nINDEX   "+rules.LANES[rules._pick(1)]
	else:
		display += "\nNEXT   "+Cycle.LEGENDS[cycle.next()]
	for side in 2:
		var sign_text := forecasts[2*stage+side]
		if display!=sign_text.text:
			sign_text.text = display
			for i in 3:
				var chosen := rules._pick(1)==i if rules._passed else cycle.admits(i,true)
				var pin := pins[6*stage+3*side+i]
				pin.material_override = (arena.mats.cyan if rules._passed else arena.mats.amber) if chosen else arena.mats.iron
		sign_text.modulate = READY if rules._passed else (STOP if close_to_shift else PAPER)
