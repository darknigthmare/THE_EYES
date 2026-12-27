extends Node3D
## Cosmetic articulated costume. All transforms are local to the visible body.
## World collisions, camera and the gaze target stay on EyesSurvivor.

const CostumeMesh = preload("res://scripts/costume_mesh.gd")
const LEG := 0.422
const PALETTE := {"Veil":"30433e","Tinker":"534133","Runner":"483844","Keeper":"384952"}

# Only neutral geometry is shared. Each actor has its own joints and pose.
static var _costumes: Dictionary = {}
var joints: Array[Node3D] = []
var skeleton := Skeleton3D.new()
var builder: CostumeMesh
var hips: Node3D
var spine: Node3D
var skull: Node3D
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var boots: Array[Node3D] = []
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var wrists: Array[Node3D] = []
var tails: Array[Node3D] = []
var hems: Array[Node3D] = []
var hem_speed := [Vector2.ZERO,Vector2.ZERO]
var breath := 0.0
var duck := 0.0
var prone := 0.0
var reach := 0.0
var recoil := 0.0
var airborne := 0.0
var landing := 0.0
var previous_fall := 0.0
var lean_side := 0.0

var cloth: StandardMaterial3D
var trim: StandardMaterial3D
var hide := EyesArena.material(Color("241e1b"),0.54)
var dark := EyesArena.material(Color("16191b"),0.87)
var edging := EyesArena.material(Color("49372c"),0.64)
var bone := EyesArena.material(Color("b2a68e"),0.58)
var brass := EyesArena.material(Color("997549"),0.4,0.65)
var shadow := EyesArena.material(Color("070807"),0.4)

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.position = at
	parent.add_child(joint)
	joints.append(joint)
	return joint

func _strip(parent: Node3D, at: Vector3, size: Vector3, mat: StandardMaterial3D, angles := Vector3.ZERO) -> void:
	if builder:
		builder.piece(parent,builder.cube,at,size,mat,angles)

func _oval(parent: Node3D, at: Vector3, radii: Vector3, mat: StandardMaterial3D, angles := Vector3.ZERO) -> void:
	if builder:
		builder.piece(parent,builder.sphere,at,radii,mat,angles)

func _sew(parent: Node3D, profile: Array, mat: StandardMaterial3D, fold: float = 0.025, hem: Node3D = null) -> void:
	if builder:
		builder.sew(parent,profile,mat,fold,hem)

func _welt(parent: Node3D, a: Vector3, b: Vector3, width: float, mat: StandardMaterial3D) -> void:
	var turn := Quaternion(Vector3.UP,(b-a).normalized())
	_strip(parent,(a+b)*0.5,Vector3(width,a.distance_to(b)+0.002,0.008),mat,turn.get_euler())

func _bind_costume(key: String) -> void:
	add_child(skeleton)
	for i in joints.size():
		var parent := joints.find(joints[i].get_parent())
		skeleton.add_bone("Pivot_%02d" % i)
		if parent >= 0:
			skeleton.set_bone_parent(i,parent)
		skeleton.set_bone_rest(i,joints[i].transform)
		skeleton.reset_bone_pose(i)
	if builder:
		_costumes[key] = builder.finish()
		builder = null
	var costume := MeshInstance3D.new()
	costume.name = "Costume"
	costume.mesh = _costumes[key]
	costume.skin = skeleton.create_skin_from_rest_transforms()
	costume.skeleton = NodePath("..")
	costume.custom_aabb = AABB(Vector3(-0.9,-0.25,-1.25),Vector3(1.8,2.25,2.4))
	skeleton.add_child(costume)

