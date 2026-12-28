extends "res://scripts/hall_works.gd"
## Permanent cuts on the plates survive the loss of light or a reflection.
## Only the raised sash changes standing room, sight and the floor plan.
const Glass = preload("res://scripts/glass_record.gd")
const Plate = preload("res://scripts/plate_view.gd")
const Ghost = preload("res://scripts/false_witness.gd")
const ARCH = preload("res://assets/works/glass_arch.res")
const WALL = preload("res://assets/works/glass_wall.res")
const LEAF = preload("res://assets/works/glass_sash.res")
const ARROW = preload("res://assets/works/glass_etch.res")
const SCRATCH = preload("res://assets/works/glass_mark.res")
const ROWS := ["GILT","SILVER","LEAD"]
var books: Glass
var leaves: Array[MeshInstance3D] = []
var notices: Array[Label3D] = []
var plates: Array[Plate.Reflector] = []
var lights: Array[OmniLight3D] = []
var grid: AStarGrid2D
var opened := PackedByteArray([0,0,0])
var reader: EyesSurvivor
var waiting := 0.
var tracing := 0.
var chalk: MeshInstance3D
var phantom: Ghost
var imprint := -1
var drawn := -1


func configure() -> void:
	books = rules.gallery
	chalk = mount(SCRATCH,"Chalk",Vector3.ZERO)
	chalk.rotation.z = .68
	chalk.scale = Vector3(1.34,1.52,1.)
	chalk.hide()
	for row in 3:
		var walls := Fittings.new()
		var arches := Fittings.new()
		var cue := Fittings.new()
		var z := Glass.frame(row,1).z
		for side in [-1,1]:
			var panel := Vector3(3.*side,0,z)
			walls.pieces.append(Transform3D(Basis.IDENTITY,panel))
			cabinet(panel,Vector3(3.075,3.226,.46))
			var light := arena.light(panel+Vector3(0,2.284,.686),Color("ffcc92"),1.58,5.7,root)
			light.add_to_group("Practical")
			lights.append(light)
			# One proof either side of the centre aperture. These are
			# engraved, never sampled out of the dynamic image.
			var at := panel+Vector3(0,1.421,.298)
			cue.block(at,Vector3(1.16,.532,.079))
			stamp(root,"MASTER   /   "+ROWS[row],at+Vector3(0,.149,.064),.073)
			_engrave(root,at+Vector3(0,-.074,.065),books.source[row],true)
		walls.mount(arena,root,"Infill%d"%row,arena.workshop.cast,true,WALL)
		cue.mount(arena,root,"Proofs%d"%row,arena.mats.iron)
		for lane in 3:
			var at := Glass.frame(row,lane)
			var key := "%d%d"%[row,lane]
			arches.pieces.append(Transform3D(Basis.IDENTITY,at))
			for side in [-1,1]:
				cabinet(at+Vector3(1.277*side,0,0),Vector3(.374,2.99,.64))
				var legend := stamp(root,"",at+Vector3(0,3.063,.404*side),.093)
				legend.rotation.y = 0. if side==1 else PI
				notices.append(legend)
			var sash := mount(LEAF,"Sash"+key,at)
			leaves.append(sash)
			solid(sash,Vector3.UP*1.365,Vector3(2.*Glass.HALF,2.73,.27))
			hall.cover.append(_footprint(row,lane))
			var face := Transform3D(Basis.IDENTITY,Vector3(0,1.359,.088))
			plates.append(Plate.plate(sash,"Silver"+key,face,Vector2(1.912,2.497)))
			_engrave(sash,Vector3(0,.463,.166),books.side(row,lane),books.scratched(row,lane))
		arches.mount(arena,root,"Proscenium%d"%row,arena.workshop.cast,true,ARCH)


func _engrave(parent: Node3D, at: Vector3, direction: int, nick: bool) -> void:
	var arrow := mount(ARROW,"Mark",at+Vector3.LEFT*.112,parent)
	arrow.rotation.z = PI if direction==0 else .0
	if nick:
		mount(SCRATCH,"Nick",at+Vector3.RIGHT*.281,parent)


func replaces(kind: String) -> bool:
	return kind=="mirror"


func _footprint(row: int, lane: int) -> Rect2:
	var at := Glass.frame(row,lane)
	return Rect2(at.x-Glass.HALF,at.z-.135,Glass.HALF*2.,.27)


func link_grid(value: AStarGrid2D) -> void:
	super.link_grid(value)
	grid = value
	for row in 3:
		for lane in 3:
			_block(row,lane,opened[row]==0 or books.locked[row]!=lane)


func _block(row: int, lane: int, closed: bool) -> void:
	if grid==null:
		return
	var point := root.to_global(Glass.frame(row,lane))
	# Both cells straddle the pane. Keep the 2.18 m throat centred
	# between the permanent collision proxies of the jambs.
	for z in [floori(point.z),ceili(point.z)]:
		var cell := Vector2i(roundi(point.x),z)
		if grid.is_in_boundsv(cell):
			grid.set_point_solid(cell,closed)


