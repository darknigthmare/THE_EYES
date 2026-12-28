extends "res://scripts/realm_art.gd"
## Local +Z faces the room. One static batch and one animated assembly,
## with independent cast faces. None have a physics body or a shadow.

const Wardrobe = preload("res://scripts/hunter_wardrobe.gd")
const RUST := Color("814a34")
const WAX := Color("e1d4b8")
const TAR := Color("231f1e")
const OAK := Color("634535")
const CLOTH := Color("682520")
const BONE := Color("cbb995")
var room: String
var forms: Array[Node3D] = []
var mechanism := Node3D.new()
var plaster := ShaderMaterial.new()


func build_tableau(parent: Node3D, palette: String) -> void:
	room = palette
	_rng.seed = 6041
	parent.add_child(mechanism)
	_paint.begin(Mesh.PRIMITIVE_TRIANGLES)
	_metal.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grit := StandardMaterial3D.new()
	grit.vertex_color_use_as_albedo = true
	grit.vertex_color_is_srgb = true
	grit.albedo_texture = preload("res://assets/materials/oxide_base.png")
	grit.normal_enabled = true
	grit.normal_scale = 0.63
	grit.normal_texture = preload("res://assets/materials/oxide_normal.png")
	grit.roughness = 0.69
	grit.uv1_triplanar = true
	grit.uv1_scale = Vector3.ONE*1.28
	grit.cull_mode = BaseMaterial3D.CULL_DISABLED
	plaster.shader = preload("res://assets/materials/cast_glaze.gdshader")
	plaster.set_shader_parameter("patina",grit.albedo_texture)
	plaster.set_shader_parameter("relief",grit.normal_texture)
	match room:
		"carnival": _choir()
		"archive": _intake_drawer()
		"dollhouse": _study()
		"void": _eclipse()
		_: _empty_chair()
	var hardware: StandardMaterial3D = grit.duplicate()
	hardware.metallic = 0.39
	hardware.roughness = 0.47
	_batch(parent,_paint,grit,"Stained")
	_batch(mechanism,_metal,hardware,"Unreliable")


func _cast(kind: String, center: Vector3, size: float, parent: Node3D, tilt := 0.0) -> void:
	var head := Node3D.new()
	parent.add_child(head)
	head.position = center
	head.rotation.z = tilt
	forms.append(head)
	var shell := MeshInstance3D.new()
	shell.mesh = Wardrobe.mask(kind,0)
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.material_override = plaster
	shell.rotation.y = PI
	shell.scale = Vector3.ONE*size
	head.add_child(shell)


func _strap(p: Vector3, width: float, wane: float) -> void:
	var axes := Basis(Vector3.BACK,wane)
	_box(_paint,p,Vector3(width,0.084,0.019),TAR,axes)
	_box(_paint,p+axes.x*width*0.25+Vector3.BACK*0.016,Vector3(0.082,0.11,0.025),BRASS,axes)
	for i in 9:
		_box(_paint,p+axes.x*(i-4.0)*width/10.0+Vector3.BACK*0.014,Vector3(0.013,0.017,0.01),INK)


func _empty_chair() -> void:
	# Polished cuffs on an examination chair. The headrest is still breathing.
	_box(_paint,Vector3(0,0.59,0.22),Vector3(0.89,0.12,0.67),OAK)
	_box(_paint,Vector3(0,0.68,0.22),Vector3(0.75,0.089,0.61),CLOTH)
	_box(_paint,Vector3(0,1.0,0),Vector3(0.72,1.23,0.092),OAK)
	for i in 11:
		_box(_paint,Vector3(-0.299+i*0.06,1.19,0.07),Vector3(0.058,0.918,0.063),CLOTH.darkened(i%3*0.08))
	for x in [-0.38,0.38]:
		for z in [-0.044,0.48]:
			_box(_paint,Vector3(x,0.476,z),Vector3(0.062,0.952,0.069),BRASS)
			_box(_paint,Vector3(x,0.055,z),Vector3(0.098,0.091,0.109),TAR)
		_box(_paint,Vector3(x,0.97,0.23),Vector3(0.17,0.082,0.73),OAK)
		_arc(_paint,Vector3(x,1.03,0.48),0.073,0.103,BRASS,0.35,PI*1.81)
		_rod(Vector3(x,1.48,-0.05),Vector3(x,2.1,0.004),0.034,RUST)
	_rod(Vector3(-0.38,2.1,0.004),Vector3(0.38,2.1,0.004),0.041,BRASS)
	_strap(Vector3(0,1.22,0.115),0.87,0.12)
	_strap(Vector3(0,0.91,0.115),0.83,-0.07)
	_box(_metal,Vector3(0,1.79,0.02),Vector3(0.47,0.34,0.092),TAR)
	_cast("Hollow",Vector3(0,1.81,0.147),1.49,mechanism,-0.18)
	for i in 9:
		var x := 0.028*(i-4)
		_rod(Vector3(x,1.9,0.12),Vector3(x*1.8,2.1,0.018),0.009,INK)


