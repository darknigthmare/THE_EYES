extends Node3D
## Cosmetic articulated costume. All transforms are local to the visible body.
## World collisions, camera and the gaze target stay on EyesSurvivor.

const CostumeMesh = preload("res://scripts/costume_mesh.gd")
const LEG := 0.422
# Primary and alternate roster from the survivor chapter.
const PALETTE := {"Veil":"343d40","Tinker":"6c523b","Runner":"424c40","Keeper":"3a434c"}
const ALTERNATE := {"Veil":"2d3132","Tinker":"514438","Runner":"434849","Keeper":"603038"}

# Only neutral geometry is shared. Each actor has its own joints and pose.
static var _costumes: Dictionary = {}
var joints: Array[Node3D] = []
var skeleton := Skeleton3D.new()
var builders: Array[CostumeMesh] = []
var meshes: Array[ArrayMesh] = []
var costume := MeshInstance3D.new()
var expression: ShaderMaterial
var detail := 0
var hips: Node3D
var spine: Node3D
var skull: Node3D
var eyelids: Array[Node3D] = []
var brows: Array[Node3D] = []
var pupils: Array[Node3D] = []
var jaw: Node3D
var lip_corners: Array[Node3D] = []
var locks: Array[Node3D] = []
var hair_offset := Vector3.ZERO
var hair_speed := Vector3.ZERO
var last_motion := Vector3.ZERO
var last_turn := Vector3.ZERO
var focus := Vector2.ZERO
var exertion := 0.0
var injury := 0.0
var secondary := false
var identity := 0
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var boots: Array[Node3D] = []
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var wrists: Array[Node3D] = []
var fingers: Array[Node3D] = []
var thumbs: Array[Node3D] = []
var lamp_on := false
var tails: Array[Node3D] = []
var hems: Array[Node3D] = []
var tips: Array[Node3D] = []
var panel_length := 0.0
var panel_width := 0.0
var panel_query := PhysicsShapeQueryParameters3D.new()
var contact_due := false
const CLOTH_RADIUS := 0.019
var hem_speed := [Vector2.ZERO,Vector2.ZERO]
var breath := 0.0
var duck := 0.0
var care := 0.0
var prone := 0.0
var reach := 0.0
var recoil := 0.0
var fear := 0.0
var flinch := 0.0
var noticed := false
var airborne := 0.0
var landing := 0.0
var previous_fall := 0.0
var lean_side := 0.0

var cloth: StandardMaterial3D
var trim: StandardMaterial3D
var leather := EyesArena.material(Color("241e1b"),0.54)
var dark := EyesArena.material(Color("16191b"),0.87)
var edging := EyesArena.material(Color("49372c"),0.64)
var bone := EyesArena.material(Color("b2a68e"),0.58)
var brass := EyesArena.material(Color("997549"),0.4,0.65)

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.position = at
	parent.add_child(joint)
	joints.append(joint)
	return joint

func _strip(parent: Node3D, at: Vector3, size: Vector3, mat: StandardMaterial3D, angles := Vector3.ZERO) -> void:
	for builder in builders:
		builder.piece(parent,builder.cube,at,size,mat,angles)

func _oval(parent: Node3D, at: Vector3, radii: Vector3, mat: StandardMaterial3D, angles := Vector3.ZERO) -> void:
	for builder in builders:
		builder.piece(parent,builder.sphere,at,radii,mat,angles)

func _sew(parent: Node3D, profile: Array, mat: StandardMaterial3D, fold: float = 0.025, hem: Node3D = null) -> void:
	for builder in builders:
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
	if not builders.is_empty():
		for builder in builders:
			meshes.append(builder.finish())
		builders.clear()
		_costumes[key] = meshes
	else:
		meshes = _costumes[key]
	costume.name = "Costume"
	costume.mesh = meshes[0]
	# The neutral mesh is cached. Share the shader and textures but never
	# the live pupil response, even between two wearers of the same face.
	expression = meshes[0].surface_get_material(0).duplicate()
	expression.set_shader_parameter(&"alarm",0.0)
	costume.material_override = expression
	costume.skin = skeleton.create_skin_from_rest_transforms()
	costume.skeleton = NodePath("..")
	costume.custom_aabb = AABB(Vector3(-0.9,-0.25,-1.25),Vector3(1.8,2.25,2.4))
	skeleton.add_child(costume)

