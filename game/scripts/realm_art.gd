extends RefCounted
## Reliefs drawn against the inspection hall shell. All coordinates are local
## to the hall, with +Z pointing inward in the frame of each wall.

const Plan = preload("res://scripts/realm_plan.gd")
const INK := Color("110f14")
const BRASS := Color("cb9755")
const LINEN := Color("dac49e")
const WINE := Color("903435")
const VELVET := Color("3c1521")
const BULB := Color("ffd699")

var _paint := SurfaceTool.new()
var _metal := SurfaceTool.new()
var _lit := SurfaceTool.new()
var _sky := SurfaceTool.new()
var _casts: Array[Transform3D] = []
var _wall := Transform3D.IDENTITY
var _rng := RandomNumberGenerator.new()


static func build(parent: Node3D, arena: EyesArena, realm: String) -> PackedVector3Array:
	var kit := new()
	kit._assemble(parent,arena,realm)
	var positions := PackedVector3Array()
	for cast in kit._casts:
		positions.append(cast.origin)
	return positions


# Cast-iron tread with a different mechanical silhouette in each realm.
# The pale rim matches the real 1.15 m capture radius. The arrow turns
# independently, so the engraved mechanism never spins underfoot.
static func return_plate(station: Node3D, arena: EyesArena, realm: String) -> MeshInstance3D:
	var kit := new()
	kit._wall = Transform3D(Basis(Vector3.RIGHT,-PI*0.5),Vector3.ZERO)
	kit._metal.begin(Mesh.PRIMITIVE_TRIANGLES)
	kit._tread(realm)
	var skin: StandardMaterial3D = arena.mats.iron.duplicate()
	skin.albedo_color = Color.WHITE
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	kit._batch(station,kit._metal,skin,"Tread")
	arena.ring(Vector3.UP*0.05,1.103,1.15,arena.mats.cyan,station)
	var inlay := SurfaceTool.new()
	inlay.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in [-1,1]:
		var inner := Vector3(0,0.897,0.071)
		var outer := Vector3(0,1.071,0.071)
		var wing := Vector3(0.271*side,0.80,0.071)
		var rib := Vector3(0.102*side,0.80,0.071)
		if side > 0:
			kit._quad(inlay,inner,rib,wing,outer,Color.WHITE)
		else:
			kit._quad(inlay,inner,outer,wing,rib,Color.WHITE)
	var arrow := MeshInstance3D.new()
	arrow.name = "NextContact"
	arrow.mesh = inlay.commit()
	arrow.material_override = arena.mats.cyan
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	station.add_child(arrow)
	return arrow


func _tread(realm: String) -> void:
	var steel := Color("928b78")
	var oil := Color("302723")
	var at := Vector3.BACK*0.046
	_arc(_metal,at,0.0,1.103,oil)
	_arc(_metal,at+Vector3.BACK*0.002,0.74,0.78,BRASS)
	_arc(_metal,at+Vector3.BACK*0.003,0.985,1.086,steel)
	var edge := Vector3.RIGHT*1.103
	for i in 48:
		var b := _radial((i+1)*TAU/48.0)*1.103
		_quad(_metal,edge,b,b+at,edge+at,steel)
		edge = b
	for i in 16:
		var a := (i+0.5)*TAU/16
		_box(_metal,at+_radial(a)*0.896,Vector3(0.074,0.074,0.024),BRASS,Basis(Vector3.BACK,a+0.52))
	at.z += 0.008
	match realm:
		"carnival":
			for i in 20:
				var a := i*TAU/20
				_arc(_metal,at,0.156,0.692,WINE if i%2 else LINEN,a,0.285,4)
				_box(_metal,at+_radial(a)*0.61,Vector3(0.16,0.048,0.025),BRASS,Basis(Vector3.BACK,a))
			_arc(_metal,at,0.0,0.133,BRASS)
		"archive":
			_arc(_metal,at,0.0,0.682,LINEN)
			at.z += 0.003
			for i in 48:
				var a := i*TAU/48
				var hour := i%4 == 0
				_panel(_metal,at+_radial(a)*(0.55 if hour else 0.612),0.17 if hour else 0.061,0.033,INK,a)
			for angle in [0.62,2.1]:
				_box(_metal,at+_radial(angle)*0.195,Vector3(0.59,0.054,0.018),INK,Basis(Vector3.BACK,angle))
			_arc(_metal,at+Vector3.BACK*0.013,0.0,0.079,BRASS)
		"dollhouse":
			_arc(_metal,at,0.0,0.691,LINEN)
			_arc(_metal,at+Vector3.BACK*0.002,0.539,0.619,WINE)
			for i in 4:
				_arc(_metal,at+Vector3.BACK*0.003+_radial((i+0.5)*PI/2)*0.278,0.0,0.097,INK,0,TAU,18)
			for side in [-1,1]:
				_box(_metal,at+Vector3.BACK*0.007,Vector3(0.594,0.055,0.017),VELVET,Basis(Vector3.BACK,side*0.7854))
		"void":
			_arc(_metal,at,0.0,0.273,INK)
			for i in 3:
				var radius := 0.31+i*0.136
				var angle := 1.4-i*2.35
				_arc(_metal,at,radius,radius+0.042,BRASS,angle,TAU-0.62)
				_arc(_metal,at+_radial(angle-0.31)*(radius+0.021),0.0,0.081,steel,0,TAU,16)


# The three jaws face the moving brakes. One low mesh keeps the centre of
# the walking lane open and avoids a separate instance per tooth or bolt.
static func carousel_drive(parent: Node3D, iron: StandardMaterial3D) -> MeshInstance3D:
	var kit := new()
	var skin: StandardMaterial3D = iron.duplicate()
	skin.albedo_color = Color.WHITE
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	kit._metal.begin(Mesh.PRIMITIVE_TRIANGLES)
	kit._wheelwork()
	var drive := MeshInstance3D.new()
	drive.name = "BrakeDrive"
	drive.mesh = kit._metal.commit()
	drive.material_override = skin
	parent.add_child(drive)
	return drive