func _choir() -> void:
	# Broken ticket drum and three independently suspended performers.
	for x in [-0.84,0.84]:
		_box(_paint,Vector3(x,1.25,0),Vector3(0.095,2.49,0.08),BRASS)
		_box(_paint,Vector3(x,0.113,0),Vector3(0.26,0.22,0.32),RUST)
	_box(_paint,Vector3(0,2.432,0),Vector3(1.86,0.18,0.107),OAK)
	for i in 22:
		_dome(Vector3(-0.808+i*0.077,2.43,0.06),Vector3.ONE*0.021,BONE if i%4!=3 else INK,8)
		var offset := i*0.076-0.8
		var drop := 0.21+0.12*sin(i*0.71)
		_box(_paint,Vector3(offset,2.36-drop*0.5,-0.126),Vector3(0.077,drop,0.021),CLOTH if i%2 else WAX)
	for i in 3:
		var height: float = [1.32,1.62,1.47][i]
		var at := Vector3((i-1)*0.493,height,0)
		_cast(["Seamstress","Hollow","Usher"][i],at,1.56,mechanism,(i-1)*0.18)
		for s in [-1,1]:
			_rod(at+Vector3(0.10*s,0.11,-0.06),Vector3(at.x+0.12*s,2.35,0),0.011,TAR)
		for j in 17:
			var r := _radial(j*TAU/17)
			_box(_metal,at+Vector3(r.x*0.174,-0.214,r.y*0.129),Vector3(0.084,0.093,0.063),
				BONE.darkened(j%2*0.16),Basis(Vector3.UP,j*TAU/17))
	for i in 26:
		_box(_paint,Vector3(-0.807+i*0.064,0.42+0.063*sin(i),0),Vector3(0.061,0.85,0.092),RUST if i%3 else OAK)


func _intake_drawer() -> void:
	_box(_paint,Vector3(0,1.23,-0.103),Vector3(1.34,2.46,0.41),OAK)
	for side in [-1,1]:
		for row in 9:
			var at := Vector3(side*0.326,0.147+row*0.268,0.137)
			var moving: bool = side==1 and row==5
			var surface := _metal if moving else _paint
			if moving:
				_box(_paint,at,Vector3(0.614,0.253,0.015),INK)
				at.z += 0.021
				_box(_metal,at-Vector3.BACK*0.17,Vector3(0.61,0.035,0.45),RUST)
			_box(surface,at,Vector3(0.621,0.239,0.08),TAR.lightened(row%3*0.075+0.17))
			_box(surface,at+Vector3(0,0.038,0.051),Vector3(0.218,0.074,0.021),BRASS)
			_box(surface,at+Vector3(0,0.038,0.064),Vector3(0.179,0.051,0.011),BONE)
			for i in 14:
				var p := Vector3(-0.078+i*0.011,0.039,0.071)
				_box(surface,at+p,Vector3(_rng.randf_range(0.004,0.009),0.026,0.002),TAR)
			_box(surface,at+Vector3(0,-0.055,0.078),Vector3(0.169,0.035,0.073),BRASS)
	for i in 29:
		var p := Vector3(0.316,1.531,0.11-i*0.0134)
		_box(_metal,p,Vector3(_rng.randf_range(0.43,0.56),_rng.randf_range(0.13,0.19),0.012),BONE.darkened(i%4*0.061))
	for side in [-1,1]:
		for i in 4:
			var tip := Vector3(0.32+(0.098+i*0.033)*side,1.62,0.203)
			_rod(tip-Vector3.BACK*0.092,tip+Vector3.UP*0.035,0.029,WAX)
			_rod(tip+Vector3.UP*0.035,tip+Vector3.BACK*0.066-Vector3.UP*0.005,0.026,WAX)
			_rod(tip+Vector3.BACK*0.066-Vector3.UP*0.005,tip+Vector3.BACK*0.065-Vector3.UP*(0.059+0.02*sin(i)),0.022,BONE)
	_cast("Reflection",Vector3(0.323,1.69,-0.042),1.16,mechanism,0.2)