# Switch geometry on the same renderer and skin. The dead bands keep turns
# near a threshold from swapping meshes back and forth every frame.
func choose_detail(distance_squared: float, fov: float) -> void:
	var range_squared := distance_squared * tan(deg_to_rad(fov)*0.5)**2
	var level := detail
	if range_squared > 15.0**2:
		level = 2
	elif range_squared < 3.8**2:
		level = 0
	elif range_squared > 4.4**2 and range_squared < 13.0**2:
		level = 1
	elif range_squared <= 4.4**2:
		level = mini(detail,1)
	else:
		level = maxi(detail,1)
	if level != detail:
		detail = level
		costume.mesh = meshes[level]

func build(role: String, color: Color, alternate: bool) -> void:
	name = "Wardrobe"
	secondary = alternate
	identity = PALETTE.keys().find(role) + (4 if alternate else 0)
	breath = 1.6*identity
	cloth = EyesArena.material(Color(ALTERNATE[role] if alternate else PALETTE[role]),0.92)
	trim = EyesArena.material(color.lerp(Color("715643"),0.46),0.76)
	var key := role + ("_alt" if alternate else "") + color.to_html(false)
	if not _costumes.has(key):
		for level in 3:
			builders.append(CostumeMesh.new(joints,level))
	hips = _joint(self,Vector3(0,0.92,0))
	spine = _joint(hips,Vector3.ZERO)
	spine.scale.x = 1.08 if alternate else 1.0
	_oval(hips,Vector3.ZERO,Vector3(0.187,0.117,0.135),dark)
	_sew(spine,[[0.048,0.169,0.115],[0.104,0.16,0.113],[0.12,0.155,0.112],
			[0.14,0.16,0.12],[0.16,0.159,0.108],[0.187,0.167,0.121],[0.201,0.163,0.117],
			[0.23,0.165,0.123],[0.34,0.186,0.141],[0.4,0.191,0.134],[0.47,0.204,0.114],
			[0.487,0.181,0.106],[0.494,0.134,0.097],[0.518,0.092,0.081]],cloth,0.042)
	_welt(spine,Vector3(0,0.105,-0.117),Vector3(0,0.338,-0.147),0.023,edging)
	_welt(spine,Vector3(0,0.338,-0.147),Vector3(0,0.472,-0.122),0.023,edging)
	_sew(spine,[[0.047,0.174,0.122],[0.106,0.165,0.12]],leather,0.0)
	_strip(spine,Vector3(0,0.078,-0.123),Vector3(0.077,0.05,0.012),brass)
	_strip(spine,Vector3(0,0.078,-0.13),Vector3(0.047,0.028,0.004),dark)
	for i in 4:
		_oval(spine,Vector3(0,0.19+i*0.075,-[0.127,0.139,0.15,0.136][i]),Vector3(0.01,0.01,0.006),brass)
	var collar_color := ["302e28","34271f","252c26","222932","722f24","4c4434","2a2a27","322926"]
	var collar := EyesArena.material(Color(collar_color[identity]),0.87)
	# A folded storm collar turns over the sloping shoulder. The inner edge
	# meets the neck, while the outer seam clears the jacket and straps.
	if role != "Veil" or alternate:
		_sew(spine,[[0.466,0.103,0.102],[0.465,0.135,0.133],
				[0.47,0.148,0.14],[0.482,0.146,0.138],[0.497,0.141,0.131],
				[0.507,0.128,0.123],[0.512,0.125,0.12],[0.518,0.131,0.122],
				[0.528,0.121,0.116],[0.536,0.106,0.11],[0.545,0.11,0.106],
				[0.553,0.102,0.098],[0.561,0.079,0.084],[0.566,0.052,0.054],
				[0.552,0.039,0.033]],collar,0.019)
		_sew(spine,[[0.476,0.15,0.143],[0.48,0.149,0.142]],edging,0.019)
		for side in [-1,1]:
			_welt(spine,Vector3(0.007*side,0.478,-0.142),Vector3(0.012*side,0.53,-0.118),0.005,leather)
		_oval(spine,Vector3(0,0.485,-0.138),Vector3(0.006,0.006,0.004),brass)
	# A small enamel clasp is also the survivor's public ability tell.
	var pin := EyesArena.material(Color(color,0.82),0.38,0.24)
	var depth := -0.143 if role != "Veil" or alternate else -0.158
	_oval(spine,Vector3(0,0.464,depth),Vector3(0.015,0.018,0.007),edging)
	_oval(spine,Vector3(0,0.464,depth-0.005),Vector3(0.01,0.013,0.005),pin)
	_portrait()
	for side in [-1,1]:
		_limb(side,role)
		_harness(side,role)
	for builder in builders:
		builder.sew(hips,[[-0.078,0.229,0.168],[-0.066,0.226,0.167],[-0.029,0.212,0.159],
				[0.018,0.194,0.137],[0.06,0.169,0.117]],cloth,0.023,null,thighs)
	_kit(role)
	_bind_costume(key)

