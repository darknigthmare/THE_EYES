extends Node3D
## The hall uses local trial coordinates. Actors, navigation and physics rays
## use world coordinates in a room separate from the observatory.
const Assembly = preload("res://scripts/hall_works.gd")
const ASSEMBLIES := {"labyrinth":preload("res://scripts/index_gates.gd")}
var works: Assembly
const Fittings = preload("res://scripts/fittings.gd")
const Rules = preload("res://scripts/annex_trials.gd")
const Passage = preload("res://scripts/realm_passage.gd")
var passage: Passage
const REACH := 1.9
const STEP_HEIGHT := 0.075

var game
var arena: EyesArena
var rules: Rules
var points: Array[Dictionary] = []
var fixtures: Array[Dictionary] = []
var rails: Array[MeshInstance3D] = []
var previous_stage := 0
var previous_errors := 0
var previous_feedback := ""
var last_kinds: Array[String] = []
var drive: MeshInstance3D
var sled: Node3D
var layout: Node3D
var cover: Array[Rect2] = []
var banks: Array[MeshInstance3D] = []


func configure(controller) -> void:
	game = controller
	arena = game.arena
	position = EyesSoundscape.HALL_CENTER
	_shell()
	start_layout()


func start_layout() -> void:
	if layout != null:
		rules.cue.disconnect(_cue)
		remove_child(layout)
		layout.queue_free()
		drive = null
		sled = null
		banks.clear()
		previous_stage = 0
		previous_errors = 0
		previous_feedback = ""
	rules = game.director.annex
	rules.cue.connect(_cue)
	layout = Node3D.new()
	add_child(layout)
	cover.clear()
	if passage != null:
		cover.append_array(passage.obstacles)
	works = null
	_build_layout(arena.mats)
	if ASSEMBLIES.has(rules.trial_id):
		works = ASSEMBLIES[rules.trial_id].new(self)
		works.configure()
	var contacts := preload("res://scripts/contact_shade.gd").new()
	for area in cover:
		if area.size.y<.5:
			continue
		if passage==null or absf(area.get_center().x)<Passage.Plan.WIDTH[passage.id]:
			if passage==null or not passage.gates.values().any(func(gate): return gate.footprint==area):
				contacts.footprint(area)
	contacts.build(layout,arena)
	_refresh()


func _shell() -> void:
	var m := arena.mats
	var span := 23.0
	var tint := Color("b1bdb5")
	if Passage.Plan.NAMES.has(game.contract):
		passage = Passage.new()
		add_child(passage)
		passage.build(self,game.contract)
		span = 2.0*(passage.width+1)
		tint = Color(Passage.Plan.TINT[game.contract])
	var floor_span: float = span if passage == null else 2.0*Passage.Plan.WIDTH[passage.id]
	var finish: Material = m.floor if passage == null else passage.flooring
	arena.box(Vector3(0,-0.5,0),Vector3(floor_span,1,32),finish,true,self)
	arena.box(Vector3(0,7,0),Vector3(span,0.4,32),m.dark,false,self)
	for signum: int in [-1,1]:
		if passage == null:
			arena.box(Vector3(11.45*signum,3.5,0),Vector3(0.9,7,32),m.stone,true,self)
		var wall := arena.box(Vector3(0,3.5,15.95*signum),Vector3(span,7,0.9),m.dark,true,self)
		if passage!=null:
			wall.material_override = passage.finish
		var uprights := Fittings.new()
		for z in range(-12,13,6):
			if passage != null and abs(z) == 6:
				continue
			uprights.block(Vector3(signum*10.91,3.4,z),Vector3(0.16,6.8,0.52))
		uprights.mount(arena,self,"WestPosts" if signum<0 else "EastPosts",m.iron,true)
		arena.box(Vector3(signum*9.7,0.012,0),Vector3(0.08,0.022,31),m.brass,false,self)
	var steel := Fittings.new()
	var bulbs := preload("res://scripts/diffusers.gd").new()
	for z in [-11,-4,4,11]:
		steel.block(Vector3(0,6.4,z),Vector3(22,0.48,0.58))
		var source: Light3D
		if z==4:
			# One shadow map aimed down the aisle. The beam clears both
			# side walls at floor level and cannot light the roof above it.
			var key := SpotLight3D.new()
			key.position = Vector3(0,5.55,z)
			key.rotation.x = -PI*0.5
			key.light_color = tint
			key.light_energy = 4.1
			key.spot_range = 13.0
			key.spot_angle = 68.0
			key.spot_angle_attenuation = 0.39
			key.shadow_enabled = true
			key.shadow_bias = 0.045
			key.shadow_normal_bias = 0.55
			add_child(key)
			key.add_to_group("ShadowLamp")
			source = key
		else:
			source = arena.light(Vector3(0,5.55,z),tint,3.45,13,self)
		source.add_to_group("Practical")
		bulbs.bind(source,Vector3(0,6.12,z),Vector3(3.2,0.12,0.24))
	steel.mount(arena,self,"Joists",m.iron)
	bulbs.install(self,arena,Color("b7c7b1"))
	if passage == null:
		arena.inscription("NORTH  /  04",Vector3(0,4.7,-15.35),Color("bdab88"),32,self).billboard = BaseMaterial3D.BILLBOARD_DISABLED
	else:
		for z in [-11,11]:
			arena.light_column(self,Vector3(0,3.0,z),Vector3(2.4,3.05,1.15),tint)
	preload("res://scripts/service_works.gd").build(arena,self,Vector2(11,15.5),passage != null)