func _wheelwork() -> void:
	_wall = Transform3D(Basis(Vector3.RIGHT,-PI*0.5),Vector3.ZERO)
	var steel := Color("928b78")
	var oil := Color("433631")
	var rust := Color("985137")
	# Raised rims around an oil-dark race and a central ratchet.
	var rims := [[1.05,0.043,oil],[0.92,0.083,steel],[0.88,0.088,INK],[0.73,0.112,rust],
			[0.65,0.119,BRASS],[0.59,0.125,oil],[0.37,0.168,steel],[0.27,0.185,BRASS],[0.19,0.196,INK]]
	var base := Vector3.ZERO
	for index in rims.size():
		var rim: Array = rims[index]
		var inner: float = rims[index+1][0] if index+1 < rims.size() else 0.001
		var outer: float = rim[0]
		var h: float = rim[1]
		var hub := Vector3.BACK*h
		_arc(_metal,hub,inner,outer,rim[2])
		var a := Vector3.RIGHT*outer
		for i in 48:
			var b := _radial((i+1)*TAU/48.0)*outer
			_quad(_metal,a+base,b+base,b+hub,a+hub,rim[2])
			a = b
		base = hub
	for i in 36:
		var angle := TAU*i/36.0 - PI*0.5
		var spoke := _radial(angle)
		var frame := Basis(Vector3.BACK,angle)
		_box(_metal,spoke*0.757+Vector3.BACK*0.08,Vector3(0.109,0.067,0.067),steel,frame)
		if i%3 == 0:
			_box(_metal,spoke*0.477+Vector3.BACK*0.138,Vector3(0.071,0.062,0.03),BRASS,frame)
			_box(_metal,spoke*0.975+Vector3.BACK*0.053,Vector3(0.108,0.053,0.032),rust,frame)
		if i%12 == 0:
			_box(_metal,spoke*0.827+Vector3.BACK*0.142,Vector3(0.94,0.18,0.065),rust,frame)
			for d in [-1,1]:
				_box(_metal,spoke*0.89+frame.y*0.087*d+Vector3.BACK*0.169,Vector3(0.85,0.025,0.058),BRASS,frame)
			_box(_metal,spoke*1.17+Vector3.BACK*0.18,Vector3(0.083,0.235,0.057),steel,frame)
	_box(_metal,Vector3.BACK*0.2,Vector3(0.194,0.194,0.089),rust,Basis(Vector3.BACK,PI/4))
	_box(_metal,Vector3.BACK*0.25,Vector3(0.138,0.041,0.026),steel)


func _assemble(parent: Node3D, arena: EyesArena, realm: String) -> void:
	_rng.seed = 1903
	for surface in [_paint,_metal,_lit,_sky]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for end: int in [-1,1]:
		for side: int in [-1,1]:
			var facing := Basis(Vector3.UP,0.0 if end < 0 else PI)
			_wall = Transform3D(facing,Vector3(side*6.18,0,end*15.45))
			match realm:
				"carnival": _booth(side)
				"archive": _registry(side*end)
				"dollhouse": _cabinet(side*end)
				"void": _orrery(side)
				_: return
			# Leave both annex doorways and the central eye socket uncovered.
			for offset in [3.34,13.66]:
				_wall = Transform3D(Basis(Vector3.UP,-side*PI/2),Vector3(side*10.98,0,end*offset))
				match realm:
					"carnival":
						_curtain(1.48)
						_wheel(Vector3(0,3.8,0.25),1.04)
					"archive": _drawers(-1.43,0.32,3,10)
					"dollhouse": _spool()
					"void": _shards()
	_wall = Transform3D.IDENTITY
	match realm:
		"carnival": _big_top()
		"archive": _conveyor()
		"dollhouse": _joinery()
		"void": _firmament()
	for side: int in [-1,1]:
		var sill := Vector3(side*(Plan.WIDTH[realm]+Plan.EXTENSION-0.01),-side*Plan.HEIGHT,0)
		_wall = Transform3D(Basis(Vector3.UP,-side*PI/2),sill)
		_landing(realm,side)
	# One batch per finish. Keep the hall's world-space grime and roughness.
	var paint: StandardMaterial3D = arena.mats.enamel.duplicate()
	var metal: StandardMaterial3D = arena.mats.iron.duplicate()
	metal.metallic = 0.58
	# Backlit clock faces retain the enamel patina, bare bulbs do not.
	var lit: StandardMaterial3D = paint.duplicate() if realm == "archive" else StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for m in [paint,metal,lit]:
		m.albedo_color = Color.WHITE
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if realm == "carnival":
		_stage_drops(parent,arena,paint)
	else:
		_screens(parent,realm,paint)
	if realm == "dollhouse":
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = preload("res://scripts/hunter_wardrobe.gd").mask("Reflection",2)
		batch.instance_count = _casts.size()
		for j in _casts.size():
			batch.set_instance_transform(j,_casts[j])
		var china: StandardMaterial3D = paint.duplicate()
		china.roughness = 0.39
		china.clearcoat_enabled = true
		china.clearcoat = 0.28
		china.clearcoat_roughness = 0.32
		# Wall reliefs lie beyond the downward key light's cone. The
		# cabinet and wall behind each cast already provide its silhouette.
		arena._place_batch(parent,"Porcelain",Vector3.ZERO,batch,china).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_batch(parent,_paint,paint,"Relief")
	_batch(parent,_metal,metal,"Hardware")
	_batch(parent,_lit,lit,"Marquetry")
	if realm == "void":
		var sky := ShaderMaterial.new()
		sky.shader = preload("res://assets/materials/realm_sky.gdshader")
		_batch(parent,_sky,sky,"Firmament")


