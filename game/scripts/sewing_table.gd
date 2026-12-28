extends "res://scripts/hall_works.gd"
## The volunteer is a physical ally, not a second order system. The squad
## allocates real rescue tasks first. A mechanical carriage takes the loose end.
const Line = preload("res://scripts/tow_line.gd")
const BED = preload("res://assets/works/tow_bed.res")
const LOOM = preload("res://assets/works/tow_loom.res")
const SLED = preload("res://assets/works/tow_carriage.res")
const BOBBIN = preload("res://assets/works/tow_bobbin.res")
const REED = preload("res://assets/works/tow_reed.res")
const PIECES := 16
var trays := preload("res://scripts/loom_trays.gd").new()
var driver: EyesSurvivor
var volunteer: EyesSurvivor
var waiting := 0.
var lead: MultiMeshInstance3D
var carriage: MeshInstance3D
var spool: MeshInstance3D
var reed: MeshInstance3D
var guide: MeshInstance3D
var pins: Array[MeshInstance3D] = []
var notices: Array[Label3D] = []
var hands: Array[MeshInstance3D] = []
var beds: Array[MeshInstance3D] = []
var lane := 0
var last_point := Vector3.ZERO
var roll := 0.


func lay_deck() -> bool:
	trays.build(hall)
	return true


func replaces(_kind: String) -> bool:
	return true


func hint(index: int) -> String:
	if not rules._active:
		if waiting>0.:
			return "%s coming   /   E at TOW for sled"%volunteer.display_name
		if index==0 and game.squad_world!=null:
			return "[ E ]  Tow sled    /    [ R ]  Call partner"
		return ""
	if rules.tow.fall==Line.Fall.HELPER:
		return "Hold position" if rules.tow.lifting else "[ R ]  Wind your partner out"
	if rules.tow.fall==Line.Fall.DRIVER:
		return "Walk up either slope   /   Partner on winch"
	if index==1:
		return "[ E ]   Secure both ends" if rules.tow.ready() else "Wait here for the other end"
	if rules.tow.paired:
		return "%s   /   [ R ]   Switch to sled"%volunteer.display_name
	if not rules.tow.wound:
		return "[ R ]   Wind in the sled once"
	return "Guide the sled to SECURE"


func _eligible(actor: EyesSurvivor) -> bool:
	var squad: EyesSquadWorld = game.squad_world
	return squad!=null and is_instance_valid(actor) and actor.is_bot and actor.active and squad.eligible(actor) and (
		not squad.assignments.values().has(actor.get_instance_id()))


func alternate(actor: EyesSurvivor, index: int) -> bool:
	if rules._active:
		if rules.tow.fall!=Line.Fall.CLEAR:
			if rules.tow.fall==Line.Fall.HELPER and rules.tow.draw_up():
				rules.cue.emit("haulback",rules.tow.point)
				rules.feedback = "Keep the belt still until your partner clears the tray."
				return true
			return false
		if rules.tow.paired:
			_disconnect()
			return true
		if rules.tow.winch():
			rules.cue.emit("haulback",rules.tow.point)
			rules.feedback = "Reeling in. Give the sled time to catch up."
			return true
		return false
	if game.squad_world==null or index!=0 or actor!=game.player:
		return false
	if waiting>0.:
		_disconnect()
		return true
	var best := INF
	var at: Vector3 = hall.to_global(rules.tow.near)
	for data in game.bots:
		var mate: EyesSurvivor = data.actor
		if _eligible(mate):
			var distance := mate.global_position.distance_squared_to(at)
			if distance<best:
				best = distance
				volunteer = mate
	if volunteer==null:
		rules.feedback = "No free partner. E to tow the sled."
		return true
	driver = actor
	waiting = Line.SEEK
	rules.feedback = "%s coming to TOW. Stay at the anchor."%volunteer.display_name
	rules.cue.emit("towpin",rules.tow.near)
	return true


func _disconnect() -> void:
	if is_instance_valid(volunteer):
		volunteer.tow_drag = 1.
	if rules.tow.paired:
		rules.feedback = "Partner released. The sled has your other end."
		rules.cue.emit("towpin",rules.tow.point)
		rules.tow.paired = false
		rules.tow.clear_tray()
		rules.tow.meter = 0.
		rules.tow.drag = 1.
	elif waiting>0. and not rules._active:
		rules.feedback = "Partner call ended. E at TOW for the sled."
	volunteer = null
	waiting = 0.


