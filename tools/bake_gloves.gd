extends SceneTree
## Offline tailored gauntlets for one view mesh. Run from repository root
## godot --headless --path game --script ../tools/bake_gloves.gd
const Pattern = preload("res://scripts/glove_pattern.gd")
const SAVE := "res://assets/field_gloves.res"
enum { HIDE, TWILL, LINING, COATING, SKIN, NAIL, METAL, CORD, TITLE, DIAL, SADDLE }

var surface := SurfaceTool.new()
var chart := Pattern.new()
var count := 0
var arm := 1
var side := -1
var digit := -1
var finger := -1


var reduced := false


func _initialize() -> void:
	if not _bake(SAVE):
		quit(1)
		return
	reduced = true
	surface = SurfaceTool.new()
	count = 0
	quit(0 if _bake("res://assets/field_gloves_low.res") else 1)


func _bake(path: String) -> bool:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		arm = 1+Pattern.STRIDE*i
		side = i*2-1
		digit = -1
		_sleeve()
		_gauntlet()
		for j in 5:
			digit = j
			finger = arm+3+3*j
			_digit()
	surface.generate_tangents()
	var mesh := surface.commit()
	mesh.resource_name = "Two bound working gloves"
	var indices: PackedInt32Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	print(count," vertices, ",indices.size()/3," triangles, ",chart.parent.size()," pivots")
	return ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)==OK


func _weights(bone: int, point: Vector3) -> void:
	var first := bone
	var second := 0
	var share := 0.
	if digit>=0:
		var t := chart.rest[finger].y-point.y
		var length: Vector3 = Pattern.LENGTH[digit]
		first = finger
		if t<8.:
			first = chart.parent[finger]
			second = finger
			share = smoothstep(-9.,8.,t)
		elif t<length.x+10.:
			second = finger+1
			share = smoothstep(length.x-7.,length.x+7.,t)
		else:
			first = finger+1
			second = finger+2
			share = smoothstep(length.x+length.y-5.8,length.x+length.y+5.8,t)
	elif bone==arm+1:
		var t := -point.y-Pattern.FOREARM
		if t<12.:
			first = arm
			second = arm+1
			share = smoothstep(-10.,12.,t)
		else:
			second = arm+2
			share = smoothstep(59.,89.,t)
	surface.set_bones(PackedInt32Array([first,second,0,0]))
	surface.set_weights(PackedFloat32Array([1.-share,share,0.,0.]))


func _write(bone: int, position: Vector3, normal: Vector3, coord: Vector2, shade: Color, tag: int, wear: float) -> void:
	_weights(bone,position)
	surface.set_normal(normal.normalized())
	surface.set_color(shade)
	surface.set_uv(coord)
	surface.set_uv2(Vector2(tag,wear))
	surface.add_vertex(position*.001)
	count += 1


func _quad(a: int, stride: int) -> void:
	for index in [a,a+stride,a+1,a+1,a+stride,a+stride+1]:
		surface.add_index(index)