func build(role: String, color: Color, alternate: bool) -> void:
	name = "Wardrobe"
	breath = 1.6*PALETTE.keys().find(role)
	cloth = EyesArena.material(Color(PALETTE[role]).darkened(0.13 if alternate else 0.0),0.92)
	trim = EyesArena.material(color.lerp(Color("715643"),0.46),0.76)
	var key := role + ("_alt" if alternate else "") + color.to_html(false)
	if not _costumes.has(key):
		builder = CostumeMesh.new(joints)
	hips = _joint(self,Vector3(0,0.92,0))
	spine = _joint(hips,Vector3.ZERO)
	spine.scale.x = 1.08 if alternate else 1.0
	_oval(hips,Vector3.ZERO,Vector3(0.187,0.117,0.135),dark)
	_sew(spine,[[0.048,0.169,0.115],[0.104,0.16,0.113],[0.12,0.155,0.112],
			[0.14,0.16,0.12],[0.16,0.159,0.108],[0.187,0.167,0.121],[0.201,0.163,0.117],
			[0.23,0.165,0.123],[0.34,0.186,0.141],[0.4,0.191,0.134],[0.47,0.204,0.114],
			[0.505,0.18,0.101],[0.54,0.09,0.084]],cloth,0.042)
	_welt(spine,Vector3(0,0.105,-0.117),Vector3(0,0.338,-0.144),0.022,edging)
	_welt(spine,Vector3(0,0.338,-0.144),Vector3(0,0.472,-0.119),0.022,edging)
	_sew(spine,[[0.047,0.174,0.122],[0.106,0.165,0.12]],hide,0.0)
	_strip(spine,Vector3(0,0.078,-0.123),Vector3(0.077,0.05,0.012),brass)
	_strip(spine,Vector3(0,0.078,-0.13),Vector3(0.047,0.028,0.004),dark)
	for i in 4:
		_oval(spine,Vector3(0,0.19+i*0.075,-[0.127,0.139,0.15,0.136][i]),Vector3(0.01,0.01,0.006),brass)
	_sew(spine,[[0.456,0.108,0.112],[0.485,0.134,0.127],[0.504,0.124,0.126],
			[0.529,0.135,0.125],[0.568,0.096,0.102],[0.64,0.085,0.08]],trim if alternate else dark,0.05)
	_mask(role,alternate)
	for side in [-1,1]:
		_limb(side,role)
		_harness(side,role)
	if builder:
		builder.sew(hips,[[-0.078,0.229,0.168],[-0.066,0.226,0.167],[-0.029,0.212,0.159],
				[0.018,0.194,0.137],[0.06,0.169,0.117]],cloth,0.023,null,thighs)
	_kit(role)
	_bind_costume(key)

func _kit(role: String) -> void:
	if role == "Keeper":
		# Gusseted canvas satchel, flap, fastening tabs and a dark field cross.
		var bag := _joint(hips,Vector3(0.118,0.02,0.14))
		bag.rotation.y = 0.25
		_sew(bag,[[-0.117,0.07,0.04],[-0.102,0.112,0.06],[0.059,0.107,0.056],
				[0.1,0.108,0.054],[0.116,0.045,0.017]],bone)
		_sew(bag,[[0.037,0.116,0.069],[0.089,0.113,0.067],[0.11,0.097,0.046]],edging)
		_strip(bag,Vector3(0,-0.026,0.062),Vector3(0.093,0.025,0.008),cloth)
		_strip(bag,Vector3(0,-0.026,0.063),Vector3(0.025,0.101,0.008),cloth)
		for side in [-1,1]:
			_strip(bag,Vector3(0.077*side,0.021,0.045),Vector3(0.026,0.104,0.016),hide)
			_strip(bag,Vector3(0.077*side,0.026,0.056),Vector3(0.031,0.021,0.009),brass)
	elif role == "Tinker":
		var pack := _joint(spine,Vector3(0,0.294,0.155))
		_sew(pack,[[-0.19,0.114,0.039],[-0.17,0.156,0.068],[0.144,0.152,0.068],
				[0.177,0.14,0.057],[0.185,0.068,0.029]],hide)
		for x in [-0.084,0.0,0.084]:
			var tube := _joint(pack,Vector3(x,0.024,0.072))
			_sew(tube,[[-0.149,0.011,0.011],[-0.139,0.035,0.035],[0.115,0.035,0.035],
					[0.128,0.023,0.023],[0.151,0.022,0.022],[0.152,0.003,0.003]],brass,0.0)
			_sew(tube,[[0.084,0.036,0.036],[0.099,0.036,0.036]],dark,0.0)
			_strip(tube,Vector3(0,0.157,0),Vector3(0.052,0.012,0.021),edging)
		_strip(pack,Vector3(0,-0.06,0.1),Vector3(0.27,0.045,0.023),edging)
		_oval(pack,Vector3(0,-0.06,0.12),Vector3(0.048,0.048,0.019),brass)
		_oval(pack,Vector3(0,-0.06,0.129),Vector3(0.037,0.037,0.014),bone)
		_strip(pack,Vector3(0.008,-0.05,0.144),Vector3(0.005,0.031,0.004),dark,Vector3(0,0,-0.68))
	elif role == "Veil":
		_sew(spine,[[0.379,0.237,0.155],[0.393,0.235,0.152],[0.454,0.229,0.143],
				[0.492,0.212,0.131],[0.531,0.16,0.117],[0.559,0.112,0.094]],cloth,0.065)
		_sew(spine,[[0.38,0.239,0.158],[0.394,0.24,0.156]],trim,0.057)
		_oval(spine,Vector3(0,0.439,-0.151),Vector3(0.032,0.03,0.011),brass)

