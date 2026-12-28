extends "res://scripts/hall_works.gd"
## T22. One physical mask per cradle passes to the wearer. The giant
## suspended plaster model is a demonstration of the current threat.
const MODELS := [preload("res://assets/works/still.res"),preload("res://assets/works/hollow.res"),
	preload("res://assets/works/lantern_face.res")]
const CRADLE = preload("res://assets/works/mask_cradle.res")
const STAND = preload("res://assets/works/mask_stand.res")
const COWL = preload("res://assets/works/mask_cowl.res")
const OFFSET := Vector3(0,1.66,0)
const SIZE := 2.45
const LETTERS := ["I","II","III"]
var cases: Array[Node3D] = []
var masks: Array[MeshInstance3D] = []
var cracks := ShaderMaterial.new()
var tags: Array[Label3D] = []
var seals: Array[Node3D] = []
var signs: Array[Label3D] = []
var warning: Label3D
var puppet: MeshInstance3D
var model: MeshInstance3D
var path: MultiMeshInstance3D
var lamp: OmniLight3D
var holder: EyesSurvivor
var age := 0.
var former := -1


func configure() -> void:
	var m := arena.mats
	cracks.shader = preload("res://assets/materials/crazing.gdshader")
	for i in 3:
		var position := rules._lane(i,7)
		var offset := 1.37 if i>0 else -1.37
		var rack := mount(CRADLE,"Vitrine%d"%i,position+Vector3(offset,0,-.55))
		rack.rotation.y = -signf(offset)*.53
		cabinet(rack.position,Vector3(.88,2.29,.83))
		cases.append(rack)
		var mask := mount(MODELS[i],Rules.FACES[i],OFFSET,rack)
		mask.scale = Vector3.ONE*SIZE
		masks.append(mask)
		var mark := stamp(rack,"%s   /   %s"%[Rules.FACES[i],Rules.THREATS[i]],Vector3(0,.945,.39),.063)
		mark.visibility_range_end = 8.5
		tags.append(stamp(rack,Rules.FACES[i],Vector3(0,2.221,.356),.073))
		signs.append(stamp(rack,LETTERS[i],Vector3(0,1.658,-.128),.203,Color("968269")))
		arena.light(Vector3(0,2.045,.466),Color("eac599"),.72,.99,rack)
		arena.ring(position+Vector3.UP*.021,.615,.643,m.brass,root)
	# The north lip of the deposit has a direct diagonal to Still. Keep
	# both that line and the opposite trip to the effigy clear at speed.
	var counter := mount(STAND,"Deposit",Vector3(-1.83,0,-.74))
	counter.scale = Vector3(.82,1.,.72)
	counter.rotation.y = PI*.5
	# Follow the turned pedestal. A box around the tray would put its
	# corners in the swept path of a survivor entering from the north.
	var proxy := cabinet(counter.position,Vector3(.804,1.99,.804))
	var foot := CylinderShape3D.new()
	foot.height = 1.99
	foot.radius = .402
	(proxy.get_child(0) as CollisionShape3D).shape = foot
	stamp(counter,"B A N K     /     2 2",Vector3(0,.947,.535),.096)
	for i in 3:
		var x := .434*(i-1.)
		var coin := arena.cylinder(Vector3(x,1.58,-.157),.151,.053,m.brass,counter)
		coin.rotation.x = PI/2
		stamp(coin,LETTERS[i],Vector3(0,.031,0),.108,INK).rotation.x = -PI/2
		seals.append(coin)
	arena.light(Vector3(.11,2.21,1.12),Color("eec8a2"),1.1,3.55,counter)
	arena.ring(Vector3.UP*.019,.69,.746,m.brass,root)
	_apparition()
	_tracks()