func partition(centre: Vector3, size: Vector3, parent: Node3D) -> void:
	var wall := arena.box(centre,size,arena.mats.stone,true,parent)
	if passage!=null:
		wall.material_override = passage.finish
	var footprint := Vector2(size.x,size.z)
	cover.append(Rect2(Vector2(centre.x,centre.z)-footprint*0.5,footprint))


func _build_layout(m: Dictionary) -> void:
	if passage != null:
		for side in [-1,1]:
			for z in [-4.25,4.25]:
				partition(Vector3(side*9.4,1.6,z),Vector3(0.7,3.2,2.1),layout)
	elif game.contract == "inspection":
		for side in [-1,1]:
			for z in [-9.0,0.0,9.0]:
				partition(Vector3(side*9.3,1.55,z),Vector3(0.55,3.1,3.2),layout)
				arena.box(Vector3(side*9.3,3.12,z),Vector3(0.65,0.12,3.36),m.iron,false,layout)
	for i in range(4 if rules.trial_id in ["labyrinth","glass"] else 3):
		banks.append(arena.sphere(Vector3(i*0.68-0.8,3.7,-15.21),0.17,m.iron,layout))
	if rules.trial_id == "threads":
		sled = Node3D.new()
		layout.add_child(sled)
		arena.box(Vector3(0,0.17,0),Vector3(1.05,0.12,1.52),m.iron,false,sled)
		arena.box(Vector3(0,0.4,0),Vector3(0.82,0.37,1.28),m.dark,false,sled)
		for side in [-1,1]:
			arena.box(Vector3(0.41*side,0.09,0),Vector3(0.11,0.18,1.68),m.brass,false,sled)
			arena.box(Vector3(0,0.41,0.38*side),Vector3(0.85,0.41,0.09),m.brass,false,sled)
	if rules.trial_id in ["spiral","carousel"]:
		arena.ring(Vector3(0,0.03,0),6.89,7.05,m.brass,layout)
		if rules.trial_id == "carousel":
			drive = preload("res://scripts/realm_art.gd").carousel_drive(layout,m.iron)
			arena.box(Vector3(0,0.02,5),Vector3(10,0.025,0.08),m.amber,false,layout)
		else:
			arena.cylinder(Vector3(0,0.42,0),0.66,0.84,m.iron,layout)