func _kit(role: String) -> void:
	if secondary:
		if role == "Keeper":
			_strip(hips,Vector3(0.167,0.038,-0.119),Vector3(0.106,0.162,0.042),leather)
			_strip(hips,Vector3(0.167,0.038,-0.123),Vector3(0.101,0.145,0.039),bone)
			_strip(hips,Vector3(0.167,0.038,-0.141),Vector3(0.098,0.16,0.006),edging)
			_strip(hips,Vector3(0.192,0.05,-0.146),Vector3(0.016,0.19,0.008),trim)
		elif role == "Runner":
			# The climbing rope is stitched to the pack, with no gameplay tether.
			for loop in 3:
				var rope := _joint(spine,Vector3(0.049,0.296,0.15+0.021*loop))
				rope.rotation.x = PI/2
				rope.scale.x = 0.69
				_sew(rope,[[-0.012,0.142,0.142],[0.0,0.154,0.154],[0.012,0.142,0.142],
						[0.014,0.131,0.131]],edging)
			_strip(spine,Vector3(0.049,0.424,0.193),Vector3(0.047,0.103,0.038),leather)
		elif role == "Tinker":
			_strip(spine,Vector3(0,0.152,0.14),Vector3(0.269,0.147,0.068),leather)
			_strip(spine,Vector3(0,0.19,0.181),Vector3(0.271,0.074,0.021),edging)
			_oval(spine,Vector3(0.078,0.236,-0.129),Vector3(0.036,0.036,0.011),brass)
			_oval(spine,Vector3(0.078,0.236,-0.136),Vector3(0.029,0.029,0.008),bone)
			var centre := Vector3(0.078,0.236,-0.145)
			for i in 12:
				var a := TAU*i/12.0
				_strip(spine,centre+Vector3(sin(a),cos(a),0)*0.024,Vector3(0.002,0.004,0.002),dark,Vector3(0,0,-a))
			_welt(spine,centre,centre+Vector3(-0.018,0.009,-0.001),0.0028,dark)
			_welt(spine,centre,centre+Vector3(0.004,-0.013,-0.001),0.003,dark)
			for i in 9:
				var t := float(i)/8.
				_oval(spine,Vector3(0.078-0.03*t,0.267+0.058*t,-0.137-0.008*t-0.008*sin(PI*t)),Vector3(0.003,0.005,0.002),brass)
		else:
			for i in 4:
				_strip(hips,Vector3(0.084*i-0.126,0.013,-0.139),Vector3(0.042,0.134,0.026),edging)
			_oval(arms[0],Vector3(-0.066,-0.061,0),Vector3(0.014,0.067,0.061),trim)
	elif role == "Keeper":
		# Gusseted canvas satchel, flap, fastening tabs and a dark field cross.
		var bag := _joint(hips,Vector3(0.118,0.02,0.14))
		bag.rotation.y = 0.25
		_sew(bag,[[-0.117,0.07,0.04],[-0.102,0.112,0.06],[0.059,0.107,0.056],
				[0.1,0.108,0.054],[0.116,0.045,0.017]],bone)
		_sew(bag,[[0.037,0.116,0.069],[0.089,0.113,0.067],[0.11,0.097,0.046]],edging)
		_strip(bag,Vector3(0,-0.026,0.062),Vector3(0.093,0.025,0.008),cloth)
		_strip(bag,Vector3(0,-0.026,0.063),Vector3(0.025,0.101,0.008),cloth)
		for side in [-1,1]:
			_strip(bag,Vector3(0.077*side,0.021,0.045),Vector3(0.026,0.104,0.016),leather)
			_strip(bag,Vector3(0.077*side,0.026,0.056),Vector3(0.031,0.021,0.009),brass)
	elif role == "Tinker":
		var pack := _joint(spine,Vector3(0,0.294,0.155))
		_sew(pack,[[-0.19,0.114,0.039],[-0.17,0.156,0.068],[0.144,0.152,0.068],
				[0.177,0.14,0.057],[0.185,0.068,0.029]],leather)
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
				[0.492,0.212,0.131],[0.531,0.16,0.117],[0.559,0.112,0.094],[0.566,0.091,0.086],[0.559,0.049,0.05]],cloth,0.05)
		_sew(spine,[[0.38,0.239,0.158],[0.394,0.24,0.156]],trim,0.057)
		_oval(spine,Vector3(0,0.439,-0.151),Vector3(0.032,0.03,0.011),brass)
		_strip(hips,Vector3(0.123,-0.005,-0.127),Vector3(0.129,0.15,0.069),leather)
		_strip(hips,Vector3(0.123,0.037,-0.165),Vector3(0.139,0.071,0.012),edging)
		_strip(hips,Vector3(0.123,0.001,-0.171),Vector3(0.028,0.042,0.011),brass)

