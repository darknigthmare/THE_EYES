extends SceneTree
## Original seamless PBR maps. Run from the repository root with
## godot --headless --path game --script ../tools/bake_surfaces.gd
const SIZE := 2048
const SCALE := SIZE / 512.0
const OUT := "res://assets/materials/"

func _initialize() -> void:
	if OS.get_cmdline_user_args()==PackedStringArray(["pavers"]):
		quit(0 if pavers() else 1)
		return
	for name in ["concrete","oxide"]:
		if not bake(name):
			quit(1)
			return
	quit(0)


func field(key: int, frequency: float, streak: float, fissure := false) -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = key
	noise.frequency = frequency / SCALE
	noise.fractal_octaves = 1 if fissure else 4
	if fissure:
		noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		noise.domain_warp_enabled = true
		noise.domain_warp_amplitude = 9.0*SCALE
		noise.domain_warp_frequency = 0.045/SCALE
	var result := noise.get_seamless_image(SIZE,int(SIZE*streak),false,false,0.12)
	result.resize(SIZE,SIZE,Image.INTERPOLATE_CUBIC)
	return result


func bake(name: String) -> bool:
	var metal := name == "oxide"
	var patch := field(152,0.012,1.0)
	var wear := field(582,0.067,0.22 if metal else 0.8)
	var grain := field(731,0.34,1.0)
	var cracks := field(946,0.009,1.0,true)
	# Fine mineral inclusions and long water runs are independent of the
	# coarse corrosion boundary. The height, colour and ORM masks agree.
	var pores := field(412,1.34,1.0)
	var runoff := field(235,0.115,0.09 if metal else 0.19)
	var base := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGB8)
	var orm := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGB8)
	var relief := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_L8)
	for y in range(SIZE):
		for x in range(SIZE):
			var p := patch.get_pixel(x,y).r
			var w := wear.get_pixel(x,y).r
			var g := grain.get_pixel(x,y).r
			var fine := pores.get_pixel(x,y).r
			var drips := runoff.get_pixel(x,y).r
			var pit := 1.0-smoothstep(0.09,0.27,g*0.52+fine*0.48)
			var wet := smoothstep(0.49,0.71,p*0.44+drips*0.39+w*0.17)
			var crack := (1.0-smoothstep(0.0,0.033,cracks.get_pixel(x,y).r))*smoothstep(0.27,0.58,w)
			var stain := smoothstep(0.39,0.64,p*0.45+w*0.29+g*0.12+drips*0.14)
			var occ := clampf(1.0-0.42*pit-0.54*crack,0.0,1.0)
			var light := (0.41+g*0.39+w*0.22+fine*0.2)*occ*(1.0-0.24*wet)
			var rough := lerpf(0.73+fine*0.24,0.19+fine*0.11,wet)
			var tone := Color("eaebda").lerp(Color("ac856a"),stain*0.72)
			var h := 0.25*p+0.29*w+0.15*g-0.17*pit-0.25*crack
			if metal:
				rough = lerpf(0.3+fine*0.22,0.97,stain)*(1.0-0.45*wet)
				tone = Color("c5c8bb").lerp(Color("934621"),stain)
				h = 0.45+0.22*stain+0.1*w+0.13*g-0.20*pit-0.10*crack
			h += (fine-0.5)*(0.068 if metal else 0.12) - drips*0.038 - 0.04*wet
			base.set_pixel(x,y,tone*light)
			orm.set_pixel(x,y,Color(occ,rough,(1.0-stain*0.94) if metal else 0.0))
			relief.set_pixel(x,y,Color(h,h,h))
	relief.bump_map_to_normal_map(4.5 if metal else 6.8)
	var textures := {"base":base, "normal":relief, "orm":orm}
	for channel in textures:
		if textures[channel].save_png(OUT+name+"_"+channel+".png") != OK:
			return false
	print("Baked ",name)
	return true


