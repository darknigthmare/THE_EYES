extends "res://tests/test_world.gd"
## Play through the three physical deposits and fault recovery in the live scene.
const Route = preload("res://scripts/whisper_route.gd")
const HERE := Vector3(-23,0.05,9)
const FLOOR := Vector3(-23,0.05,-5)
const BASIN := Vector3(-17,0.05,-11)
var tried_replay := false


func _spatial() -> void:
	cases += 1
	var actor: EyesSurvivor = game.player
	actor.global_position = HERE
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.09,2.4,1.3)
	wall.position = Vector3(-22,1.2,9)
	wall.add_child(shape)
	game.add_child(wall)
	await physics_frame
	await physics_frame
	game._update_player_objectives(0.0)
	_check(not "Pick up" in game.active_hint and not game._pickup(actor,0),"no pickup or prompt through a solid wall")
	wall.queue_free()
	await physics_frame
	await physics_frame
	_check(not game._pickup(actor,-1) and not game._pickup(actor,3),"invalid capsule IDs")
	actor.guarding = true
	_check(not game._pickup(actor,0),"guarded hands")
	actor.guarding = false
	paused = true
	_check(not game._pickup(actor,0),"world paused")
	paused = false
	game._update_player_objectives(0.0)
	_check("Pick up whisper 01" in game.active_hint,"prompt names a particular object")
	game._interact_player()
	_check(actor.carrying==0 and not game.arena.motes[0].visible,"normal pickup hides the glass")
	_check(game.arena.cradles[0].visible and game.arena.cradles[0].position==Arena.MOTE_POSITIONS[0],"furniture remains")
	var second: EyesSurvivor = game.actors[1]
	second.global_position = HERE
	_check(not game._pickup(second,0),"two attempts may not consume the same object")
	second.carrying = 0
	second.global_position = BASIN
	game._drop_mote(second)
	_check(not game._deliver(second) and game.motes_state[0]==Route.CARRIED,"a duplicate ID cannot release or deposit")
	second.carrying = -1
	actor.global_position = FLOOR
	game.trial_world.release(actor)
	_check(actor.carrying==-1 and game.motes_state[0]==Route.AVAILABLE,"floor drop")
	_check(game._mote_position(0).distance_to(FLOOR)<0.1 and game.arena.motes[0].visible,"grounded on clear floor")
	_check(game.arena.cradles[0].position==Arena.MOTE_POSITIONS[0],"dropped glass leaves its numbered base behind")
	_near(game.arena.motes[0].position.y,0.327,"resting glass height")
	second.global_position = game.whispers.approach[0]
	_check(game._path(HERE,second.global_position).size()>1 and game._pickup(second,0),"a teammate can path to and take the drop")
	second.global_position = BASIN
	game._drop_mote(second)
	second.global_position = FLOOR
	actor.global_position = BASIN
	game._update_player_objectives(0.0)
	_check("Pick up whisper 01" in game.active_hint,"floor prompt wins over empty basin")
	game._interact_player()
	_check(actor.carrying==0,"floor prompt matches input")
	game._update_player_objectives(0.0)
	_check("Deliver" in game.active_hint,"the next press explicitly deposits")


func _on_delivery(event: String, data: Dictionary) -> void:
	if event=="delivery" and data.delivered==1:
		tried_replay = true
		_check(not game._deliver(game.player) and game.motes_state[0]==Route.DELIVERED,"synchronous listeners cannot duplicate a transaction")


func _bank() -> void:
	cases += 1
	game.director.event_raised.connect(_on_delivery)
	var actor: EyesSurvivor = game.player
	game.director.motes_delivered = 3
	_check(not game._deliver(actor) and actor.carrying==0 and game.motes_state[0]==Route.CARRIED,"rejected deposit restores ownership")
	game.director.motes_delivered = 0
	game._interact_player()
	_check(game.director.motes_delivered==1 and tried_replay,"deposit emitted exactly once")
	actor.global_position = HERE
	_check(not game._pickup(actor,0) and actor.carrying==-1,"banked ID cannot respawn")
	actor.global_position = Arena.MOTE_POSITIONS[1]+Vector3.BACK
	_check(game._pickup(actor,1),"second pickup")
	actor.global_position = Vector3(1,-12,1)
	game.trial_world.release(actor)
	_check(actor.carrying==-1 and game.motes_state[1]==Route.RETURNING and not game.arena.motes[1].visible,"fall does not place glass below the arena")
	actor.global_position = Arena.MOTE_POSITIONS[1]+Vector3.BACK
	paused = true
	game._physics_process(Route.RETURN_TIME)
	paused = false
	game.whispers.step(game,Route.RETURN_TIME-0.1)
	_check(not game._pickup(actor,1) and game.motes_state[1]==Route.RETURNING,"recovery observes game time")
	game.whispers.step(game,0.2)
	_check(game._mote_position(1)==Arena.MOTE_POSITIONS[1] and game.arena.motes[1].visible,"recovery in the correct socket")
	_near(game.arena.motes[1].position.y,1.49,"restored height")
	_check(game._pickup(actor,1),"recovered object usable")
	actor.global_position = FLOOR
	game._drop_mote(actor)
	game.arena.place_mote(1,Vector3(40,0,9))
	game.whispers.step(game,0.1)
	game.whispers.step(game,Route.RETURN_TIME)
	_check(game._mote_position(1)==Arena.MOTE_POSITIONS[1] and game.director.motes_delivered==1,"lost object returns with the bank intact")


func _crowd() -> void:
	cases += 1
	for i in [1,2]:
		var actor: EyesSurvivor = game.actors[i]
		actor.global_position = Arena.MOTE_POSITIONS[i]+Vector3.BACK
		_check(game._pickup(actor,i),"parallel pickup")
		actor.global_position = FLOOR
		game._drop_mote(actor)
		_check(game.motes_state[i]==Route.AVAILABLE and game.arena.mote_heights[i]<0.4,"two accessible landings")
	_check(game._mote_position(1).distance_to(game._mote_position(2))>0.6,"two drops never overlap")
	for i in [1,2]:
		var actor: EyesSurvivor = game.actors[i]
		actor.global_position = game.whispers.approach[i]
		_check(game._pickup(actor,i),"unique dropped ID")
		actor.global_position = BASIN
		_check(game._deliver(actor),"complete remaining delivery")
	_check(game.director.seals.silent and game.motes_state==[2,2,2] and game.director.motes_delivered==3,"exactly three survive all faults")
	game.whispers.step(game,31.)
	_check(game.motes_state==[2,2,2],"no post-completion resurrection")


func _run() -> void:
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.qa_capture = "whispers-test"
	game.qa_done = true
	game.set_physics_process(false)
	game.start_match("squad","Keeper","standard",271126)
	for actor in game.actors:
		actor.set_physics_process(false)
	game.soundscape.set_enabled(false)
	await physics_frame
	await physics_frame
	game.director.step(8.0)
	game.squad_world.state.set_live(true)
	await _spatial()
	_bank()
	_crowd()
	game._return_to_menu()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Whisper route: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)