func _portrait() -> void:
	skull = _joint(spine,Vector3(0,0.669,-0.019))
	for side in [-1,1]:
		eyelids.append(_joint(skull,Vector3(side*0.03,0.008,-0.078)))
		brows.append(_joint(skull,Vector3(side*0.034,0.028,-0.087)))
		pupils.append(_joint(skull,Vector3(side*0.03,0.0086,-0.078)))
	jaw = _joint(skull,Vector3(0,-0.023,0.01))
	var pivots: Array[Node3D] = [skull,eyelids[0],eyelids[1],brows[0],brows[1],jaw,pupils[0],pupils[1],spine]
	for side in [-1,1]:
		lip_corners.append(_joint(skull,Vector3(side*0.019,-0.064 if secondary else -0.053,-0.098)))
		locks.append(_joint(skull,Vector3(side*0.035,0.091,-0.05)))
	locks.append(_joint(skull,Vector3(0,0.067,0.054)))
	pivots.append_array(lip_corners)
	pivots.append_array(locks)
	for builder in builders:
		builder.head(pivots,identity)

func _harness(side: int, role: String) -> void:
	var length := 0.42 if role == "Veil" else (0.27 if role == "Keeper" else 0.2)
	var width := 0.095 if role == "Veil" else 0.033
	var tail := _joint(hips,Vector3(0.087*side,0.054,0.1))
	var hem := _joint(tail,Vector3(0,-length*0.49,0))
	tips.append(_joint(hem,Vector3(0,-length*0.51,0.05)))
	if tails.is_empty():
		panel_length = length
		panel_width = width
		var capsule := CapsuleShape3D.new()
		capsule.radius = CLOTH_RADIUS
		capsule.height = 2.0*width
		panel_query.shape = capsule
		panel_query.collision_mask = 1
		panel_query.margin = 0.003
	tails.append(tail)
	hems.append(hem)
	tail.rotation.z = side*0.048
	# Wrap over the jacket at the waist, then hang freely below the hem.
	_sew(tail,[[-length,width,0.006,0.05],[-length*0.92,width,0.007,0.051],
			[-length*0.69,width,0.008,0.06],[-length*0.46,width*0.97,0.009,0.067],
			[-length*0.23,width*0.94,0.011,0.05],[0,width*0.92,0.011]],
			cloth if role == "Veil" else trim,0.035,hem)
	if role != "Veil":
		var route := [Vector3(0.065*side,0.104,-0.127),Vector3(0.077*side,0.176,-0.129),
				Vector3(0.096*side,0.299,-0.14),Vector3(0.112*side,0.37,-0.129),
				Vector3(0.135*side,0.456,-0.11),Vector3(0.142*side,0.493,-0.093),
				Vector3(0.142*side,0.51,-0.061),Vector3(0.14*side,0.526,-0.014),
				Vector3(0.137*side,0.514,0.055),Vector3(0.123*side,0.462,0.113),
				Vector3(0,0.335,0.148+side*0.005),Vector3(-0.109*side,0.216,0.103),Vector3(-0.102*side,0.104,0.098)]
		for builder in builders:
			builder.strap(spine,route,leather)
		var angle := Vector3(0.19,0,-side*0.235)
		_strip(spine,Vector3(0.118*side,0.389,-0.129),Vector3(0.051,0.038,0.011),brass,angle)
		_strip(spine,Vector3(0.118*side,0.389,-0.135),Vector3(0.036,0.022,0.008),edging,angle)
		_strip(spine,Vector3(0.075*side,0.12,-0.132),Vector3(0.056,0.031,0.012),edging,angle)