func _valid() -> bool:
	return _eligible(volunteer) and driver==game.player and game.inspection.operator==driver and not driver.downed and not driver.eliminated


func assist(data: Dictionary, delta: float) -> bool:
	var mate: EyesSurvivor = data.actor
	if mate!=volunteer or not _valid() or rules.completed:
		return false
	var line := rules.tow
	var target: Vector3 = hall.to_global(line.near)
	var work := "approach"
	if line.paired:
		if line.fall!=Line.Fall.CLEAR:
			mate.bot_sprint = false
			mate.bot_crouch = false
			mate.move_target = mate.global_position
			if line.fall==Line.Fall.HELPER and line.lifting:
				# Use the nearest ramp and physically walk back onto the deck.
				mate.move_target.z = hall.global_position.z+line.middle().z+(
					2.03 if hall.to_local(mate.global_position).z>=line.middle().z else -2.03)
			return true
		work = "tether"
		var pos: Vector3 = hall.to_local(driver.global_position).slide(Vector3.UP)
		# Aim for the outside of the same approach on a trapped table.
		var dir := (line.far-line.near).normalized()
		target = driver.global_position-dir*1.04
		if pos.distance_to(line.far)<1.9:
			target = hall.to_global(line.far+Vector3.BACK*.51)
			if hall.passage!=null:
				target.x += signf(line.far.x)*1.13
	elif waiting<=0.:
		return false
	if data.task!=work:
		data.task = work
		data.repath = 0.
	var gap := mate.global_position.distance_to(target)
	if gap>.48:
		game.squad_world._move(data,target,delta,gap>3.1)
	else:
		mate.move_target = mate.global_position
		mate.bot_sprint = false
	mate.bot_crouch = line.paired and line.until>0. and absf(hall.to_local(mate.global_position).z-line.middle().z)<1.65
	return true


func _offer(actor: EyesSurvivor, delta: float) -> void:
	if not _valid() or hall._nearest(actor)!=0 or waiting<=delta or rules._active:
		_disconnect()
		return
	waiting -= delta
	if hall._nearest(volunteer)!=0 or not game.has_sight(actor.target_point(),volunteer.target_point()):
		return
	waiting = 0.
	rules.interact(0)
	rules.tow.paired = true
	rules.feedback = "%s takes the other end."%volunteer.display_name


func sample(actor: EyesSurvivor, delta: float) -> void:
	if waiting>0.:
		_offer(actor,delta)
	if not rules._active:
		return
	driver = actor
	var line := rules.tow
	if line.paired:
		if not _valid():
			_disconnect()
		else:
			line.point = hall.to_local(volunteer.global_position).slide(Vector3.UP)
	var fallen: bool = hall.to_local(actor.global_position).y<Line.BELOW
	var trapped: bool = line.paired and hall.to_local(volunteer.global_position).y<Line.BELOW
	if (fallen and not line.paired) or (fallen and trapped):
		rules.release_tow(Line.Code.EDGE)
		return
	if line.paired:
		if fallen:
			line.catch(Line.Fall.DRIVER)
			if line.draw_up():
				rules.cue.emit("haulback",line.point)
		elif trapped:
			line.catch(Line.Fall.HELPER)
		elif line.lifting and line.lift_left<=0.:
			line.clear_tray()
	# Sample the actual sag, including low partitions below the actors' eyes.
	if not line.paired:
		_face(hall.to_local(driver.global_position)-line.point)
	var a := _tail(line.paired)
	var b := _grip()
	var sag := _sag(a,b,a.distance_to(b))
	var last: Vector3 = hall.to_global(a)
	for i in range(1,5):
		var next: Vector3 = hall.to_global(_strand(a,b,sag,i*.25))
		if not game.has_sight(last,next):
			rules.release_tow(Line.Code.RELEASE)
			rules.feedback = "The line met a wall. Return to TOW."
			break
		last = next


func _face(toward: Vector3) -> void:
	if toward.slide(Vector3.UP).length_squared()>.04:
		carriage.rotation.y = atan2(toward.x,toward.z)


func _tail(paired: bool) -> Vector3:
	return hall.to_local(volunteer.target_point()) if paired else carriage.transform*Vector3(0,.648,.517)


