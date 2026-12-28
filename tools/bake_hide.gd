extends SceneTree
## Original ankle and glove leather. All channels are data, never sRGB.
## godot --headless --path game --script ../tools/bake_hide.gd
const N := 1024

func _field(key: int, size: float, ratio := 1., pores := false) -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = key
	noise.frequency = 1./size
	noise.fractal_octaves = 1 if pores else 4
	if pores:
		noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		noise.domain_warp_enabled = true
		noise.domain_warp_frequency = .42/size
		noise.domain_warp_amplitude = .45*size
	var layer := noise.get_seamless_image(N,roundi(N*ratio),false,false,.18)
	if ratio!=1.:
		layer.resize(N,N,Image.INTERPOLATE_CUBIC)
	return layer


func _initialize() -> void:
	var dye := _field(11951,102.)
	var wrinkle := _field(5393,39.,.51,true)
	var follicle := _field(218,6.,.89,true)
	var scuff := _field(589,11.,.16)
	var crack := _field(1740,78.,.52,true)
	var pore := _field(745,2.1)
	var coarse := _field(7125,27.)
	var relief := Image.create_empty(N,N,false,Image.FORMAT_L8)
	var packed := Image.create_empty(N,N,false,Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var d := dye.get_pixel(x,y).r
			var grain := pore.get_pixel(x,y).r
			var film := follicle.get_pixel(x,y).r
			var rib := smoothstep(.008,.22,wrinkle.get_pixel(x,y).r)
			var valley := 1.-smoothstep(.0,.031,crack.get_pixel(x,y).r)
			var lift := coarse.get_pixel(x,y).r
			var line := scuff.get_pixel(x,y).r
			var abrasion := smoothstep(.55,.755,.44*d+.33*lift+.23*line+.09*(grain-.5))
			var scratch := smoothstep(.67,.828,line)*smoothstep(.3,.57,lift)
			var damage := clampf(abrasion*.89+.64*scratch+.38*valley,0.,1.)
			var depth := valley*(.12+.32*d)
			var coat := .09+.37*d+.21*lift+.16*grain+.15*film+.092*rib-.17*valley
			var height := .29+.18*lift+.19*grain+.19*smoothstep(0.,.26,film)+.094*rib
			relief.set_pixel(x,y,Color(height-depth-.08*damage,0.,0.))
			packed.set_pixel(x,y,Color(0.,0.,coat,damage))
	var amplitude := 1.91
	for y in N:
		for x in N:
			var pixel := packed.get_pixel(x,y)
			var dx := relief.get_pixel((x+1)%N,y).r-relief.get_pixel((x+N-1)%N,y).r
			var dy := relief.get_pixel(x,(y+1)%N).r-relief.get_pixel(x,(y+N-1)%N).r
			var normal := Vector3(-amplitude*dx,amplitude*dy,1.).normalized()
			pixel.r = .5+.5*normal.x
			pixel.g = .5+.5*normal.y
			packed.set_pixel(x,y,pixel)
	var path := "res://assets/materials/workhide.png"
	var result := packed.save_png(path)
	print(path," ",packed.get_size()," ",FileAccess.get_sha256(path))
	quit(result)