func _limb(side: int, role: String) -> void:
	var arm := _joint(spine,Vector3(side*0.2,0.439,0))
	arms.append(arm)
	_sew(arm,[[-0.318,0.05,0.05],[-0.265,0.058,0.06],[-0.24,0.069,0.071],
			[-0.221,0.062,0.065],[-0.204,0.067,0.069],[-0.184,0.061,0.062],
			[-0.09,0.071,0.075],[-0.061,0.068,0.071],[-0.02,0.08,0.083],
			[0.019,0.079,0.078],[0.039,0.073,0.069],[0.058,0.056,0.054],
			[0.069,0.036,0.035],[0.073,0.017,0.017],[0.074,0.0002,0.0002]],cloth)
	# A stitched epaulette covers the sleeve head, including the cap seam.
	_strip(spine,Vector3(side*0.186,0.512,0),Vector3(0.107,0.012,0.056),edging,Vector3(0,0,-0.31*side))
	_strip(spine,Vector3(side*0.186,0.517,0),Vector3(0.102,0.008,0.053),cloth,Vector3(0,0,-0.31*side))
	_oval(spine,Vector3(side*0.15,0.534,0),Vector3(0.011,0.005,0.011),brass)
	# Roll the leather facing under the shoulder flap and rivet it down.
	_oval(spine,Vector3(side*0.188,0.489,0),Vector3(0.081,0.022,0.063),cloth,Vector3(0,0,-0.2*side))
	for i in 7:
		_strip(spine,Vector3(side*(0.154+i*0.012),0.532-i*0.0038,-0.022),
				Vector3(0.007,0.0027,0.002),edging,Vector3(0,0,-0.31*side))
	if role != "Runner" or side < 0:
		_sew(arm,[[-0.171,0.074,0.076],[-0.121,0.075,0.078]],bone if role == "Runner" else trim)
	var elbow := _joint(arm,Vector3(0,-0.286,0))
	elbows.append(elbow)
	_oval(elbow,Vector3.ZERO,Vector3(0.059,0.06,0.059),leather)
	_sew(elbow,[[-0.273,0.039,0.037],[-0.202,0.043,0.046],[-0.196,0.049,0.051],
			[-0.114,0.054,0.055],[-0.052,0.063,0.062],[0,0.059,0.057],[0.032,0.021,0.023]],leather)
	if side < 0 and not secondary:
		if role == "Keeper":
			_sew(elbow,[[-0.176,0.056,0.058],[-0.1,0.061,0.063]],bone)
		elif role == "Veil":
			for i in 3:
				_sew(elbow,[[-0.225+0.012*i,0.052,0.055],[-0.217+0.012*i,0.052,0.055]],bone)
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
			[-0.206,0.078,0.088],[-0.184,0.079,0.09]],leather)
	if role == "Tinker" or role == "Runner" and secondary:
		_oval(shin,Vector3(0,0,-0.066),Vector3(0.069,0.086,0.027),edging)
	var boot := _joint(shin,Vector3(0,-LEG,0))
	boots.append(boot)
	_sew(boot,[[-0.096,0.005,0.005,-0.052],[-0.095,0.074,0.141,-0.052],
			[-0.072,0.076,0.142,-0.052],[-0.066,0.071,0.137,-0.052]],dark,0.0)
	_sew(boot,[[-0.071,0.073,0.14,-0.052],[-0.041,0.071,0.138,-0.053],
			[-0.021,0.066,0.124,-0.039],[0.004,0.059,0.094,-0.021],
			[0.034,0.056,0.072,-0.006],[0.062,0.051,0.062]],leather,0.0)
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
			[-0.01,0.031,0.038],[0.022,0.029,0.032]],leather,0.01)
	var knuckles := _joint(hand,Vector3(0,-0.081,0))
	fingers.append(knuckles)
	for i in 4:
		var z := -0.034 + i*0.023
		var length: float = [0.033,0.037,0.033,0.027][i]
		_oval(knuckles,Vector3(0,-length*0.64,z),Vector3(0.014,length,0.012),dark,Vector3(0.069,0,-side*0.16))
		_oval(knuckles,Vector3(-0.013*side,-length*1.67,z),Vector3(0.012,0.023,0.011),leather,Vector3(0,0,-side*0.72))
	var thumb := _joint(hand,Vector3(-0.015*side,-0.033,-0.033))
	thumbs.append(thumb)
	_oval(thumb,Vector3(-0.007*side,-0.023,-0.011),Vector3(0.017,0.041,0.017),leather,Vector3(0.31,0,-side*0.44))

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