func _apparition() -> void:
	var m := arena.mats
	var beam := Fittings.new()
	var links := Fittings.new()
	for side: int in [-1,1]:
		beam.block(Vector3(2.093*side,2.79,-9.6),Vector3(.17,5.58,.246))
		beam.block(Vector3(1.562*side,4.911,-9.6),Vector3(.148,1.472,.194),Basis(Vector3.BACK,-side*PI*.25))
	beam.block(Vector3(0,5.52,-9.6),Vector3(4.62,.24,.31))
	beam.mount(arena,root,"Gallows",m.iron,true)
	for j in 7:
		links.block(Vector3(0,5.37-j*.111,-9.6),Vector3(.093,.147,.044),Basis(Vector3.UP,PI*.5*(j%2)))
	links.mount(arena,root,"Swivel",m.brass)
	puppet = mount(COWL,"Decoy",Vector3(0,3.54,-9.6))
	model = mount(MODELS[0],"TeachingFace",Vector3(0,0,.03),puppet)
	model.scale = Vector3.ONE*5.7
	var pillar := arena.cylinder(Vector3(0,.051,-8.),.86,.102,m.iron,root)
	arena.ring(Vector3(0,.056,0),.72,.782,m.brass,pillar)
	var line := arena.box(Vector3(0,1.115,-9.31),Vector3(2.254,.344,.105),m.dark,false,root)
	warning = stamp(line,"",Vector3(0,0,.066),.18)
	arena.light(Vector3(.76,3.146,-7.821),Color("cfad88"),1.16,3.87,root)
	arena.light(Vector3(-.821,3.59,-10.07),Color("8ca7b7"),2.44,3.82,root)


func _tracks() -> void:
	var trail := Fittings.new()
	for i in 21:
		var side := 1 if i%2 else -1
		var end := Vector3(6.*maxf(0.,1.-float(i)/9.)+.129*side,.024,7.-i*.742)
		var angle := (.725 if i<9 else 0.)-side*.138
		var axis := Basis(Vector3.UP,angle)
		for j in 5:
			trail.block(end+axis.z*(.023*j-.087),Vector3(.079+.018*sin(j*.81),.007,.014),axis)
		trail.block(end+axis.z*.129,Vector3(.067,.009,.061),axis)
	path = trail.mount(arena,root,"LostFootsteps",arena.material(Color("ebbe6f"),.42,.4,.77))
	lamp = arena.light(Vector3.ZERO,Color("e6c594"),1.07,3.56,root)
	lamp.shadow_enabled = false


func _wearer() -> EyesSurvivor:
	if rules._selected<0 or rules.completed or hall.rules!=game.director.annex:
		return null
	var candidate: EyesSurvivor = game.player if game.director.is_practice() else (
		game.inspection.operator if game.inspection!=null and not game.inspection.travelling else null)
	if candidate==null or candidate.downed or candidate.eliminated:
		return null
	return candidate


func sync(delta: float) -> void:
	if not arena.reduced_motion:
		age += delta
	var current := _wearer()
	if holder!=current and is_instance_valid(holder):
		holder.worn_face = -1
	holder = current
	if holder!=null:
		holder.worn_face = rules._selected
	var lantern := holder!=null and rules.wearing(2)
	lamp.visible = lantern
	path.visible = lantern
	if lantern:
		lamp.global_position = holder.target_point()-holder.global_basis.z*.38
	for i in 3:
		var mask := masks[i]
		var worn := holder!=null and rules.wearing(i)
		mask.visible = not worn or (holder.rig!=null and holder.body_mesh.visible)
		if worn and mask.visible:
			var fit := Transform3D(Basis(Vector3.UP,PI).scaled(Vector3.ONE*1.065),Vector3(0,.001,-.005))
			mask.global_transform = holder.rig.skull.global_transform*fit
		elif not worn:
			mask.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*SIZE),OFFSET)
		signs[i].visible = worn
		var danger := rules.faces.pending()==i
		mask.material_overlay = cracks if rules.faces.split==i else null
		tags[i].text = rules.faces.status() if danger else ("IN USE" if worn else Rules.FACES[i])
		tags[i].modulate = STOP if danger else (READY if worn else PAPER)
		seals[i].visible = rules.stage>i
	var threat := rules._threat()
	if threat!=former:
		model.mesh = MODELS[threat]
		former = threat
	var neck := PI if rules._passed or rules.completed else 0.
	puppet.rotation.y = neck if arena.reduced_motion else move_toward(puppet.rotation.y,neck,delta*3.32)
	puppet.rotation.z = .034*sin(1.36*age)
	warning.text = "EMPTY" if rules.completed else ("RETURN TO BANK" if rules._passed else Rules.THREATS[threat])
	warning.modulate = READY if rules._passed else PAPER


func replaces(_kind: String) -> bool:
	return true
