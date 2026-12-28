extends Node3D
## Evaluate all joint positions in creature space. The same poses drive
## the skinned garment, cast mask, instanced tendons and articulated props.
const Hide = preload("res://scripts/hunter_hide.gd")
const Wardrobe = preload("res://scripts/hunter_wardrobe.gd")
const INK := Color("1f1b1a")
const TENDON := Color("77564a")
const IVORY := Color("c2b9a2")
const HIDE := Color("49423c")
const BRASS := Color("af8053")
const OXIDE := Color("5b3324")
const CORE := {"Hollow":"db8757","Listener":"b7d6ca","Seamstress":"d1906b","Usher":"f1c170","Reflection":"a8c6c4"}

var parts := MultiMesh.new()
var used := 0
var kind: String
var heart: MeshInstance3D
var ears: Array[MeshInstance3D] = []
var phase := 0.0
var body: Node3D
var mask: MeshInstance3D
var suit: Hide
var coat: MeshInstance3D
var lining: ShaderMaterial
var echo
var gait := 0.0
var elapsed := 0.0


func build(arena: EyesArena, name_of_form: String) -> void:
	kind = name_of_form
	name = kind
	body = Node3D.new()
	add_child(body)
	var unit := SphereMesh.new()
	unit.radius = 1.0
	unit.height = 2.0
	unit.radial_segments = 14
	unit.rings = 11
	parts.transform_format = MultiMesh.TRANSFORM_3D
	parts.use_colors = true
	parts.mesh = unit
	parts.instance_count = 112
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://assets/materials/husk.gdshader")
	skin.set_shader_parameter("tissue",preload("res://assets/materials/oxide_base.png"))
	skin.set_shader_parameter("relief",preload("res://assets/materials/oxide_normal.png"))
	arena._place_batch(body,"Tissue",Vector3.ZERO,parts,skin)
	heart = arena.sphere(Vector3.ZERO,1.0,arena.material(Color(CORE[kind]),0.19,0.12,0.55),body)
	heart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind != "Usher":
		var core: ShaderMaterial = skin.duplicate()
		core.set_shader_parameter("surface",4)
		heart.material_override = core
	if kind == "Listener":
		var membrane: ShaderMaterial = skin.duplicate()
		membrane.set_shader_parameter("surface",5)
		for i in 2:
			var ear := MeshInstance3D.new()
			ear.mesh = Wardrobe.ear()
			ear.material_override = membrane
			body.add_child(ear)
			ears.append(ear)
	else:
		mask = MeshInstance3D.new()
		var glaze: ShaderMaterial = skin.duplicate()
		glaze.set_shader_parameter("surface",1)
		mask.mesh = Wardrobe.mask(kind)
		mask.material_override = glaze
		body.add_child(mask)
		if kind != "Reflection":
			suit = Hide.new()
			body.add_child(suit)
			var fabric: ShaderMaterial = skin.duplicate()
			fabric.set_shader_parameter("surface",3)
			suit.build(kind,fabric)
			coat = MeshInstance3D.new()
			lining = skin.duplicate()
			lining.set_shader_parameter("surface",2)
			coat.material_override = lining
			coat.mesh = Wardrobe.coat(kind)
			body.add_child(coat)
	if kind == "Reflection":
		# A shadow borrows a coat, never a name, player body, tag or map dot.
		echo = preload("res://scripts/survivor_rig.gd").new()
		body.add_child(echo)
		echo.build("Veil",EyesSurvivor.ARCHETYPES.Veil.color,false)
		echo.choose_detail(10.0*10.0,80)
		echo.pose({"motion_reduced":true,"active":false,"velocity":Vector3.ZERO,"downed":false,
			"crouching":false,"carrying":-1,"health":100.0,"global_basis":Basis.IDENTITY,
			"stamina":100.0,"params":{"stamina":100.0},"bob_time":0.0},0.0)
		echo.set_physics_process(false)
	pose(0.0,0.0,"arrive",0.0,false)


func _oval(p: Vector3, r: Vector3, tint: Color, axes := Basis.IDENTITY) -> void:
	parts.set_instance_transform(used,Transform3D(axes.scaled_local(r),p))
	parts.set_instance_color(used,tint)
	used += 1