# Resolve a transverse sample of the fabric against the actual animated
# segment, without registering extra bodies in the match physics space.
func _leg_contact(point: Vector3, start: Vector3, end: Vector3, radius: float) -> Vector3:
	var across := Vector3.RIGHT*(panel_width-CLOTH_RADIUS)
	var pair := Geometry3D.get_closest_points_between_segments(point-across,point+across,start,end)
	var normal := pair[0]-pair[1]
	var overlap := radius+CLOTH_RADIUS-normal.length()
	if overlap <= 0.0:
		return point
	return point + (normal.normalized() if normal.length_squared() > 0.000001 else Vector3.BACK)*overlap

# Sweep the full width of a hem from its attachment. Remaining displacement
# slides along the obstacle, with a second sweep to handle inside corners.
func _scene_contact(space: PhysicsDirectSpaceState3D, anchor: Vector3, target: Vector3) -> Vector3:
	var start := hips.to_global(anchor)
	var travel := hips.to_global(target)-start
	panel_query.transform = Transform3D(hips.global_basis*Basis(Vector3.FORWARD,PI/2),start)
	panel_query.motion = travel
	var cast := space.cast_motion(panel_query)
	if cast.is_empty() or cast[0] >= 1.0:
		return target
	var stop := start+travel*cast[0]
	panel_query.transform.origin = start+travel*minf(1.0,cast[1]+0.01)
	panel_query.motion = Vector3.ZERO
	var hit := space.get_rest_info(panel_query)
	if not hit.is_empty():
		var slide := (travel*(1.0-cast[0])).slide(hit.normal)
		panel_query.transform.origin = stop
		panel_query.motion = slide
		var second := space.cast_motion(panel_query)
		if not second.is_empty():
			stop += slide*second[0]
	return hips.to_local(stop)

func _physics_process(_delta: float) -> void:
	if not contact_due or not is_visible_in_tree():
		return
	contact_due = false
	var space := get_world_3d().direct_space_state
	for i in tails.size():
		var frame := tails[i].transform
		var hinge := hems[i].basis
		var seat := thighs[i].position
		var knee := thighs[i].transform*shins[i].position
		var ankle := thighs[i].transform*shins[i].transform*boots[i].position
		var middle := frame*(Vector3.DOWN*panel_length*0.49+hinge*Vector3.BACK*0.067)
		var lower := frame.basis*hinge*Vector3(0,-panel_length*0.51,-0.017)
		var draped := _leg_contact(middle,seat,knee,0.116)
		draped = _scene_contact(space,frame.origin,draped)
		var end := _leg_contact(draped+lower,seat,knee,0.105)
		end = _leg_contact(end,knee,ankle,0.081)
		end = _scene_contact(space,draped,end)
		if middle.distance_squared_to(draped) > 0.00001 or (draped+lower).distance_squared_to(end) > 0.00001:
			hem_speed[i] *= 0.32
		hems[i].position = frame.affine_inverse()*draped - hinge*Vector3.BACK*0.067
		tips[i].position = hinge.inverse()*(frame.affine_inverse()*end-hems[i].position)
		skeleton.set_bone_pose_position(joints.find(hems[i]),hems[i].position)
		skeleton.set_bone_pose_position(joints.find(tips[i]),tips[i].position)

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

# A damped spring driven by local velocity changes and head turns. The
# closed form stays stable when a distant actor catches up several ticks.
func _hair(actor, delta: float, reduced: bool) -> void:
	var motion: Vector3 = actor.global_basis.inverse()*actor.velocity
	var angle := skull.rotation + spine.rotation
	if reduced or detail == 2 or not actor.active:
		hair_offset = Vector3.ZERO
		hair_speed = Vector3.ZERO
	else:
		var impulse := motion - last_motion
		hair_speed -= (angle-last_turn).limit_length(0.65)*10.0
		hair_speed += Vector3(-impulse.z*0.39-impulse.y*0.16,0,-impulse.x*0.42)
		var k := 14.0 if identity in [0,2,3,5] else 21.0
		var decay := exp(-k*delta)
		var slope := hair_speed+k*hair_offset
		hair_offset = ((hair_offset+slope*delta)*decay).limit_length(0.138)
		hair_speed = ((hair_speed-k*slope*delta)*decay).limit_length(4.0)
	last_motion = motion
	last_turn = angle
	locks[0].rotation = hair_offset*Vector3(1.0,0.85,0.64)
	locks[1].rotation = hair_offset*Vector3(0.75,1.0,0.91)
	locks[2].rotation = hair_offset*Vector3(-0.74,0.64,-0.43)