func _batch(parent: Node3D, surface: SurfaceTool, material: Material, title: String) -> void:
	var relief := MeshInstance3D.new()
	relief.name = title
	relief.mesh = surface.commit()
	relief.material_override = material
	relief.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(relief)


func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	surface.set_color(tint)
	surface.set_normal(_wall.basis*(b-a).cross(c-a).normalized())
	var first := _wall*a
	var third := _wall*c
	surface.add_vertex(first)
	surface.add_vertex(third)
	surface.add_vertex(_wall*b)
	if a != d:
		surface.add_vertex(first)
		surface.add_vertex(_wall*d)
		surface.add_vertex(third)


func _panel(surface: SurfaceTool, p: Vector3, width: float, height: float, tint: Color, tilt := 0.0) -> void:
	var x := Vector3(cos(tilt),sin(tilt),0)*width*0.5
	var y := Vector3(-sin(tilt),cos(tilt),0)*height*0.5
	_quad(surface,p-x-y,p+x-y,p+x+y,p-x+y,tint)


func _box(surface: SurfaceTool, p: Vector3, size: Vector3, tint: Color, axes := Basis.IDENTITY) -> void:
	var x := axes.x*size.x*0.5
	var y := axes.y*size.y*0.5
	var z := axes.z*size.z*0.5
	_quad(surface,p-x-y+z,p+x-y+z,p+x+y+z,p-x+y+z,tint)
	_quad(surface,p+x-y-z,p-x-y-z,p-x+y-z,p+x+y-z,tint)
	for side: int in [-1,1]:
		var a := side*x
		var b := side*y
		_quad(surface,p+a-y+side*z,p+a-y-side*z,p+a+y-side*z,p+a+y+side*z,tint)
		_quad(surface,p-x+b+side*z,p+x+b+side*z,p+x+b-side*z,p-x+b-side*z,tint)