func _grip() -> Vector3:
	return hall.to_local(driver.global_position)+Vector3.UP*(.682 if driver.crouching else .978)


func _sag(a: Vector3, b: Vector3, reach: float) -> float:
	var sag := lerpf(.458,.027,smoothstep(.86,Line.TAUT,reach))
	return clampf(minf(b.y,a.y)-.07,0.,sag)


func _strand(a: Vector3, b: Vector3, sag: float, t: float) -> Vector3:
	return a.lerp(b,t)-Vector3.UP*(4.*sag*t*(1.-t))


func resolve(actor: EyesSurvivor) -> void:
	if not rules.burned:
		return
	rules.burned = false
	if game.director.is_practice():
		return
	for body in [actor,volunteer]:
		if is_instance_valid(body) and not body.downed and not body.eliminated and body.health>1.:
			game._hurt(body,minf(Line.BITE,body.health-1.),"Shared strain. Stop earlier or crouch.")


func _clear_pair() -> void:
	if is_instance_valid(driver):
		driver.tow_drag = 1.
	driver = null
	if is_instance_valid(volunteer):
		volunteer.tow_drag = 1.
	volunteer = null
	waiting = 0.


func configure() -> void:
	var m := arena.mats
	for i in 4:
		var frame := mount(BED,"Bed%d"%i,Line.post(i))
		var key := arena.ring(Vector3(0,.068,0),.976,1.003,m.brass,frame)
		beds.append(key)
		var brand := stamp(frame,"0%d"%(i+1),Vector3(0,.082,.496),.145)
		brand.rotation.x = -PI*.5
	var rails := Fittings.new()
	var teeth := Fittings.new()
	var posts := Fittings.new()
	for i in 3:
		var a := Line.post(i)
		var b := Line.post(i+1)
		var mid := (a+b)*.5
		var forward := (a-b).normalized()
		var basis := Basis(Vector3.UP,atan2(forward.x,forward.z))
		var span := a.distance_to(b)
		for edge: int in [-1,1]:
			var shelf := Vector3(8.27*edge,0.,mid.z)
			cabinet(shelf,Vector3(1.05,2.77,1.99))
			var pose := Transform3D(Basis(Vector3.UP,-PI*.5*edge),shelf)
			posts.pieces.append(pose)
			var pin := Node3D.new()
			root.add_child(pin)
			pin.transform = pose
			notices.append(stamp(pin,"",Vector3(-.052,2.55,.29),.12))
			var row := stamp(pin,"PASS    0%d   /   03"%(i+1),Vector3(0,1.089,.768),.096)
			row.visibility_range_end = 12.
			hands.append(arena.box(Vector3(.577,1.998,.316),Vector3(.013,.149,.019),m.red,false,pin))
			pins.append(arena.cylinder(Vector3(-.514,1.698,.022),.041,.372,m.brass,pin))
			var offset := basis.x*edge*.872
			for k in range(1,33):
				var pos := a.lerp(b,(k-.5)/32.)+offset
				if absf(pos.z-mid.z)<1.76 and absf(pos.x-mid.x)>2.17:
					continue
				rails.block(pos+Vector3.UP*.016,Vector3(.049,.026,span/32.),basis)
				if k%2==0:
					teeth.block(pos+Vector3.UP*.029,Vector3(.182,.019,.045),basis)
	posts.mount(arena,root,"Machines",arena.workshop.cast,true,LOOM)
	rails.mount(arena,root,"GuideRails",m.brass)
	teeth.mount(arena,root,"Ruler",m.iron)
	guide = arena.box(Vector3.ZERO,Vector3(15.26,.012,.26),m.amber,false,root)
	reed = mount(REED,"Reed",Vector3.ZERO)
	carriage = mount(SLED,"Runner",Vector3.ZERO)
	spool = mount(BOBBIN,"Axle",Vector3(0,.483,-.014),carriage)
	var links := Fittings.new()
	for i in PIECES:
		links.block(Vector3.ZERO,Vector3.ONE)
	var strand := CylinderMesh.new()
	strand.top_radius = .023
	strand.bottom_radius = .023
	strand.height = 1.
	strand.radial_segments = 8
	strand.rings = 0
	strand.cap_bottom = false
	strand.cap_top = false
	var fibre := ShaderMaterial.new()
	fibre.shader = preload("res://assets/materials/hemp.gdshader")
	fibre.set_shader_parameter("grease",preload("res://assets/materials/oxide_base.png"))
	fibre.set_shader_parameter("height",.387)
	lead = links.mount(arena,root,"Tether",fibre,true,strand)
	last_point = rules.tow.point