# Glass Symphony. The open and glazed frames pass sight. A real screen
# stops sight, bodies and attacks. Its two cheeks extend during the wave,
# leaving a wide south-facing mouth and an exposed back.
func _shield(root: Node3D, point: Dictionary) -> float:
	var m := arena.mats
	var height := 1.18 if point.panel == "low" else 2.16
	var solid: bool = point.panel in ["full","low"]
	var centre := Vector3(0,height*0.5,-1.12)
	var rims := Fittings.new()
	var bolts := Fittings.new()
	for side in [-1,1]:
		rims.block(centre+Vector3.RIGHT*side*1.35,Vector3(0.096,height,0.18))
		rims.block(centre+Vector3.UP*side*(height-0.08)*0.5,Vector3(2.7,0.08,0.18))
	if solid:
		arena.box(centre,Vector3(2.62,height,0.11),m.iron,true,root)
		for edge in [-1,1]:
			for i in 3:
				bolts.block(Vector3(edge*1.17,height*(0.16+0.34*i),-1.05),Vector3.ONE)
			rims.block(centre+Vector3.BACK*0.079,Vector3(2.07,0.05,0.034),Basis(Vector3.BACK,edge*height*0.29))
			if point.lit:
				var ear := Vector3(edge*1.36,height*0.5,-0.17)
				arena.box(ear,Vector3(0.1,height,1.9),m.iron,true,root)
				rims.block(ear+Vector3.BACK*0.95,Vector3(0.125,height,0.06))
		var stud := SphereMesh.new()
		stud.radius = 0.042
		stud.height = 0.084
		stud.radial_segments = 12
		stud.rings = 6
		bolts.mount(arena,root,"Bolts",m.brass,false,stud)
	elif point.panel == "glass":
		var pane := arena.material(Color(0.42,0.67,0.65,0.31),0.1,0.18)
		pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		arena.box(centre,Vector3(2.62,height-0.08,0.05),pane,false,root)
		for i in 3:
			var glint := arena.box(centre+Vector3(0.54+i*0.09,0.39,0.029),Vector3(0.017,0.44+i*0.13,0.008),m.bone,false,root)
			glint.rotation.z = -0.46
	rims.mount(arena,root,"Binding",m.brass)
	return height+0.32


func _build_fixture(point: Dictionary) -> Dictionary:
	var kind: String = point.kind
	var root := Node3D.new()
	add_child(root)
	var m := arena.mats
	var height := 1.75
	var marker := arena.ring(Vector3(0,STEP_HEIGHT,0),0.91,0.932,m.amber,root)
	match kind:
		"gate":
			for x in [-1.52,1.52]:
				arena.box(Vector3(x,1.6,0),Vector3(0.22,3.2,0.36),m.iron,false,root)
				arena.box(Vector3(x,2.4,0),Vector3(0.3,0.22,0.45),m.brass,false,root)
			arena.box(Vector3(0,3.2,0),Vector3(3.34,0.36,0.38),m.iron,false,root)
			height = 2.85
		"shield":
			height = _shield(root,point)
		"mirror":
			var pane := arena.material(Color("869692"),0.085,0.88)
			arena.box(Vector3(0,1.1,-0.8),Vector3(1.8,2.2,0.23),m.brass,false,root)
			arena.box(Vector3(0,1.1,-0.8),Vector3(1.66,2.03,0.26),pane,false,root)
			height = 2.55
		"brake":
			# The moving mechanism sweeps through the walking lane. Keep it
			# flush to the rail rather than driving a chest-high post through
			# any survivor or summoned hunter standing on the arc.
			arena.cylinder(Vector3(0,0.048,0),0.51,0.096,m.iron,root)
			arena.ring(Vector3(0,0.105,0),0.42,0.47,m.brass,root)
			for side in [-1,1]:
				arena.box(Vector3(side*0.177,0.135,0),Vector3(0.151,0.091,0.43),m.enamel,false,root)
			height = 1.07
		"plate":
			arena.cylinder(Vector3(0,0.023,0),1.2,0.045,m.iron,root)
			var tread := Fittings.new()
			for i in range(-2,3):
				tread.block(Vector3(i*0.28,0.052,0),Vector3(0.11,0.014,1.32))
			tread.mount(arena,root,"Tread",m.brass)
			height = 1.12
		"beam":
			for x in [-0.36,0.36]:
				arena.box(Vector3(x,0.28,0),Vector3(0.18,0.56,1.6),m.iron,false,root)
			height = 1.24
		"block":
			arena.box(Vector3(0,0.42,0),Vector3(1.26,0.84,1.12),m.stone,false,root)
			for x in [-0.46,0.46]:
				arena.box(Vector3(x,0.43,0),Vector3(0.1,0.87,1.14),m.brass,false,root)
		_:
			arena.cylinder(Vector3(0,0.41,0),0.28,0.82,m.iron,root)
			arena.cylinder(Vector3(0,0.84,0),0.38,0.08,m.brass,root)
			match kind:
				"mask":
					_death_mask(root)
					height = 2.0
				"bell":
					var bell := arena.cylinder(Vector3(0,1.22,0),0.45,0.64,m.brass,root)
					(bell.mesh as CylinderMesh).top_radius = 0.15
					arena.ring(Vector3(0,0.91,0),0.43,0.5,m.iron,root)
					height = 2.0
				"lever":
					arena.cylinder(Vector3(0,1.14,0),0.065,0.62,m.brass,root).rotation.x = 0.54
					arena.sphere(Vector3(0,1.42,0.16),0.125,m.enamel,root)
				_:
					arena.ring(Vector3(0,1.22,0),0.26,0.35,m.brass,root).rotation.x = PI/2
					arena.box(Vector3(0,1.22,0),Vector3(0.57,0.07,0.06),m.iron,false,root)
	var title := arena.inscription("",Vector3(0,height,0),Color.WHITE,22,root)
	title.pixel_size = 0.008
	title.visibility_range_begin = 1.45
	return {"root":root,"title":title,"marker":marker}


