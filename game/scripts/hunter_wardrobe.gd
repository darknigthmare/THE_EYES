extends RefCounted
## Folded cloth and cast masks use the same local coordinates at every pose.
## Masks are made from the CC0 head bank, excluding the hair and eyeballs.
const BANK = preload("res://assets/portraits.res")
static var masks := {}
static var coats := {}


static func mask(kind: String, detail := 0) -> ArrayMesh:
	var key := kind+str(detail)
	if masks.has(key):
		return masks[key]
	var shape := BANK.surface_get_arrays(3*int({"Hollow":5,"Seamstress":3,"Usher":7,"Reflection":0}[kind])+detail)
	var points: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = shape[Mesh.ARRAY_COLOR]
	var ids: PackedInt32Array = shape[Mesh.ARRAY_INDEX]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for i in points.size():
		if colors[i].a > 0.18:
			break
		var p := points[i]*1000.0
		var x := absf(p.x)
		var lower := 1.0-smoothstep(-69,-31,p.y)
		var front := 1.0-smoothstep(-78,-45,p.z)
		var weight := lower*front
		var socket := exp(-pow(absf(x-29)/21.0,2)-pow(absf(p.y-8)/18.0,2))*front
		var gaunt := exp(-pow(absf(x-43)/26.0,2)-pow(absf(p.y+28)/22.0,2))*front
		var pitch := 1.0 if kind == "Hollow" else (0.25 if kind == "Reflection" else 0.63)
		var tint := Color("958777") if kind != "Reflection" else Color("ccc4ac")
		tint = tint.darkened(clampf(0.94*socket+gaunt*0.52,0.0,0.93))
		var lip := exp(-pow(x/21.0,2)-pow(absf(p.y+57.0)/13.0,2))*front
		tint = tint.lerp(Color("211519"),lip*0.95)
		p.z += (gaunt*11.0+socket*14.5+weight*3.0)*pitch
		p.x *= 1.0-0.18*weight*pitch
		p.y -= pitch*front*(38.0*(1.0-smoothstep(-62,-54,p.y))+0.14*p.x)
		p.x += pitch*weight*8.0
		p *= Vector3(1.41,1.46,1.32) if kind != "Reflection" else Vector3(1.13,1.09,1.19)
		tool.set_color(tint)
		tool.set_uv(Vector2(p.x,p.y)*0.004)
		tool.add_vertex(p*0.001)
		count += 1
	for i in range(0,ids.size(),3):
		if ids[i] < count and ids[i+1] < count and ids[i+2] < count:
			for j in 3:
				tool.add_index(ids[i+j])
	tool.generate_normals()
	tool.generate_tangents()
	masks[key] = tool.commit()
	return masks[key]


static func coat(kind: String) -> ArrayMesh:
	if coats.has(kind):
		return coats[kind]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var guard := kind == "Usher"
	var ragged := kind == "Hollow"
	var height := 1.49 if guard else (1.34 if not ragged else 0.94)
	var dye := Color("353436") if guard else (Color("392f29") if ragged else Color("4c3430"))
	const COLS := 85
	const ROWS := 18
	for j in ROWS:
		var v := j/float(ROWS-1)
		var flare := smoothstep(0.36,0.96,v)
		var top := smoothstep(0.0,0.116,v)
		var shoulder := 1.0-smoothstep(0.107,0.38,v)
		var radius := 0.123+0.112*top+0.116*shoulder*top+0.113*flare
		var split := 0.04+0.26*flare
		if ragged:
			split = 0.81+0.46*shoulder+0.52*flare
		for i in COLS:
			var u := i/float(COLS-1)
			var a := lerpf(split,TAU-split,u)
			var thread := sin(u*TAU*14+v*0.86)+0.4*cos(u*TAU*31-v*2.7)
			var edge := 0.12*sin(119*u)+0.06*cos(28*u)+0.071*sin(i*7.8)
			var r := radius+thread*(0.012+0.022*flare)
			var p := Vector3(r*sin(a),-v*height,-r*0.74*cos(a))
			p.y += edge*pow(v,5)*(0.35 if guard else 1.0)
			p.z += 0.06*v+0.17*flare
			var shade := dye.lightened(0.043*maxf(0,thread)).darkened(0.28*v)
			if guard and (i < 2 or i >= COLS-2):
				shade = Color("695336")
			tool.set_color(shade)
			tool.set_uv(Vector2(u*2.0,v))
			tool.add_vertex(p)
			if i > 0 and j > 0:
				var k := j*COLS+i
				for idx in [k-COLS-1,k-COLS,k,k-COLS-1,k,k-1]:
					tool.add_index(idx)
	tool.generate_normals()
	tool.generate_tangents()
	coats[kind] = tool.commit()
	return coats[kind]


# A single folded acoustic membrane. Both sides share the mesh but rotate
# independently as the Listener rises from a crouch.
static var pinna: ArrayMesh


static func ear() -> ArrayMesh:
	if pinna != null:
		return pinna
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SECTORS := 57
	const RINGS := 19
	for i in RINGS:
		var t := i/float(RINGS-1)
		var r := 0.002+0.998*t
		for j in SECTORS:
			var u := j/float(SECTORS-1)
			var a := u*TAU
			var ridge := pow(maxf(0.0,cos(a*13.0+1.4*t+cos(5*a))),8.0)
			var edge := 1.0+0.049*sin(a*7)+0.029*sin(a*19)
			var flare := r*edge
			var tip := maxf(0.0,sin(a))
			var x := 0.164*flare*cos(a)*(1.0+0.28*tip)
			var y := 0.158+0.231*flare*sin(a)+0.067*pow(tip,6)*r
			var lip := exp(-pow((r-0.893)*16.0,2))
			var z := 0.057-0.114*r-0.021*lip-0.019*ridge*r-0.016*tip
			var shade := Color("180f0f").lerp(Color("8e5e50"),smoothstep(0.05,0.84,r))
			shade = shade.lerp(Color("b29778"),ridge*0.56+0.40*lip)
			tool.set_color(shade.darkened(0.49*smoothstep(0.94,1.0,r)))
			tool.set_uv(Vector2(x*2.,y*2.))
			tool.add_vertex(Vector3(x,y,z))
			if i and j:
				var k := i*SECTORS+j
				for idx in [k-SECTORS-1,k-1,k,k-SECTORS-1,k,k-SECTORS]:
					tool.add_index(idx)
	tool.generate_normals()
	tool.generate_tangents()
	pinna = tool.commit()
	return pinna