func _alarm(actor, delta: float, reduced: bool) -> float:
	# Gaze is earned only after line-of-sight acquisition. Never aim the
	# head at an unobserved socket, enemy, trap or teammate.
	var exposed: bool = actor.active and not actor.downed and actor.gaze > 0.0
	if not reduced and exposed and not noticed:
		flinch = 1.0
	noticed = exposed
	flinch = 0.0 if reduced or actor.downed else maxf(0,flinch-3.0*delta)
	var threat := smoothstep(5.0,78.0,actor.gaze) if exposed else 0.0
	var prior := fear
	fear = threat if reduced or actor.downed else move_toward(fear,threat,delta*(2.5 if exposed else 0.92))
	if prior != fear:
		expression.set_shader_parameter(&"alarm",fear)
	var blink := 0.0 if reduced else smoothstep(0.986,1.0,sin(breath*0.91+0.41*sin(breath*0.53)))
	var strain := 1.0-clampf(actor.stamina/float(actor.params.stamina),0.0,1.0)
	var wound := 1.0-clampf(actor.health*0.01,0.0,1.0)
	var effort := move_toward(exertion,maxf(strain,0.69*fear),delta*(0.39 if strain>exertion else 0.095))
	if exertion != effort:
		exertion = effort
		expression.set_shader_parameter(&"exertion",effort)
	if injury != wound:
		injury = wound
		expression.set_shader_parameter(&"injury",wound)
	var gasp := 0.0 if reduced else (strain+fear)*0.017*(1.+sin(breath))
	jaw.rotation.x = -minf(0.119,fear*0.078+recoil*0.056+gasp)
	# Short saccades separated by fixations. Each face has its own rhythm.
	var moment := floorf(breath*0.64)+identity*5.2
	var fixation := Vector2(sin(moment*8.81)*0.095,cos(moment*3.13)*0.045)
	focus = Vector2.ZERO if reduced else focus.lerp(fixation*(1.-0.87*fear),1.-exp(-35.*delta))
	for i in 2:
		var brow := brows[i]
		var lid := eyelids[i]
		brow.position.y = 0.028 + 0.0055*fear + 0.003*flinch
		var side := -1.0 if i == 0 else 1.0
		brow.rotation.z = -side*0.134*(fear+flinch)
		pupils[i].rotation = Vector3(0.10*fear-0.04*strain+focus.y,focus.x+side*0.014,0)
		var corner := lip_corners[i]
		var wince := (1.0 if i == identity%2 else 0.47)*(0.0026*recoil+0.0015*injury)
		corner.position.x = side*(0.019+fear*0.0022+0.039*gasp-wince)
		corner.position.y = (-0.064 if secondary else -0.053)-0.003*fear-0.054*gasp+wince
		skeleton.set_bone_pose_position(joints.find(corner),corner.position)
		lid.scale.y = maxf(0.035,(1.-0.965*blink)*(1.0-0.81*flinch+0.32*fear))
		lid.position.z = -0.078 - 0.002*(1.0-lid.scale.y)
		pupils[i].position.z = -0.078 + 0.003*(1.0-minf(lid.scale.y,1.0))
		skeleton.set_bone_pose_position(joints.find(pupils[i]),pupils[i].position)
		skeleton.set_bone_pose_position(joints.find(lid),lid.position)
		skeleton.set_bone_pose_position(joints.find(brow),brow.position)
		skeleton.set_bone_pose_scale(joints.find(lid),lid.scale)
	return 0.0 if reduced else 0.011*fear*sin(breath*19.0)

