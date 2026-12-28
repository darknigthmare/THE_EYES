extends "res://tests/test_inspection_hall.gd"
## Use the real canopy, vapour slab, particles and weather routing.
const Weather = preload("res://scripts/weather.gd")
var arena := EyesArena.new()


func _clock() -> void:
	cases += 1
	var before := Weather.sample(12,0.)
	_check(before.day==0. and before.rain==0., "dry midnight")
	_check(Weather.sample(12,62.5).rain>.9,"storm")
	_check(Weather.sample(12,360.).day==1.,"daybreak")
	_check(before==Weather.sample(12,NAN) and before==Weather.sample(12,-2.),"invalid clock")
	_check(Weather.sample(13,62.5)!=Weather.sample(12,62.5),"host seed")
	for tick in range(-10,1440,3):
		var time := tick+.183
		var frame := Weather.sample(362,time)
		var future := Weather.sample(362,time+Weather.CYCLE)
		_check(frame==Weather.sample(362,time),"identical clients at a given instant")
		_check(frame.rain>=0. and frame.rain<=1. and frame.cover>=0. and frame.cover<=1.,"density bounds")
		_check(frame.sun.is_normalized() and frame.axis.is_normalized() and frame.axis.y>.31,"finite shadow projection")
		if frame.sun.y>.335:
			_check(frame.sun.is_equal_approx(frame.axis),"lit disc, shaft and shadow")
		if tick>=0:
			_check(frame.sun.is_equal_approx(future.sun),"one full orbit")
	for i in range(1,9):
		var t: float = i*Weather.FRONT
		_check(Weather.sample(12,t-.1).rain==0. and Weather.sample(12,t+.1).rain==0.,"quiet front boundary")


func _canopy(sky: Weather) -> void:
	cases += 1
	_check(sky.sky is PhysicalSkyMaterial and sky.sky.night_sky==Weather.WINTER,"linear night panorama")
	_check(Weather.WINTER.get_size()==Vector2(2048,1024),"equirectangular extent")
	_check(Weather.VOLUME.get_width()==64 and Weather.VOLUME.get_height()==64 and Weather.VOLUME.get_depth()==64,"3D turbulence")
	if DisplayServer.get_name()!="headless":
		_check(Weather.VOLUME.get_data().size()==64,"resident volume")
		var image: Image = Weather.WINTER.get_image()
		_check(image.get_format() in [Image.FORMAT_RGBAH,Image.FORMAT_RGBH,Image.FORMAT_RGBE9995],"HDR format")
		var peak := 0.
		for y in range(0,512,3):
			for x in range(0,2048,3):
				peak = maxf(peak,image.get_pixel(x,y).r)
		_check(peak>3.,"radiance above white")
	_check(sky.moon.sky_mode==DirectionalLight3D.SKY_MODE_LIGHT_ONLY and sky.sun.sky_mode==DirectionalLight3D.SKY_MODE_SKY_ONLY,"one shadow caster")
	_check(sky.keys.size()==3 and sky.apertures.size()==Weather.WELLS.size(),"real openings")
	for t in [0.,190.,364.,539.,720.]:
		sky.advance(12,t,false,true)
		var frame := Weather.sample(12,t)
		_check(sky.moon.basis.z.is_equal_approx(frame.axis) and sky.sun.basis.z.is_equal_approx(frame.sun),"lamp orientation")
		for i in sky.keys.size():
			var shaft := sky.keys[i]
			_check((shaft.position+shaft.basis.y).is_equal_approx(Weather.SHAFTS[i]),"fixed top aperture")
			_check(shaft.basis.y.normalized().is_equal_approx(frame.axis),"moving shaft")
		_check((sky.sky.night_sky==null)==(frame.day>.79),"stars hidden in daylight")


func _profiles(sky: Weather) -> void:
	cases += 1
	_check(sky.wet_floor!=null,"real pool installed")
	for i in 4:
		sky.configure(i,false)
		sky.advance(12,62.5,false)
		_check(sky.cloud.visible==(i>0) and sky.vapour.get_shader_parameter("steps")==Weather.STEPS[i],"volume budget")
		for well in sky.apertures:
			_check(well.visible==(i>0) and well.emitting==(i>0),"open well")
			_check(well.amount==maxi(1,Weather.DROPS[i]) and well.position.y>10.,"rain budget")
		_check((sky.wet_floor.get_shader_parameter("rain")>.9)==(i>0),"pool responds")
		_check(sky.surface.roughness<sky.base_roughness,"wet floor")
		sky.advance(12,62.6,false)
		_check(sky.previous==62.5 and is_equal_approx(sky.wet_floor.get_shader_parameter("rain_time"),62.6),"smooth rings between updates")
		sky.configure(i,true)
		var held := sky.offset
		sky.advance(12,63.7,false)
		_check(held==sky.offset and sky.wet_floor.get_shader_parameter("rain")==.0,"reduced motion")
		_check(not sky.apertures.any(func(w): return w.emitting),"no moving spray")
		sky.advance(12,65.,true)
		_check(sky.rain==0. and not sky.cloud.visible and sky.surface.roughness==sky.base_roughness,"sealed annex")
		sky.advance(12,66.,false)
		_check(sky.rain>.9,"return from sealed annex")
	sky.configure(3,false)
	var extra := sky.expose(Vector3(3.,7.,6.),Vector2(1.,.5))
	sky.advance(12,62.5,false)
	_check(extra.emitting and extra.amount==Weather.DROPS[3],"new opening registered")
	sky.advance(12,0.,false)
	_check(not extra.emitting,"rewind")


func _run() -> void:
	_clock()
	# The hunter turntable only borrows primitive builders. An arena
	# never entering the tree must not allocate a sky light or volume.
	var stand := EyesArena.new()
	_check(stand.weather==null,"no detached lights for off-tree builders")
	stand.bursts.free()
	stand.free()
	root.add_child(arena)
	var viewer := Camera3D.new()
	viewer.position = Vector3(3.2,1.58,11.38)
	arena.add_child(viewer)
	await process_frame
	await process_frame
	_canopy(arena.weather)
	_profiles(arena.weather)
	await process_frame
	arena.queue_free()
	await process_frame
	await process_frame
	print("Weather: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)
