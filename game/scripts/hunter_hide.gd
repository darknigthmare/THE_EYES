extends Skeleton3D
## Continuous skin, sleeves and curved ribs in one surface. Rest segments
## run downward for one unit. The bind pose translates each second limb
## by one unit, keeping elbow and knee loops shared by both influences.

const CHEST := 8
const AROUND := 20
const TORN := Color("58483f")
const LINEN := Color("48403a")
const FLESH := Color("925949")
const BONE := Color("c4ae88")
const CHAR := Color("292526")
static var patterns := {}
var garment := MeshInstance3D.new()
var count := 0


func build(kind: String, skin: ShaderMaterial) -> void:
	for i in 9:
		add_bone("Hinge%d" % i)
		if i % 2:
			set_bone_rest(i,Transform3D(Basis.IDENTITY,Vector3.DOWN))
		reset_bone_pose(i)
	if not patterns.has(kind):
		patterns[kind] = _tailor(kind)
	garment.mesh = patterns[kind]
	garment.skeleton = NodePath("..")
	garment.skin = create_skin_from_rest_transforms()
	garment.material_override = skin
	garment.custom_aabb = AABB(Vector3(-1.28,-0.23,-1.62),Vector3(2.56,2.95,2.77))
	add_child(garment)


func _tailor(kind: String) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var guard := kind == "Usher"
	var hue := Color("3c393a") if guard else (Color("613c37") if kind == "Seamstress" else TORN)
	for side in 2:
		var arm := side*4
		var leg := arm+2
		_tube(mesh,arm,[
			[-0.18,0.008],[-0.15,0.065],[-0.03,0.103],[0.12,0.109],[0.26,0.092],
			[0.35,0.086],[0.48,0.093],[0.61,0.082],[0.79,0.071],[0.93,0.061],
			[1.0,0.069],[1.09,0.065],[1.22,0.079],[1.35,0.073],[1.52,0.061],
			[1.71,0.043],[1.91,0.038],[1.98,0.046],[2.04,0.039],[2.09,0.016]],FLESH,0.82)
		# Split cuffs and gathered seams sit over the forearm.
		var cuff := 1.77 if guard else (1.29 if side == 0 else 0.68)
		_tube(mesh,arm,[
			[-0.19,0.012],[-0.15,0.086],[-0.02,0.128],[0.16,0.126],
			[0.41,0.116],[0.47,0.121],[0.52,0.109],[0.55,0.112],
			[cuff-0.09,0.097],[cuff-0.048,0.103],[cuff,0.105]],hue,0.96,0.035 if guard else 0.21)
		_tube(mesh,leg,[
			[-0.13,0.067],[0,0.107],[0.12,0.119],[0.34,0.113],[0.51,0.107],
			[0.61,0.098],[0.71,0.086],[0.79,0.097],[0.88,0.085],[0.96,0.089],
			[1.0,0.094],[1.065,0.083],[1.13,0.075],[1.25,0.087],[1.37,0.084],
			[1.57,0.057],[1.73,0.056],[1.88,0.052],[2.09,0.056]],hue.darkened(0.20),1.19)
		_tube(mesh,leg,[[1.42,0.086],[1.46,0.089],[1.48,0.079],[1.63,0.069],[1.79,0.073],
			[1.86,0.067],[1.97,0.08],[2.08,0.063]],CHAR,1.02,0.035)
		_tube(mesh,leg,[[1.49,0.089],[1.535,0.088]],LINEN,1.04)
	_tube(mesh,CHEST,[[-0.21,0.028],[-0.13,0.182],[0.0,0.238],[0.19,0.221],
		[0.28,0.212],[0.39,0.199],[0.54,0.175],[0.66,0.134],[0.79,0.144],
		[0.86,0.177],[1.0,0.211],[1.19,0.182],[1.27,0.043]],hue.darkened(0.29),0.70)
	_tube(mesh,CHEST,[[0.785,0.152],[0.812,0.167],[0.884,0.191]],CHAR,0.77)
	if kind == "Hollow":
		for signum: int in [-1,1]:
			for row in 7:
				_rib(mesh,signum,row)
	mesh.generate_normals()
	mesh.generate_tangents()
	return mesh.commit()


func _quad(mesh: SurfaceTool, columns: int, flip := false) -> void:
	var p := count-columns-1
	var order := [p,p+1,count-1,p+1,count,count-1]
	if flip:
		order.reverse()
	for idx in order:
		mesh.add_index(idx)


func _tube(mesh: SurfaceTool, hinge: int, profile: Array, dye: Color, depth: float, fray := 0.0) -> void:
	var next := hinge+1 if hinge != CHEST else 0
	mesh.set_bones(PackedInt32Array([hinge,next,0,0]))
	for i in profile.size():
		var length: float = profile[i][0]
		var weight := smoothstep(0.83,1.17,length) if hinge != CHEST else 0.0
		mesh.set_weights(PackedFloat32Array([1.0-weight,weight,0.0,0.0]))
		for j in AROUND+1:
			var u := float(j)/AROUND
			var a := u*TAU
			var fold := sin(7.0*a+length*4.2+hinge)*0.45+cos(3*a-length*7.)*0.55
			var r: float = profile[i][1]*(1.+0.097*fold)
			var edge := maxf(0.0,0.57+sin(a*9.+hinge)*0.45+cos(a*3.0)*0.28)
			var end := length + (fray*edge if i == profile.size()-1 else 0.0)
			var shade := dye.darkened(0.075-0.07*fold+0.12*absf(sin(length*4.27)))
			mesh.set_color(shade)
			mesh.set_uv(Vector2(u*2.0,end))
			mesh.add_vertex(Vector3(r*cos(a),-end,r*depth*sin(a)))
			if i and j:
				_quad(mesh,AROUND+1,true)
			count += 1


func _rib(mesh: SurfaceTool, side: int, row: int) -> void:
	mesh.set_bones(PackedInt32Array([CHEST,0,0,0]))
	mesh.set_weights(PackedFloat32Array([1,0,0,0]))
	for i in 19:
		var v := i/18.0
		var snapped := 0.23 if row == 3 and side == 1 or row == 5 and side < 0 else 0.0
		var a := lerpf(0.058+0.019*row+snapped,PI-0.018,v)
		var n := Vector3(side*sin(a),0,-cos(a))
		var radius := 0.255-0.0025*row-0.002*row*row
		var centre := n*Vector3(radius,1.,0.181-0.0043*row)
		centre.y = -0.035-0.105*row+0.13*v+0.061*sin(a)+0.019*side*sin(row)
		for j in 9:
			var w := j/8.0
			var arc := TAU*w
			var radius_scale := smoothstep(-0.02,0.12,v)*smoothstep(0.,0.05,1.-v)+0.085
			var thickness := Vector3.UP*0.024*sin(arc)+n*0.015*cos(arc)
			mesh.set_color(BONE.darkened(0.22+0.31*v+0.11*cos(arc+0.3*row)))
			mesh.set_uv(Vector2(v,w*0.25))
			mesh.add_vertex(centre+thickness*radius_scale)
			if i and j:
				_quad(mesh,9,side < 0)
			count += 1


func fit(hinge: int, start: Vector3, end: Vector3) -> void:
	var up := (start-end).normalized()
	var back := Vector3.RIGHT.cross(up).normalized()
	var axes := Basis(up.cross(back),up,back)
	set_bone_pose_position(hinge,start)
	set_bone_pose_rotation(hinge,axes.get_rotation_quaternion())
	set_bone_pose_scale(hinge,Vector3(1.,start.distance_to(end),1.))
