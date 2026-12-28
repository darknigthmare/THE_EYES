extends Node3D
## Cosmetic camera rig. All item ownership, interaction rays and projectile
## physics stay in the world. The one mesh and its 37 pivots share a rest pose.

const FIRST_PERSON := 1<<(preload("res://scripts/plate_view.gd").FOREGROUND-1)
const Pattern = preload("res://scripts/glove_pattern.gd")
const Rig = preload("res://scripts/survivor_rig.gd")
const CUFF := ["67645a","553d2b","68644e","948771","4c2b25","574330","323534","5d4533"]
const FIELD = preload("res://assets/field_gloves.res")
const ECONOMY = preload("res://assets/field_gloves_low.res")
const SURFACE = preload("res://assets/materials/glove.gdshader")

var identity := 0
var action_left := 0.0
var injury_left := 0.0
var last_health := 100.0
var last_ability := 0.0
var display_pose := ""
var gripping := false
var extension := Vector2.ZERO
var examining := false
var scrutiny := 0.
var cargo := Node3D.new()
var held_source: Node3D
var half := Vector3.ONE*.075
var round_grip := true
var bounce := Vector3.ZERO
var contact: Array[Quaternion] = []
var weight_pose: Array[Quaternion] = []
var release_left := 0.
var skeleton := Skeleton3D.new()
var costume := MeshInstance3D.new()
var cell_glass: ShaderMaterial
var expression := ShaderMaterial.new()
var joints: Array[Node3D] = []
var elbows: Array[Node3D] = []
var wrists: Array[Node3D] = []
var fingers: Array[Node3D] = []
var thumbs: Array[Node3D] = []


func _tint(colour: Color) -> Vector3:
	return Vector3(colour.r,colour.g,colour.b)


func fit(actor: EyesSurvivor) -> void:
	name = "FieldGloves"
	var role := actor.archetype
	var secondary: bool = actor.display_name!=actor.params.name
	identity = Rig.PALETTE.keys().find(role)+(4 if secondary else 0)
	expression.shader = SURFACE
	expression.set_shader_parameter("hide",preload("res://assets/materials/workhide.png"))
	expression.set_shader_parameter("complexion",_tint(Color(Pattern.SKIN[identity])))
	expression.set_shader_parameter("uniform_dye",_tint(Color(Rig.ALTERNATE[role] if secondary else Rig.PALETTE[role])))
	expression.set_shader_parameter("band",_tint(Color(CUFF[identity])))
	expression.set_shader_parameter("identity",identity)
	add_child(skeleton)
	var pattern := Pattern.new()
	for i in pattern.parent.size():
		var pivot := Node3D.new()
		var parent := pattern.parent[i]
		var mount := joints[parent] if parent>=0 else self
		mount.add_child(pivot)
		pivot.position = pattern.offset[i]*.001
		joints.append(pivot)
		skeleton.add_bone("Grip_%02d"%i)
		if parent>=0:
			skeleton.set_bone_parent(i,parent)
		skeleton.set_bone_rest(i,pivot.transform)
		skeleton.reset_bone_pose(i)
	for arm in [1,1+Pattern.STRIDE]:
		elbows.append(joints[arm])
		wrists.append(joints[arm+1])
		fingers.append(joints[arm+2])
		thumbs.append(joints[arm+15])
	costume.layers = FIRST_PERSON
	costume.mesh = FIELD
	costume.name = "WorkingGloves"
	costume.skin = skeleton.create_skin_from_rest_transforms()
	costume.material_override = expression
	costume.skeleton = NodePath("..")
	costume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	costume.custom_aabb = AABB(Vector3(-.6,-.76,-.88),Vector3(1.2,1.05,1.1))
	skeleton.add_child(costume)
	add_child(cargo)
	hide()


func detail(level: int) -> void:
	var model := ECONOMY if level==0 else FIELD
	if costume.mesh!=model:
		costume.mesh = model