# Each row contains length along the limb, two radii and an optional
# lateral/depth offset. The visible creases also affect surface normals.
func _cut(bone: int, rows: Array, tag: int, dye: Color, segments := 24, folds := 0., box := 1.) -> void:
	if reduced:
		segments = maxi(10,roundi(segments*.53))
	var start := chart.rest[bone]
	var rings := []
	var loop_length := 0.
	var shift := float(bone)*.173
	for row in rows:
		var ring := PackedVector3Array()
		var t: float = row[0]
		var at := start+Vector3(row[3] if row.size()>3 else 0.,-t,row[4] if row.size()>4 else 0.)
		loop_length += row[1]+row[2]
		for j in segments:
			var a := TAU*j/segments
			var x := cos(a)
			var z := sin(a)
			var wave := sin(7.*a+t*.14+shift)+.52*cos(3.*a-.41*t)+.21*cos(12.*a+.17*t)
			var widths := Vector3(signf(x)*pow(absf(x),box)*row[1],0.,signf(z)*pow(absf(z),box)*row[2])
			var p := at+widths*(1.+wave*folds)
			p.y += folds*row[1]*(1.5*sin(a*3.+t*.035)+.48*cos(a*5.-.13*t))
			if tag==TWILL:
				p.y += 4.2*cos(a+shift)*smoothstep(27.,191.,t)
			if tag==HIDE and digit>=0:
				p.y += smoothstep(7.,10.,t)*.94*cos(a*2.+t*.09+shift)
			ring.append(p)
		rings.append(ring)
	loop_length *= PI/rows.size()
	for i in rows.size():
		var ring: PackedVector3Array = rings[i]
		var before: PackedVector3Array = rings[maxi(i-1,0)]
		var after: PackedVector3Array = rings[mini(i+1,rows.size()-1)]
		for j in segments+1:
			var n := j%segments
			var point := ring[n]
			var around := ring[(n+1)%segments]-ring[(n+segments-1)%segments]
			var along := after[n]-before[n]
			var normal := around.cross(along).normalized()
			if normal.is_zero_approx():
				normal = Vector3.DOWN
			var u := float(j)/segments
			var wear := .31+.3*absf(normal.y)+.18*maxf(0.,normal.x*side)+.09*sin(11.*u+shift)
			var shade := dye
			if tag==HIDE or tag==TWILL or tag==SKIN:
				shade *= Color.WHITE*(1.-.21*maxf(0.,normal.y)-.07*cos(float(n)*2.1))
				shade.a = 1.
			_write(bone,point,normal,Vector2(u*loop_length,start.y-point.y)/113.+Vector2(0.,shift),shade,tag,wear)
			if i>0 and j>0:
				_quad(count-segments-3,segments+1)


# Local patches, rivets and nails share the same weighting function as
# their host garment. The pattern is stored in the skeleton's rest space.
func _pad(bone: int, centre: Vector3, size: Vector3, tag: int, tint: Color, angles := Vector3.ZERO, sides := 12) -> void:
	var turn := Basis.from_euler(angles)
	var at := chart.rest[bone]+centre
	if reduced:
		sides = maxi(7,roundi(sides*.52))
	var steps := 4 if reduced or sides<12 else 7
	for y in steps+1:
		var b := lerpf(-1.567,1.567,float(y)/steps)
		for x in sides+1:
			var a := TAU*x/sides
			var axis := Vector3(cos(a)*cos(b),-sin(b),sin(a)*cos(b))
			var point := axis*size
			var uv := Vector2(point.x,point.y)/95.+Vector2(.14,.41) if tag!=DIAL else Vector2(axis.x,axis.y)
			_write(bone,at+turn*point,turn*(axis/size),uv,tint,tag,.48)
			if y>0 and x>0:
				_quad(count-sides-3,sides+1)


func _join(bone: int, a: Vector3, b: Vector3, radius: float, tag: int, tint: Color) -> void:
	if reduced or a.distance_squared_to(b)<.04:
		return
	var angle := Quaternion(Vector3.UP,(b-a).normalized()).get_euler()
	_pad(bone,(a+b)*.5,Vector3(radius,a.distance_to(b)*.6,radius),tag,tint,angle,6)


