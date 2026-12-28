extends "res://tests/test_inspection_hall.gd"
## Verify the castings, their sightlines and all readbacks on the live scene.

var arena: EyesArena
var works
var total := 0


func _model(node: MeshInstance3D) -> void:
	var model := node.mesh as ArrayMesh
	var label := model.resource_path.get_file()
	_check(model.get_surface_count()==1 and node.material_override==works.cast,label+" single coated draw surface")
	var bounds := model.get_aabb()
	_check(bounds.has_volume() and bounds.is_finite(),label+" finite bounds")
	var data := model.surface_get_arrays(0)
	var count: int = data[Mesh.ARRAY_VERTEX].size()
	_check(count>0 and data[Mesh.ARRAY_INDEX].size()%3==0,label+" indexed triangles")
	_check(data[Mesh.ARRAY_TANGENT].size()==4*count and data[Mesh.ARRAY_COLOR].size()==count and data[Mesh.ARRAY_TEX_UV2].size()==count,label+" tangent, baked contact and finish channels")
	var clean := true
	for normal: Vector3 in data[Mesh.ARRAY_NORMAL]:
		if not normal.is_finite() or normal.length_squared()<0.99:
			clean = false
			break
	_check(clean,label+" clean normals")
	total += data[Mesh.ARRAY_INDEX].size()/3


func _bays() -> void:
	cases += 1
	_check(arena.mats.floor.albedo_texture==preload("res://assets/materials/pavers_base.png") and arena.mats.floor.uv1_scale.is_equal_approx(Vector3.ONE/6.0),"six-metre tile repeat")
	_check(arena.mats.floor.ao_texture!=arena.mats.stone.ao_texture,"unique chipped mortar occlusion and roughness")
	var plinth: Node3D = arena.stations.relay
	for part in ["Footing","Plinth","Pendant"]:
		_model(plinth.get_node(part))
		for key in arena.stations:
			_check(arena.stations[key].get_node(part).mesh==plinth.get_node(part).mesh,"shared "+part+" in "+key)
	for key in arena.STATIONS:
		_model(works.instruments[key])
		var station: Node3D = arena.stations[key]
		var at: Vector3 = arena.STATIONS[key]
		for label: Label3D in [arena.station_titles[key],arena.station_subtitles[key]]:
			var width := label.font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x*label.pixel_size
			_check(width<=0.88 and label.billboard==BaseMaterial3D.BILLBOARD_DISABLED and label.position.z>0.601,key+" fits the physical panel")
		_check(station.find_children("*","StaticBody3D",true,false).size()==1,key+" preserves the one solid base")
		var ray := PhysicsRayQueryParameters3D.create(at+Vector3(0,0.95,2),at+Vector3(0,0.95,0),1)
		var hit := arena.get_world_3d().direct_space_state.intersect_ray(ray)
		_check(not hit.is_empty() and absf(hit.position.z-at.z-0.55)<0.001,key+" front collision plane")
		_check(game.has_sight(at+Vector3(0,1.56,2),at+Vector3(0,1.56,-2)),key+" no invisible high sight blocker")
	_model(arena.relay_wheel)
	_model(works.paddles[0])
	_check(total>35000 and total<65000,"eight unique meshes remain inside the detail budget")
	var lights: Array = game.picture.keys
	var view: Camera3D = game.player.camera
	_check(lights.size()==3,"each suspended lamp has a key")
	for key in arena.STATIONS:
		view.global_position = arena.STATIONS[key]+Vector3(0,1.6,2.4)
		game.picture.update_view(view)
		_check(lights.filter(func(l): return l.shadow_enabled).size()==1 and game.picture.shadow.position.distance_to(view.global_position)<5.0,key+" owns the sole local map")
	view.global_position = Vector3(14,1.6,7)
	game.picture.update_view(view)
	_check(game.picture.shadow==null and not lights.any(func(l): return l.shadow_enabled),"release distant map")
	view.global_position = Vector3(0,1.6,16)
	game.ui.settings.quality = 0
	game._apply_settings(game.ui.settings,false)
	game.picture.update_view(view)
	_check(game.picture.shadow==null,"low quality retains the lights without local shadows")


