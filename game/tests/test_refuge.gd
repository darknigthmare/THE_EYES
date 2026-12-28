extends "res://tests/test_third_world.gd"
## Carrier heat, hardware and feedback against the production sight queries.

func _run() -> void:
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	await _isolated()
	await _supply()
	await _shared()
	await _circuit()
	await _drill()
	Input.action_release("interact")
	paused = false
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Light in the Darkness: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)


func _isolated() -> void:
	cases += 1
	await _start()
	var state: ThirdTrials = game.director.trial_set.third
	var id: int = game.player.get_instance_id()
	var props: Props = game.apparatus.third
	var meter = game.ui.whisper_meter
	_check(game.kit.beam.spot_angle==46.,"wide solo cone")
	_place(game.player,Props.CELL_POSITIONS[1])
	_check(game.trial_world.perform(game.player,"light_pickup",1),"real pickup")
	_place(game.player,Props.CELL_POSITIONS[1],Vector3(-.6,.05,.85))
	var seen := []
	state.event_raised.connect(func(key,payload): seen.append([key,payload]))
	game.ui.minimap.show()
	_step(5.)
	game._update_hud()
	_check(meter.visible and meter.showing_charge and not game.ui.objective_label.visible,"one active readout")
	_check(meter.condition.text=="CHILL IN 3 s" and seen.is_empty(),"three seconds notice before frost")
	_check(game.ui.map_refuges==[[true,false,false],[false,false,true],[true,false,false]],"map shows available cells and target")
	_step(6.5)
	props.refresh(.1)
	game._update_hud()
	_check(meter.condition.text=="SHIVER IN 7 s" and game.ui.overlay_material.get_shader_parameter("frost")>0.,"growing edge frost")
	game.ui.settings.reduced_motion = true
	game._update_hud()
	_check(meter.condition.text=="SHIVER IN 7 s" and game.ui.overlay_material.get_shader_parameter("frost")==0.,"equivalent text without frost")
	game.ui.settings.reduced_motion = false
	paused = true
	game.trial_world.step(20.)
	paused = false
	_near(state.exposure[id],11.5,"pause")
	_near(state.charge_for(id),54.,"cold never drains extra")
	var source: Node3D = game.trial_world.cargo_source(game.player)
	var glass: ShaderMaterial = source.get_node("Chimney").material_override
	_near(glass.get_shader_parameter("charge"),.54,"fuel height")
	game.gloves.show_cargo(source)
	game.gloves.step(game.player,.5,true,false,false)
	_check(glass==game.gloves.cell_glass and glass==props.carry_nodes[id].get_node("CellLantern/Chimney").material_override,"one level for both views")
	_check(game.gloves.cargo.get_node("CellIdentity").text=="2","physical enamel number in hand")
	var original: float = game.player.health
	_step(6.5)
	_check(seen==[["light_shiver",{"actor_id":id}]],"one shiver at eighteen")
	_near(game.noise_memory,3.5,"brief sound clue")
	_check(game.last_noise==Vector3(-24,1.2,6),"blurred six metre sector")
	_step(2.)
	_check(seen.size()==1 and game.player.health==original,"no repeating sound or damage")
	game.kit.toggle_lamp()
	_step(1.)
	_check(state.warmth[id]=="lamp" and state.exposure[id]==15.,"lamp warms but does not refill")
	game.kit.toggle_lamp()
	_step(5.)
	_check(seen.size()==2 and seen.back()[0]=="light_depleted","brief warmth cannot retrigger")
	props.refresh(0.)
	game.gloves.step(game.player,.1,true,false,false)
	_check(glass.get_shader_parameter("charge")==0. and game.gloves.bounce==Vector3.ZERO,"empty has no wick or hand bounce")
	game.trial_world.release(game.player)
	props.refresh(0.)
	game._update_hud()
	_check(state.exposure.is_empty() and state.shivered.is_empty() and state.warmth.is_empty(),"release clears cold")
	_check(not meter.visible and game.ui.objective_label.visible and source.visible,"release restores apparatus")
	_check(glass.get_shader_parameter("charge")==1.,"idle storage signal returns")
	game.ui.minimap.hide()