func _sleeve() -> void:
	# Bunched twill above a stitched rolled cuff. Section changes cast
	# creases even with normal mapping disabled.
	_cut(arm,[[-102,77,73],[-11,73,71],[38,70,72],[66,67,65],
		[82,70,69],[106,64,61],[112,61,65],[117,68,67],[128,65,66],
		[139,65,61],[149,61,64],[156,62,57],[162,58,56],[168,63,61],
		[173,62,59],[177,57,51],[181,59,58],[184,56,55],[195,54,51],[220,46,46]],
		TWILL,Color("d9d4c9"),40,.042)
	_cut(arm,[[171,59,57],[174,65,63],[178,65,62],[181,58,59],[183,56,54]],
		LINING,Color("302723"),34,.012)
	_cut(arm,[[182,54,56],[183,61,60],[187,61,59],[189,59,58],
		[202,57,55],[209,54,54],[211,56,55],[214,54,53],[216,49,49]],
		TITLE,Color.WHITE,36,.009)
	_cut(arm,[[213,46,47],[214,53,52],[219,53,51],[221,49,49],
		[230,50,48],[233,48,46],[237,47,45],[241,45,43],[247,40,41],[251,31,34]],
		HIDE,Color("4a3128"),36,.019)
	for offset in [188.,210.]:
		var radius := 61. if offset<200. else 56.
		for i in 25:
			var angle := (i/25.-.5)*2.6
			var next := angle+.068
			var a := Vector3(sin(angle)*radius,-offset,-cos(angle)*(radius-1.6))
			var b := Vector3(sin(next)*radius,-offset,-cos(next)*(radius-1.6))
			_join(arm,a,b,.56,CORD,Color("b19a75"))
	# Small working pressure gauge on the left. The face is a local shader
	# dial. It responds to breathing and stamina without an extra mesh.
	if side<0:
		_pad(arm,Vector3(0,-201,-53),Vector3(22.7,22.7,9),COATING,Color("251e19"),Vector3.ZERO,32)
		_pad(arm,Vector3(0,-201,-59),Vector3(21,21,6),METAL,Color("a87a49"),Vector3.ZERO,32)
		_pad(arm,Vector3(0,-201,-62.2),Vector3(17,17,3.8),DIAL,Color.WHITE,Vector3.ZERO,36)
		_pad(arm,Vector3(-21,-201,-58),Vector3(3.2,4.2,4.2),METAL,Color("836344"))
	else:
		_pad(arm,Vector3(0,-198,-55),Vector3(9,9,4.5),METAL,Color("9a7248"))
		_pad(arm,Vector3(0,-198,-59),Vector3(6,6,1.4),HIDE,Color("302622"))
		_pad(arm,Vector3(.1,-198,-60.6),Vector3(.9,4.8,.34),METAL,Color("96845d"),Vector3(.0,.0,.51))


func _gauntlet() -> void:
	var hand := arm+1
	# A broad strapped palm. The thenar and hypothenar masses compress at
	# opposite sides. The oblique row of knuckles is covered independently.
	_cut(hand,[[-30,34,36],[-11,33,33],[-6,34,34],[1,30,32],[9,27,34],
		[14,27,37],[17,25,39],[34,23,43],[46,22,45],[56,20,45],
		[64,19,45],[71,18,44],[76,17,43],[80,15,39],[83,10,26],[86,4,12],[88,.6,1.]],
		HIDE,Color("674336"),42,.026,.87)
	_pad(hand,Vector3(-side*13,-33,-18),Vector3(17.5,30,19.5),HIDE,Color("54372b"),Vector3(.21,0,-side*.22),20)
	_pad(hand,Vector3(-side*12,-46,19),Vector3(12.,27.,21.),COATING,Color("4a342c"),Vector3(-.2,0,side*.12),20)
	_cut(hand,[[-19,33,33],[-17,39,39],[-14,39,38],[-12,36.,37.],
		[-6,37,36],[-2,35,37],[2,34,37],[4,32,34],[8,26,34]],SADDLE,Color("402d27"),36,.01)
	_pad(hand,Vector3(side*3,-1,-36),Vector3(10,8,2.4),HIDE,Color("774a33"))
	_pad(hand,Vector3(side*3,-1,-37.4),Vector3(4.,4.,2.8),METAL,Color("b48753"))
	for j in 4:
		var root: Vector3 = Pattern.ROOT[j]
		var z := root.z
		var thick := 1.-absf(z)/106.
		_pad(hand,Vector3(side*(18.*thick+2.),root.y+9.,z*.915),Vector3(5.,12.,9.),COATING,Color("3b2b25"),Vector3(.1*(1.-j),0,-side*.09))
		var a := Vector3(side*15.,-16,z*.64)
		var b := Vector3(side*13.,root.y+10.,z*.94)
		for k in 10:
			var f := float(k)/10.
			var p := a.lerp(b,f)
			p.x = side*lerpf(27.,19.,f)*sqrt(1.-pow(p.z/46.,2.))
			var q := p+Vector3(-side*.65,-3.3,z*.026)
			_join(hand,p,q,.74,CORD,Color("a28369"))
	for z in [-1,1]:
		var along := 29. if z<0 else 35.
		var a := Vector3(-side*6.,-31.,z*along)
		var b := Vector3(-side*5.,-61.,z*44.)
		_join(hand,a,b,1.5,SADDLE,Color("392520"))