## Six metres of worn hydraulic cement. 12 x 8 pavers, laid in courses.
## The damp film smooths the exposed aggregate. Broken corners expose mortar.
## Regenerate independently with the additional arguments -- pavers.
func pavers() -> bool:
	var mineral := field(973,0.023,1.0)
	var moisture := field(741,0.009,1.0)
	var surface := field(89,0.15,0.91)
	var grit := field(77,0.69,1.0)
	var dust := field(233,1.4,1.0)
	var cracks := field(512,0.013,1.0,true)
	var marks := field(123,0.056,0.23)
	var random := RandomNumberGenerator.new()
	random.seed = 131022
	var stones: Array[Color] = []
	for i in 12*8:
		stones.append(Color(random.randf(),random.randf(),random.randf(),random.randf()))
	var base := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGB8)
	var orm := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGB8)
	var relief := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_L8)
	const COLD := Color("bdc6c5")
	const WARM := Color("f0d7b6")
	const RUST := Color("ab6847")
	for y in SIZE:
		var v := (y+0.5)*8.0/SIZE
		var row := floori(v)
		var dy := (0.5-absf(v-row-0.5))*0.75
		for x in SIZE:
			var u := (x+0.5)*12.0/SIZE+0.5*(row%2)
			var col := floori(u)
			var dx := (0.5-absf(u-col-0.5))*0.5
			var stone := stones[row*12+(col%12)]
			var p := mineral.get_pixel(x,y).r
			var wet := moisture.get_pixel(x,y).r
			var g := grit.get_pixel(x,y).r
			var a := surface.get_pixel(x,y).r
			var dust_value := dust.get_pixel(x,y).r
			var chalk := marks.get_pixel(x,y).r
			var edge := minf(dx,dy)
			var fracture := (1.0-smoothstep(0.002,0.027,cracks.get_pixel(x,y).r))*smoothstep(0.41,0.62,0.55*p+0.45*stone.b)
			var lost := smoothstep(0.51,0.75,p*0.41+a*0.3+g*0.29)
			var chip := maxf(lost*0.029,0.61*(0.012+stone.b*0.03-dx-dy)+0.011*(g-0.5))
			var line := edge-chip-(a-0.5)*0.004
			var grout := 1.0-smoothstep(0.002,0.0065,line)
			var lip := 1.0-smoothstep(0.004,0.015,line)
			var mineral_band := 1.0-smoothstep(0.003,0.08,edge)
			var water := smoothstep(0.44,0.61,wet*0.73+chalk*0.10+a*0.11+stone.g*0.06+0.055*mineral_band)
			var chalk_dust := smoothstep(0.58,0.75,0.66*chalk+0.34*g)*(1.0-water)
			var pit := 1.0-smoothstep(0.16,0.31,g*0.68+dust_value*0.32)
			var ochre := smoothstep(0.53,0.67,a*0.16+p*0.51+wet*0.25+g*0.08)
			var occ := clampf(1.0-0.27*grout-0.24*lip-0.42*fracture-0.25*pit,0.0,1.0)
			var tint := COLD.lerp(WARM,0.27+0.6*stone.r).lerp(RUST,ochre*0.77)
			var light := 0.60+g*0.14+a*0.19+dust_value*0.14+p*0.15+stone.g*0.22
			light = (light-0.18*water-0.17*mineral_band+0.09*lip+0.16*chalk_dust)*occ
			var rough := lerpf(0.68+0.19*g+0.11*stone.a,0.14+0.11*a,water)
			rough = lerpf(rough,0.83,0.78*grout)
			var bump := (0.074*g+0.092*a+0.18*p+0.037*dust_value-0.095*pit)*(1.0-0.37*water)
			var h := 0.38+0.08*stone.b+bump-0.24*grout-0.13*lip-0.16*fracture
			base.set_pixel(x,y,tint*light)
			orm.set_pixel(x,y,Color(occ,rough,0.0))
			relief.set_pixel(x,y,Color(h,h,h))
	relief.bump_map_to_normal_map(4.8)
	for layer in [["base",base],["normal",relief],["orm",orm]]:
		if layer[1].save_png(OUT+"pavers_"+layer[0]+".png")!=OK:
			return false
	print("Baked pavers")
	return true
