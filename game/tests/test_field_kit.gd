extends SceneTree

const Hunter = preload("res://scripts/hunter.gd")
const Rules = preload("res://scripts/observance_rules.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.set_physics_process(false)
	game.start_match("survivor","Veil","standard",271126)
	var player: EyesSurvivor = game.player
	player.set_physics_process(false)
	player.respawn_shield = 0.0
	var kit = game.kit
	await physics_frame
	_check(kit.thrower.aim(false) and kit.thrower.held.visible and game.gloves.gripping,"aim pose uses a physical weight")
	var hands = game.gloves
	hands.step(player,.5,false,false,false)
	_check(hands.weight_pose.size()==15 and hands.display_pose=="aim","one handed grasp uses the five right digits")
	_check(kit.thrower.held.get_parent()==hands.wrists[1] and kit.thrower.held.position==hands.Pattern.WEIGHT,"the fitted weight stays on the right wrist")
	var lead = kit.thrower.held.material_override
	_check(lead.get_shader_parameter("probe")==false,"one brass band on a sounding piece")
	kit.cancel()
	_check(kit.thrower.aim(true) and kit.thrower.held.material_override.get_shader_parameter("probe")==true,"twin bands on a probe")
	_check(lead.get_shader_parameter("probe")==false,"the two metals remain independent")
	kit.cancel()
	_check(hands.release_left==0.,"cancelling never throws")
	_check(not kit.thrower.held.visible and not game.gloves.gripping,"weight and hand cleared")
	_check(kit.at_rack() and kit.available.has("brace") and not kit.available.has("probe"),"appropriate supply at entry")
	kit.toggle_lamp()
	_check(kit.beam.visible and kit.beam.shadow_enabled,"light on")
	kit.step(10.0)
	_check(kit.battery==25.0,"lamp drain")
	kit.toggle_lamp()
	kit.step(1.)
	_check(kit.battery==35.0,"rack recharge")
	game.director.step(8.0)
	_check(not game.director.fit_brace(),"no empty brace")
	_check(kit.change_tool() and kit.utility=="cutter","cycle one utility")
	kit.change_tool()
	_check(kit.utility=="mask" and kit._utility() and player.mask_left==6.0,"mask window")
	kit.step(6.1)
	_check(player.mask_left==0.0,"mask expires")
	kit.change_tool()
	_check(kit.utility=="brace","selected brace")
	kit.step(20)
	game.director.charge_relay(4.5,true)
	var work: float = game.director.relay_progress
	_check(not kit._utility(),"no remote fixture")
	player.global_position = EyesArena.STATIONS.relay+Vector3(0,0,1.9)
	_check(not kit.change_tool(),"no remote supply")
	_check(kit._utility() and kit.brace.visible,"brace fitted by hand")
	game.director.charge_relay(4.0,false)
	_check(game.director.relay_progress==work,"brace preserves unbanked work")
	game.director.step(8.1)
	game.director.charge_relay(4.0,false)
	_check(game.director.relay_progress<work and game.director.relay_progress>=1.0/3.0,"decay resumes at bank")
	player.health = 60.0
	_check(not kit._start_dressing(),"supplies must be earned")
	kit.bank()
	Input.action_press("dress")
	_check(kit._start_dressing(),"dressing started")
	player.global_position.x += 0.4
	kit.step(0.1)
	_check(kit.dressing==0.0 and kit.bandages==1,"movement interrupts without consuming")
	kit._start_dressing()
	player.health = 54.0
	hands.let_go()
	hands.step(player,.08,false,false,false)
	_check(hands.display_pose=="brace","a wound takes precedence over a throw follow-through")
	kit.step(0.1)
	_check(kit.dressing==0.0 and kit.bandages==1,"damage interrupts")
	kit._start_dressing()
	kit.step(3.0)
	hands.step(player,3.0,false,false,false)
	Input.action_release("dress")
	_check(kit.bandages==0 and player.health==78.0,"continuous channel restores 24")
	player.global_position = EyesArena.SPAWN
	kit.change_tool()
	_check(kit.utility=="pebble","wrap at rack")
	player.global_position = Vector3(0,0,5)
	_check(kit.mark_world() and kit.last_ping.z>=2.6,"ping clipped to monument")
	_check(not kit.mark_world(),"rate limited")
	player.global_position = Vector3(-3.9,0,12.5)
	var listener := Hunter.new()
	game.add_child(listener)
	listener.setup(game,Vector3(-3.9,0,6.0),"Listener")
	game.shadows.append({"node":listener})
	var stone = kit.thrower
	_check(kit._utility(),"signal aim")
	kit.step(1./60)
	var expected: Vector3 = stone.preview
	_check(stone.dots.visible and stone.dots.multimesh.visible_instance_count>2,"visible arc")
	_check(stone.release(),"release")
	_check(stone.weight.material_override==lead and not stone.held.visible,"visible metal follows the flight")
	hands.step(player,.08,false,false,false)
	_check(hands.display_pose=="throw","one release gesture")
	hands.step(player,.41,false,false,false)
	_check(hands.display_pose!="throw" and hands.release_left==0.,"throw ends without a second projectile")
	player.motion_reduced = true
	hands.let_go()
	hands.step(player,.08,false,false,false)
	_check(hands.display_pose!="throw","reduced motion skips the follow-through")
	player.motion_reduced = false
	for i in 120:
		kit.step(1./60)
	_check(not stone.flying and stone.last_impact.is_finite() and stone.last_impact.distance_to(expected)<0.12,"preview matches world flight")
	_check(stone.heard and listener.evidence.distance_to(stone.last_impact)<0.3 and game.noise_memory>0,"impact reaches Listener and Eye")
	_check(not kit._utility(),"reusable pebble has a cooldown")
	kit.step(9.0)
	_check(kit._utility(),"recovered")
	game._release_gameplay_input()
	_check(not stone.aiming,"pause cancels aim")
	player.carrying = 1
	_check(not kit._utility(),"one main object leaves no throwing hand")
	game.start_match("eye","Runner","standard",271126)
	await process_frame
	_check(game.kit==null and not is_instance_valid(kit),"no utility in the Eye seat")
	var bridge := TrialSet.Annex.new()
	bridge.configure("illusions",172)
	_check(not bridge.probe(Vector3(0,0,2)) and not bridge.probe(Vector3.INF),"no remote tile report")
	_check(bridge.probe(Vector3(0,0,7)) and bridge.stage==0 and not bridge.feedback.is_empty(),"probe only identifies, no auto success")
	bridge.configure("time",172)
	_check(not bridge.feed_vessel(),"no inactive charge")
	bridge.interact(0)
	_check(not bridge.feed_vessel(),"no overcharge")
	bridge.step(5.5,Vector3(0,0,12),false,0.0,false)
	_check(bridge.feed_vessel() and not bridge.feed_vessel(),"four-second vessel addition respects cap")
	game.start_observance(Rules.preset("endless",2,4),"Keeper",false)
	_check(game.kit.bandages==2,"limited regroup supplies")
	game._return_to_menu()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Field kit: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)
