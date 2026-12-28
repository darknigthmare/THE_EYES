extends RefCounted
## Physical geometry for the side records. Bulkhead tracks are amber before
## a shift. Only the two completely raised doors can ever share a clear state.
const Fittings = preload("res://scripts/fittings.gd")
const Plan = preload("res://scripts/record_plan.gd")
const Dress = preload("res://scripts/record_dressing.gd")
const HEADROOM := 2.87
const CLEARANCE := 2.92
const HEIGHT := 3.82
const THICKNESS := 0.38
var root: Node3D
var furnishings := Node3D.new()
const KEEP_SECONDS := 6.
const APPROACH := 16.
var _absent := .0
var _task := -1
var _batch: Dress
var arena: EyesArena
var plan: Plan
var gates := {}
var tracks := {}
var tell := {}
var bars: Array[Node3D] = []
var home: Array[Vector3] = []
var supports: Array[Node3D] = []
var preview: Array[Node3D] = []
var lock: MeshInstance3D
var bridge: Node3D
var clue: Label3D
var typewheel: Node3D
var word: Label3D
var book: Node3D
var floor_mat: Material
var previous := ""
var metalwork: Array[Transform3D] = []
var bulbs: Array[Transform3D] = []


func build(parent: Node3D, room: EyesArena, flooring: Material, shape: Plan) -> void:
	root = parent
	arena = room
	plan = shape
	floor_mat = flooring.duplicate()
	var finish := preload("res://scripts/revetment.gd").make(arena,plan.realm,plan.height)
	var m := arena.mats
	for wall in plan.walls():
		if wall.size.x!=1.0: # The full-height return wall belongs to the gallery.
			_block(wall,HEIGHT,0.0,m.stone).material_override = finish
	for screen in plan.screens:
		_block(screen,HEIGHT-0.18,0.0,m.dark).material_override = finish
	_block(Rect2(0, -2,1.0,4.0),HEIGHT-HEADROOM,HEADROOM,m.iron)
	_block(Rect2(0,-15.08,11.0,30.16),THICKNESS,-THICKNESS,floor_mat)
	_block(Rect2(15,-2,3,4),THICKNESS,-THICKNESS,floor_mat)
	_block(Rect2(0,-16,18.0,32),0.16,HEIGHT,m.dark)
	for side in [-1,1]:
		_block(Rect2(11.0,-15.08 if side==-1 else 2.0,7.0,13.08),THICKNESS,-THICKNESS,floor_mat)
		_gate(side)
		_rack(int(side>0))
	_cut()
	_reader()
	_lamps()
	var contacts := preload("res://scripts/contact_shade.gd").new()
	for rect in plan.walls()+plan.screens+[plan.counter(),plan.rack(0),plan.rack(1)]:
		contacts.footprint(plan.footprint(rect),plan.height)
	contacts.build(root,arena)
	furnishings.name = "Furnishings"
	root.add_child(furnishings)
	furnishings.hide()
	arena._place_batch(root,"Girder",Vector3.ZERO,arena._box_batch(Vector3.ONE,metalwork),m.iron)
	arena._place_batch(root,"Porcelain",Vector3.ZERO,arena._box_batch(Vector3.ONE,bulbs),m.enamel)


# Start at the far lip of a gallery. Projection, rather than distance
# alone, decides when the meshes must be ready. Keep a warm copy when the
# player briefly steps behind a partition or reverses direction.
func stream(observer: Vector3, delta: float) -> void:
	var visible := plan.entrance_visible(observer,HEADROOM)
	var wanted := visible or plan.local(observer).length_squared()<=APPROACH*APPROACH
	_absent = 0. if wanted else _absent+maxf(.0,delta)
	if wanted and furnishings.get_child_count()==0 and _task<0:
		_batch = Dress.new()
		_task = WorkerThreadPool.add_task(_batch.prepare.bind(plan),false,"Record room reliefs")
	if _task>=0 and (visible or WorkerThreadPool.is_task_completed(_task)):
		_finish(wanted or _absent<KEEP_SECONDS)
	if _absent>=KEEP_SECONDS and furnishings.get_child_count()>0:
		for part in furnishings.get_children():
			furnishings.remove_child(part)
			part.queue_free()
	furnishings.visible = visible