func _mask(role: String, alternate: bool) -> void:
	skull = _joint(spine,Vector3(0,0.66,-0.03))
	var hood := role == "Veil"
	var cowl := _joint(skull,Vector3(0,0,0.031))
	cowl.scale = Vector3(1.19,1.14,1.15) if hood else Vector3.ONE
	_sew(cowl,[[-0.154,0.075,0.076],[-0.108,0.103,0.101],
			[0.023,0.117,0.121],[0.097,0.101,0.114],[0.137,0.066,0.082],
			[0.157,0.004,0.004]],cloth if hood else dark)
	# Fitted funerary mask, raised nose bridge, sunken sockets and laced mouth.
	var face := _joint(skull,Vector3(0,0,-0.067))
	var ceramic := bone if role != "Runner" else hide
	_sew(face,[[-0.129,0.015,0.03,-0.018],[-0.113,0.043,0.051,-0.016],
			[-0.088,0.065,0.069,-0.007],[-0.054,0.073,0.073],[-0.021,0.093,0.082],
			[0.006,0.093,0.076],[0.024,0.098,0.071],[0.042,0.1,0.088],
			[0.075,0.093,0.083],[0.103,0.073,0.064],[0.127,0.014,0.014]],ceramic,0.0)
	_oval(face,Vector3(0,0.0,-0.083),Vector3(0.013,0.049,0.018),ceramic,Vector3(0.22,0,0))
	_oval(face,Vector3(0,-0.036,-0.093),Vector3(0.019,0.013,0.016),ceramic)
	_sew(cowl,[[0.002,0.12,0.125],[0.027,0.12,0.125]],hide,0.0)
	for side in [-1,1]:
		var socket := _joint(face,Vector3(side*0.043,0.014,-0.064))
		socket.rotation = Vector3(0,-side*0.34,side*0.14)
		_oval(face,Vector3(0.085*side,0.014,-0.044),Vector3(0.012,0.012,0.009),brass)
		var goggles := role == "Tinker"
		if goggles:
			_oval(socket,Vector3(0,0,-0.014),Vector3(0.042,0.039,0.027),brass)
		else:
			_oval(socket,Vector3(0,0.025,-0.008),Vector3(0.044,0.014,0.013),ceramic)
			_oval(socket,Vector3(0,-0.029,-0.006),Vector3(0.038,0.019,0.013),ceramic,Vector3(0,0,side*0.23))
		_oval(socket,Vector3(0,0,-0.031 if goggles else -0.006),Vector3(0.033,0.03 if goggles else 0.014,0.014),shadow)
		if role == "Runner":
			_welt(face,Vector3(0.026*side,-0.019,-0.082),Vector3(0.059*side,-0.046,-0.049),0.008,bone)
		_oval(face,Vector3(side*0.011,-0.043,-0.102),Vector3(0.005,0.004,0.003),shadow)
		if alternate:
			_strip(face,Vector3(side*0.044,-0.037,-0.071),Vector3(0.009,0.06,0.011),trim,Vector3(-0.22,0,0))
	for index in range(-2,3):
		_strip(face,Vector3(0.012*index,-0.071,-0.076+index*index*0.0014),
				Vector3(0.005,0.023-absf(index)*0.004,0.009),brass if alternate else shadow,Vector3(0,0,index*0.13))

