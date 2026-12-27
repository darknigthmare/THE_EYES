extends SceneTree
## Original seamless PBR maps. Run from the repository root with
## godot --headless --path game --script ../tools/bake_surfaces.gd
const SIZE := 2048
const SCALE := SIZE / 512.0
const OUT := "res://assets/materials/"

func _initialize() -> void:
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
