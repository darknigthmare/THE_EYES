extends SceneTree
## Original equirectangular radiance behind the physical sky. The moon, air
## and moving storm are separate. No clipped sun baked into the panorama.
## godot --rendering-method gl_compatibility --path game --script ../tools/bake_weather.gd
const OUT := "res://assets/materials/"
const W := 2048
const H := W/2
const SIZE := 64


func _initialize() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("The 3D texture bake needs a rendering backend for the readback.")
		quit(1)
		return
	var volume := FastNoiseLite.new()
	volume.seed = 281124
	volume.frequency = .081
	volume.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	volume.fractal_octaves = 5
	volume.fractal_gain = .54
	var samples := volume.get_seamless_image_3d(SIZE,SIZE,SIZE,false,.267,true)
	var tile := ImageTexture3D.new()
	if tile.create(Image.FORMAT_L8,SIZE,SIZE,SIZE,false,samples)!=OK or tile.get_data().size()!=SIZE or ResourceSaver.save(
			tile,OUT+"weather_volume.res",ResourceSaver.FLAG_COMPRESS)!=OK:
		push_error("Could not save cloud field")
		quit(1)
		return
	var stars := _firmament(volume)
	if stars.save_exr(OUT+"winter.exr")!=OK:
		push_error("Could not save panorama")
		quit(1)
		return
	print("Wrote ",stars.get_size()," linear sky and ",samples.size()," planes.")
	quit(0)


func _firmament(noise: FastNoiseLite) -> Image:
	var result := Image.create(W,H,false,Image.FORMAT_RGBH)
	noise.frequency = 2.67
	var north := Vector3(.275,.565,-.778).normalized()
	var glow := Vector3(-.72,.102,.81).normalized()
	var rng := RandomNumberGenerator.new()
	rng.seed = 416119
	var meridians := PackedVector3Array()
	for x in W:
		var az := (x+.5)*TAU/W
		meridians.append(Vector3(sin(az),0,cos(az)))
	for y in H:
		var elevation := PI*(.5-(y+.5)/H)
		var altitude := sin(elevation)
		var haze := exp(-absf(altitude)*5.83)
		var ground := 1.-smoothstep(-.12,.0,altitude)
		var tint := Color(.042,.083,.161).lerp(Color(.43,.405,.331),haze).lerp(Color(.014,.019,.022),ground)
		for x in W:
			var ray := meridians[x]*cos(elevation)+Vector3.UP*altitude
			var grain := noise.get_noise_3dv(ray)
			var dust := noise.get_noise_3dv(ray*6.37)
			var arc := exp(-absf(north.dot(ray)+grain*.098)*9.)
			var halo := pow(maxf(.0,glow.dot(ray)),39.)
			var light := Color(.336,.429,.552)*arc*maxf(.0,.47+grain+.77*dust)
			light += Color(1.41,.822,.445)*halo*(.86+.29*grain)
			var point := tint*(1.+grain*.18+dust*.075)+light*(1.-ground)
			point.a = 1.
			result.set_pixel(x,y,point)
	# Uniform density over solid angle. Bright points have a low, broad
	# halo to preserve energy as the sky is filtered down for reflections.
	for i in 5480:
		var x := rng.randi_range(0,W-1)
		var y := floori(acos(rng.randf_range(.046,.99996))*H/PI)
		var height := 1.-smoothstep(.306,.49,y/float(H))
		var intensity := (.14+pow(rng.randf(),9.)*11.7)*height
		var hue := Color(.62,.79,1.).lerp(Color(1.,.823,.577),rng.randf())*intensity
		var radius := 2 if intensity>6.98 else 1
		for a in range(-radius,radius+1):
			for b in range(-radius,radius+1):
				var u := posmod(x+a,W)
				var v := clampi(y+b,0,H-1)
				var ink := result.get_pixel(u,v)+hue*exp(-2.04*(a*a+b*b))
				ink.a = 1.
				result.set_pixel(u,v,ink)
	return result
