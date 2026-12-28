extends "res://scripts/realm_art.gd"
## Permanent scenery stays inside the silhouette of the collision screens.
## Repeated veneers, stitches and mouldings share two room-sized draws.
const Layout = preload("res://scripts/record_plan.gd")
const FELT := Color("411d1e")
const COPPER := Color("b18b5f")
const WOOD := Color("715346")
const PAPER := Color("d3c6a9")
const ASH := Color("797567")
var shape: Layout


# A private pair of SurfaceTools and RNG are filled on a worker. The
# record's floor plan is immutable. No part of the node tree is touched.
func prepare(plan: Layout) -> void:
	shape = plan
	_rng.seed = 827+plan.number
	_paint.begin(Mesh.PRIMITIVE_TRIANGLES)
	_metal.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piece in plan.screens:
		for face in [-1,1]:
			var center: Vector2 = piece.get_center()
			center.x += piece.size.x*0.5*face
			_wall = Transform3D(Basis(Vector3.UP,face*shape.side*PI/2),plan.point(center))
			_rack_face(piece.size.y)
	for signum in [-1,1]:
		var outward := Basis(Vector3.UP,signum*shape.side*PI/2)
		_wall = Transform3D(outward,plan.point(Vector2(6.31 if signum==1 else 5.69,0)))
		for i in 2:
			var offset := 2.99 if i==0 else -2.99
			var initial := _wall
			_wall.origin += outward.x*offset
			_rack_face(3.49)
			_wall = initial
		var wall := Basis(Vector3.UP,PI if signum==1 else 0.0)
		_wall = Transform3D(wall,plan.point(Vector2(9,signum*15.066)))
		_dado(17.91)
		for y in [2.84,3.036,3.211]:
			_box(_metal,Vector3(0,y,0.038),Vector3(17.95,0.084,0.091),COPPER)
	for k in [-1,1]:
		_wall = Transform3D(Basis(Vector3.UP,-shape.side*PI/2),plan.point(Vector2(17.99,k*8.98)))
		_dado(12.04)
	_wall = Transform3D(Basis(Vector3.UP,-shape.side*PI/2),plan.point(Vector2(17.99,0)))
	_icon()


func install(parent: Node3D, arena: EyesArena) -> void:
	var wood: StandardMaterial3D = arena.mats.iron.duplicate()
	wood.albedo_color = Color.WHITE
	wood.vertex_color_use_as_albedo = true
	wood.vertex_color_is_srgb = true
	wood.uv1_triplanar = true
	wood.uv1_scale = Vector3.ONE*0.37
	wood.cull_mode = BaseMaterial3D.CULL_DISABLED
	wood.roughness = 0.81
	wood.metallic = 0.05
	var metal: StandardMaterial3D = wood.duplicate()
	metal.roughness = 0.32
	metal.metallic = 0.57
	_batch(parent,_paint,wood,"Inlay")
	_batch(parent,_metal,metal,"Wire")


func _dado(width: float) -> void:
	var count := maxi(2,floori(width/0.52))
	var step := width/count
	for i in count:
		var x := (i-(count-1)*0.5)*step
		var color := Color(Layout.TRIM[shape.realm]).darkened(_rng.randf_range(0.1,0.37))
		_box(_paint,Vector3(x,0.64,0.028),Vector3(step*0.97,1.26,0.09),color)
		_box(_paint,Vector3(x,0.71,0.087),Vector3(step*0.81,0.87,0.054),color.darkened(0.29))
		_box(_metal,Vector3(x,1.09,0.126),Vector3(0.041,0.044,0.016),COPPER)
	for h in [0.062,1.25,1.32]:
		_box(_metal,Vector3(0,h,0.08),Vector3(width,0.083,0.15),COPPER if h>1.3 else ASH)


func _rack_face(width: float) -> void:
	var half := width*0.5
	for x in [-half+0.07,half-0.07]:
		_box(_paint,Vector3(x,1.77,0.043),Vector3(0.126,3.56,0.149),WOOD)
		for h in [0.21,2.95,3.46]:
			_box(_metal,Vector3(x,h,0.069),Vector3(0.144,0.098,0.168),COPPER)
	for h in [0.18,3.37]:
		_box(_metal,Vector3(0,h,0.078),Vector3(width,0.16,0.179),COPPER)
	var count := maxi(1,floori((width-0.18)/0.67))
	var step := (width-0.27)/count
	for i in count:
		var x := (i-(count-1)*0.5)*step
		match shape.realm:
			"carnival": _seat(x,step)
			"archive": _bureau(x,step)
			"dollhouse": _looms(x,step)
			"void": _rigging(x,i)