func _harness(side: int, role: String) -> void:
	var length := 0.42 if role == "Veil" else (0.27 if role == "Keeper" else 0.2)
	var width := 0.095 if role == "Veil" else 0.033
	var tail := _joint(hips,Vector3(0.087*side,0.054,0.1))
	var hem := _joint(tail,Vector3(0,-length*0.49,0))
	tails.append(tail)
	hems.append(hem)
	tail.rotation.z = side*0.048
	# Wrap over the jacket at the waist, then hang freely below the hem.
	_sew(tail,[[-length,width,0.006,0.05],[-length*0.92,width,0.007,0.051],
			[-length*0.69,width,0.008,0.06],[-length*0.46,width*0.97,0.009,0.067],
			[-length*0.23,width*0.94,0.011,0.05],[0,width*0.92,0.011]],
			cloth if role == "Veil" else trim,0.035,hem)
	if role != "Veil":
		var route := [Vector3(0.065*side,0.104,-0.116),Vector3(0.099*side,0.312,-0.126),
				Vector3(0.136*side,0.465,-0.095),Vector3(0.128*side,0.513,-0.041),
				Vector3(0.128*side,0.513,0.043),Vector3(0.123*side,0.462,0.101),
				Vector3(0,0.335,0.148+side*0.005),Vector3(-0.109*side,0.216,0.103),Vector3(-0.102*side,0.104,0.098)]
		if builder:
			builder.strap(spine,route,hide)
		var angle := Vector3(0.19,0,-side*0.235)
		_strip(spine,Vector3(0.118*side,0.389,-0.116),Vector3(0.051,0.038,0.011),brass,angle)
		_strip(spine,Vector3(0.118*side,0.389,-0.122),Vector3(0.036,0.022,0.008),edging,angle)
		_strip(spine,Vector3(0.075*side,0.12,-0.121),Vector3(0.056,0.031,0.012),edging,angle)

func _limb(side: int, role: String) -> void:
	var arm := _joint(spine,Vector3(side*0.209,0.441,0))
	arms.append(arm)
	_sew(arm,[[-0.318,0.05,0.05],[-0.265,0.058,0.06],[-0.24,0.069,0.071],
			[-0.221,0.062,0.065],[-0.204,0.067,0.069],[-0.184,0.061,0.062],
			[-0.09,0.071,0.075],[-0.061,0.068,0.071],[-0.02,0.08,0.083],
			[0.032,0.067,0.071],[0.062,0.044,0.044],[0.073,0.005,0.005]],cloth)
	_sew(arm,[[-0.171,0.074,0.076],[-0.121,0.075,0.078]],trim)
	var elbow := _joint(arm,Vector3(0,-0.286,0))
	elbows.append(elbow)
	_oval(elbow,Vector3.ZERO,Vector3(0.059,0.06,0.059),hide)
	_sew(elbow,[[-0.273,0.039,0.037],[-0.202,0.043,0.046],[-0.196,0.049,0.051],
			[-0.114,0.054,0.055],[-0.052,0.063,0.062],[0,0.059,0.057],[0.032,0.021,0.023]],hide)
	_glove(elbow,side)
	var thigh := _joint(hips,Vector3(side*0.099,0,0))
	thighs.append(thigh)
	_sew(thigh,[[-0.452,0.062,0.066],[-0.39,0.07,0.081],[-0.326,0.086,0.087],
			[-0.313,0.078,0.085],[-0.191,0.092,0.106],[-0.082,0.098,0.113],[0.025,0.082,0.096]],dark)
	var shin := _joint(thigh,Vector3(0,-LEG,0))
	shins.append(shin)
	_oval(shin,Vector3.ZERO,Vector3(0.072,0.082,0.078),dark)
	_sew(shin,[[-0.423,0.05,0.056],[-0.26,0.06,0.071],[-0.165,0.073,0.083],
			[-0.125,0.072,0.082],[-0.054,0.068,0.069],[0.009,0.069,0.079],[0.053,0.037,0.045]],dark)
	_sew(shin,[[-0.44,0.054,0.065],[-0.348,0.068,0.074],[-0.317,0.062,0.071],
			[-0.206,0.078,0.088],[-0.184,0.079,0.09]],hide)
	if role == "Runner":
		_oval(shin,Vector3(0,0,-0.067),Vector3(0.071,0.088,0.03),trim)
	var boot := _joint(shin,Vector3(0,-LEG,0))
	boots.append(boot)
	_sew(boot,[[-0.096,0.005,0.005,-0.052],[-0.095,0.074,0.141,-0.052],
			[-0.072,0.076,0.142,-0.052],[-0.066,0.071,0.137,-0.052]],dark,0.0)
	_sew(boot,[[-0.071,0.073,0.14,-0.052],[-0.041,0.071,0.138,-0.053],
			[-0.021,0.066,0.124,-0.039],[0.004,0.059,0.094,-0.021],
			[0.034,0.056,0.072,-0.006],[0.062,0.051,0.062]],hide,0.0)
	_sew(shin,[[-0.268,0.077,0.086],[-0.247,0.078,0.088]],edging,0.0)
	_strip(shin,Vector3(side*0.076,-0.256,-0.015),Vector3(0.009,0.03,0.037),brass)
	for i in 3:
		_strip(boot,Vector3(0,-0.012+i*0.016,-0.137+i*0.018),Vector3(0.066,0.007,0.008),edging,Vector3(0,0,0.13 if i == 1 else -0.13))