# Worn funerary plaster, cracked lips and recessed black eye cups.
func _death_mask(parent: Node3D) -> void:
	var m := arena.mats
	var plaster: StandardMaterial3D = m.enamel.duplicate()
	plaster.uv1_scale = Vector3.ONE*1.52
	var socket := arena.material(Color("090505"),0.84)
	arena.cylinder(Vector3(0,1.0,0),0.095,0.32,m.iron,parent)
	arena.sphere(Vector3(0,1.38,0),0.32,plaster,parent).scale = Vector3(0.96,1.03,0.53)
	arena.sphere(Vector3(0,1.18,0.04),0.24,plaster,parent).scale = Vector3(0.85,1.04,0.5)
	arena.sphere(Vector3(0,1.32,0.17),0.067,plaster,parent).scale = Vector3(0.72,1.94,1.1)
	for side: int in [-1,1]:
		var brow := arena.sphere(Vector3(side*0.126,1.46,0.147),0.11,plaster,parent)
		brow.scale = Vector3(1.17,0.37,0.36)
		brow.rotation.z = -side*0.15
		var cup := arena.sphere(Vector3(side*0.125,1.38,0.15),0.087,socket,parent)
		cup.scale = Vector3(1.1,0.68,0.32)
		cup.rotation.y = side*0.25
		arena.sphere(Vector3(side*0.032,1.228,0.201),0.018,socket,parent)
		var rivet := arena.sphere(Vector3(side*0.267,1.4,0.088),0.034,m.brass,parent)
		rivet.scale.z = 0.61
	arena.sphere(Vector3(0,1.12,0.152),0.107,socket,parent).scale = Vector3(1,0.3,0.17)
	for i in range(-2,3):
		arena.cylinder(Vector3(i*0.036,1.124,0.168),0.008,0.095-absf(i)*0.012,m.iron,parent).rotation.z = i*0.12


func _cue(kind: String, origin: Vector3) -> void:
	var source := to_global(origin+Vector3.UP)
	match kind:
		"wave": game.soundscape.play_at("warning",source,0.78,-12)
		"beat": game.soundscape.play("tension",1.24,-12)
		"bell": game.soundscape.play_at("echo",source,0.72,-9)
		"gust": game.soundscape.play_at("duct",source,1.38,-9)
		"intake": game.soundscape.play_at("intake",source,1.,-11)
		"shift": game.soundscape.play_at("portcullis",source,1.,-11)
		"cut": game.soundscape.play_at("cut",source,0.91,-8)


func occupies_floor(at: Vector3) -> bool:
	var local := to_local(at)
	for point in points:
		if point.kind in ["gate","plate"]:
			continue
		if point.kind == "shield":
			var relative: Vector3 = local - point.position
			if absf(relative.x) < 1.79 and relative.z > -1.6 and relative.z < 1.22:
				return true
		var distance := 1.08 if point.kind in ["mirror","block"] else 0.86
		if point.position.distance_squared_to(local) < distance*distance:
			return true
	return false


