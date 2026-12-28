extends SceneTree
## Offline tissue maps, generated from curves and seeded noise in Godot.
## godot --headless --path game --script ../tools/bake_oculus.gd [-- iris sclera lid]
const ROOT := "res://assets/materials/"
const SIZE := 1536
var rng := RandomNumberGenerator.new()
var vessels := PackedFloat32Array()
var forks := 0


func _initialize() -> void:
	var requested := OS.get_cmdline_user_args()
	var parts := {"sclera":_sclera,"iris":_iris,"lid":_skin}
	for id in requested:
		if not parts.has(id):
			push_error("Unknown tissue "+id)
			quit(1)
			return
	for id in parts:
		if not requested.is_empty() and not requested.has(id):
			continue
		var field: Image = parts[id].call()
		var file: String = ROOT+"ocular_"+id+".png"
		if field.save_png(file)!=OK:
			push_error("Could not save "+file)
			quit(1)
			return
		print(id," ",field.get_size()," ",FileAccess.get_sha256(file))
	quit()


func _noise(seed_value: int, roughness := 0.53, octaves := 3) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 1.0
	noise.fractal_octaves = octaves
	noise.fractal_gain = roughness
	return noise


func _conduit(point: Vector2, width: float, strength: float) -> void:
	var span := ceili(1.7*width+0.58)
	var centre := Vector2i(point)
	for y in range(maxi(0,centre.y-span),mini(SIZE,centre.y+span+1)):
		for x in range(maxi(0,centre.x-span),mini(SIZE,centre.x+span+1)):
			var d := point.distance_to(Vector2(x,y))
			var core := 1.0-smoothstep(0.35*width,width+0.64,d)
			var flush := 1.0-smoothstep(width*0.4,width*1.7+0.58,d)
			var k := y*SIZE+x
			vessels[k] = maxf(vessels[k],(0.71*core+0.29*flush)*strength)


func _branch(start: Vector2, heading: float, length: float, radius: float, depth: int) -> void:
	var previous := start
	var offset := 0.
	var curl := 0.
	var change := rng.randf_range(-0.49,0.49)
	var next := rng.randf_range(0.13,0.37)
	var signum := 1. if rng.randi()&1 else -1.
	var clump := rng.randf_range(0.,TAU)
	var strength := rng.randf_range(0.46,0.93)
	forks += 1
	while offset<length:
		var t := offset/length
		curl = 0.69*curl+rng.randf_range(-0.37,0.37)
		var pulse := 0.16*sin(t*16.+clump)+0.084*sin(t*36.+clump*0.7)
		var travel := heading+change*t+curl+pulse
		var path := Vector2.from_angle(travel)*minf(4.,length-offset)
		var r := radius*(1.-t*0.91)*(1.+pulse*0.7)
		var weight := strength*(1.-smoothstep(0.71,1.,t))*(0.5+0.5*smoothstep(.15,.83,r))
		for sample in 5:
			_conduit(previous+path*sample/5.,r,weight)
		if depth>0 and t>next and t<0.79:
			_branch(previous,travel+signum*rng.randf_range(.27,.93),length*rng.randf_range(.16,.54),r*.57,depth-1)
			next += rng.randf_range(.16,.34)
			signum *= -1.
		previous += path
		offset += 4.


func _sclera() -> Image:
	rng.seed = 71923
	vessels.resize(SIZE*SIZE)
	vessels.fill(0.)
	var c := Vector2.ONE*(SIZE*.5)
	for i in 83:
		var angle := TAU*(i+rng.randf())/83.
		var root := c+Vector2.from_angle(angle)*SIZE*rng.randf_range(.416,.514)
		var distance := rng.randf_range(.132,.319)
		_branch(root,angle+PI+rng.randf_range(-.72,.72),SIZE*distance,rng.randf_range(.82,3.8),3)
	# Denser, inflamed caps of vessels under the two canthi.
	for signum in [-1,1]:
		for i in 19:
			var start := c+Vector2(signum*SIZE*.45,rng.randfn(0,85))
			_branch(start,start.angle_to_point(c)+rng.randf_range(-.73,.73),rng.randf_range(76,335),rng.randf_range(.8,2.1),2)
	var patches := _noise(1386,.6,4)
	var grain := _noise(831,.52,3)
	var base := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var p := (Vector2(x,y)-c)/c
			var cloud := patches.get_noise_2dv(p*5.7)
			var speck := grain.get_noise_2dv(p*85.4)
			var distance := p.length()
			var blush := smoothstep(.44,.996,distance+cloud*.181+speck*.026)
			var tear := smoothstep(.66,.93,absf(p.x)-absf(p.y)*.31+cloud*.08)
			var water := smoothstep(.28,.65,grain.get_noise_2dv(p*29.2))
			var vein := vessels[y*SIZE+x]
			var ivory := Color("ceb998").lerp(Color("87786c"),.18-.38*cloud)
			var tone := ivory.lerp(Color("994739"),blush*.68+water*.125)
			tone = tone.lerp(Color("731d1c"),tear*.73)
			tone = tone.lerp(Color("530d15"),vein*(1.-tear*.29))
			base.set_pixel(x,y,tone*(1.0+cloud*.148+speck*.076))
	print("Conjunctival branches ",forks)
	return base