func _line(a: Vector3, b: Vector3, sag: float) -> void:
	var last := a
	for i in PIECES:
		var t := float(i+1)/PIECES
		var to := _strand(a,b,sag,t)
		var dy := to-last
		var y := dy.normalized() if dy.length_squared()>.0000001 else Vector3.UP
		var x := y.cross(Vector3.RIGHT if absf(y.x)<.94 else Vector3.BACK).normalized()
		var frame := Basis(x,y*(dy.length()+.008),x.cross(y))
		lead.multimesh.set_instance_transform(i,Transform3D(frame,(last+to)*.5))
		last = to


func _signs(line: Line, side: int) -> void:
	var loading := clampf(maxf(line.reach/Line.LONG,line.meter),0.,1.)
	for i in hands.size():
		var pair := i >> 1
		var active := rules.stage==pair
		var use := active and rules._active
		var pressure := loading if use else 0.
		var turn := lerpf(-1.78,1.78,pressure)
		hands[i].rotation.z = -turn
		hands[i].position = Vector3(.577+.066*sin(turn),1.944+.066*cos(turn),.324)
		if use and not arena.reduced_motion:
			pins[i].position.y = 1.691+sin(roll*1.6)*.118
		else:
			pins[i].position.y = 1.691
		var msg := "LOCKED" if pair<rules.stage else "IDLE"
		if active:
			msg = "TOW" if not use else ("SECURE" if line.ready() else "PULL")
			if line.until>0.:
				msg = "DUCK" if line.until<=Line.SWEEP else "LOW   %.1f"%(line.until-Line.SWEEP)
			elif line.reach>Line.TAUT:
				msg = "STOP   %d%%"%floori(line.meter*100.)
		notices[i].text = msg
		notices[i].modulate = STOP if active and (line.until>0. or loading>.78) else (READY if pair<rules.stage else PAPER)
	for i in beds.size():
		beds[i].material_override = arena.mats.cyan if i<=rules.stage else (
			arena.mats.amber if i==rules.stage+1 else arena.mats.iron)
	guide.visible = line.until>0. and not rules.completed
	reed.visible = guide.visible
	if guide.visible:
		guide.position = Vector3(0,.062,line.middle().z)
		guide.material_override = arena.mats.red if line.until<=Line.SWEEP else arena.mats.amber
		reed.position = line.arm()
		reed.rotation.z = side*.07


func sync(delta: float) -> void:
	trays.advance(hall,delta)
	var line := rules.tow
	if rules.completed or lane!=rules.stage or (not rules._active and waiting<=0.):
		_clear_pair()
		lane = rules.stage
		last_point = rules.sled_position()
	elif waiting>0. and (rules._active or not _valid()):
		_disconnect()
	if rules._active and driver==null:
		driver = game.player if game.director.is_practice() else game.inspection.operator
	if driver!=null:
		driver.tow_drag = line.drag if rules._active else 1.
	var draw_pair := rules._active and line.paired and is_instance_valid(volunteer)
	if draw_pair:
		# Never slow the trailing partner as they try to catch the lead.
		var axis := (line.far-line.near).normalized()
		var leading := (volunteer.global_position-driver.global_position).dot(axis)>0.
		if line.fall!=Line.Fall.CLEAR:
			leading = line.fall==Line.Fall.DRIVER
		volunteer.tow_drag = line.drag if leading else 1.
		if leading:
			driver.tow_drag = 1.
	var point := rules.sled_position()
	var track := point-last_point
	if not arena.reduced_motion and track.length()<.682:
		roll += track.length()/.193
	spool.rotation.x = roll
	last_point = point
	carriage.visible = not rules.completed and not draw_pair
	carriage.position = point+Vector3.UP*.075
	_face(line.far-line.near if not rules._active or driver==null else hall.to_local(driver.global_position)-point)
	lead.visible = rules._active and driver!=null and not rules.completed
	if lead.visible:
		var end := _tail(draw_pair)
		var hand := _grip()
		_line(end,hand,_sag(end,hand,end.distance_to(hand)))
	_signs(line,int(line.side))