func _rod(a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	_box(_metal,(a+b)*0.5,Vector3(width,a.distance_to(b),width),tint,
		Basis(Quaternion(Vector3.UP,(b-a).normalized())))


func _radial(angle: float) -> Vector3:
	return Vector3(cos(angle),sin(angle),0)


func _arc(surface: SurfaceTool, p: Vector3, inner: float, outer: float, tint: Color,
		start := 0.0, sweep := TAU, count := 48) -> void:
	var a := _radial(start)
	for i in range(1,count+1):
		var b := _radial(start+sweep*i/count)
		_quad(surface,p+a*inner,p+a*outer,p+b*outer,p+b*inner,tint)
		a = b


func _dome(p: Vector3, radius: Vector3, tint: Color, count := 16) -> void:
	var a := Vector3.BACK
	for band in range(1,6):
		var angle := band*PI/10
		var b := Vector3(sin(angle),0,cos(angle))
		for i in count:
			var start := Basis(Vector3.BACK,i*TAU/count)
			var stop := Basis(Vector3.BACK,(i+1)*TAU/count)
			_quad(_paint,p+radius*(start*a),p+radius*(start*b),p+radius*(stop*b),p+radius*(stop*a),tint)
		a = b


func _curtain(width: float) -> void:
	var folds := roundi(width*12)
	for i in folds:
		var x := lerpf(-width,width,float(i)/folds)
		var right := x+2.0*width/folds
		var a := Vector3(x,0.17+0.07*cos(i),0.02 if i%2 else 0.18)
		var b := Vector3(right,0.17+0.07*cos(i+1),0.18 if i%2 else 0.02)
		var c := Vector3(b.x,5.67,0.6*b.z)
		var d := Vector3(a.x,5.67,0.6*a.z)
		_quad(_paint,a,b,c,d,VELVET if i%2 else WINE.darkened(0.13))
		_quad(_metal,a.lerp(d,0.08),b.lerp(c,0.08),b.lerp(c,0.11),a.lerp(d,0.11),BRASS)


func _wheel(p: Vector3, radius: float) -> void:
	_arc(_metal,p,0.0,radius,BRASS)
	_arc(_paint,p+Vector3.BACK*0.01,0.0,radius*0.9,INK)
	for i in 12:
		var a := _radial(i*TAU/12)
		var b := _radial((i+0.5)*TAU/12)
		var c := _radial((i+1)*TAU/12)
		var hub := p+Vector3.BACK*0.02
		_quad(_metal,hub+a*radius*0.26,hub+b*radius*0.87,hub+c*radius*0.26,hub,BRASS)
	_arc(_lit,p+Vector3.BACK*0.04,0.0,radius*0.24,BULB)
	_arc(_paint,p+Vector3.BACK*0.06,0.0,radius*0.14,INK)


func _booth(side: int) -> void:
	_curtain(3.83)
	# Serrated brass organ pipes fan out from behind the ticket grille.
	for i in range(-13,14):
		var height := 1.95+0.7*cos(i*0.45)+0.4*absf(sin(i*0.79))
		var x := i*0.22
		_box(_metal,Vector3(x,1.35+height/2,0.215),Vector3(0.16,height,0.125),BRASS)
		_panel(_paint,Vector3(x,1.12+height,0.284),0.12,0.18,INK)
		_panel(_metal,Vector3(x,1.32+height,0.285),0.22,0.055,LINEN)
	_box(_paint,Vector3(0,0.81,0.245),Vector3(6.32,1.2,0.13),WINE)
	for i in range(-4,5):
		_panel(_metal,Vector3(0.68*i,0.8,0.32),0.56,0.86,BRASS)
		_panel(_paint,Vector3(0.68*i,0.8,0.33),0.50,0.8,VELVET)
	for h in [0.23,1.4]:
		_box(_metal,Vector3(0,h,0.29),Vector3(6.5,0.12,0.19),BRASS)
	_wheel(Vector3(0,3.22,0.31),1.18)
	for i in range(-9,9):
		var x := i*0.414
		var y := 4.77-0.042*x*x
		var h := 4.77-0.042*(x+0.414)**2
		var a := Vector3(x,y,0.35)
		var b := Vector3(x+0.414,h,0.35)
		_quad(_paint,a,b,Vector3(b.x,5.64,0.14),Vector3(x,5.64,0.14),WINE if i%2 else LINEN)
		_rod(a,b,0.115,BRASS)
		if (i+side)%5:
			_arc(_lit,(a+b)/2+Vector3.BACK*0.07,0.0,0.063,BULB,0,TAU,10)
	_box(_metal,Vector3(0,5.65,0.14),Vector3(7.69,0.1,0.12),BRASS)
	for edge in [-1,1]:
		_box(_metal,Vector3(edge*3.48,2.29,0.24),Vector3(0.15,4.4,0.17),BRASS)
		for i in 13:
			_arc(_lit,Vector3(edge*3.48,0.49+i*0.29,0.342),0.0,0.043,BULB,0,TAU,8)


func _big_top() -> void:
	# Two swags of faded canvas sag on either side of the overhead rail.
	for side: int in [-1,1]:
		for i in range(-13,13):
			var z := i*1.16
			for j in 10:
				var a := Vector3(side*(1.9+0.86*j),6.57-0.73*sin(PI*j/10),z)
				var b := Vector3(side*(1.9+0.86*(j+1)),6.57-0.73*sin(PI*(j+1)/10),z)
				_quad(_paint,a,b,b+Vector3.BACK*1.16,a+Vector3.BACK*1.16,WINE if i%2 else LINEN)
			_rod(Vector3(side*1.91,6.52,z),Vector3(side*1.91,6.52,z+1.16),0.14,BRASS)



# The side eyes hang above the stage. Fly two velvet legs high enough to
# jump under. Use the actual folds for sight in both directions. The open
# ends expose a standing performer to the north and south sockets.
func _stage_drops(parent: Node3D, arena: EyesArena, material: StandardMaterial3D) -> void:
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in [-1,1]:
		_wall = Transform3D(Basis(Vector3.UP,-side*PI/2),Vector3(side*6.38,0,2.1))
		_rod(Vector3(-2.78,5.48,0),Vector3(2.78,5.48,0),0.082,BRASS.darkened(0.35))
		for x in [-2.4,0,2.4]:
			_rod(Vector3(x,5.48,0),Vector3(x,6.52,0),0.046,INK)
		var prev := Vector3.ZERO
		for i in 97:
			var u := i/96.0
			var wave := sin(16.0*TAU*u+0.35*cos(3.0*TAU*u))
			var hem := Vector3(5.2*u-2.6,2.78+0.2*pow(cos(3.0*PI*u),2)+0.016*wave,0.12*wave)
			if i:
				var upper := Vector3(hem.x,5.49,hem.z*0.48)
				var left := Vector3(prev.x,5.49,prev.z*0.48)
				var a := prev.lerp(left,0.033)
				var b := hem.lerp(upper,0.033)
				var c := prev.lerp(left,0.048)
				var d := hem.lerp(upper,0.048)
				_quad(cloth,prev,hem,b,a,VELVET)
				_quad(cloth,a,b,d,c,BRASS.darkened(0.32))
				_quad(cloth,c,d,upper,left,WINE.lerp(VELVET,0.34+0.21*wave))
			prev = hem
	# Two hanging playbills catch the ray to a bowed head. Standing to
	# step or freeze exposes the operator above the brass rim again.
	for end: int in [-1,1]:
		var z := -7.5 if end < 0 else 10.5
		_wall = Transform3D(Basis(Vector3.UP,0 if end < 0 else PI),Vector3(0,3.14,z))
		_box(cloth,Vector3.ZERO,Vector3(5.1,0.44,0.072),VELVET)
		for edge: int in [-1,1]:
			_rod(Vector3(edge*2.15,0.22,0),Vector3(edge*2.15,3.45,0),0.024,INK)
			_box(_metal,Vector3(0,edge*0.19,0.036),Vector3(5.1,0.021,0.014),BRASS)
			_arc(_metal,Vector3(edge*2.12,0,0.043),0.046,0.08,BRASS,0,TAU,12)
		var signboard := arena.inscription("L O W E R    Y O U R    H E A D",
			_wall * Vector3(0,0,0.049),LINEN,20,parent)
		signboard.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		signboard.basis = _wall.basis
		signboard.outline_size = 1
		signboard.shaded = true
	_hang(parent,cloth,material,"StageDrops")


# The gaps stay open down the central aisle. Side covers interrupt a long
# chase across the room, end covers shelter the outer lanes in the middle.
func _screens(parent: Node3D, realm: String, material: Material) -> void:
	var panels := SurfaceTool.new()
	panels.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		for lane in [-1,1]:
			_wall = Transform3D(Basis(Vector3.UP,-side*PI/2),Vector3(side*6.28,3.32,lane*2.15))
			_shade(panels,realm,3.64)
			_wall = Transform3D(Basis(Vector3.UP,0 if side < 0 else PI),Vector3(lane*3.1,3.19,side*6.86))
			_shade(panels,realm,3.55)
	_hang(parent,panels,material,"SuspendedScreens")
	_wall = Transform3D.IDENTITY


func _shade(panels: SurfaceTool, realm: String, width: float) -> void:
	var edge := width*0.5
	for side in [-1,1]:
		var pin := Vector3((edge-0.18)*side,0.54,0)
		_rod(pin,pin+Vector3.UP*(6.78-(_wall*pin).y),0.025,INK)
	_rod(Vector3(-edge,0.57,0),Vector3(edge,0.57,0),0.073,BRASS.darkened(0.39))
	match realm:
		"dollhouse":
			# Stained bed linen. A gathered hem casts the same shadow as
			# its collision surface, with a narrow strip of worn red binding.
			var last := Vector3.ZERO
			for i in 37:
				var u := i/36.0
				var fold := sin(TAU*6.0*u+0.65*cos(14.0*u))
				var hem := Vector3(width*u-edge,-0.43-0.092*sin(PI*u)+0.026*fold,0.096*fold)
				if i:
					var left := Vector3(last.x,0.56,last.z*0.28)
					var right := Vector3(hem.x,0.56,hem.z*0.28)
					var a := last.lerp(left,0.085)
					var b := hem.lerp(right,0.085)
					_quad(panels,last,hem,b,a,VELVET)
					_quad(panels,a,b,right,left,LINEN.darkened(0.27+0.078*fold) if i%12 != 1 else WINE.darkened(0.3))
				last = hem
		"archive":
			# Hanging index drawers, close to the desks they catalogue.
			_box(panels,Vector3.ZERO,Vector3(width,1.1,0.09),INK)
			for x in 6:
				for y in 2:
					var u := Vector3((x-2.5)*width/6.0,(y-0.5)*0.52,0.056)
					_box(panels,u,Vector3(width/6.0-0.033,0.49,0.055),Color("755441").darkened((x+3*y)%4*0.082))
					_box(_metal,u+Vector3.BACK*0.051,Vector3(0.23,0.121,0.03),BRASS)
					_panel(_paint,u+Vector3.BACK*0.068,0.18,0.068,LINEN)
		"void":
			# Fractured pieces of slate hanging from the same suspension rail.
			for i in 9:
				var x := width*(i/9.0-0.5)
				var right := x+width/9.0-0.012
				var a := Vector3(x,-0.43-0.064*(i%3),0.02*(i%2))
				var b := Vector3(right,-0.59+0.029*(i%5),a.z)
				var c := Vector3(right,0.56,0)
				var d := Vector3(x,0.56,0)
				_quad(panels,a,b,c,d,Color("3b4a52").darkened(0.1*(i%4)))
				_rod(a,b,0.027,BRASS.darkened(0.25))


func _hang(parent: Node3D, panels: SurfaceTool, material: Material, title: String) -> void:
	var screen := MeshInstance3D.new()
	screen.name = title
	screen.mesh = panels.commit()
	screen.material_override = material
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	parent.add_child(screen)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var folds := screen.mesh.create_trimesh_shape()
	folds.backface_collision = true
	shape.shape = folds
	screen.add_child(body)
	body.add_child(shape)


func _drawers(left: float, base: float, cols: int, rows: int) -> void:
	_box(_paint,Vector3(left+cols*0.475,base+rows*0.26,0.038),Vector3(cols*0.95,rows*0.52,0.09),INK)
	for i in cols:
		for j in rows:
			var p := Vector3(left+0.475+i*0.95,base+0.26+j*0.52,0.092)
			var tint := Color("63796e").darkened(_rng.randf_range(0.0,0.43))
			if _rng.randf() < 0.1:
				p.z += 0.08
				_box(_metal,p-Vector3.BACK*0.045,Vector3(0.9,0.47,0.08),tint)
			else:
				_panel(_metal,p,0.9,0.47,tint)
			_panel(_metal,p+Vector3(0,0.082,0.013),0.38,0.162,BRASS)
			_panel(_paint,p+Vector3(0,0.082,0.02),0.315,0.108,LINEN.darkened(_rng.randf_range(0,0.38)))
			_panel(_paint,p+Vector3(0,-0.1,0.01),0.256,0.11,INK)
			_panel(_metal,p+Vector3(0,-0.08,0.052),0.28,0.068,BRASS)


func _registry(side: int) -> void:
	_drawers(-3.8,0.32,2,10)
	_drawers(1.9,0.32,2,10)
	_drawers(-1.9,0.32,4,2)
	_panel(_paint,Vector3(0,3.46,0.01),3.8,4.2,INK)
	for i in range(-9,10):
		_box(_metal,Vector3(i*0.194,3.46,0.072),Vector3(0.038,4.14,0.074),Color("53615e"))
	for i in 4:
		_rod(Vector3(-3.9,5.55+i*0.075,0.112),Vector3(3.9,5.55+i*0.075,0.112),0.063,BRASS)
	# Opposing clocks disagree even though the hands have ceased moving.
	var face := Vector3(0,3.47,0.16)
	_arc(_metal,face,0.0,1.8,BRASS)
	_arc(_paint,face+Vector3.BACK*0.02,0.0,1.72,INK)
	_arc(_lit,face+Vector3.BACK*0.03,0.0,1.58,Color("b8ae8a"))
	_arc(_metal,face+Vector3.BACK*0.043,1.268,1.295,BRASS)
	for i in 60:
		var theta := TAU*i/60
		var hour := i%5 == 0
		_panel(_paint,face+_radial(theta)*(1.36 if hour else 1.49)+Vector3.BACK*0.05,
			0.35 if hour else 0.11,0.095 if hour else 0.033,INK,theta)
	var seconds := face+Vector3(0,-0.75,0.043)
	_arc(_metal,seconds,0.284,0.319,BRASS)
	for i in 12:
		var theta := TAU*i/12
		_panel(_paint,seconds+_radial(theta)*0.239,0.068,0.024,INK,theta)
	_panel(_paint,seconds+Vector3.BACK*0.013,0.31,0.028,WINE,side*0.51)
	for i in 2:
		var theta := (0.63 if i == 0 else 2.71)*side+(0.0 if side > 0 else 0.32)
		var ray := _radial(theta)
		_rod(face-ray*0.23+Vector3.BACK*0.13,face+ray*(0.91 if i == 0 else 1.37)+Vector3.BACK*0.13,
			0.123 if i == 0 else 0.08,INK)
	_arc(_metal,face+Vector3.BACK*0.208,0.0,0.137,BRASS)


func _conveyor() -> void:
	for side: int in [-1,1]:
		for x in [3.1,4.8,7.8,9.5]:
			_box(_metal,Vector3(x*side,6.12,0),Vector3(0.16,0.38,30.6),Color("927959"))
		for i in range(-10,10):
			for track in [3.95,8.65]:
				var p := Vector3(track*side,6.26,(i+0.5)*1.49)
				var stack := Vector3(1.54,_rng.randf_range(0.36,0.73),1.24)
				_box(_paint,p,stack,LINEN.darkened(_rng.randf_range(0.25,0.62)))
				for x in [-0.46,0.46]:
					_box(_metal,p+Vector3.RIGHT*x,Vector3(0.057,stack.y+0.025,1.27),Color("47372a"))


func _spool() -> void:
	# A bobbin of thread, the broken needle still lodged in its core.
	var wood := Color("683327")
	_panel(_paint,Vector3(0,2.96,0.026),2.87,5.36,wood)
	_panel(_paint,Vector3(0,2.96,0.042),2.62,5.1,INK)
	_rod(Vector3(-0.88,0.91,0.093),Vector3(0.91,5.19,0.093),0.085,LINEN)
	_arc(_metal,Vector3(0.99,5.31,0.1),0.117,0.169,LINEN)
	for h in [1.93,4.01]:
		_box(_paint,Vector3(0,h,0.19),Vector3(2.28,0.21,0.24),LINEN)
		_rod(Vector3(-1.16,h,0.328),Vector3(1.16,h,0.328),0.056,BRASS)
	for i in 33:
		_panel(_paint,Vector3(0,2.062+i*0.056,0.18),1.82,0.079,WINE.darkened(_rng.randf_range(0,0.52)))
	_rod(Vector3(-0.91,2.11,0.24),Vector3(0.89,3.46,0.24),0.044,WINE)


func _cabinet(side: int) -> void:
	var wood := Color("603129")
	var porcelain := Color("eee3cb")
	_panel(_paint,Vector3(0,2.94,0.02),7.69,5.6,wood)
	for x in [-3.6,-2.36,2.36,3.6]:
		_box(_paint,Vector3(x,2.96,0.137),Vector3(0.33,5.52,0.23),wood.lightened(0.12))
		for y in [0.54,0.73,5.17,5.36]:
			_box(_metal,Vector3(x,y,0.157),Vector3(0.48,0.115,0.27),BRASS)
	for y in [0.22,5.62]:
		_box(_paint,Vector3(0,y,0.159),Vector3(7.81,0.29,0.268),wood.lightened(0.16))
		for i in range(-16,17):
			_panel(_metal,Vector3(0.225*i,y,0.303),0.097,0.097,BRASS,PI/4)
	for edge in [-1,1]:
		for i in 7:
			_panel(_paint,Vector3(edge*2.99,0.95+i*0.679,0.075),0.46,0.46,VELVET,PI/4)
			_arc(_metal,Vector3(edge*2.99,0.95+i*0.679,0.088),0.054,0.114,BRASS,0,TAU,12)
	_panel(_paint,Vector3(0,3,0.05),4.34,4.91,INK)
	_arc(_metal,Vector3(0,3.44,0.075),1.94,2.03,BRASS,-0.12,PI+0.24)
	# Fluted fabric, detached arms, and a ruff below the porcelain head.
	for i in range(-7,7):
		var a := Vector3(i*0.174,0.59,0.196 if i%2 else 0.29)
		var b := Vector3((i+1)*0.174,0.59,0.29 if i%2 else 0.196)
		_quad(_paint,a,b,Vector3(b.x*0.55,2.68,b.z),Vector3(a.x*0.55,2.68,a.z),WINE if i%2 else VELVET)
	for edge in [-1,1]:
		var shoulder := Vector3(edge*0.99,2.47,0.16)
		var elbow := Vector3(edge*1.56,1.81,0.16)
		var hand := Vector3(edge*1.7,1.03,0.16)
		_rod(shoulder,elbow,0.245,porcelain)
		_rod(elbow,hand,0.211,porcelain)
		for p in [shoulder,elbow,hand]:
			_dome(p,Vector3(0.243,0.259,0.185),porcelain,12)
			_arc(_metal,p+Vector3.BACK*0.19,0.0,0.071,BRASS,0,TAU,12)
	for i in range(-5,6):
		_arc(_paint,Vector3(i*0.151,2.51+0.012*i*i,0.321),0.0,0.163,LINEN,0,TAU,12)
	_effigy(Vector3(0,3.8,0.154),Vector3(10.3,9.3,2.1),side*0.21,side)


# The cabinet and the ten hanging bodies are casts from the same mould.
# A broken eye reflects a pin light on just one side of each cast.
func _effigy(at: Vector3, size: Vector3, tilt: float, light: int) -> void:
	var base := _wall
	_wall *= Transform3D(Basis(Vector3.BACK,tilt),at)
	_casts.append(_wall * Transform3D(Basis(Vector3.UP,PI).scaled_local(size),Vector3.ZERO))
	for side: int in [-1,1]:
		var orbit := Vector3(side*0.034,0.009,0.072)*size
		_dome(orbit,Vector3(0.018,0.013,0.012)*size,INK,10)
		if side == light:
			var glint := orbit+Vector3(-0.002,0.0015,0.013)*size
			_arc(_lit,glint,0.0,0.0016*size.x,LINEN,0,TAU,8)
		var pin := Vector3(side*0.083,0.003,-0.009)*size
		_arc(_metal,pin,0.0,size.x*0.007,BRASS,0,TAU,10)
	_wall = base


func _marionette(index: int, side: int, top: float) -> void:
	var t := index*4.2 + side
	var face := Vector3(index*0.784,1.77+sin(t)*0.292,0.122)
	var glaze := Color("bdaf95").darkened(_rng.randf_range(0.05,0.32))
	var tilt := 0.39*cos(t*2.7)+(0.73*side if index == 0 else 0.0)
	_rod(face,Vector3(face.x+0.12,top-0.15,0.065),0.009,LINEN)
	_effigy(face,Vector3(2.18,1.87,1.15),tilt,side if index%2 else 0)
	# Hinges, shoulders and the collar hold the two pieces of the bodice.
	var chest := face+Vector3(0,-0.41,-0.002)
	var waist := chest+Vector3(0,-0.212,0)
	_dome(chest,Vector3(0.14,0.18,0.1),glaze,12)
	_dome(waist,Vector3(0.119,0.094,0.077),VELVET)
	for i in range(-4,5):
		_arc(_paint,chest+Vector3(i*0.029,0.148+0.002*i*i,0.064),0.0,0.037,LINEN,0,TAU,10)
	for i in range(-7,7):
		var a := Vector3(i*0.012,0.044,0.074)
		var b := Vector3((i+1)*0.012,0.044,0.074)
		var c := Vector3(b.x*2.21,-0.16+0.023*sin(i*7.+t),0.114 if i%2 else 0.073)
		var d := Vector3(a.x*2.21,-0.16+0.023*sin((i-1)*7.+t),0.073 if i%2 else 0.114)
		_quad(_paint,waist+a,waist+b,waist+c,waist+d,VELVET if (i+side)%3 else WINE.darkened(0.33))
	for edge: int in [-1,1]:
		var shoulder := chest+Vector3(0.161*edge,0.069,0)
		var elbow := shoulder+Vector3(0.131*edge,-0.151+0.061*cos(t*edge),0.029)
		var wrist := elbow+Vector3(edge*0.035,sin(t+edge)*0.202,0.05)
		var hip := waist+Vector3(0.068*edge,-0.045,-0.019)
		var knee := hip+Vector3(0.017*edge,-0.27,0.079)
		var ankle := knee+Vector3(edge*0.086,-0.266,-0.034)
		_rod(hip,knee,0.088,glaze)
		_rod(knee,ankle,0.067,glaze)
		_dome(ankle+Vector3(0,-0.065,0.02),Vector3(0.052,0.097,0.055),INK)
		_rod(shoulder,elbow,0.067,glaze)
		_rod(elbow,wrist,0.052,glaze)
		for p in [shoulder,elbow,wrist,knee,ankle]:
			_dome(p,Vector3(0.052,0.052,0.049),glaze.darkened(0.15),8)
			_arc(_metal,p+Vector3.BACK*0.049,0.0,0.017,BRASS,0,TAU,8)
		for digit in 4:
			var tip := wrist+Vector3((digit-1.5)*0.02,-0.042,0.02)
			_rod(tip,tip+Vector3(edge*0.013,-0.08+0.006*digit,0.014),0.014,glaze)
		_rod(wrist,Vector3(wrist.x,top-0.15,0.107),0.006,LINEN)


func _joinery() -> void:
	for side: int in [-1,1]:
		for x in [2.41,6.25,10.09]:
			_box(_paint,Vector3(side*x,6.36,0),Vector3(0.4,0.75,30.59),Color("61382a"))
			_box(_metal,Vector3(side*x,5.952,0),Vector3(0.145,0.073,30.59),BRASS)
		for i in range(-4,5):
			_box(_paint,Vector3(6.25*side,6.37,i*3.47),Vector3(8.29,0.661,0.485),Color("7a4738"))
			for x in [4.33,8.17]:
				_box(_paint,Vector3(side*x,6.666,i*3.47),Vector3(3.34,0.13,2.85),Color("4a2421"))


func _shards() -> void:
	_panel(_sky,Vector3(0,3.01,0.024),2.93,5.55,Color.WHITE)
	for i in 12:
		var y := 0.6+i*0.436
		var p := Vector3(_rng.randf_range(-0.88,0.88),y,0.164)
		var axes := Basis(Vector3.BACK,_rng.randf_range(-1,1))
		_box(_paint,p,Vector3(_rng.randf_range(0.13,0.56),0.524,0.194),Color("536877"),axes)
		_box(_metal,p+axes.y*0.25,Vector3(0.412,0.03,0.212),LINEN,axes)


func _orrery(side: int) -> void:
	_panel(_sky,Vector3(0,3,0.015),7.69,5.8,Color.WHITE)
	var p := Vector3(0,3.36,0.147)
	for i in 3:
		var radius := 2.19+i*0.316
		for j in 3:
			var start := 2.094*j+i*0.344+0.429*side
			_arc(_metal,p,radius-0.09,radius,BRASS,start,1.76)
			_arc(_lit,p,radius+0.048,radius+0.061,Color("98a9af"),start,1.53)
			_arc(_metal,p+_radial(start)*radius,0.0,0.148,LINEN,0,TAU,16)
			for k in 6:
				var tilt := start+0.25*(k+1)
				_panel(_metal,p+_radial(tilt)*(radius-0.116)+Vector3.BACK*0.01,0.14,0.052,LINEN,tilt)
	for edge in [-1,1]:
		for i in 13:
			var height := _rng.randf_range(0.37,1.5)
			var pos := Vector3(edge*_rng.randf_range(2.84,3.48),0.82+i*0.366,0.201)
			var axes := Basis(Vector3.BACK,_rng.randf_range(-0.37,0.37))
			_box(_paint,pos,Vector3(0.37,height,0.226),Color("384f60"),axes)
			_box(_metal,pos+axes.y*(0.5*height),Vector3(0.382,0.066,0.239),LINEN,axes)


func _firmament() -> void:
	_quad(_sky,Vector3(-10.8,6.7,15),Vector3(-10.8,6.7,-15),
		Vector3(10.8,6.7,-15),Vector3(10.8,6.7,15),Color.WHITE)
	_wall = Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(0,5.99,0))
	for j in [-1,1]:
		var hub := Vector3(0,j*7,0)
		for i in 3:
			var radius := 4.12+i*1.29
			_arc(_metal,hub,radius-0.14,radius,BRASS,j*1.3,5.81,80)
			for k in 17:
				var theta := TAU*k/17
				var p := hub+_radial(theta)*radius
				_arc(_lit,p+Vector3.BACK*0.06,0.0,0.064,LINEN,0,TAU,10)
				if k%4 == 0:
					_rod(p,p+_radial(theta)*0.63,0.124,BRASS)