func _iris() -> Image:
	# Polar lookup. Horizontal wraps at a full turn. The radial coordinate
	# runs from the pupillary ruff to the limbus as the aperture changes.
	const WIDTH := 2048
	const HEIGHT := 640
	var strands := Image.create_empty(WIDTH,HEIGHT,false,Image.FORMAT_RGB8)
	var drift := _noise(2361,.64,3)
	var fibre := _noise(907,.43,3)
	var fleck := _noise(11,.49,2)
	var lip := _noise(7313,.53,4)
	for x in WIDTH:
		var angle := TAU*(x+.5)/WIDTH
		var ray := Vector2.from_angle(angle)
		var offset := drift.get_noise_2dv(ray*21.)
		var fold := .29+lip.get_noise_2dv(ray*8.6)*.116+.069*offset
		var broad := drift.get_noise_2dv(ray*5.1)
		for y in HEIGHT:
			var r := (y+.5)/HEIGHT
			var wind := drift.get_noise_3d(ray.x*14.,ray.y*14.,r*1.6)
			var a := angle+.009*wind+.022*r*broad+.003*sin(14.*r+offset*9.)
			var q := Vector2.from_angle(a)
			var ribs := fibre.get_noise_3d(q.x*46.,q.y*46.,r*2.2)
			var silk := fibre.get_noise_3d(q.x*217.,q.y*217.,r*4.25)
			var filaments := fibre.get_noise_3d(ray.x*327.,ray.y*327.,r*7.5)
			var pits := fleck.get_noise_3d(q.x*26.,q.y*26.,r*8.5)
			var grit := fleck.get_noise_3d(q.x*184.,q.y*184.,r*102.)
			var centre := fold+ribs*.047+silk*.024
			var ruff := 1.-smoothstep(.013,.079,absf(r-centre))
			var holes := smoothstep(.14,.46,pits+.14*silk)*smoothstep(.05,.29,r)
			var spoke := smoothstep(.18,.83,sin(529.*a+wind*3.8+1.6*ribs+silk*.73))
			var relief := .56+.34*ribs+.37*silk+.28*filaments+.121*grit+.18*(spoke-.6)
			var flash := smoothstep(.3,.93,relief)*(.65+.36*broad)
			var furrow := pow(maxf(0.,sin(107.*r+wind*2.2+pits*.7+grit*.76)),9.)*smoothstep(.49,.81,r)
			var value := clampf(.27+.56*relief+.236*flash+.258*ruff-.205*furrow-.414*holes,.0,1.)
			var ochre := clampf(.52+.3*broad+.36*ribs+.23*wind+.24*ruff,.0,1.)
			var cavity := clampf(.12+.67*holes+.19*furrow+.46*(1.-smoothstep(.008,.06,r+.017*silk)),0.,1.)
			strands.set_pixel(x,y,Color(value,ochre,cavity))
	return strands


func _skin() -> Image:
	rng.seed = 19816
	vessels.resize(SIZE*SIZE)
	vessels.fill(0.)
	for i in 34:
		_branch(Vector2(rng.randf_range(33,SIZE-33),rng.randf_range(260,881)),rng.randf_range(-2.41,-.68),rng.randf_range(142.,441.),rng.randf_range(.9,3.1),3)
	var mask := Image.create_empty(SIZE,SIZE/2,false,Image.FORMAT_RGB8)
	var fleck := _noise(2173,.62,4)
	var tissue := _noise(7721,.54,4)
	for y in SIZE/2:
		for x in SIZE:
			var p := Vector2(x,y)/(SIZE*.5)
			var grains := fleck.get_noise_2dv(p*179.3)
			var collagen := tissue.get_noise_2dv(p*Vector2(32.,94.))
			var flush := tissue.get_noise_2dv(p*Vector2(8.7,9.3))
			var folds := p.y*16.+.61*flush+.24*collagen+.07*grains
			var line := (1.-smoothstep(.02,.23,absf(fposmod(folds,1.)-.5)))*(.4+.61*tissue.get_noise_2dv(p*6.))
			var pores := smoothstep(.21,.41,grains+collagen*.32)
			var height := clampf(.54+.28*collagen+.13*grains-.26*line-.17*pores,0.,1.)
			var skin := .59+.42*flush+.22*collagen+.09*grains-.21*line
			mask.set_pixel(x,y,Color(clampf(skin,0.,1.),vessels[y*SIZE+x],height))
	return mask