func _indicators() -> void:
	cases += 1
	var d: TrialDirector = game.director
	d.step(8.0)
	for i in 3:
		_check(d.deliver_mote() and works.delivered==i+1,"one receiver per delivery")
		works.step(arena,0.25)
		var bob := arena.receivers[i]
		_check(bob.material_override==arena.mats.cyan and bob.position.y>1.827 and bob.position.y<2.533,"float rises "+str(i))
		_check(is_equal_approx(works.water.get_shader_parameter("source"),0.462*(i-1)),"correct spout")
		works.step(arena,0.5)
		_check(is_equal_approx(bob.position.y,2.533) and works.glasses[i].get_shader_parameter("charge")==1.0,"meniscus follows the float")
	for i in 4:
		arena.show_echo(i,0.31)
		works.step(arena,0.15)
		for j in 4:
			_check((works.paddles[j].rotation.x>0.19)==(i==j) and (arena.echo_lights[j].emission_energy_multiplier>1.0)==(i==j),"index "+str(i)+" lamp and travel "+str(j))
		works.step(arena,0.4)
		_check(works.lit==-1 and is_zero_approx(works.paddles[i].rotation.x),"key releases")
	_check(d.echo_index==0 and not d.seals.echoes,"cosmetic cues cannot solve the trial")
	d.charge_relay(6.0,true)
	game._update_hud()
	_check(is_zero_approx(works.needle.rotation.z),"half pressure at noon")
	d.rewind_relay()
	game._update_hud()
	_check(is_equal_approx(works.needle.rotation_degrees.z,42.0),"rewind stops at the permanent first third")
	d.charge_relay(8.0,true)
	game._update_hud()
	_check(is_equal_approx(works.needle.rotation_degrees.z,-126.0),"needle reaches the stop")


func _ward() -> void:
	cases += 1
	var ward = arena.ward
	var previous := total
	_check(ward.cabinets.size()==6 and ward.screens.size()==4 and ward.panes.size()==8,"receiving room assembly counts")
	_model(ward.cabinets[0])
	_model(ward.screens[0])
	_check(total-previous<24500,"two additional shared meshes within the cover budget")
	for cabinet: MeshInstance3D in ward.cabinets:
		var p := cabinet.global_position-Vector3.UP*0.8
		_check(cabinet.mesh==ward.cabinets[0].mesh and cabinet.find_children("*","OccluderInstance3D",true,false).size()==1,"reused drawers retain occluder "+cabinet.name)
		_check(not game.has_sight(p+Vector3(0,1.59,2),p+Vector3(0,1.59,-2)) and game.has_sight(p+Vector3(0,1.63,2),p+Vector3(0,1.63,-2)),"low cover stays 1.60 metres "+cabinet.name)
		_check(game.navigation.is_point_solid(Vector2i(roundi(p.x),roundi(p.z))),"cabinet anchor is blocked in the AI grid")
	for wall: MeshInstance3D in ward.screens:
		_check(wall.mesh==ward.screens[0].mesh and wall.find_children("*","StaticBody3D",true,false).size()==3,"central panel and two piers "+wall.name)
		for x in [-3.6,0.0,3.6]:
			var at := wall.to_global(Vector3.RIGHT*x)
			_check(not game.has_sight(at+Vector3.BACK,at+Vector3.FORWARD),"opaque for physics at "+str(at))
		var edge := wall.global_position+Vector3.RIGHT*3.99
		_check(game.has_sight(edge+Vector3.BACK,edge+Vector3.FORWARD),"open beyond the pier")
	var unique := {}
	for pane: MeshInstance3D in ward.panes:
		var frost := pane.material_override as ShaderMaterial
		_check(pane.mesh==ward.glass and not unique.has(frost) and is_zero_approx(frost.get_shader_parameter("presence")),"independent resting panes "+pane.name)
		unique[frost] = true


func _socket() -> void:
	cases += 1
	var before := total
	_model(arena.eyes[0].cup)
	_model(arena.eyes[0].yoke)
	_check(total-before<22000,"cup and upper carriage share a 22k triangle budget")
	for i in 4:
		var eye = arena.eyes[i]
		var first = arena.eyes[0]
		_check(eye.cup.mesh==first.cup.mesh and eye.yoke.mesh==first.yoke.mesh,"shared socket castings")
		_check(eye.yoke.get_layer_mask_value(EyesArena.Ocular.YOKE_LAYER+i) and not eye.yoke.get_layer_mask_value(1),"individually culled overhead bracket")
		var pose: Transform3D = eye.transform
		for pitch in [-1.4,-0.87,0.0,0.35]:
			eye.rotation = Vector3(pitch,0.31+i*1.6,0)
			eye.animate(0.,false)
			_check(eye.yoke.global_basis.y.normalized().dot(Vector3.UP)>0.99999,"carriage stays vertical across pitch")
			_check(eye.cup.global_basis.z.normalized().dot(-eye.global_basis.z.normalized())>0.99999,"cup stays aligned to paid optical axis")
		eye.transform = pose
		eye.animate(0.,false)


func _cradles() -> void:
	cases += 1
	var start := total
	_model(arena.cradles[0])
	_model(arena.trap_meshes[0].get_node("Dial"))
	_check(total-start<12000,"two near fittings under 12k triangles")
	for i in 3:
		var socket := arena.cradles[i]
		_check(socket.mesh==arena.cradles[0].mesh and socket.position==arena.MOTE_POSITIONS[i],"shared, fixed intake")
		_check(socket.basis.z.dot(-socket.position.normalized())>0.99,"number plate faces the circulation lane")
	for disc in arena.trap_meshes:
		var dial := disc.get_node("Dial") as MeshInstance3D
		_check(dial.mesh==arena.trap_meshes[0].get_node("Dial").mesh and dial.position==Vector3.ZERO,"plate follows the relocated base")
		_check(dial.visibility_range_end<=18.0 and dial.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"fine metal only at close range")


