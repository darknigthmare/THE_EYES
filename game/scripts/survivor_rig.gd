extends Node3D
## Cosmetic articulated costume. All transforms are local to the visible body.
## World collisions, camera and the gaze target stay on EyesSurvivor.

const SEGMENTS := 20
const LEG := 0.422
const PALETTE := {"Veil":"30433e","Tinker":"534133","Runner":"483844","Keeper":"384952"}

var hips: Node3D
var spine: Node3D
var skull: Node3D
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var boots: Array[Node3D] = []
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var tails: Array[Node3D] = []
var breath := 0.0
var duck := 0.0
var prone := 0.0
var reach := 0.0

var cloth: StandardMaterial3D
var trim: StandardMaterial3D
var hide := EyesArena.material(Color("241e1b"),0.54)
var dark := EyesArena.material(Color("16191b"),0.87)
var bone := EyesArena.material(Color("b2a68e"),0.58)
var brass := EyesArena.material(Color("997549"),0.4,0.65)
var shadow := EyesArena.material(Color("070807"),0.4)

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.position = at
	parent.add_child(joint)
	return joint

func _piece(parent: Node3D, at: Vector3, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = mat
	piece.position = at
	parent.add_child(piece)
	return piece

func _strip(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _piece(parent,at,mesh,mat)

func _oval(parent: Node3D, at: Vector3, radii: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 14
	mesh.rings = 7
	var piece := _piece(parent,at,mesh,mat)
	piece.scale = radii
	return piece

# Revolve elliptical cross sections [height, lateral radius, depth radius].
# Small longitudinal folds interrupt silhouettes at the cuffs, belt and seams.
func _sew(parent: Node3D, profile: Array, mat: Material, fold: float = 0.025) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in profile.size():
		var ring: Array = profile[row]
		var lo: Array = profile[maxi(row-1,0)]
		var hi: Array = profile[mini(row+1,profile.size()-1)]
		var slope: float = (hi[1]+hi[2]-lo[1]-lo[2]) / (2.0*(hi[0]-lo[0]))
		for col in SEGMENTS:
			var a := col*TAU/SEGMENTS
			var wave := 1.0 + fold*sin(7*a + ring[0]*9)
			surface.set_normal(Vector3(cos(a),-slope,sin(a)*ring[1]/ring[2]).normalized())
			surface.add_vertex(Vector3(cos(a)*ring[1]*wave,ring[0],sin(a)*ring[2]*wave))
			if row > 0:
				var p := (row-1)*SEGMENTS + col
				var q := (row-1)*SEGMENTS + (col+1)%SEGMENTS
				for index in [p,q,p+SEGMENTS,q,q+SEGMENTS,p+SEGMENTS]:
					surface.add_index(index)
	_piece(parent,Vector3.ZERO,surface.commit(),mat)

func build(role: String, color: Color, alternate: bool) -> void:
	name = "Wardrobe"
	breath = 1.6*PALETTE.keys().find(role)
	cloth = EyesArena.material(Color(PALETTE[role]).darkened(0.13 if alternate else 0.0),0.92)
	trim = EyesArena.material(color.lerp(Color("715643"),0.46),0.76)
	# Local projection sticks to the sewn panels while each limb moves.
	for fabric: StandardMaterial3D in [cloth,trim,bone,hide]:
		fabric.uv1_triplanar = true
		fabric.uv1_scale = Vector3.ONE*1.4
		fabric.albedo_texture = preload("res://assets/materials/concrete_base.png")
		fabric.normal_enabled = true
		fabric.normal_scale = 0.21
		fabric.normal_texture = preload("res://assets/materials/concrete_normal.png")
	hips = _joint(self,Vector3(0,0.92,0))
	spine = _joint(hips,Vector3.ZERO)
	spine.scale.x = 1.08 if alternate else 1.0
	_oval(hips,Vector3.ZERO,Vector3(0.187,0.117,0.135),dark)
	_sew(spine,[[0.048,0.169,0.115],
			[0.14,0.15,0.109],[0.19,0.167,0.12],[0.21,0.16,0.114],
			[0.34,0.186,0.141],[0.4,0.191,0.134],[0.47,0.204,0.114],
			[0.505,0.18,0.101],[0.54,0.09,0.084]],cloth)
	_sew(spine,[[0.047,0.174,0.122],[0.106,0.165,0.12]],hide,0.0)
	_strip(spine,Vector3(0,0.078,-0.123),Vector3(0.077,0.05,0.012),brass)
	_strip(spine,Vector3(0,0.078,-0.13),Vector3(0.047,0.028,0.004),dark)
	for i in 4:
		_oval(spine,Vector3(0,0.19+i*0.075,-[0.12,0.126,0.141,0.128][i]),Vector3(0.01,0.01,0.006),brass)
	_sew(spine,[[0.456,0.108,0.112],[0.485,0.134,0.127],[0.504,0.124,0.126],
			[0.529,0.135,0.125],[0.568,0.096,0.102],[0.64,0.085,0.08]],trim if alternate else dark,0.05)
	_mask(role,alternate)
	for side in [-1,1]:
		_limb(side,role)
		_harness(side,role)
	if role == "Keeper":
		_strip(hips,Vector3(0.135,0.018,0.14),Vector3(0.195,0.205,0.114),bone)
		_strip(hips,Vector3(0.135,0.018,0.199),Vector3(0.107,0.028,0.011),cloth)
		_strip(hips,Vector3(0.135,0.018,0.201),Vector3(0.028,0.12,0.011),cloth)
	elif role == "Tinker":
		_strip(spine,Vector3(0,0.294,0.154),Vector3(0.27,0.334,0.124),hide)
		for x in [-0.085,0.0,0.085]:
			_oval(spine,Vector3(x,0.334,0.22),Vector3(0.036,0.159,0.038),brass)
		_strip(spine,Vector3(0,0.258,0.245),Vector3(0.266,0.054,0.026),dark)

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
	_sew(face,[[-0.123,0.025,0.041],[-0.103,0.054,0.066],[-0.065,0.075,0.075],
			[-0.019,0.098,0.086],[0.019,0.096,0.077],[0.045,0.099,0.089],
			[0.089,0.087,0.076],[0.119,0.052,0.043],[0.127,0.005,0.005]],ceramic,0.0)
	_oval(face,Vector3(0,-0.013,-0.082),Vector3(0.018,0.047,0.021),ceramic)
	for side in [-1,1]:
		var socket := _joint(face,Vector3(side*0.043,0.014,-0.072))
		socket.rotation = Vector3(0,-side*0.34,side*0.15)
		if role == "Tinker":
			_oval(socket,Vector3.ZERO,Vector3(0.042,0.039,0.024),brass)
		_oval(socket,Vector3(0,0,-0.014),Vector3(0.034,0.03 if role == "Tinker" else 0.015,0.014),shadow)
		if alternate:
			_strip(face,Vector3(side*0.044,-0.037,-0.071),Vector3(0.009,0.06,0.011),trim).rotation.x = -0.22
	for index in range(-2,3):
		_strip(face,Vector3(0.012*index,-0.071,-0.076+index*index*0.0014),
				Vector3(0.005,0.023-absf(index)*0.004,0.009),brass if alternate else shadow)

func _harness(side: int, role: String) -> void:
	if role == "Veil":
		var tail := _joint(hips,Vector3(0.087*side,0.04,0.108))
		tails.append(tail)
		_sew(tail,[[-0.42,0.099,0.023],[-0.38,0.097,0.023],[-0.14,0.093,0.031],[0,0.083,0.03]],cloth,0.09)
		tail.rotation.z = side*0.048
	else:
		var belt := _strip(spine,Vector3(0.104*side,0.32,-0.106),Vector3(0.042,0.37,0.035),hide)
		belt.rotation.z = -side*0.27
		_strip(spine,Vector3(0.123*side,0.384,-0.126),Vector3(0.049,0.034,0.013),brass).rotation.z = belt.rotation.z
		if role != "Tinker":
			_strip(spine,Vector3(0,0.318,0.121),Vector3(0.041,0.47,0.036),hide).rotation.z = side*0.667

func _limb(side: int, role: String) -> void:
	var arm := _joint(spine,Vector3(side*0.209,0.441,0))
	arms.append(arm)
	_sew(arm,[[-0.318,0.05,0.05],[-0.265,0.058,0.06],[-0.24,0.069,0.071],
			[-0.221,0.062,0.065],[-0.09,0.071,0.075],[-0.02,0.08,0.083],
			[0.032,0.067,0.071],[0.062,0.044,0.044],[0.073,0.005,0.005]],cloth)
	_sew(arm,[[-0.171,0.074,0.076],[-0.121,0.075,0.078]],trim)
	var elbow := _joint(arm,Vector3(0,-0.286,0))
	elbows.append(elbow)
	_oval(elbow,Vector3.ZERO,Vector3(0.059,0.06,0.059),hide)
	_sew(elbow,[[-0.273,0.039,0.037],[-0.202,0.043,0.046],[-0.196,0.049,0.051],
			[-0.114,0.054,0.055],[-0.052,0.063,0.062],[0,0.059,0.057],[0.032,0.021,0.023]],hide)
	_oval(elbow,Vector3(0,-0.309,0),Vector3(0.039,0.079,0.051),dark)
	_oval(elbow,Vector3(-0.027*side,-0.306,-0.031),Vector3(0.021,0.041,0.024),hide)
	var thigh := _joint(hips,Vector3(side*0.099,0,0))
	thighs.append(thigh)
	_sew(thigh,[[-0.452,0.062,0.066],[-0.39,0.07,0.081],[-0.326,0.086,0.087],
			[-0.313,0.078,0.085],[-0.191,0.092,0.106],[-0.082,0.104,0.122],[0.025,0.082,0.096]],dark)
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
	_oval(boot,Vector3(0,-0.029,-0.043),Vector3(0.071,0.06,0.135),hide)
	_oval(boot,Vector3(0,-0.066,-0.045),Vector3(0.073,0.032,0.137),dark)

# The ankles follow alternating lift and stance arcs. Solve both leg angles
# from the desired foot position so crouching never scales bones or boots.
func _leg(index: int, step: float, lift: float) -> void:
	var ahead := step + duck*0.15 - prone*0.43
	var drop := hips.position.y - 0.098 - lift - prone*0.074
	var bend := acos(clampf(Vector2(ahead,drop).length()/(2.0*LEG),0.0,1.0))
	var pitch := atan2(ahead,drop)
	thighs[index].rotation.x = pitch + bend
	shins[index].rotation.x = -2.0*bend
	boots[index].rotation.x = bend - pitch + 0.24*step - 1.07*prone

func pose(actor, delta: float) -> float:
	var reduced: bool = actor.motion_reduced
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
		breath += delta * (1.8 + walk*0.6)
		sway = cos(phase) * walk
		inhale = sin(breath) * 0.016
	var height := 0.933 - 0.387*duck - 0.473*prone
	height -= (0.036 + 0.061*run)*walk + 0.022*absf(sway)
	hips.position = Vector3(sway*0.025,height,0.15*duck + 0.12*prone)
	var lean := -0.084 - 0.87*duck - 1.27*prone - (0.062*walk + 0.17*run)*(1.0-duck)
	spine.rotation = Vector3(lean+inhale,sway*0.12,sway*0.037+prone*0.095)
	skull.rotation = Vector3(-lean*0.85-0.058-0.78*prone-inhale*0.5,-sway*0.09,0)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var step := swing*side*(0.255 + 0.103*run)
		var lift := maxf(0.0,cos(phase)*side)*walk*(0.125 + 0.095*run)
		_leg(i,step,lift)
		var pitch := -0.12 - 1.42*step
		var bend := 0.31 + 0.44*walk + 0.31*run
		pitch = lerpf(pitch,0.42,reach)
		bend = lerpf(bend,1.12,reach)
		arms[i].rotation = Vector3(lerpf(pitch,0.19,prone)-lean,0,side*(0.12+duck*0.18))
		elbows[i].rotation = Vector3(lerpf(bend,0.57,prone),0,-side*reach*0.56)
		if i < tails.size():
			tails[i].rotation.x = -0.13 - 0.44*duck - 0.61*prone - maxf(0.0,-step)*1.5
	return height + 1.02 - 0.23*duck - 0.52*prone