func _glove(elbow: Node3D, side: int) -> void:
	_sew(elbow,[[-0.247,0.049,0.048],[-0.219,0.05,0.052]],edging,0)
	_strip(elbow,Vector3(0.048*side,-0.233,0),Vector3(0.008,0.021,0.032),brass)
	var hand := _joint(elbow,Vector3(0,-0.253,0))
	wrists.append(hand)
	_sew(hand,[[-0.094,0.021,0.041],[-0.073,0.028,0.049],[-0.034,0.029,0.046],
			[-0.01,0.031,0.038],[0.022,0.029,0.032]],hide,0.01)
	for i in 4:
		var z := -0.034 + i*0.023
		var length: float = [0.033,0.037,0.033,0.027][i]
		_oval(hand,Vector3(0,-0.081-length*0.64,z),Vector3(0.014,length,0.012),dark,Vector3(0.069,0,-side*0.16))
		_oval(hand,Vector3(-0.013*side,-0.081-length*1.67,z),Vector3(0.012,0.023,0.011),hide,Vector3(0,0,-side*0.72))
	_oval(hand,Vector3(-0.022*side,-0.056,-0.044),Vector3(0.017,0.041,0.017),hide,Vector3(0.31,0,-side*0.44))

# The ankles follow alternating lift and stance arcs. Solve both leg angles
# from the desired foot position so crouching never scales bones or boots.
func _leg(index: int, step: float, lift: float) -> void:
	var ahead := step + duck*0.15 - prone*0.43
	var drop := hips.position.y - 0.098 - lift - prone*0.111
	var bend := acos(clampf(Vector2(ahead,drop).length()/(2.0*LEG),0.0,1.0))
	var pitch := atan2(ahead,drop)
	thighs[index].rotation.x = pitch + bend
	shins[index].rotation.x = -2.0*bend
	boots[index].rotation.x = bend - pitch + 0.24*step - 1.07*prone

# Two damped hinges per loose panel. Integration is bounded on slow frames
# and the upper hinge cannot pass through a leg swinging behind the pelvis.
func _drape(index: int, step: float, walk: float, delta: float, reduced: bool) -> void:
	var rest := -0.13 - 0.44*duck - 0.61*prone
	var angles := Vector2(rest,0)
	var rate := Vector2.ZERO
	if not reduced:
		var target := Vector2(rest - 0.41*walk + step*0.68 - 0.24*airborne,0.12*walk-0.65*step)
		angles = target
		if delta > 0.0 and delta < 0.25:
			angles = Vector2(tails[index].rotation.x,hems[index].rotation.x)
			rate = hem_speed[index]
			var substeps := ceili(delta * 100.0)
			var dt := delta/substeps
			for i in substeps:
				var torque := (target-angles)*Vector2(184,115) - rate*Vector2(17,12)
				torque.y -= 0.35*torque.x
				rate += torque*dt
				angles += rate*dt
		angles.x = clampf(angles.x,-1.4,minf(0.0,thighs[index].rotation.x-0.05))
		angles.y = clampf(angles.y,-0.61,0.63)
	hem_speed[index] = rate
	tails[index].rotation.x = angles.x
	hems[index].rotation = Vector3(angles.y,0,-0.7*lean_side)

