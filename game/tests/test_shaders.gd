extends "res://tests/test_inspection_hall.gd"
## Parse every game material and exercise both lighting paths in the same scene.
const ReturnLight = preload("res://scripts/diffuse_return.gd")
const DIRECTORY := "res://assets/materials/"


func _run() -> void:
	var count := 0
	for name in DirAccess.get_files_at(DIRECTORY):
		if not name.ends_with(".gdshader"):
			continue
		var shader := load(DIRECTORY+name) as Shader
		_check(shader!=null and shader.code.begins_with("shader_type "),name+" valid entry point")
		if shader!=null:
			var uniforms := shader.get_shader_uniform_list()
			_check(uniforms is Array and shader.get_rid().is_valid(),name+" compile and reflect uniforms")
			count += 1
	_check(count>=20,"all production shader resources discovered")
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.set_physics_process(false)
	game.start_match("survivor","Veil","standard",271126,"archive")
	game.player.set_physics_process(false)
	var picture = game.picture
	var forward := RenderingServer.get_current_rendering_method()=="forward_plus"
	var env: Environment = game.arena.environment
	for level in [2,0,1,3]:
		game.ui.settings.quality = level
		picture.apply(game,game.ui.settings)
		_check(is_equal_approx(game.get_viewport().mesh_lod_threshold,picture.LOD_PIXELS[level]),"global mesh LOD")
		_check(env.sdfgi_enabled==picture.radiance.available(level,game.ui.settings.dynamic_lights),"distance-field GI reserved for the top Forward+ preset")
		if env.sdfgi_enabled:
			_check(env.sdfgi_use_occlusion and not env.sdfgi_read_sky_light,"sealed gallery rejects sky bleed")
			_check(get_nodes_in_group("FixedRadiance").size()>15,"volume contains the real walls")
		_check(env.ssil_enabled==(forward and level>=2),"SSIL for Forward+ High and Ultra only")
		_check(picture.bounce.enabled==(not forward and level>=2),"bounded floor return on fallback renderers")
		_check(env.tonemap_mode==Environment.TONE_MAPPER_ACES,"ACES survives a preset switch")
		_check(env.glow_enabled==(level>=2),"bloom tracks the quality budget")
		_check(env.adjustment_enabled and env.adjustment_color_correction is GradientTexture1D,"shared scene grade")
		_check((game.arena.moon.shadow_blur>1.)==(level>=2),"soft penumbra survives round-trip")
		_check((game.arena.moon.light_angular_distance>0.)==(forward and level>=2),"contact-hardening shadows on Forward+")
	var key := get_first_node_in_group("ShadowLamp") as SpotLight3D
	_check(key!=null and key.shadow_enabled and -key.global_basis.z.dot(Vector3.DOWN)>0.99,"one downward shadow map")
	var view: Camera3D = game.player.camera
	var room = game.hall.passage.rooms[0]
	var on_deck: Vector3 = room.to_global(room.plan.point(Vector2(2.78,0)))
	game.player.global_position = on_deck+Vector3.BACK*2
	view.look_at(on_deck)
	await physics_frame
	await physics_frame
	picture.update_view(view)
	_check(picture.shadow!=null and picture.keys.filter(func(light): return light.shadow_enabled).size()==1,"single local key in a record")
	_check(picture.shades.size()==3,"hall and two independent record diffuser batches")
	var covers = room.get_node("Fluorescents")
	var source: Light3D = covers.sources[4]
	var healthy := source.light_energy
	source.light_energy *= 0.16
	picture.update_view(view)
	_check(covers.multimesh.instance_count==9 and absf(covers.levels[4]-0.16)<0.001 and covers.levels[3]==1.0,"physical glass only dims on the failed source")
	if DisplayServer.get_name()!="headless":
		_check(absf(covers.multimesh.get_instance_color(4).r-0.16)<0.01,"per-instance energy reaches the renderer")
	source.light_energy = healthy
	picture.update_view(view)
	_check(covers.levels[4]==1.0,"glass restored")
	var contacts := room.get_node("FloorContacts") as MeshInstance3D
	_check(contacts.mesh.get_surface_count()==1 and contacts.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"one floor contact pass per room")
	if not forward:
		picture.step(game,0.2)
		_check(picture.bounce.lights.size()==ReturnLight.SLOTS and picture.bounce.lights.any(func(light): return light.visible and light.light_energy>0.0),"react to the actual record lights")
		game.ui.settings.dynamic_lights = false
		picture.apply(game,game.ui.settings)
		_check(picture.bounce.lights.all(func(light): return not light.visible),"disabling reactive lighting removes the approximation")
	await _isolated(view,on_deck)
	await _returns()
	game.player.global_position = game.hall.to_global(Vector3(0,0,9))
	picture.update_view(view)
	_check(picture.shadow==null and not picture.keys.any(func(light): return light.shadow_enabled),"no local shadow pass in the main aisle")
	game._return_to_menu()
	_check(picture.bounce.sources.all(func(lamp): return lamp==null),"no stale fixture references after leaving")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Shaders: %s, %d materials, %d assertions, %d failures"%[RenderingServer.get_current_rendering_method(),count,assertions,failures])
	quit(1 if failures>0 else 0)


