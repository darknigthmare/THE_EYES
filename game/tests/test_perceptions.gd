extends SceneTree

var checks := 0
var failures := 0
var game


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.ui.settings.reduced_motion = false
	game.set_physics_process(false)
	var old
	for room in ["first","carnival","archive","dollhouse","void"]:
		game.start_match("survivor","Veil","standard",271126,room)
		game.player.set_physics_process(false)
		await physics_frame
		_check(not is_instance_valid(old),"no cross-room prop")
		var staging = game.perceptions
		old = staging
		var rng_state: int = game.director.rng.state
		var energy: float = game.director.energy
		staging.next = 0.0
		staging.step(0.5)
		_check(not staging.visible,"grace prevents manifestations")
		game.director.step(8.1)
		game.player.respawn_shield = 0.0
		game.soundscape.observe_player(0.1,game.player,true,true)
		var stress: float = game.soundscape.local_pressure()
		_check(stress>0 and not game.soundscape.available_for_illusion(),"personal perception after direct exposure")
		game.soundscape.observe_player(3.0,game.player,false,true)
		game.soundscape._duck_left = 0
		_check(game.soundscape.available_for_illusion(),"welcome after quiet interval")
		var actor: EyesSurvivor = game.player
		_check(not staging._behind(actor.global_position+Vector3.FORWARD*5.0),"camera excludes visible spawn")
		for i in 12:
			staging.next = 0.0
			staging.step(0.01)
			if staging.visible:
				break
		_check(staging.visible and staging._behind(staging.global_position),"real fit and frustum check "+room)
		if not staging.visible:
			continue
		_check(not game.soundscape.available_for_illusion(),"ambient layer reserved")
		_check(staging.find_children("*","CollisionObject3D",true,false).is_empty(),"cosmetic only")
		var faces: int = {"first":1,"carnival":3,"archive":1,"dollhouse":2,"void":1}[room]
		_check(staging.prop.forms.size()==faces,"distinct casts "+room)
		for mesh: MeshInstance3D in staging.find_children("*","MeshInstance3D",true,false):
			_check(mesh.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"shadowless")
		var prior: Vector3 = staging.prop.forms[0].rotation
		var to: Vector3 = staging.global_position-actor.global_position
		var yaw := atan2(-to.x,-to.z)
		actor.rotation.y = yaw
		staging.step(1.)
		_check(staging.attention>0.0 and not staging.changed,"seen but no mutation")
		actor.rotation.y = yaw+PI
		paused = true
		staging.step(5.2)
		paused = false
		_check(not staging.changed,"paused episode")
		staging.step(0.23)
		_check(staging.changed and staging.revisions==1 and prior.distance_to(staging.prop.forms[0].rotation)>0.92,"turn with back facing")
		actor.rotation.y = yaw
		staging.step(1.0)
		actor.rotation.y = yaw+PI
		staging.step(0.4)
		_check(staging.revisions==1,"one change per episode")
		_check(game.director.rng.state==rng_state and game.director.energy==energy and game.player.health==100 and game.noise_memory==0,"no authority or perception leaks")
		game.player_seen = true
		staging.step(0.1)
		_check(not staging.visible,"immediate release for danger")
		game.player_seen = false
		game.arena.reduced_motion = true
		staging.next = 0.0
		staging.step(100.0)
		_check(not staging.visible,"motion preference")
		game.arena.reduced_motion = false
		game._return_to_menu()
		await process_frame
	game.start_match("eye","Runner","standard",271126)
	_check(game.perceptions==null,"no phantom clues from the seated Eye")
	game.start_match("practice","Runner","standard",271126,"first","echoes")
	_check(game.perceptions==null,"no distractors in drills")
	game._return_to_menu()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Perceptions: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 or checks<90 else 0)