func _finish(mount: bool) -> void:
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	if mount:
		_batch.install(furnishings,arena)
	_batch = null


func retire() -> void:
	if _task>=0:
		_finish(false)


func _block(rect: Rect2, high: float, base: float, mat: Material) -> MeshInstance3D:
	return arena.box(plan.point(rect.get_center(),base+high*0.5),Vector3(rect.size.x,high,rect.size.y),mat,true,root)


func _bevel(center: Vector2, height: float, size: Vector3, glass := false) -> void:
	var pieces := bulbs if glass else metalwork
	pieces.append(Transform3D(Basis.from_scale(size),plan.point(center,height)))


func _label(words: String, p: Vector2, lift: float, size: int, facing: int, tint := Color("ded3b7")) -> Label3D:
	var display := arena.inscription(words,plan.point(p,lift),tint,size,root)
	display.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	display.rotation.y = -facing*plan.side*PI*0.5
	display.pixel_size = 0.0061
	display.outline_size = 4
	return display


func _gate(direction: int) -> void:
	var m := arena.mats
	var rect := plan.gate(direction)
	var middle := rect.get_center()
	_block(rect,HEIGHT-HEADROOM,HEADROOM,m.dark)
	gates[direction] = _block(rect,HEADROOM,0.0,m.iron)
	var plate: Node3D = gates[direction]
	var ribs := Fittings.new()
	for i in 8:
		var x := 0.315*plan.side
		for k in [-1,1]:
			ribs.block(Vector3(x*k,0,(i-3.5)*0.492),Vector3(0.055,HEADROOM-0.09,0.083))
	ribs.mount(arena,plate,"Seams",m.brass)
	for k in [-1,1]:
		_bevel(middle+Vector2(0,k*2.08),1.82,Vector3(0.85,3.64,0.17))
		_bevel(middle+Vector2(k*0.63,0),0.028,Vector3(0.047,0.027,3.94))
	# Recess the signals between the two iron rails. The twelve paired
	# lenses remain visible from either end of the lane during a warning.
	_bevel(middle,0.016,Vector3(1.05,0.024,3.92))
	var indicator := Fittings.new()
	for i in 12:
		var z := (i-5.5)*0.324
		_bevel(middle+Vector2(0,z),0.033,Vector3(0.52,0.012,0.25),true)
		for edge: int in [-1,1]:
			var p := middle+Vector2(edge*0.394,z)
			_bevel(p,0.036,Vector3(0.164,0.018,0.253))
			indicator.block(plan.point(p,0.05),Vector3(0.092,0.014,0.17))
			indicator.block(plan.point(middle+Vector2(edge*0.46,z),2.87),Vector3(0.035,0.038,0.088))
	tracks[direction] = indicator.mount(arena,root,"NorthSignal" if direction<0 else "SouthSignal",m.brass)
	tell[direction] = []
	for k in [-1,1]:
		_bevel(middle+Vector2(0.52*k,0),3.12,Vector3(0.076,0.32,2.77))
		_bevel(middle+Vector2(0.417*k,0),2.87,Vector3(0.073,0.071,3.88))
		for z in [-1.22,1.22]:
			_bevel(middle+Vector2(0.57*k,z),3.12,Vector3(0.018,0.045,0.041),true)
		var signpost := _label("",middle+Vector2(0.584*k,0),3.12,26,-k)
		tell[direction].append(signpost)