func _link(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var turn := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	_oval((a+b)*0.5,Vector3(width,a.distance_to(b)*0.57,width),color,turn)


func _mask(skull: Vector3, gape: float) -> void:
	mask.position = skull
	mask.rotation = Vector3(0.13+0.21*gape,0.06*cos(elapsed*1.72),-0.18 if kind == "Hollow" else 0.045)
	# Recessed material is visible through the lids and hanging jaw.
	_oval(skull+mask.basis*Vector3(0,0.009,-0.072),Vector3(0.078,0.105,0.051),INK,mask.basis)
	_oval(skull+mask.basis*Vector3(0,-0.09,-0.116),Vector3(0.042,0.063,0.017),INK,mask.basis)
	for side: int in [-1,1]:
		var neck := skull+mask.basis*Vector3(side*0.085,-0.022,-0.046)
		_link(neck,skull+Vector3(side*0.063,-0.27,0.076),0.022,OXIDE)
		for j in 4:
			var root := skull+mask.basis*Vector3(side*(0.012+0.006*j),-0.082,-0.123)
			_link(root,root+mask.basis*Vector3(0,-0.024,-0.005),0.006,IVORY)


func _upright(walk: float, tell: float, reach: float, breath: float) -> void:
	var tailor := kind == "Seamstress"
	var guard := kind == "Usher"
	var hips := Vector3(0.049*walk,0.99+0.041*absf(walk),0.09)
	var chest := hips+Vector3(-0.087*walk,0.61+breath-0.18*tell,0.031+0.11*tell-0.36*reach)
	var skull := chest+Vector3(0.032*walk,0.326 if guard else 0.257,-0.08 if guard else -0.247)
	coat.position = chest+Vector3.UP*0.21
	lining.set_shader_parameter("trail",Vector3(walk*0.167,0,hips.z-chest.z+walk*0.048))
	suit.fit(Hide.CHEST,chest,hips)
	_link(chest+Vector3.UP*0.11,skull,0.09,TENDON)
	_mask(skull,tell+reach)
	for side: int in [-1,1]:
		var hip := hips+Vector3.RIGHT*side*0.119
		var knee := Vector3(side*0.183,0.52,-0.112-0.242*walk*side)
		var lift := maxf(0.0,cos(phase)*side)*gait
		var foot := Vector3(side*0.168,0.071+0.169*lift,-walk*side*0.38)
		var hinge := 0 if side < 0 else 4
		suit.fit(hinge+2,hip,knee)
		suit.fit(hinge+3,knee,foot)
		_oval(foot+Vector3.FORWARD*0.04,Vector3(0.083,0.067,0.161),INK)
		_oval(foot+Vector3(0,-0.032,-0.06),Vector3(0.089,0.028,0.165),HIDE)
		var clavicle := chest+Vector3(0.273*side,0.098,0)
		_link(chest,clavicle,0.118,INK)
		var elbow := clavicle+Vector3((0.11+0.22*tell)*side,-0.44+0.31*tell+0.3*reach,0.082+walk*side*0.179-0.45*reach)
		var hand := elbow+Vector3(-side*0.11,-0.391+0.72*tell+0.26*reach,-0.26-0.27*reach)
		if guard:
			hand += Vector3(0,0.27*side-0.18,-0.09)
		elif tailor:
			hand.x += side*(0.13+tell*0.19)
			hand.y += 0.29*side
		# Preserve bone lengths as both hands lift into the telegraph.
		elbow = clavicle+(elbow-clavicle).normalized()*0.48
		hand = elbow+(hand-elbow).normalized()*0.43
		suit.fit(hinge,clavicle,elbow)
		suit.fit(hinge+1,elbow,hand)
		_oval(hand,Vector3(0.061,0.091,0.046),HIDE)
		_link(hand,hand+Vector3(-0.09*side,-0.073,-0.064),0.022,TENDON)
		for i in 4:
			var width := i-1.5
			var knuckle := hand+Vector3(width*0.031,-0.085,-0.034)
			var curl := knuckle+Vector3(width*0.012,-0.068+reach*0.06,-0.055-0.096*reach)
			var tip := curl+Vector3(-0.018*side,-0.045+0.006*i,0.043-0.086*reach)
			_link(hand,knuckle,0.018,HIDE)
			_link(knuckle,curl,0.013,TENDON)
			_link(curl,tip,0.009,IVORY.darkened(0.35))
		if tailor:
			var needle := hand+Vector3(0.08*side,0.04,-0.48)
			_link(hand,needle,0.014,IVORY)
			_link(needle,clavicle,0.005,OXIDE)
			for pin in 6:
				var knot := skull+Vector3(side*(0.088+pin*0.009),0.1-0.014*pin,-0.023+0.015*pin)
				var end := chest+Vector3(side*(0.17+pin*0.012),-0.116+0.067*cos(pin),-0.16)
				_link(knot,end,0.016,HIDE)
				_link(end,elbow,0.005,OXIDE)
				if pin%2:
					_oval(end,Vector3.ONE*0.013,BRASS)
		elif guard and side == 1:
			heart.position = hand-Vector3.UP*0.26
			_link(hand,heart.position,0.015,BRASS)
			for signum: int in [-1,1]:
				_oval(heart.position+Vector3.UP*signum*0.11,Vector3(0.108,0.039,0.108),BRASS)
				for depth: int in [-1,1]:
					var rail := heart.position+Vector3(signum*0.052,0,depth*0.069)
					_link(rail+Vector3.UP*0.11,rail-Vector3.UP*0.11,0.009,INK)
	if guard:
		_oval(skull+Vector3.UP*0.132,Vector3(0.274,0.036,0.249),INK)
		_oval(skull+Vector3.UP*0.22,Vector3(0.187,0.118,0.172),HIDE)
		heart.scale = Vector3(0.068,0.12,0.068)
	else:
		heart.position = chest+Vector3(-0.024,-0.116,-0.173)
		heart.rotation.z = -0.39
		var pulse := maxf(0.,sin(elapsed*8.15))
		heart.scale = Vector3(0.059,0.077,0.052)*(0.93+tell*0.17+0.096*pulse)
		for tube in 4:
			var start := heart.position+Vector3(0.023*tube-0.042,0.035,-0.012)
			_link(start,start+Vector3(0.037*tube-0.09,0.117,0.076),0.015,OXIDE)


func _listener(tell: float, reach: float, breath: float) -> void:
	var thorax := Vector3(0,0.55+breath+0.21*tell,0.055-0.45*reach)
	_oval(thorax,Vector3(0.245,0.193,0.475),HIDE)
	var head := thorax+Vector3(0,0.091+0.14*tell,-0.41)
	_oval(head,Vector3(0.235,0.178,0.17),TENDON)
	_oval(head+Vector3.FORWARD*0.13,Vector3(0.142,0.114,0.073),INK)
	heart.position = head+Vector3(0,-0.018,-0.174)
	heart.scale = Vector3(0.081,0.024+0.035*tell,0.031)
	for side: int in [-1,1]:
		# Two concave sensory fans rotate up when sound is located.
		var ear := head+Vector3(side*0.167,0.06,0.055)
		var turn := Basis(Vector3.RIGHT,0.23)*Basis(Vector3.BACK,-side*(1.46-0.68*tell+0.042*sin(2.6*elapsed+side)))
		var fan := ears[0 if side < 0 else 1]
		fan.transform = Transform3D(turn.scaled_local(Vector3(1.,1.+0.19*tell,1.)),ear)
		_link(ear,ear+turn*Vector3.UP*0.134,0.037,OXIDE)
		_oval(ear+turn*Vector3(0,0.156,0.037),Vector3(0.044,0.056,0.051),INK,turn)
		for i in range(-1,2):
			var swing := sin(phase+PI*i)*side*gait
			var base := thorax+Vector3(side*0.166,0,i*0.291)
			var elbow := base+Vector3(side*0.372,0.148-swing*0.14,0.232*i)
			var wrist := Vector3(side*0.795,0.21+0.08*swing,0.58*i+0.19*swing)
			var claw := wrist+Vector3(-side*0.111,-0.171,-0.21)
			claw.y = 0.031+maxf(0.0,cos(phase+PI*i)*side)*gait*0.116
			_link(base,elbow,0.074,INK)
			_oval(elbow,Vector3.ONE*0.057,HIDE)
			_link(elbow,wrist,0.047,IVORY.darkened(0.26))
			_link(elbow+Vector3.BACK*0.048,wrist+Vector3.BACK*0.033,0.016,OXIDE)
			_oval(wrist,Vector3.ONE*0.046,OXIDE)
			_link(wrist,claw,0.028,HIDE)
			_link(claw,claw+Vector3(0,0,-0.152),0.022,IVORY)
		for i in 6:
			var gum := head+Vector3(side*(0.012+i*0.021),0.092-i*0.007,-0.19+0.0014*i*i)
			var lower := gum+Vector3(0,-0.18+i*0.011,-0.007)
			_oval(gum,Vector3(0.019,0.027,0.034),OXIDE)
			_oval(lower,Vector3(0.016,0.021,0.034),OXIDE)
			_link(gum,gum+Vector3(0,-0.056-0.027*absf(sin(i)),-0.041),0.009,IVORY)
			_link(lower,lower+Vector3(0,0.045+0.013*cos(i),-0.033),0.008,IVORY)
	for i in 9:
		_oval(thorax+Vector3(0,0.15,0.079*i-0.3),Vector3(0.142,0.065,0.032),OXIDE)


func pose(delta: float, speed: float, state: String, progress: float, reduced: bool) -> void:
	used = 0
	if not reduced:
		elapsed += delta
	gait = minf(1.0,speed*0.41)
	phase += speed*delta*3.35
	var walk := sin(phase)*gait
	var tell := progress if state == "windup" else 0.0
	var reach := 1.0-progress if state == "strike" else 0.0
	var breath := 0.0 if reduced else 0.032*sin(elapsed*3.16)
	if kind == "Reflection":
		# Stationary limbs and a broken mask give away the gliding mimic.
		var face := Vector3(0,1.596,-0.105)
		mask.position = face
		mask.rotation.z = -0.07-0.31*tell
		_oval(face+Vector3(0,0.012,-0.071),Vector3(0.065,0.044,0.032),INK)
		heart.position = face+mask.basis*Vector3(0,-0.062,-0.103)
		heart.basis = mask.basis.scaled_local(Vector3(0.017,0.008+0.012*tell,0.017))
		body.rotation.x = -tell*0.17
	elif kind == "Listener":
		_listener(tell,reach,breath)
	else:
		_upright(walk,tell,reach,breath)
	parts.visible_instance_count = used
	var emerging := progress if state == "arrive" else 1.0
	var fading := progress if state == "dissolve" else 0.0
	body.position.y = 0.0 if reduced else -2.63*(1.0-emerging+fading)