func show_cargo(source: Node3D) -> void:
	if source==held_source:
		return
	held_source = source
	cell_glass = null
	contact.clear()
	for child in cargo.get_children():
		child.hide()
		child.queue_free()
	cargo.hide()
	half = Vector3.ONE*.075
	round_grip = true
	bounce = Vector3.ZERO
	if source==null:
		return
	# Copy render instances only. Exclude lights, scripts and interactions.
	var pieces: Array = [source] if source is MeshInstance3D else source.get_children()
	var bounds := AABB()
	var copies: Array[MeshInstance3D] = []
	for part in pieces:
		if not part is MeshInstance3D or part.mesh==null:
			continue
		var copy := MeshInstance3D.new()
		copy.layers = FIRST_PERSON
		copy.mesh = part.mesh
		var mat: Material = part.material_override
		if mat is StandardMaterial3D:
			# Retain the world's tint and light from the instrument. Add a
			# bounded bounce to the camera copy, leaving its shelf untouched.
			var item := mat.duplicate() as StandardMaterial3D
			if not item.emission_enabled:
				item.emission_enabled = true
				item.emission = item.albedo_color
				item.emission_energy_multiplier = .34
			mat = item
		elif mat is ShaderMaterial and mat.shader==preload("res://assets/materials/whisper.gdshader"):
			mat = mat.duplicate()
			mat.set_shader_parameter("cradled",true)
		elif mat is ShaderMaterial and mat.shader==preload("res://assets/materials/hurricane.gdshader"):
			cell_glass = mat
		copy.material_override = mat
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copy.transform = part.transform if part!=source else Transform3D.IDENTITY
		var box: AABB = copy.transform*copy.get_aabb()
		bounds = box if copies.is_empty() else bounds.merge(box)
		copies.append(copy)
		cargo.add_child(copy)
	if copies.is_empty():
		return
	for copy in copies:
		copy.position -= bounds.get_center()
	if cell_glass!=null:
		var number := source.get_node("CellIdentity").duplicate(0) as Label3D
		number.layers = FIRST_PERSON
		number.position -= bounds.get_center()
		cargo.add_child(number)
	var longest := maxf(.1,bounds.get_longest_axis_size())
	var size := clampf(.143+.02*longest,.14,.167)
	cargo.scale = Vector3.ONE*(size/longest)
	half = bounds.size*cargo.scale*.5
	round_grip = copies.size()==1 and copies[0].mesh is SphereMesh
	if round_grip and copies[0].material_override is ShaderMaterial:
		bounce = Vector3(.073,.42,.346)
	elif source.name=="Ember":
		bounce = Vector3(.76,.315,.059)


func let_go() -> void:
	release_left = .36


func _gesture(actor: EyesSurvivor, reviving: bool, carrying: bool, reduced: bool) -> Vector2:
	if actor.downed:
		display_pose = "crawl"
		var crawl := 0. if reduced or actor.under_care else sin(actor.bob_time*1.38)*.25
		return Vector2(.65+crawl,.65-crawl)
	if not reduced and actor.rescued_left>0.:
		display_pose = "rise"
		return Vector2(.88,.69)*smoothstep(0.,1.05,actor.rescued_left)
	if actor.guarding:
		display_pose = "shield"
		return Vector2.ONE
	if reviving:
		display_pose = "rescue"
		return Vector2(.93,.86)
	if carrying:
		display_pose = "carry"
		return Vector2(.78,.78)
	if not reduced and injury_left>0. and not gripping:
		display_pose = "brace"
		return Vector2(1.,.28)
	if gripping:
		display_pose = "aim"
		return Vector2(.31,1.06)
	if release_left>0. and not reduced:
		display_pose = "throw"
		return Vector2(.18,.34+.61*smoothstep(0.,.29,release_left))
	if action_left>0.:
		display_pose = "use"
		return Vector2(.64,1.)
	if not reduced and actor.velocity.length_squared()>32. and actor.is_on_floor():
		display_pose = "run"
		return Vector2(.38,.38)
	display_pose = ""
	return Vector2.ZERO