func update_gate(opened: int, phase: String, timer: float) -> void:
	var frame := "%d:%s:%d"%[opened,phase,ceili(timer) if phase=="warning" else 0]
	if previous==frame:
		return
	previous = frame
	for dir in [-1,1]:
		var available: bool = dir==opened if phase in ["rest","warning","opening"] else dir!=opened or phase=="clear"
		var message := "OPEN" if available else "SHUT"
		var plate: MultiMeshInstance3D = tracks[dir]
		plate.material_override = arena.mats.cyan if available else arena.mats.brass
		if phase=="warning":
			message = ("LAST CALL" if available else "OPENS IN")+"   /   %ds"%ceili(timer)
			plate.material_override = arena.mats.amber
		elif phase=="opening" and dir!=opened:
			message = "LIFTING"
		elif phase=="closing" and dir==opened:
			message = "KEEP CLEAR"
		elif phase=="reversing" and dir==opened:
			message = "REVERSING"
		for signpost in tell[dir]:
			signpost.text = ("N   /   " if dir==-1 else "S   /   ")+message
			signpost.modulate = Color("9bcebe") if available and phase!="warning" else Color("efbd83")


func _rack(index: int) -> void:
	var m := arena.mats
	var point := plan.shelves[index]
	_block(plan.rack(index),1.38,0.0,m.iron)
	for h in [0.09,0.56,1.32]:
		_bevel(point,h,Vector3(0.88,0.095,1.88))
	for s in [-1,1]:
		_bevel(point+Vector2(-0.49,s*0.48),1.44,Vector3(0.26,0.13,0.088),true)
	_label("SUPPORT   /   0%d"%(index+1),point-Vector2(0.425,0),0.83,20,1)
	var bar := Node3D.new()
	root.add_child(bar)
	bar.position = plan.point(point-Vector2(0.08,0),1.55)
	home.append(bar.position)
	bars.append(bar)
	arena.box(Vector3.ZERO,Vector3(0.16,0.17,1.27),m.brass,false,bar)
	for off in [-0.52,0.52]:
		arena.box(Vector3(0,0,off),Vector3(0.22,0.215,0.17),m.iron,false,bar)
		arena.cylinder(Vector3(0,0.12,off),0.07,0.041,m.cyan,bar)
	for k in index+1:
		arena.box(Vector3(0,0,0.13*k),Vector3(0.177,0.179,0.044),m.bone,false,bar)
	var lamp := arena.light(plan.point(point-Vector2(0.84,0),2.18),Color("e4ba89"),1.71,4.8,root)
	lamp.add_to_group("Practical")


func _cut() -> void:
	var m := arena.mats
	var gap := plan.pit()
	var pivot := gap.get_center()
	_block(gap,0.25,-2.81,m.black)
	for x in [Plan.GAP,Plan.GAP+4.0]:
		arena.box(plan.point(Vector2(x,0),-1.42),Vector3(0.12,2.7,4.03),m.dark,true,root)
	for dir in [-1,1]:
		var center := Vector2(pivot.x,1.36*dir)
		var bar := Node3D.new()
		root.add_child(bar)
		bar.position = plan.point(center,-0.16)
		arena.box(Vector3.ZERO,Vector3(4.29,0.24,0.158),m.iron,false,bar)
		arena.box(Vector3.UP*0.13,Vector3(4.29,0.052,0.24),m.brass,false,bar)
		bar.hide()
		supports.append(bar)
		var outline := arena.box(plan.point(center,0.046),Vector3(4.0,0.046,0.044),m.amber,false,root)
		preview.append(outline)
		_bevel(Vector2(Plan.GAP-0.32,dir*1.52),0.22,Vector3(0.52,0.44,0.289))
		_bevel(Vector2(Plan.GAP-0.32,dir*1.52),0.44,Vector3(0.51,0.053,0.28),true)
	lock = arena.box(plan.point(Vector2(Plan.GAP,0),1.34),Vector3(0.19,2.68,4.0),m.iron,true,root)
	var ribs := Fittings.new()
	for i in 11:
		ribs.block(Vector3(-0.11*plan.side,0,(i-5)*0.38),Vector3(0.044,2.58,0.043))
	ribs.mount(arena,lock,"Seams",m.brass)
	clue = _label("BRIDGE   /   0 OF 2",Vector2(Plan.GAP-0.18,0),1.36,26,1)
	bridge = Node3D.new()
	root.add_child(bridge)
	bridge.hide()