func _isolated(eye: Camera3D, at: Vector3) -> void:
	var bounce := ReturnLight.new()
	bounce.configure(game,true)
	var sources: Array[Light3D] = [game.arena.light(at+Vector3.UP*2.7,Color.WHITE,4.0,6.0,game)]
	var light := bounce.lights[0]
	# No world motion, forward trace, blackout, or scene RNG is necessary.
	bounce.step(0.0,0.5,eye,sources,"archive")
	_check(bounce.queries==2 and light.visible and light.light_energy>0.0,"one floor and one listener ray")
	_check(light.global_position.distance_to(at+Vector3.UP*0.095)<0.02 and -light.global_basis.z.dot(Vector3.UP)>0.99,"origin and direction are floor-derived")
	_check(light.light_specular==0.0 and not light.shadow_enabled and light.light_color.g>light.light_color.r,"diffuse floor tint")
	var energy := light.light_energy
	sources[0].light_energy *= 0.16
	bounce.step(0.1,0.3,eye,sources,"archive")
	_check(bounce.queries==0 and light.light_energy<energy*0.19,"power sag between samples")
	var wall: MeshInstance3D = game.arena.box(at+Vector3(0,1,1),Vector3(1,2,0.22),game.arena.mats.stone,true,game)
	await physics_frame
	await physics_frame
	bounce.step(0.3,0.5,eye,sources,"archive")
	_check(not light.visible and bounce.queries==2,"no return on a blocked path")
	for i in 12:
		sources.append(game.arena.light(at+Vector3(0.02*i,2.7,0),Color.WHITE,4.0,6.0,game))
	bounce.step(0.62,0.5,eye,sources,"archive")
	_check(bounce.queries==2*ReturnLight.TESTS and not bounce.lights[1].visible,"eight rays maximum for thirteen lamps")
	wall.queue_free()
	await physics_frame
	await physics_frame
	bounce.step(0.86,0.5,eye,sources,"archive")
	_check(bounce.queries==4 and bounce.lights[1].visible,"both slots reused after the occluder goes away")
	bounce.reset()
	_check(bounce.lights[0]==light and not light.visible and bounce.sources[0]==null,"reset clears light and binding")


func _returns() -> void:
	var probe := ReturnLight.new()
	probe.configure(game,true,true)
	var origin := Vector3(205,2,9)
	var ear := Camera3D.new()
	game.add_child(ear)
	ear.global_position = origin+Vector3.BACK*3.1
	var brick := EyesArena.material(Color("ae4b29"))
	var wall: MeshInstance3D = game.arena.box(origin+Vector3.FORWARD*1.65,Vector3(5,4,.65),brick,true,game)
	var lamp: OmniLight3D = game.arena.light(origin,Color.WHITE,4.,5.,game)
	var emitters: Array[Light3D] = [lamp]
	await physics_frame
	await physics_frame
	probe.step(2.,.5,ear,emitters,"")
	var patch := probe.lights[0]
	_check(patch.visible and patch.light_color.r>patch.light_color.b*2.,"side probe returns the wall pigment")
	_check(probe.queries==3 and -patch.global_basis.z.dot(Vector3.BACK)>.999,"floor miss and two verified wall rays")
	_check(patch.global_position.z>wall.global_position.z and patch.global_position.z<origin.z,"lit side of the wall")
	var screen: MeshInstance3D = game.arena.box(origin+Vector3.BACK*1.5,Vector3(2,3,.23),brick,true,game)
	await physics_frame
	await physics_frame
	probe.step(3.,.5,ear,emitters,"")
	_check(not patch.visible,"no return past an obstruction")
	screen.queue_free()
	await physics_frame
	await physics_frame
	var down := SpotLight3D.new()
	down.spot_angle = 33.
	down.spot_range = 6.
	game.add_child(down)
	down.global_position = origin
	down.look_at(origin+Vector3.DOWN,Vector3.FORWARD)
	emitters.assign([down])
	probe.step(4.,.5,ear,emitters,"")
	_check(not patch.visible and probe.queries==1,"wall outside beam")
	for i in 12:
		emitters.append(game.arena.light(origin+Vector3.RIGHT*i*.015,Color.WHITE,4.,5.,game))
	probe.step(5.,.5,ear,emitters,"")
	_check(probe.queries<=4*ReturnLight.TESTS and probe.lights.size()==2,"bounded Ultra probes and emitters")
	probe.reset()
	ear.queue_free()