# Everything projects less than the rail offset. This keeps the metalwork
# on the far side of the handrail and preserves both walking lanes.
func _landing(realm: String, side: int) -> void:
	var oxide := Color("75452e")
	var enamel := Color("abb4a3")
	var frame := Color("39433e")
	var top := 3.11 if side > 0 else 3.86
	for edge: int in [-1,1]:
		for i in 4:
			var x := edge*(2.15+i*1.6)
			var base := -Plan.HEIGHT*maxf(0,x*edge-Plan.LANDING)/(Plan.RUN-Plan.LANDING)
			var rise := top-base if side < 0 else top
			var foot := base if side < 0 else -base
			_box(_metal,Vector3(x,foot+0.5*rise,0.06),Vector3(0.13,rise,0.11),frame)
			for y in [foot+0.24,foot+rise-0.18]:
				_box(_metal,Vector3(x,y,0.11),Vector3(0.19,0.092,0.08),oxide)
	# The centre is the walkable threshold. The old decorative blind door
	# now sits on the solid return wall at the foot of the stairs.
	_box(_metal,Vector3(0,2.944,0.066),Vector3(4.4,0.149,0.122),oxide)
	for edge: int in [-1,1]:
		var x := 2.029*edge
		_box(_metal,Vector3(x,1.44,0.024),Vector3(0.054,2.88,0.16),BRASS)
		for j in 9:
			_arc(_metal,Vector3(x,0.143+j*0.326,0.105),0,0.018,frame,0,TAU,7)
		_box(_metal,Vector3(0,0.012,edge*0.141),Vector3(4,0.01,0.044),BRASS)
	_wall.origin = Vector3(_wall.origin.x,0,side*12.69)
	match realm:
		"carnival":
			_panel(_paint,Vector3(0,1.54,0.014),4.3,2.88,Color("221718"))
			for i in range(-2,3):
				var hub := Vector3(i*0.79,1.96+0.45*cos(i*2.7),0.081)
				var r := 0.41 if i%2 == 0 else 0.29
				_arc(_metal,hub,r-0.052,r,oxide)
				for j in 6:
					_rod(hub,hub+_radial(j*TAU/6+i)*r,0.038,frame)
				_arc(_metal,hub+Vector3.BACK*0.04,0,0.086,BRASS,0,TAU,12)
				for signum: int in [-1,1]:
					var anchor := hub+Vector3.RIGHT*r*signum
					var end := 0.34+0.48*_rng.randf()
					_rod(anchor,Vector3(anchor.x,end,anchor.z),0.026,LINEN.darkened(0.47))
					if signum == 1:
						_box(_metal,Vector3(anchor.x,end,0.086),Vector3(0.29,0.48,0.1),oxide)
						_panel(_paint,Vector3(anchor.x,end,0.15),0.16,0.26,INK)
			if side > 0:
				for i in range(-2,3):
					_box(_metal,Vector3(i*0.63,0.49,0.139),Vector3(0.105,0.94,0.11),frame)
					_arc(_metal,Vector3(i*0.63,0.53,0.216),0.161,0.202,WINE,0,TAU,18)
		"archive":
			_drawers(-1.9,0.16,4,5 if side > 0 else 6)
			# Brass document chutes. A bundle of mouldering case notes
			# protrudes from an open drawer at the bottom of the descent.
			for i in range(-2,3,2):
				var x := i*0.95
				_box(_metal,Vector3(x,top/2,0.164),Vector3(0.11,top,0.125),oxide)
				for j in 6:
					_box(_metal,Vector3(x,0.3+j*0.51,0.17),Vector3(0.144,0.072,0.15),BRASS.darkened(0.2))
			for j in 9:
				var p := Vector3(-0.49+j*0.02,0.5+j*0.009,0.18+j*0.005)
				_panel(_paint,p,0.32,0.45,LINEN.darkened(_rng.randf_range(0.02,0.6)),0.06*j)
		"dollhouse":
			_panel(_paint,Vector3(0,top/2,0.018),4.16,top-0.23,Color("241819"))
			for i in range(-2,3):
				_marionette(i,side,top)
		"void":
			_panel(_sky,Vector3(0,top/2,0.02),4.19,top-0.12,Color.WHITE)
			var centre := Vector3(0,1.6,0.056)
			for i in 22:
				var angle := i*TAU/22
				var bone := Color("aaa292").darkened(_rng.randf_range(0.08,0.54))
				var end := centre+_radial(angle)*_rng.randf_range(1.09,1.39)
				var root := centre+_radial(angle+0.24)*0.75
				_rod(root,end,0.098,bone)
				_dome(end,Vector3(0.082,0.09,0.08),bone,8)
			_arc(_lit,centre,0.6,0.614,enamel)
			_arc(_paint,centre,0.0,0.6,INK)
			_arc(_lit,centre+Vector3.BACK*0.02,0,0.033,BULB)