func pose(actor, delta: float) -> float:
	var reduced: bool = actor.motion_reduced
	_impulses(actor,delta,reduced)
	var tremor := _alarm(actor,delta,reduced)
	var active_ability: bool = actor.active and not actor.downed and actor.ability_left > 0.0
	if active_ability != lamp_on:
		lamp_on = active_ability
		expression.set_shader_parameter(&"clasp",lamp_on)
	var amount := 1.0 if reduced else clampf(delta*11.0,0.0,1.0)
	var speed := Vector2(actor.velocity.x,actor.velocity.z).length() if actor.active else 0.0
	var walk := clampf(speed/3.5,0.0,1.0)
	var run := smoothstep(4.0,7.0,speed)
	var aid: bool = actor.active and actor.aiding
	care = lerpf(care,1.0 if aid else 0.0,amount)
	var rise: float = smoothstep(0.0,1.2,actor.rescued_left) if actor.active and not reduced else 0.0
	var crouch := 1.0 if (actor.crouching or aid) and not actor.downed else rise
	duck = lerpf(duck,crouch,amount)
	prone = lerpf(prone,1.0 if actor.downed else 0.0,amount)
	reach = lerpf(reach,1.0 if actor.carrying >= 0 and not actor.downed else 0.0,amount)
	var phase: float = actor.bob_time * 1.38
	var swing := sin(phase) * walk
	var sway := 0.0
	var inhale := 0.0
	if not reduced:
		var fatigue: float = 1.0-actor.stamina/actor.params.stamina
		breath += delta * (1.8 + walk*0.6 + fatigue*1.6 + fear*1.8)
		sway = cos(phase)*walk*(1.0-airborne)
		inhale = sin(breath) * (0.016 + 0.028*fatigue + 0.024*fear)
	var height := 0.933 - 0.387*duck - 0.433*prone
	height -= (0.036 + 0.061*run)*walk + 0.022*absf(sway) + 0.11*landing
	hips.position = Vector3(sway*0.025,height,0.15*duck + 0.12*prone)
	var lean := -0.084 - 0.87*duck - 1.27*prone - (0.062*walk + 0.17*run)*(1.0-duck)
	lean += 0.14*recoil - 0.16*landing - (0.18 + 0.027*(identity%4))*fear + 0.11*flinch
	spine.rotation = Vector3(lean+inhale,sway*0.12+recoil*0.24,sway*0.037+prone*0.095-lean_side)
	var cover_side := -1.0 if identity in [0,3,5,6] else 1.0
	skull.rotation = Vector3(-lean*0.85-0.058-0.78*prone-inhale*0.5+recoil*0.23-0.14*flinch-0.19*fear,
			-sway*0.09 + cover_side*0.36*fear + tremor,lean_side*0.7 - cover_side*0.16*fear)
	_hair(actor,delta,reduced)
	var guard := fear*(1.0-care)*(1.0-reach)*(1.0-prone)*(1.0-airborne)*(1.0-0.35*run)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var step := lerpf(swing*side*(0.255 + 0.103*run),0.17*side,airborne)
		var lift := maxf(0.0,cos(phase)*side)*walk*(0.125 + 0.095*run)
		_leg(i,step,lerpf(lift,0.169 + side*0.078,airborne))
		var pitch := -0.12 - 1.42*step - airborne*0.28
		var bend := 0.31 + 0.44*walk + 0.31*run + 0.46*recoil
		pitch = lerpf(pitch,0.42,reach)
		bend = lerpf(bend,1.12,reach)
		# Shield the face with the preferred arm. The free hand draws in to
		# brace the chest, but keeps pumping when the survivor breaks into a run.
		var shield := guard if side == cover_side else 0.0
		var brace := (guard-shield)*(1.0-run)*(0.65 if secondary else 1.0)
		pitch = lerpf(pitch,1.04+0.048*(identity%4),shield)
		bend = lerpf(bend,2.2,shield) + 1.46*brace
		var tending := 0.0 if reduced else 0.085*sin(breath*3.0+side*0.22)
		pitch = lerpf(pitch,0.46+tending,care)
		bend = lerpf(bend,0.52-tending*1.6,care)
		arms[i].rotation = Vector3(lerpf(pitch,0.19-0.35*swing*side,prone)-lean,0,side*(0.12+duck*0.18+0.29*airborne+0.09*flinch))
		elbows[i].rotation = Vector3(lerpf(bend,0.57+0.4*swing*side,prone),0,-side*(care*0.41+reach*0.56+shield*0.61+brace*0.68))
		wrists[i].rotation = Vector3(-step*0.35-0.24*reach+tremor*2.0-0.31*shield,side*(0.43*reach+0.86*shield),-side*0.08)
		var grip := maxf(reach*0.77,maxf(0.44*run,0.21*recoil))
		fingers[i].rotation.z = -side*(grip-0.13*shield+0.065*fear)
		thumbs[i].rotation.y = -side*(grip*0.58-0.2*shield)
		_drape(i,step,walk,delta,reduced)
	contact_due = true
	skeleton.set_bone_pose_position(0,hips.position)
	for j in joints.size():
		skeleton.set_bone_pose_rotation(j,joints[j].quaternion)
	return height + 1.02 - 0.23*duck - 0.52*prone