func _study() -> void:
	for x in [-0.61,0.61]:
		_box(_paint,Vector3(x,1.23,0),Vector3(0.101,2.46,0.073),OAK)
		_box(_paint,Vector3(x,0.19,0.1),Vector3(0.17,0.38,0.42),TAR)
	for y in [0.34,2.15,2.32]:
		_box(_paint,Vector3(0,y,-0.04),Vector3(1.45,0.108,0.21),OAK)
	for i in 33:
		_box(_paint,Vector3(i*0.038-0.6,1.22,-0.122),Vector3(0.035,1.82,0.085),CLOTH if i%3==0 else TAR)
	for side in [-1,1]:
		var at := Vector3(side*0.307,1.57,0.111)
		_cast("Reflection",at,2.13,mechanism,side*0.31)
		_dome(at-Vector3.UP*0.487,Vector3(0.233,0.288,0.169),BONE)
		for i in 9:
			var p := at+Vector3(_rng.randf_range(-0.23,0.23),0.056,0)
			_rod(p,p+Vector3(_rng.randf_range(-0.06,0.06),0.71,0),0.0045,BONE)
		for arm in [-1,1]:
			var shoulder := at+Vector3(0.168*arm,-0.327,0.11)
			var elbow := shoulder+Vector3(0.094*arm,-0.192,0.038)
			_rod(shoulder,elbow,0.061,WAX)
			_rod(elbow,elbow+Vector3(0,-0.22,0.04),0.054,BONE)
			_dome(elbow,Vector3.ONE*0.054,BRASS)
			_dome(shoulder,Vector3.ONE*0.078,WAX)
			_rod(at+Vector3(0.104*arm,-0.605,0.034),at+Vector3(0.144*arm,-1.03,0.028),0.109,BONE)
			_dome(at+Vector3(0.144*arm,-1.04,0.028),Vector3(0.083,0.073,0.12),TAR)


func _eclipse() -> void:
	var center := Vector3.UP*1.58
	for i in 3:
		_arc(_paint,center-Vector3.BACK*0.282,0.802+i*0.05,0.829+i*0.05,
			BONE if i==1 else BRASS,0.29*i,PI*(1.9-0.34*i),70)
	for j in 52:
		var axis := Basis(Vector3.BACK,j*TAU/52.0)
		_box(_paint,center+axis.x*0.865-Vector3.BACK*0.278,Vector3(0.16,0.032,0.065),OAK,axis)
	for q in 7:
		var angle := TAU*q/7.0
		_arc(_metal,Vector3.ZERO,0.54,0.57,BRASS,angle,0.81,14)
		_rod(_radial(angle)*0.09,_radial(angle)*0.59,0.026,BRASS)
		for i in 6:
			var p := _radial(angle+0.136*i)*0.666
			_box(_metal,p,Vector3(0.133,_rng.randf_range(0.028,0.086),0.093),BONE,Basis(Vector3.BACK,angle+0.136*i))
	_dome(center+Vector3.BACK*0.055,Vector3(0.417,0.417,0.32),INK,36)
	_cast("Seamstress",Vector3.BACK*0.344,1.81,mechanism)
	for x in [-0.52,0.52]:
		_box(_paint,Vector3(x,0.32,-0.28),Vector3(0.142,0.65,0.16),TAR)


func pose(age: float, turn: float, breath: float) -> void:
	for i in forms.size():
		var side := 1.0 if i%2==0 else -1.0
		forms[i].rotation.y = side*lerpf(1.49,0.055,turn)+sin(age*0.64+i)*0.037
		forms[i].rotation.x = -0.07 - breath*0.049
	match room:
		"carnival":
			mechanism.rotation.z = 0.039*cos(0.92*age)
			mechanism.position.x = 2.4*sin(mechanism.rotation.z)
		"archive":
			mechanism.position.z = 0.46*turn+0.0035*breath
		"dollhouse":
			mechanism.position.y = 0.033*breath
		"void":
			mechanism.position.y = 1.58+0.013*breath
			mechanism.rotation.z = 0.36*age-turn*1.84
		_:
			mechanism.position.y = 0.011*breath
