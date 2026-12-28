extends "res://tests/test_direct_authority.gd"
const Kit = preload("res://scripts/field_kit.gd")
const Shape = preload("res://scripts/direct/frame_shape.gd")
var gear: Kit


func _tick_kit(delta: float) -> void:
	referee.step_kits(delta)
	_advance(delta)


func _light() -> void:
	cases += 1
	gear = referee.kits[1]
	_check(gear.actor==body and gear.rack==game.kit.rack and gear.brace==game.kit.brace,"one rack and one brace")
	_check(gear.beam.get_parent()==body.camera and not gear.beam.visible,"private battery, actual light")
	_advance(1.0)
	body.global_position = Vector3(3.0,0.1,14.0)
	_check(_send(BODY,"lamp")==Referee.SUCCESS and gear.beam.visible and not game.kit.beam.visible,"individual lamp")
	body.siphon_left = 3.0
	_tick_kit(0.5)
	_check(body.siphon_left==0 and gear.battery<Kit.LIGHT_TIME,"lamp counters siphon and spends battery")
	_check(not game.hazards.strikes("siphon",Vector3.ZERO,body,0.0,1.0),"remote beam protects its own carrier")
	var frame := views.for_peer(BODY)
	_check(frame.own.gear.light and frame.actors[1][4]&64,"gear and public light agree")
	_check(Shape.valid(frame,1,5) and not views.for_peer(EYE).has("gear"),"private supply view")
	_check(_send(BODY,"lamp")==Referee.SUCCESS and not gear.beam.visible,"toggle off")
	_check(game.hazards.strikes("siphon",Vector3.ZERO,body,0.0,1.0),"unlit carrier can be affected")
	_check(_send(BODY,"swap")!=Referee.SUCCESS and gear.utility=="pebble","supply station requires reach")
	_check(_send(EYE,"lamp")!=Referee.SUCCESS and _send(EYE,"dress")!=Referee.SUCCESS,"seated Eye cannot spend kit")


func _dressing() -> void:
	cases += 1
	body.health = 42.0
	_advance(1.0)
	_check(_send(BODY,"dress")!=Referee.SUCCESS,"no free bandages")
	referee.bank()
	_check(_send(BODY,"dress")==Referee.SUCCESS and gear.dressing>0.0,"bandage from seal")
	_pulse(0.18)
	_check(gear.dressing<3.0,"server spends covered time")
	_pulse(1.0,false)
	_check(gear.dressing==0.0 and body.health==42.0 and gear.bandages==1,"lost refresh stops work")
	_check(_send(BODY,"dress")==Referee.SUCCESS,"restart after expiry")
	body.health = 39.0
	_pulse(0.16)
	_check(gear.dressing==0.0 and gear.bandages==1,"fresh wound interrupts")
	_check(_send(BODY,"dress")==Referee.SUCCESS,"restart after damage")
	body.global_position += Vector3.RIGHT
	_pulse(0.16)
	_check(gear.dressing==0.0 and gear.bandages==1,"walking interrupts")
	_advance(1.1)
	_check(_send(BODY,"dress")==Referee.SUCCESS,"new hold")
	for i in 16:
		_pulse(0.21)
	_check(gear.bandages==0 and body.health==63.0 and not referee.leases.has(1),"heal once, consume once")
	_check(game.kit.bandages==0 and game.player.health==100,"the host did not receive another player's heal")


func _throw() -> void:
	cases += 1
	body.global_position = Vector3(0,0.08,20)
	body.rotation.y = -0.8
	body.head.rotation.x = -0.35
	_advance(1.2)
	_check(_send(BODY,"tool",2)!=Referee.SUCCESS,"reject unselected item")
	body.carrying = 1
	_check(_send(BODY,"tool",0)!=Referee.SUCCESS,"no throw while carrying")
	body.carrying = -1
	_check(_send(BODY,"tool",0)==Referee.SUCCESS and gear.thrower.flying,"cast from actual capsule")
	_check(gear.thrower.origin.is_equal_approx(body.camera.global_position) and not game.gloves.gripping,"no proxy grip on host")
	_check(views.for_peer(BODY).team.weights.size()==1,"weight visible to allies")
	_check(not views.for_peer(EYE).effects.has("weights"),"flight origin is team data")
	_check(_send(BODY,"tool",0)!=Referee.SUCCESS,"one live pebble per seat")
	for i in 60:
		_tick_kit(0.05)
		if not gear.thrower.flying:
			break
	_check(gear.thrower.last_impact.is_finite() and game.noise_memory>0.0,"the host resolves the hit")
	var impact: Array = views.for_peer(EYE).effects.get("impacts",[])
	_check(impact.size()==1 and impact[0].size()==2 and impact[0][0]==gear.thrower.last_impact,"audible impact has no owner")
	_check(_send(BODY,"tool",0)!=Referee.SUCCESS,"server cooldown")
	_tick_kit(1.0)
	_check(not views.for_peer(EYE).effects.has("impacts"),"impact expires")


func _rack_and_return() -> void:
	cases += 1
	body.global_position = game.kit.rack.global_position+Vector3(0,0.09,-1.2)
	_advance(1.1)
	_check(_send(BODY,"swap")==Referee.SUCCESS and gear.utility=="cutter","next tool is a cutter")
	_check(_send(BODY,"swap")==Referee.SUCCESS and gear.utility=="mask","mask available")
	var mask := Kit.TOOLS.keys().find("mask")
	_check(_send(BODY,"tool",mask)==Referee.SUCCESS and body.mask_left>0.0,"mask worn on host")
	_check(_send(BODY,"tool",mask)!=Referee.SUCCESS,"cooldown enforced")
	_check(_send(BODY,"lamp")==Referee.SUCCESS,"lamp active before departure")
	body.global_position = Vector3(-3.0,0.12,8.0)
	_tick_kit(0.55)
	var charge := gear.battery
	var ticket: String = room.welcome(BODY).ticket
	room.leave(BODY,4.0)
	referee.disconnect_seat(1)
	_check(not gear.beam.visible and not gear.thrower.aiming,"no abandoned input")
	_tick_kit(1.0)
	var new_id := 846
	_check(room.admit(new_id,_hello("survivor",ticket),6.0)=="" and room.confirm(new_id,6.0),"readmit")
	referee.connect_seat(1)
	var snapshot := views.for_peer(new_id)
	_check(referee.kits[1]==gear and snapshot.own.gear.utility==mask,"original kit survives takeover")
	_check(snapshot.own.gear.battery==charge and snapshot.own.gear.recharge>20 and snapshot.own.gear.supply==0,"battery, cooldown and supplies preserved")


func _run() -> void:
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "private-test"
	game.qa_done = true
	await _authority()
	_light()
	_dressing()
	_throw()
	_rack_and_return()
	game._return_to_menu()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Private tools: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)