func _supply() -> void:
	cases += 1
	await _start()
	var state: ThirdTrials = game.director.trial_set.third
	var props: Props = game.apparatus.third
	var kit = game.kit
	var actor: EyesSurvivor = game.player
	var id := actor.get_instance_id()
	kit.battery = 1.
	actor.siphon_left = 1.8
	_place(actor,Props.BASE_REFUGE,Vector3.BACK*2.)
	kit.step(.5)
	_near(actor.siphon_left,0.,"lit base clears siphon")
	_near(kit.battery,3.,"home recharges battery")
	var wall := _wall(Props.BASE_REFUGE+Vector3.BACK)
	await physics_frame
	kit.step(.5)
	_near(kit.battery,3.,"a wall cuts off supply")
	wall.queue_free()
	await physics_frame
	kit.toggle_lamp()
	kit.step(.55)
	_near(kit.battery,2.45,"only a switched off inspection beam recharges")
	kit.toggle_lamp()
	for i in 3:
		_place(actor,Props.LAMP_POSITIONS[i])
		kit.step(.5)
		_near(kit.battery,2.45,"cold burner")
		_place(actor,Props.CELL_POSITIONS[i])
		_check(game.trial_world.perform(actor,"light_pickup",i),"acquire %d"%i)
		_place(actor,Props.LAMP_POSITIONS[i])
		Input.action_press("interact")
		_step(1.)
		props.refresh(.1)
		_near(props.lamp_levels[i],.5,"half full")
		_check(not props.lamp_rings[i].visible,"no false refuge")
		for face in props.legends[i]:
			_check(face.text.contains("50%") and face.billboard==BaseMaterial3D.BILLBOARD_DISABLED,"four readable fixed panels")
		_step(1.)
		Input.action_release("interact")
		props.refresh(.1)
		_check(state.light_lit[i] and not props.cell_nodes[i].visible,"true checkpoint")
		_check(props.lamp_rings[i].visible and props.lamp_rings[i].multimesh.instance_count==12,"twelve working points")
		_check(game.trial_world.third.in_refuge(actor),"supply survives seal")
	_check(game.director.seals.silent,"all three")
	game.ui.settings.quality = 0
	game._apply_settings(game.ui.settings,false)
	kit.step(.75)
	_near(kit.battery,5.45,"last completed refuge in low quality")
	_place(actor,Props.LAMP_POSITIONS[2],Vector3.BACK*3.01)
	kit.step(.5)
	_near(kit.battery,5.45,"three metre limit")


func _shared() -> void:
	cases += 1
	await _start("third","squad")
	var state: ThirdTrials = game.director.trial_set.third
	var a: EyesSurvivor = game.player
	var b: EyesSurvivor = game.bots[0].actor
	var id := b.get_instance_id()
	_check(a.lamp.spot_angle==33.,"narrower in a team")
	_place(b,Props.CELL_POSITIONS[1])
	_check(game.trial_world.perform(b,"light_pickup",1),"buddy takes cell")
	_place(a,Props.CELL_POSITIONS[2])
	_check(game.trial_world.perform(a,"light_pickup",2),"operator takes another")
	_place(a,b.global_position,Vector3.BACK*2.)
	_step(2.)
	_check(state.warmth[id]=="shared","nearby carrier")
	_near(state.charge_for(id),92.,"independent fuel")
	var wall := _wall(b.global_position)
	await physics_frame
	_step(1.)
	_near(state.exposure[id],1.,"separate carriers behind a wall")
	game.trial_world.release(a)
	_place(a,b.global_position,Vector3.BACK*4.2)
	game.kit.toggle_lamp()
	a.camera.look_at(b.target_point())
	_step(1.)
	_near(state.exposure[id],2.,"beam blocked")
	wall.queue_free()
	await physics_frame
	a.camera.look_at(b.target_point()+Vector3.RIGHT*8.)
	_step(1.)
	_near(state.exposure[id],3.,"outside the cone")
	a.camera.look_at(b.target_point())
	_step(1.)
	_near(state.exposure[id],0.,"aimed beam")
	_check(state.warmth[id]=="shared","cross player assistance")
	_check(game.trial_world.third.meter(a).is_empty(),"no private reading for helper")


func _circuit() -> void:
	cases += 1
	await _start()
	var props: Props = game.apparatus.third
	var power = game.powers
	var at := Props.CELL_POSITIONS[0]
	var flame: OmniLight3D = props.cell_nodes[0].get_node("Flame")
	var starting := flame.light_energy
	_place(game.player,Props.BASE_REFUGE,Vector3(-1.,0.,1.4))
	power.warn(at)
	power.step(2.)
	_near(flame.light_energy,starting,"warning only")
	power.step(1.5)
	_check(flame.light_energy>0. and flame.light_energy<starting*.33,"dim idle cradle")
	_check(power.view(game.player,false).fade<.16 and game.trial_world.third.in_refuge(game.player),"refuge protects during outage")
	var lit: OmniLight3D = props.get_node("PermanentRefuge/Beacon")
	_near(lit.light_energy,2.04,"permanent pilot still on")
	power.step(8.)
	_near(flame.light_energy,starting,"dock restored")
	await _start("third","eye")
	game.ui.minimap.show()
	game._update_hud()
	_check(game.ui.map_refuges.is_empty() and not game.ui.whisper_meter.visible,"no map or fuel reading for Eye")
	game.ui.minimap.hide()


func _drill() -> void:
	cases += 1
	game.start_match("practice","Keeper","story",271126,"third","light")
	game.set_physics_process(false)
	var actor: EyesSurvivor = game.player
	actor.active = false
	await physics_frame
	_place(actor,Props.CELL_POSITIONS[0])
	_check(game.trial_world.perform(actor,"light_pickup",0),"practice pickup")
	_step(19.)
	var reading: Dictionary = game.trial_world.third.meter(actor)
	_check(reading.get("time",-1)==0. and not reading.get("shivered",true),"no chill in a lesson")
	_near(reading.get("level",-1.),24.,"practice still uses fuel")