func fit(index: int) -> void:
	supports[index].show()
	preview[index].hide()
	clue.text = "BRIDGE   /   1 OF 2"


func open() -> void:
	lock.position.y += CLEARANCE
	clue.hide()
	var m := arena.mats
	arena.box(plan.point(plan.pit().get_center(),-0.13),Vector3(4.0,0.26,3.88),m.dark,true,bridge)
	var treads: Array[Transform3D] = []
	for i in 17:
		treads.append(Transform3D(Basis.IDENTITY,plan.point(Vector2(Plan.GAP+0.13+i*0.234,0),0.015)))
	arena._place_batch(bridge,"Crossbars",Vector3.ZERO,arena._box_batch(Vector3(0.17,0.02,3.42),treads),m.iron)
	for side in [-1,1]:
		for i in 4:
			arena.cylinder(plan.point(Vector2(Plan.GAP+0.17+i*1.22,side*1.42),0.485),0.034,0.97,m.brass,bridge)
		arena.box(plan.point(Vector2(13,1.42*side),0.97),Vector3(4.1,0.066,0.07),m.brass,false,bridge)
		var label := _label(plan.clue(),Vector2(13,1.32*side),0.72,31,1,Color("d2c7a6"))
		label.rotation.y = 0.0 if side==-1 else PI
		arena.box(plan.point(Vector2(13,1.37*side),0.72),Vector3(1.33,0.34,0.058),m.dark,false,bridge)
	bridge.show()


func _reader() -> void:
	var m := arena.mats
	var p := Vector2(Plan.DESK,0)
	_block(plan.counter(),0.93,0.0,m.iron)
	var at := plan.point(p,1.27)
	typewheel = Node3D.new()
	root.add_child(typewheel)
	typewheel.position = at
	var crown := arena.cylinder(Vector3.ZERO,0.405,0.604,m.brass,typewheel)
	crown.rotation.z = PI*0.5
	for i in 4:
		var b := Basis(Vector3.RIGHT,i*PI/2)
		var face := arena.box(b.y*0.391,Vector3(0.631,0.056,0.158),m.iron,false,typewheel)
		face.basis = b
	# A stationary enamel type window sits in front of the turning brass face.
	# Each index has one long hand and three shorter physical witness marks.
	var face := Vector3.LEFT*plan.side*0.335
	for k in 4:
		var b := Basis(Vector3.RIGHT,k*PI*0.5)
		var pin := arena.box(face+b.y*0.296,Vector3(0.058,0.123 if k==0 else 0.058,0.031),m.bone if k==0 else m.iron,false,typewheel)
		pin.basis = b
	for rim in [Vector2(0.35,0.39),Vector2(0.271,0.291)]:
		var index := arena.ring(face,rim.x,rim.y,m.brass,typewheel)
		index.rotation.z = PI/2
	var pivot := at+face*1.17
	arena.box(pivot,Vector3(0.037,0.194,0.622),m.brass,false,root)
	arena.box(pivot+face*0.066,Vector3(0.021,0.151,0.573),m.dark,false,root)
	word = _label("",p-Vector2(0.431,0),1.27,36,1)
	word.pixel_size = 0.00304
	word.modulate = Color("e6d3ac")
	var lamp := arena.light(plan.point(p-Vector2(0.87,0.72),1.98),Color("ebbe8e"),1.29,3.8,root)
	lamp.add_to_group("Practical")
	for z in [-0.92,-0.46,0.46,0.92]:
		_bevel(p-Vector2(0.37,z),0.468,Vector3(0.054,0.85,0.034))
	for h in [0.09,0.16,0.78,0.9]:
		_bevel(p-Vector2(0.37,0),h,Vector3(0.062,0.036,2.26))
	_register(p)