func _ledger_cards() -> void:
	cases += 1
	var ward = arena.ward
	var start := total
	_model(ward.tower)
	_check(total-start<24000 and ward.tower.position==Vector3.UP*3.3,"four elevations of the ledger")
	for key in arena.STATIONS:
		arena.set_seal(key,false)
	_check(ward.moving.is_empty(),"fresh set of shutters")
	var snapshot: Dictionary = game.director.seals.duplicate()
	for key in arena.STATIONS:
		var flag: MultiMeshInstance3D = ward.cards[key]
		_check(flag.visible and flag.position.is_zero_approx(),"unbroken "+key)
		arena.set_seal(key,true)
		ward.step(0.38,false)
		_check(ward.moving.size()==1 and absf(flag.position.y-0.765)<0.001,"four faces rise together "+key)
		arena.set_seal(key,true)
		ward.step(0.41,false)
		_check(ward.moving.is_empty() and not flag.visible,"ack does not restart flag "+key)
		arena.set_seal(key,false)
		arena.set_seal(key,true,true)
		_check(ward.moving.is_empty() and not flag.visible,"reconnect shows the numeral immediately "+key)
		arena.set_seal(key,false)
		arena.set_seal(key,true)
		ward.step(0.17,true)
		_check(ward.moving.is_empty() and not flag.visible,"comfort reached during travel "+key)
	_check(game.director.seals==snapshot,"visible acknowledgements never feed the rules")


func _lift() -> void:
	cases += 1
	var hoist = arena.lift
	var previous := total
	for part in [arena.portal,arena.get_node("Lift"),hoist.shutter,hoist.lock]:
		_model(part)
	_check(total-previous<22000,"service lift detail budget")
	_check(hoist.shutter.visible and not hoist.cage_light.visible,"shutter starts shut")
	for key in arena.STATIONS:
		arena.set_seal(key,false)
		_check(hoist.dogs[key].visible,"locked "+key+" crosses the lens")
		arena.set_seal(key,true)
		_check(not hoist.dogs[key].visible,"free "+key+" reveals the full circle")
	arena.open_exit(true)
	hoist.step(0.23,false)
	_check(hoist.lock.rotation.z < -0.5 and is_zero_approx(hoist.shutter.position.y),"bolt turns before travel")
	hoist.step(0.61,false)
	_check(hoist.shutter.position.y>0.6 and hoist.shutter.position.y<1.6,"intermediate height")
	arena.open_exit(true)
	hoist.step(1.0,false)
	_check(not hoist.shutter.visible and hoist.cage_light.visible and is_equal_approx(hoist.shutter.position.y,3.55),"shutter clears lintel without restarting")
	_check(arena.portal.visible and arena.portal.find_children("*","StaticBody3D",true,false).size()==1,"safety grille remains in place")
	arena.open_exit(false)
	_check(hoist.shutter.visible and not hoist.cage_light.visible and is_zero_approx(hoist.lock.rotation.z) and is_zero_approx(hoist.shutter.position.y),"rematch relocks the frame")
	arena.open_exit(true,true)
	_check(not hoist.shutter.visible and hoist.cage_light.visible,"private rejoin skips the lift")
	arena.open_exit(false)
	arena.reduced_motion = true
	arena.open_exit(true)
	_check(not hoist.shutter.visible and hoist.cage_light.visible,"reduced motion presents the open cage")
	arena.reduced_motion = false
	arena.open_exit(false)


func _reset() -> void:
	cases += 1
	game.start_match("survivor","Keeper","standard",271126,"second")
	_check(not works.instruments.values().any(func(node): return node.is_visible_in_tree()),"other mechanisms replace first apparatus")
	_check(works.delivered==0 and works.lit==-1 and works.wave==3.0 and works.reading==0.0,"reset indicators")
	game.start_match("survivor","Keeper","standard",271126)
	_check(works.instruments.values().all(func(node): return node.is_visible_in_tree()),"first apparatus restored")
	works.deposit(arena,2,true)
	_check(works.height==PackedFloat32Array([1.,1.,0.]) and works.wave==3.0,"restored levels skip waves")
	arena.reduced_motion = true
	works.deposit(arena,3)
	arena.show_echo(1)
	works.step(arena,0.01)
	_check(works.height[2]==1.0 and works.wave==3.0 and is_zero_approx(works.paddles[1].rotation.x),"static indicators in comfort mode")
	_check(arena.echo_lights[1].emission_energy_multiplier==3.0,"comfort retains cue")


func _run() -> void:
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.ui.settings.quality = 2
	game.ui.settings.reduced_motion = false
	game._apply_settings(game.ui.settings,false)
	game.start_match("survivor","Keeper","standard",271126)
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	await physics_frame
	arena = game.arena
	works = arena.workshop
	_bays()
	_indicators()
	_ward()
	_cradles()
	_socket()
	_ledger_cards()
	_lift()
	_reset()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Foundry: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)