func _refresh(elapsed := 0.) -> void:
	if sled != null:
		sled.position = rules.sled_position()
	points = rules.stations()
	if drive != null and not points.is_empty():
		var arm: Vector3 = points[0].position
		drive.rotation.y = atan2(arm.x,arm.z)
	var drawn := points
	if works!=null:
		works.sync(elapsed)
		drawn = []
		for point in points:
			if not works.replaces(point.kind):
				drawn.append(point)
	var kinds: Array[String] = []
	for point in drawn:
		kinds.append(str(point.panel)+str(point.lit) if point.kind == "shield" else point.kind)
	if kinds != last_kinds:
		for fixture in fixtures:
			remove_child(fixture.root)
			fixture.root.queue_free()
		fixtures.clear()
		for point in drawn:
			fixtures.append(_build_fixture(point))
		last_kinds = kinds
	for i in range(drawn.size()):
		var f := fixtures[i]
		var point := drawn[i]
		f.root.show()
		f.root.position = point.position
		if f.title.text != point.label:
			f.title.text = point.label
		f.title.modulate = Color("fc9078") if point.danger else (Color("aed8cc") if point.lit else Color("e6cc98"))
		f.marker.material_override = arena.mats.red if point.danger else (arena.mats.cyan if point.lit else arena.mats.amber)
	for i in range(banks.size()):
		banks[i].material_override = arena.mats.cyan if i < rules.stage else arena.mats.iron
	var lines := [] if works!=null and works.replaces("line") else rules.segments()
	while rails.size() < lines.size():
		var rail := arena.box(Vector3.ZERO,Vector3.ONE,arena.mats.brass,false,self)
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rails.append(rail)
	for i in range(rails.size()):
		var rail := rails[i]
		rail.visible = i < lines.size()
		if rail.visible:
			var line: Dictionary = lines[i]
			var delta: Vector3 = line.b-line.a
			var height := 0.14
			if rules.trial_id in ["time","threads","chains","glass"]:
				height = 0.64
			elif rules.trial_id == "gauntlet" and rules.stage == 2:
				height = 1.38
			rail.position = (line.a+line.b)*0.5+Vector3.UP*height
			rail.rotation.y = atan2(-delta.z,delta.x)
			rail.scale = Vector3(maxf(0.02,delta.length()),0.054,0.066)
			rail.material_override = arena.mats.red if line.danger else arena.mats.cyan


func _nearest(actor: EyesSurvivor) -> int:
	var feet := to_local(actor.global_position)
	var distance := REACH
	var index := -1
	for i in range(points.size()):
		var at: Vector3 = points[i].position
		if feet.distance_to(at) <= distance and game.has_sight(actor.target_point(),to_global(at+Vector3.UP*0.75)):
			index = i
			distance = feet.distance_to(at)
	return index


func prompt() -> String:
	var index := _nearest(game.player)
	if index < 0:
		return "TAB   /   Locate the apparatus"
	return "[ E ]   " + str(points[index].label)


func _admitted(actor: EyesSurvivor) -> bool:
	if get_tree().paused or rules != game.director.annex or actor.downed or actor.eliminated:
		return false
	if game.director.is_practice():
		return game.director.practice.active
	return game.director.phase == "hunt" and game.inspection != null and actor == game.inspection.operator


func interact(actor: EyesSurvivor = null) -> void:
	if actor == null:
		actor = game.player
	if rules.completed or not _admitted(actor):
		return
	# Timed platforms can move between an input event and the previous physics tick.
	points = rules.stations()
	var index := _nearest(actor)
	if index < 0:
		game.ui.toast("Move closer to a marked station in clear sight.",1.8)
		return
	rules.interact(index)
	_present(true)


func advance(delta: float, actor: EyesSurvivor = null) -> void:
	if actor == null:
		actor = game.player
	if not _admitted(actor):
		return
	# A movement sample can finish a trial between station interactions.
	# The rules ignore further steps but the director still needs the result.
	var speed := Vector2(actor.velocity.x,actor.velocity.z).length()
	rules.step(delta,to_local(actor.global_position),actor.crouching,speed,actor.bot_hold if actor.is_bot else actor.held("interact"))
	_present(false,delta)


func _present(used: bool, delta := 0.) -> void:
	_refresh(delta)
	if rules.completed:
		if game.director.is_practice():
			game.soundscape.play("seal")
		game.director.settle_annex()
		return
	if rules.errors != previous_errors:
		game.soundscape.play("fail")
	elif rules.stage > previous_stage:
		game.soundscape.play("checkpoint")
	elif used:
		game.soundscape.play("pickup",0.76,-15)
	if not rules.feedback.is_empty() and (rules.feedback != previous_feedback or rules.errors != previous_errors):
		game.ui.toast(rules.feedback,2.0)
	previous_stage = rules.stage
	previous_errors = rules.errors
	previous_feedback = rules.feedback