func _impulses(actor, delta: float, reduced: bool) -> void:
	var velocity: Vector3 = actor.velocity
	var flying: bool = actor.active and not actor.is_on_floor() and not actor.downed and (absf(velocity.y)>0.42 or airborne>0.1)
	airborne = move_toward(airborne,1.0 if flying else 0.0,delta*8.0)
	if reduced or actor.downed or not actor.active:
		previous_fall = 0.0
		landing = 0.0
		recoil = 0.0
		lean_side = 0.0
		return
	if actor.is_on_floor() and previous_fall > 2.0:
		landing = minf(previous_fall*0.16,1.0)
	previous_fall = -velocity.y
	landing = maxf(0,landing-delta*4.2)
	recoil = maxf(0,recoil-delta*3.1)
	var lateral := clampf(velocity.dot(actor.global_basis.x)*0.043,-0.19,0.19)
	lean_side = lerpf(lean_side,lateral,minf(1,delta*9))

func pose(actor, delta: float) -> float:
	var reduced: bool = actor.motion_reduced
	_impulses(actor,delta,reduced)
	var amount := 1.0 if reduced else clampf(delta*11.0,0.0,1.0)
	var speed := Vector2(actor.velocity.x,actor.velocity.z).length() if actor.active else 0.0
	var walk := clampf(speed/3.5,0.0,1.0)
	var run := smoothstep(4.0,7.0,speed)
	duck = lerpf(duck,1.0 if actor.crouching and not actor.downed else 0.0,amount)
	prone = lerpf(prone,1.0 if actor.downed else 0.0,amount)
	reach = lerpf(reach,1.0 if actor.carrying >= 0 and not actor.downed else 0.0,amount)
	var phase: float = actor.bob_time * 1.38
	var swing := sin(phase) * walk
	var sway := 0.0
	var inhale := 0.0
	if not reduced:
		var fatigue: float = 1.0-actor.stamina/actor.params.stamina
		breath += delta * (1.8 + walk*0.6 + fatigue*1.6)
		sway = cos(phase)*walk*(1.0-airborne)
		inhale = sin(breath) * (0.016 + 0.028*fatigue)
	var height := 0.933 - 0.387*duck - 0.433*prone
	height -= (0.036 + 0.061*run)*walk + 0.022*absf(sway) + 0.11*landing
	hips.position = Vector3(sway*0.025,height,0.15*duck + 0.12*prone)
	var lean := -0.084 - 0.87*duck - 1.27*prone - (0.062*walk + 0.17*run)*(1.0-duck)
	lean += 0.14*recoil - 0.16*landing
	spine.rotation = Vector3(lean+inhale,sway*0.12+recoil*0.24,sway*0.037+prone*0.095-lean_side)
	skull.rotation = Vector3(-lean*0.85-0.058-0.78*prone-inhale*0.5+recoil*0.23,-sway*0.09,lean_side*0.7)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var step := lerpf(swing*side*(0.255 + 0.103*run),0.17*side,airborne)
		var lift := maxf(0.0,cos(phase)*side)*walk*(0.125 + 0.095*run)
		_leg(i,step,lerpf(lift,0.169 + side*0.078,airborne))
		var pitch := -0.12 - 1.42*step - airborne*0.28
		var bend := 0.31 + 0.44*walk + 0.31*run + 0.46*recoil
		pitch = lerpf(pitch,0.42,reach)
		bend = lerpf(bend,1.12,reach)
		arms[i].rotation = Vector3(lerpf(pitch,0.19,prone)-lean,0,side*(0.12+duck*0.18+0.29*airborne))
		elbows[i].rotation = Vector3(lerpf(bend,0.57,prone),0,-side*reach*0.56)
		wrists[i].rotation = Vector3(-step*0.35-0.24*reach,side*0.43*reach,-side*0.08)
		_drape(i,step,walk,delta,reduced)
	skeleton.set_bone_pose_position(0,hips.position)
	for j in joints.size():
		skeleton.set_bone_pose_rotation(j,joints[j].quaternion)
	return height + 1.02 - 0.23*duck - 0.52*prone