func _digit() -> void:
	var size: Vector3 = Pattern.LENGTH[digit]
	var p := size.x
	var q := p+size.y
	var end := q+size.z
	var r: float = [10.6,10.8,10.3,9.3,13.8][digit]
	var thumb := digit==4
	var leather := Color("59392b") if thumb else Color("624131")
	var cut := digit in [0,1,4]
	var shell := [[-11.,r*1.41,r*.95],[-6.,r*1.38,r],[1.,r*1.26,r*1.026],
		[7.,r*1.15,r],[p*.49,r*1.07,r*.923],[p-7.,r*1.01,r*.899],
		[p-4.,r*1.098,r*.944],[p-1.,r*1.14,r*.949],[p+1.,r*1.097,r],
		[p+3.,r*1.113,r*.951],[p+6.,r*1.01,r*.936]]
	if cut:
		shell.append_array([[q-12.,r*.953,r*.89],[q-10.,r,r*.895],[q-9.,r*.8,r*.73]])
	else:
		shell.append_array([[q-7.,r*.96,r*.87],[q-3.,r*.956,r*.91],[q,r*.98,r*.93],
			[q+4.,r*.94,r*.911],[end-10.,r*.91,r*.87],[end-5.,r*.89,r*.795],
			[end-2.,r*.76,r*.648],[end,r*.46,r*.418],[end+1.,r*.052,r*.041]])
	_cut(finger,shell,HIDE,leather,20,.022,.92)
	if cut:
		_cut(finger,[[q-14.,r*.81,r*.77],[q-9.,r*.86,r*.82],[q-7.,r*.812,r*.79],
			[q-3.,r*.867,r*.804],[q-.6,r*.845,r*.806],[q+.2,r*.836,r*.789],
			[q+2.,r*.886,r*.805],[q+4.,r*.82,r*.815],[end-11.,r*.834,r*.79],
			[end-8.,r*.839,r*.76],[end-5.,r*.812,r*.705],[end-3.,r*.72,r*.601],
			[end-1.,r*.53,r*.447],[end,r*.28,r*.251],[end+.52,r*.025,r*.026]],
			SKIN,Color.WHITE,24,.008,.91)
		# Two rolls of torn hide and the darker lining lock to the same phalanx.
		_cut(finger,[[q-15.,r*.971,r*.89],[q-14.,r*1.038,r*.948],[q-11.,r*1.03,r*.925],
			[q-8.,r*.997,r*.911],[q-7.,r*.81,r*.786]],LINING,Color("422a23"),19,.044)
		_cut(finger,[[q-11.,r*1.03,r*.967],[q-10.,r*1.04,r*.969],[q-9.,r*.959,r*.912]],
			SADDLE,Color("976948"),19,.039)
		var nail := Vector3(side*r*.749,-end+7.92,-.05)
		_pad(finger,nail,Vector3(1.34,6.21,r*.577),SKIN,Color("b79279"),Vector3(0,0,-.015*side),16)
		_pad(finger,nail+Vector3(side*.22,-.92,0),Vector3(1.41,6.02,r*.529),NAIL,Color("d4b292"),Vector3(-.052,0,-.038*side),18)
		for j in 3:
			var a := PI*(.7+.23*j)+.12*sin(digit*7.)
			_join(finger,Vector3(cos(a)*r,-q+9.,sin(a)*r*.9),
				Vector3(cos(a)*r*1.03,-q+5.+j,sin(a)*r*.90-.9),.43,CORD,Color("b69872"))
	# The panel seam and bar tacks sit on the side of each phalanx.
	for radial in [-1,1]:
		var limit := q-13. if cut else end-5.
		for k in range(6,int(limit)-3,5):
			var t := float(k)
			var radius := r*(.98-.102*smoothstep(5.,q,t))
			var a := Vector3(side*2.9,-t,radial*radius)
			_join(finger,a,a+Vector3(0.,-3.1,-.12*radial),.54,CORD,Color("a58b68"))