func alternate(actor: EyesSurvivor, index: int) -> bool:
	if not books.pin(index):
		return false
	rules.feedback = "Frame %d marked."%(index+1) if books.chalk>=0 else "Chalk removed."
	reader = null
	tracing = 0.
	if books.chalk>=0 and game.squad_world!=null and actor==game.player:
		reader = partner(hall.points[index].position)
		if reader!=null:
			waiting = 10.
			rules.feedback = "%s will check the scratch on %d."%[reader.display_name,index+1]
	rules.cue.emit("chalk",Glass.frame(rules.stage,index))
	return true


func assist(data: Dictionary, delta: float) -> bool:
	var mate: EyesSurvivor = data.actor
	if rules.completed or mate!=reader or not _eligible(mate) or mate==game.inspection.operator or books.chalk<0:
		return false
	var lane := books.chalk
	if data.task!="tracing":
		data.repath = 0.
		data.task = "tracing"
	var at: Vector3 = hall.to_global(hall.points[lane].position)
	game.squad_world._move(data,at,delta,mate.global_position.distance_to(at)>4.)
	if hall._nearest(mate)!=lane or mate.velocity.length()>.23:
		tracing = 0.
		return true
	mate.bot_crouch = true
	tracing += delta
	if tracing>=.53:
		var report := "a scratch" if books.scratched(books.row,lane) else "smooth glass"
		rules.feedback = "%s  /  Frame %d has %s."%[mate.display_name,lane+1,report]
		rules.cue.emit("groove",Glass.frame(books.row,lane))
		reader = null
		mate.bot_crouch = false
	return true


func sample(actor: EyesSurvivor, delta: float) -> void:
	if reader==null:
		return
	waiting -= delta
	if actor!=game.player or not _eligible(reader) or waiting<=0. or books.chalk<0 or books.locked[books.row]>=0:
		reader = null


func hint(index: int) -> String:
	if rules.completed:
		return ""
	if books.phantom>0. or books.locked[books.row]>=0:
		return books.instruction()
	if index<0:
		return ""
	if books.false_frame==index:
		return "[ E ]   Test the double"
	if rules._selected==index:
		return "%s   /   [ E ]   Lift    [ R ]   Mark"%books.evidence(index)
	var action := "Mark" if game.squad_world==null else "Send reader"
	return "[ E ]   Read frame %d     [ R ]   %s"%[index+1,action]


func _double(delta: float) -> void:
	var lane := books.active()
	var place := books.row*3+lane if lane>=0 else -1
	if place!=imprint:
		if phantom!=null:
			phantom.hide()
			phantom.queue_free()
			phantom = null
		if imprint>=0:
			plates[imprint].coating.set_shader_parameter("distortion",0.)
		imprint = place
		if place>=0:
			var at := leaves[place].global_position+Vector3.BACK*.43
			phantom = Ghost.new()
			root.add_child(phantom)
			var actor: EyesSurvivor = game.player
			if game.inspection!=null and game.inspection.operator!=null:
				actor = game.inspection.operator
			var lifetime := books.phantom if books.phantom>0. else books.delay
			phantom.appear(at,actor.archetype,actor.display_name!=actor.params.name,lifetime+.15,PI)
			if not arena.reduced_motion:
				plates[place].coating.set_shader_parameter("distortion",.017)
	if phantom!=null:
		var advance := .63 if arena.reduced_motion else .43+smoothstep(.0,Glass.RELEASE,phantom.age)*1.56
		phantom.advance(leaves[place].global_position+Vector3.BACK*advance,Vector3.BACK,phantom.age)
		phantom.step(minf(.1,delta),game.player.camera,false,arena.reduced_motion)


func sync(delta: float) -> void:
	for row in 3:
		var lane := books.locked[row]
		if lane>=0:
			var sash := leaves[3*row+lane]
			sash.position.y = books.height(row)
			if opened[row]==0 and sash.position.y>=Glass.CLEARANCE:
				opened[row] = 1
				hall.cover.erase(_footprint(row,lane))
				_block(row,lane,false)
				for data in game.bots:
					data.repath = 0.
	chalk.visible = books.chalk>=0 and not rules.completed
	if chalk.visible:
		var leaf := leaves[3*books.row+books.chalk]
		chalk.position = leaf.position+Vector3(-.698,1.195,.132)
	var changed := drawn!=books.row
	if changed:
		drawn = books.row
		for i in 6:
			lights[i].visible = i/2==drawn
	for i in 9:
		var row := i/3
		var lane := i%3
		if row!=drawn and not changed:
			continue
		var legend := "WAIT"
		var shade := PAPER
		if books.locked[row]==lane:
			legend = "OPEN" if opened[row] else "LIFTING"
			shade = READY
		elif row<drawn or books.locked[row]>=0:
			legend = "SHUT"
		elif row==drawn:
			legend = "FRAME %d"%(lane+1)
			if books.mistake==lane or books.false_frame==lane:
				legend = "KNOCK" if books.active()!=lane else "DOUBLE"
				shade = STOP
			elif books.chalk==lane:
				legend = "MARK %d"%(lane+1)
				shade = READY
			elif rules._selected==lane:
				legend = "READ %d"%(lane+1)
				shade = READY
		for side in 2:
			var notice := notices[2*i+side]
			if notice.text!=legend:
				notice.text = legend
				notice.modulate = shade
	_double(delta)