func _seat(x: float, width: float) -> void:
	for i in 7:
		var offset := width*(i-3)/7.0
		_box(_paint,Vector3(x+offset,2.44,0.045+cos(i*2.7)*0.033),Vector3(width/7.,1.66,0.082),
			FELT.lightened(_rng.randf_range(0.0,0.21)))
	if shape.side<0:
		_box(_paint,Vector3(x,0.88,0.1),Vector3(width*0.89,0.868,0.19),WOOD)
		_box(_paint,Vector3(x,0.91,0.21),Vector3(width*0.74,0.638,0.15),FELT)
		_arc(_metal,Vector3(x,1.46,0.136),0.103,0.129,COPPER,0,PI)
		for k in [-1,1]:
			_box(_metal,Vector3(x+k*width*0.4,0.64,0.147),Vector3(0.034,0.88,0.108),COPPER)
	else:
		_rod(Vector3(x,3.38,0.08),Vector3(x,0.97,0.103),0.023,LINEN)
		_arc(_metal,Vector3(x,0.87,0.127),0.087,0.14,COPPER)
		for k in 6:
			_panel(_paint,Vector3(x,0.37+k*0.108,0.092),width*0.72,0.085,PAPER,_rng.randf_range(-0.02,0.02))
	for y in [1.71,3.05]:
		_dome(Vector3(x,y,0.093),Vector3.ONE*0.052,BULB,9)


func _bureau(x: float, width: float) -> void:
	for i in 7:
		var y := 0.483+i*0.429
		var p := Vector3(x,y,0.056)
		if shape.side>0 and i in [3,4,5]:
			_box(_metal,p-Vector3.UP*0.18,Vector3(width,0.031,0.19),COPPER)
			for j in 8:
				var tall := _rng.randf_range(0.19,0.365)
				var at := p+Vector3((j-3.5)*width/8.0,-0.16+tall*0.5,0.059)
				_box(_paint,at,Vector3(width/8.5,tall,0.19),PAPER.darkened(_rng.randf_range(0.12,0.71)))
				_box(_paint,at+Vector3.BACK*0.1,Vector3(width/9.6,0.019,0.012),LINEN)
		else:
			_box(_paint,p,Vector3(width*0.94,0.404,0.136),ASH.darkened(_rng.randf_range(0.0,0.65)))
			_box(_metal,p+Vector3(0,0.071,0.091),Vector3(width*0.5,0.096,0.034),BRASS)
			_panel(_paint,p+Vector3(0,0.071,0.109),width*0.42,0.069,PAPER)
			_box(_metal,p+Vector3(0,-0.042,0.105),Vector3(width*0.26,0.047,0.088),COPPER)


func _looms(x: float, width: float) -> void:
	var thread := PAPER if shape.side>0 else WINE.darkened(0.23)
	for k in [-1,1]:
		_box(_metal,Vector3(x+k*width*0.36,1.83,0.068),Vector3(0.052,3.1,0.091),COPPER)
	if shape.side<0:
		for j in 5:
			var p := Vector3(x,0.53+j*0.555,0.114)
			_dome(p,Vector3(0.157,0.129,0.045),BONE_TINT)
			_arc(_metal,p+Vector3.BACK*0.056,0.11,0.143,COPPER,0,TAU,21)
			for k in [-1,1]:
				_dome(p+Vector3(k*0.052,0,0.043),Vector3(0.025,0.033,0.012),INK,8)
	else:
		for y in [0.97,2.5]:
			for k in [-1,1]:
				_box(_metal,Vector3(x,y+k*0.427,0.076),Vector3(width*0.83,0.13,0.19),WOOD)
			for i in 22:
				_box(_paint,Vector3(x,y+(i-10.5)*0.033,0.128),Vector3(width*0.67,0.035,0.167),
					thread.darkened(_rng.randf_range(0.05,0.29)),Basis(Vector3.BACK,sin(i*0.6)*0.031))


const BONE_TINT := Color("d9d3c0")


func _rigging(x: float, index: int) -> void:
	var height := 1.57+sin(index*1.63)*0.68
	var p := Vector3(x,height,0.119)
	_rod(Vector3(x,3.37,0.078),p,0.027,LINEN)
	for i in 5:
		_arc(_metal,p+Vector3.BACK*(i*0.019),0.111+i*0.045,0.128+i*0.045,
			COPPER if i%2 else LINEN,0.62*i,PI*_rng.randf_range(0.79,1.92),24)
	_dome(p,Vector3(0.104,0.104,0.112),INK)
	if shape.side>0:
		_box(_paint,p-Vector3.UP*0.46,Vector3(0.28,0.53,0.017),PAPER,Basis(Vector3.BACK,0.063*index))
	else:
		for i in 9:
			_arc(_metal,p+Vector3(0,-0.32-i*0.117,0),0.058,0.073,BRASS,0,TAU,10)


func _icon() -> void:
	var center := Vector3(0,2.09,0.101)
	for i in 4:
		_arc(_metal,center,0.94+i*0.123,0.989+i*0.123,COPPER,TAU*i/4.,PI*1.81)
	_dome(center,Vector3(0.69,0.76,0.198),BONE_TINT)
	_dome(center+Vector3.BACK*0.168,Vector3(0.36,0.41,0.113),INK)
	for i in 34:
		var ray := _radial(TAU*i/34.0)
		_rod(center+ray*0.83,center+ray*_rng.randf_range(1.11,1.47),0.026,PAPER)