func _register(p: Vector2) -> void:
	var m := arena.mats
	book = Node3D.new()
	root.add_child(book)
	book.position = plan.point(p+Vector2(0,0.738*plan.side),1.061)
	book.rotation.z = plan.side*0.39
	arena.box(Vector3.ZERO,Vector3(0.471,0.073,0.568),m.dark,false,book)
	arena.box(Vector3.UP*0.046,Vector3(0.447,0.024,0.542),m.bone,false,book)
	var ink: Array[Transform3D] = []
	for k in [-1,1]:
		var shift: Vector3 = Vector3.BACK*k*0.134
		var pen := Vector3.UP*0.062
		ink.append(Transform3D(Basis.from_scale(Vector3(0.019,0.002,0.117)),pen+shift+Vector3.RIGHT*plan.side*0.175))
		for row in 14:
			var width := 0.146+sin(2.184*row+plan.number+k)*0.043
			var x := plan.side*(0.133-row*0.02)
			ink.append(Transform3D(Basis.from_scale(Vector3(0.004,0.001,width)),pen+shift+Vector3(x,0,plan.side*(width-0.18)*0.5)))
	arena._place_batch(book,"Entries",Vector3.ZERO,arena._box_batch(Vector3.ONE,ink),m.dark)
	arena.box(Vector3.UP*0.062,Vector3(0.462,0.009,0.012),m.brass,false,book)
	arena.cylinder(Vector3(-0.174*plan.side,0.063,0.178*plan.side),0.041,0.009,m.amber,book)
	book.hide()


func turn_dial(value: int) -> void:
	typewheel.rotation.x = PI*value*0.5
	word.text = Plan.DIALS[plan.realm][value].to_upper()


func reveal() -> void:
	book.show()
	word.text = "№   %02d"%(plan.number+1)


func _lamps() -> void:
	var tint := Color(Plan.TRIM[plan.realm]).lerp(Color("f0e2be"),0.54)
	var height := 3.19 if plan.side<0 else 2.75
	_bevel(Vector2(-0.035,0),height,Vector3(0.067,0.295,2.49))
	for k in [-1,1]:
		_bevel(Vector2(-0.078,k*1.182),height,Vector3(0.02,0.047,0.047),true)
	_label(plan.title.to_upper(),Vector2(-0.086,0),height,26,1)
	_label("GALLERY",Vector2(1.04,0),3.18,21,-1)
	# The two physical direction signs sit above the drawers, not inside them.
	for k in [-1,1]:
		var post := Vector2(5.48,k*2.6)
		arena.box(plan.point(post,2.27),Vector3(0.083,0.276,1.31),arena.mats.iron,false,root)
		var letters := _label("NORTH" if k<0 else "SOUTH",post-Vector2(0.057,0),2.27,22,1)
		letters.pixel_size = 0.00458
	var covers := preload("res://scripts/diffusers.gd").new()
	for u in [2.78,8.52,13.74]:
		for z in [-10.2,0.0,10.2]:
			var p := Vector2(u,z)
			_bevel(p,3.59,Vector3(1.41,0.179,0.36))
			var lamp: Light3D
			if u==8.52 or z==0.0:
				var key := SpotLight3D.new()
				key.position = plan.point(p,3.13)
				key.rotation.x = -PI*0.5
				key.light_color = tint
				key.light_energy = 3.28
				key.spot_range = 8.3
				key.spot_angle = 69.0
				key.spot_angle_attenuation = 0.53
				key.shadow_bias = 0.037
				key.shadow_normal_bias = 0.67
				root.add_child(key)
				key.add_to_group("RecordKey")
				lamp = key
			else:
				lamp = arena.light(plan.point(p,3.13),tint,2.94,8.3,root)
			lamp.add_to_group("Practical")
			covers.bind(lamp,plan.point(p,3.481),Vector3(1.29,0.072,0.27))
	covers.install(root,arena,tint)
	for z in range(-14,15,4):
		_bevel(Vector2(9,z),3.71,Vector3(18,0.161,0.174))
	for u in [0.96,5.55,6.45,17.92]:
		_bevel(Vector2(u,3.0),3.43,Vector3(0.089,0.173,23.91))