func step(actor: EyesSurvivor, delta: float, carrying_item: bool, reviving: bool, blocked: bool) -> void:
	var reduced := actor.motion_reduced
	action_left = maxf(0.,action_left-delta)
	release_left = maxf(0.,release_left-delta)
	injury_left = maxf(0.,injury_left-delta)
	if actor.health<last_health:
		injury_left = .47
	if actor.ability_left>last_ability:
		action_left = .64
	last_health = actor.health
	last_ability = actor.ability_left
	if blocked or actor.eliminated or (actor.downed and not actor.can_crawl) or not actor.active:
		extension = Vector2.ZERO
		display_pose = ""
		hide()
		return
	var aim := _gesture(actor,reviving,carrying_item,reduced)
	if display_pose=="carry" and examining:
		aim = Vector2.ONE
	var blend := 1. if reduced else 1.-exp(-14.*delta)
	extension = extension.lerp(aim,blend)
	visible = extension.length_squared()>.008
	if not visible:
		return
	var f := tan(deg_to_rad(actor.camera.fov)*.5)/.828
	scale = Vector3(f,f,1.)*.49
	cargo.visible = carrying_item and display_pose=="carry" and held_source!=null
	var breath := 0. if reduced else sin(actor.bob_time*1.38)
	var effort := 1.-clampf(actor.stamina/actor.params.stamina,0.,1.)
	cargo.position = Vector3(.006*breath,-.218-.33*(.78-extension.x)-.005*breath*breath,-.436+.005*breath)
	scrutiny = move_toward(scrutiny,1. if examining and cargo.visible else 0.,1. if reduced else 5.2*delta)
	cargo.position += Vector3(0,.039,.037)*scrutiny
	expression.set_shader_parameter("winded",effort)
	expression.set_shader_parameter("grip",maxf(extension.x,extension.y))
	expression.set_shader_parameter("injury",1.-actor.health/100.)
	if cell_glass!=null and cargo.visible:
		bounce = Vector3(.84,.338,.12)*smoothstep(.0,.35,float(cell_glass.get_shader_parameter("charge")))
	expression.set_shader_parameter("radiant",bounce if cargo.visible else Vector3.ZERO)
	expression.set_shader_parameter("light_point",cargo.position)
	for i in 2:
		_pose(i,breath,1. if display_pose=="carry" else blend)
	for j in joints.size():
		skeleton.set_bone_pose_rotation(j,joints[j].quaternion)
		skeleton.set_bone_pose_position(j,joints[j].position)


func _frame(reach: Vector3, roll: float) -> Basis:
	var up := -reach.normalized()
	var across := Vector3.RIGHT.slide(up).normalized()
	return Basis(across,up,across.cross(up))*Basis(Vector3.UP,roll)


func _pose(index: int, breath: float, blend: float) -> void:
	var side := -1. if index==0 else 1.
	var amount := extension[index]
	var motion := side*breath
	var point := Vector3(side*(.174+.014*motion),-.39+.196*amount,-.317-.042*amount)
	var reach := Vector3(-side*.213,.05,-1.)
	var roll := side*.06
	var flex := .22
	var grasp := .39
	match display_pose:
		"carry":
			# Put the mass between the metacarpals, with the fingers passing
			# behind the object and the thumbs opposing them on its near face.
			var span := clampf(half.x,.026,.087)
			var depth := clampf(half.z,.023,.081)
			point = cargo.position+Vector3(side*(span+.034),-.022,depth+.005)
			reach = Vector3(-side*.152,.139,-1.)
			roll = -side*.07
			flex = .53
		"shield":
			point = Vector3(side*.214,-.18,-.265)
			reach = Vector3(side*.24,.79,-.67)
			roll = side*.37
			flex = .084
			grasp = .19
		"rescue":
			point = Vector3(side*.146,-.228-.05*(.93-amount)+.007*motion,-.346+.02*motion)
			reach = Vector3(-side*.57,-.09,-1.)
			roll = side*1.28
			grasp = .29
		"brace","rise":
			point = Vector3(.158*side,-.41+.295*amount,-.303)
			reach = Vector3(-side*.65,.25,-.68)
			roll = -side*.85
			grasp = .34
		"crawl":
			point = Vector3(side*.194,-.381+.143*amount,-.31-.113*amount)
			reach = Vector3(-side*.23,-.19,-1.)
			roll = side*1.43
			grasp = .14
			flex = .08
		"use":
			point.x = side*.126
			roll = side*.87
			reach = Vector3(-side*.38,.213,-1.)
			grasp = .59
		"run":
			point.y += .051*motion
			point.z += .063*motion
			reach = Vector3(-side*.16,.73,-1.)
			grasp = 1.
			flex = .67
		"throw":
			if index==1:
				point = Vector3(.142,-.31+.16*amount,-.318-.134*sin(PI*release_left/.36))
				reach = Vector3(-.25,-.18,-1.)
				roll = .38
				flex = .08
				grasp = .047
		"aim":
			if index==1:
				point = Vector3(.148,-.178,-.321)
				reach = Vector3(-.155,.18,-1.)
				roll = -.66
				flex = .68
				grasp = .95
	if display_pose=="":
		point.y -= .12
	var axis := _frame(Vector3(-side*.49,.48,-1.),roll*.59)
	var elbow := elbows[index]
	elbow.position = elbow.position.lerp(point+axis.y*(Pattern.FOREARM*.001),blend)
	elbow.quaternion = elbow.quaternion.slerp(axis.get_rotation_quaternion(),blend)
	var wrist := wrists[index]
	var hand := _frame(reach,roll)
	wrist.quaternion = wrist.quaternion.slerp((axis.transposed()*hand).get_rotation_quaternion(),blend)
	var base := 1+Pattern.STRIDE*index
	var fan := 1.-clampf(grasp,0.,1.)
	fingers[index].rotation.z = lerpf(fingers[index].rotation.z,-side*flex,blend)
	if display_pose=="carry":
		# The shape is fixed in the space of the hands. Solve once per
		# object, reuse the 30 rotations while the hands sway together.
		if contact.size()==index*15:
			_solve(int(side),point-cargo.position,hand,flex,half,round_grip,contact)
		for j in 15:
			joints[base+3+j].quaternion = contact[index*15+j]
		return
	if display_pose=="aim" and index==1:
		if weight_pose.is_empty():
			var rest := _frame(Vector3.FORWARD,0.)
			_solve(1,-(rest*Pattern.WEIGHT),rest,flex,Vector3.ONE*Pattern.WEIGHT_RADIUS,true,weight_pose,-.028)
		for j in 15:
			var joint := joints[base+3+j]
			joint.quaternion = joint.quaternion.slerp(weight_pose[j],blend)
		return
	for d in 4:
		var j := base+3+3*d
		var strength := grasp*(.8+.119*d)
		if d==0 and display_pose=="use" and index==1:
			strength = .02
		var spread := (.122-.084*d)*fan
		var bend := strength*.55-.163
		joints[j].rotation = joints[j].rotation.lerp(Vector3(spread,0.,-side*bend),blend)
		joints[j+1].rotation.z = lerpf(joints[j+1].rotation.z,-side*strength*1.14,blend)
		joints[j+2].rotation.z = lerpf(joints[j+2].rotation.z,-side*strength*.67,blend)
	var thumb := thumbs[index]
	var direction := Vector3(-side*.532,-.55,-.623)
	var target := Quaternion(Vector3.DOWN,direction.normalized())*Quaternion(Vector3.DOWN,side*.95)
	thumb.quaternion = thumb.quaternion.slerp(target,blend)
	joints[base+16].rotation.z = lerpf(joints[base+16].rotation.z,-side*.29,blend)
	joints[base+17].rotation.z = lerpf(joints[base+17].rotation.z,-side*.27,blend)


# In a horizontal section the joints follow chords on the outside of the
# glass. Tools use a rounded rectangle. Compute a contact on the near
# half for the thumb and on the far half for each finger. Preserve length
# even on a narrow grip where opposite tips must stop short of one another.
func _solve(side: int, wrist: Vector3, hand: Basis, flex: float, size: Vector3, round_item: bool, result: Array[Quaternion], limit := .011) -> void:
	var web := hand*Basis(Vector3.BACK,-side*flex)
	for d in 5:
		var thumb := d==4
		var forward := 1. if thumb else -1.
		var parent := hand if thumb else web
		var at: Vector3 = Pattern.ROOT[d]*.001
		at.x *= side
		var root := Vector3.DOWN*Pattern.WEB*.001
		var pos := wrist+hand*root+web*(at-root) if not thumb else wrist+hand*at
		var angle := atan2(forward*pos.z,absf(pos.x))
		for k in 3:
			var length: float = Pattern.LENGTH[d][k]*.001
			var target_y := pos.y+(.004 if thumb else .002)
			var radius := (.013 if thumb else .010) - (.004 if k==2 else 0.)
			var origin := Vector2(pos.x,pos.z).length()
			var low := angle
			var high := 2.45
			var aim := pos
			for i in 10:
				var a := (low+high)*.5
				var x := cos(a)
				var z := sin(a)
				var arc: float
				if round_item:
					arc = sqrt(maxf(.0001,pow(size.x+radius,2.)-target_y*target_y))
				else:
					var ax := x/maxf(.033,size.x+radius)
					var az := z/maxf(.03,size.z+radius)
					arc = pow(pow(ax,4.)+pow(az,4.),-.25)
				arc = clampf(arc,origin-length*.72,origin+length*.72)
				aim = Vector3(side*arc*x,target_y,forward*arc*z)
				if aim.distance_squared_to(pos)<length*length:
					low = a
				else:
					high = a
			if aim.x*side<limit:
				aim.x = side*limit
				aim.z = pos.z+forward*sqrt(maxf(.00001,length*length-pow(aim.x-pos.x,2.)-pow(target_y-pos.y,2.)))
			var y := (pos-aim).normalized()
			var z := (Vector3.UP*forward).slide(y).normalized()
			var basis := Basis(y.cross(z),y,z)
			result.append((parent.transposed()*basis).get_rotation_quaternion())
			parent = basis
			pos -= y*length
			angle = atan2(forward*pos.z,absf(pos.x))
