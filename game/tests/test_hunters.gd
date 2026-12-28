extends "res://tests/test_inspection_hall.gd"
## Real bodies, wall rays, hearing, anti-spam and non-audio counters.
const Hunter = preload("res://scripts/hunter.gd")
const HERE := Vector3(-2,0,7.75)
var actor: EyesSurvivor
var hunter: Hunter


func _run() -> void:
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture"
	game.qa_done = true
	game.ui.settings.audio = false
	game.start_match("survivor","Keeper","standard",1,"carnival")
	game.set_physics_process(false)
	actor = game.player
	actor.set_physics_process(false)
	game.director.step(8.0)
	game._set_socket(2,true)
	await physics_frame
	await _timing()
	await _sight()
	await _sound()
	await _reflection()
	await _thread()
	await _inclines()
	await _guard()
	_shapes()
	await _selection()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Hunters: %d cases, %d assertions, %d failures" % [cases,assertions,failures])
	quit(1 if failures or cases != 9 else 0)


func _spawn(kind: String) -> void:
	for shadow in game.shadows:
		shadow.node.queue_free()
	game.shadows.clear()
	# Let previous blockers leave the physics space before the next cast.
	await physics_frame
	actor.health = 100.0
	actor.respawn_shield = 0.0
	actor.invulnerability = 0.0
	actor.noise = 0.0
	actor.crouching = false
	actor.rotation.y = 0.0
	_place(HERE+Vector3.BACK*6)
	game.summon_kind = Hunter.KINDS.find(kind)
	game.director.energy = 100.0
	game.director.cooldowns.summon = 0.0
	_check(game._summon(game.hall.to_global(HERE)),kind+" obeys summon input")
	if game.shadows.is_empty():
		quit(1)
		return
	hunter = game.shadows[0].node
	_place(HERE+Vector3.BACK*1.35)
	await physics_frame
	game._update_shadows(1.91)
	_check(hunter.warmup > 0 and hunter.arrival.visible and hunter.form.parts.visible_instance_count > 0,kind+" readable arrival")
	game._update_shadows(0.1)
	_check(hunter.state == "watch" and not hunter.arrival.visible and actor.health == 100,kind+" 2s grace")


func _timing() -> void:
	cases += 1
	var brake: Vector3 = game.hall.to_global(Vector3(0,0,7))
	var energy: float = game.director.energy
	_check(game.hall.occupies_floor(brake) and game._summon_status(brake,true) == "blocked","moving station blocks spawn preview")
	_check(not game._summon(brake) and game.director.energy == energy,"occupied brake cannot consume energy")
	await _spawn("Hollow")
	game._update_shadows(0.016)
	_check(hunter.state == "windup" and hunter.signal_ring.visible,"proximity starts a telegraph")
	game._update_hud()
	_check(game.ui.hunt_panel.visible and "HOLLOW" in game.ui.hunt_prompt.text,"silent hazard caption")
	game._update_shadows(0.93)
	_check(actor.health == 100,"no early damage")
	game._update_shadows(0.10)
	_check(actor.health == 77 and hunter.hits == 1 and hunter.state == "strike","one hit on expiry")
	actor.invulnerability = 0.0
	game._update_shadows(0.13)
	game._update_shadows(0.12)
	game._update_shadows(1.5)
	_check(actor.health == 77 and hunter.state == "recover","strike never repeats per frame")
	game._update_shadows(20.0)
	_check(game.shadows.is_empty(),"bounded lifetime")


func _sight() -> void:
	cases += 1
	await _spawn("Hollow")
	game._update_shadows(0.016)
	var wall: Node3D = game.arena.box(HERE+Vector3(0,1.3,0.64),Vector3(4,2.6,0.18),game.arena.mats.stone,true,game.hall)
	await physics_frame
	_check(not hunter._clear(actor) and hunter.caption(actor).is_empty(),"opaque wall suppresses location")
	game._update_shadows(1.1)
	_check(actor.health == 100,"no through-wall hit after acquiring")
	wall.queue_free()
	await _spawn("Hollow")
	_place(HERE+Vector3.BACK*3.1)
	game._update_shadows(0.02)
	_check(hunter.state == "stalk","open sight starts tracking")
	var sample := hunter.evidence
	wall = game.arena.box(HERE+Vector3(0,1.3,1.7),Vector3(6,2.6,0.2),game.arena.mats.stone,true,game.hall)
	await physics_frame
	_place(HERE+Vector3(1.4,0,4))
	game._update_shadows(0.21)
	_check(hunter.state == "search" and hunter.evidence == sample,"last known position stays frozen")
	game._update_shadows(4.0)
	_check(hunter.state == "ambush" and hunter.memory == 0.0,"memory expires in cover")
	wall.queue_free()
	await _spawn("Hollow")
	game._update_shadows(0.016)
	_place(HERE+Vector3.BACK*3.6)
	game._update_shadows(1.1)
	_check(actor.health == 100,"range rechecked on impact")


func _sound() -> void:
	cases += 1
	await _spawn("Listener")
	game._update_shadows(0.33)
	_check(hunter.state == "watch","quiet contact does not disclose location")
	actor.crouching = true
	game._report_step(actor,0.95)
	_check(hunter.hearing == 0,"crouching defeats hearing")
	actor.crouching = false
	actor.noise = 0.85
	game._report_step(actor,actor.noise)
	_check(hunter.state == "listen" and hunter.hearing > 0,"investigates sound")
	game._update_shadows(0.47)
	_check(hunter.state == "listen" and hunter.velocity.slide(Vector3.UP).is_zero_approx(),"listens before moving")
	game._update_shadows(0.25)
	_check(hunter.state == "windup" and "CROUCH" in hunter.caption(actor).text,"listener counter visible even when muted")
	actor.crouching = true
	game._update_shadows(1.1)
	_check(actor.health == 100,"last-moment crouch breaks contact")


func _reflection() -> void:
	cases += 1
	await _spawn("Reflection")
	_check(hunter.form.echo != null and game.actors.size() == 1,"borrowed costume is not an actor")
	game._update_shadows(0.12)
	_check(hunter.aimed and hunter.certainty > 0,"direct gaze exposes the mask")
	game._update_shadows(0.57)
	_check(hunter.state == "dissolve" and actor.health == 100,"gaze interrupts attack")
	await _spawn("Reflection")
	actor.rotation.y = PI
	game._update_shadows(0.12)
	game._update_shadows(1.05)
	_check(actor.health < 100 and actor.health > 80,"ignored mimic can strike once")


func _thread() -> void:
	cases += 1
	await _spawn("Seamstress")
	game._update_shadows(0.03)
	_check(hunter.snare != null and not hunter.snare.armed,"thread has a harmless preview")
	var start: Vector3 = hunter.snare.left
	var wall: Node3D = game.arena.box(HERE+Vector3(0,1.3,0.64),Vector3(6,2.6,0.18),game.arena.mats.stone,true,game.hall)
	await physics_frame
	_check(not hunter._clear(actor) and hunter.caption(actor).text.contains("CROUCH"),"visible filament warns independently of the hunter")
	actor.global_position = start+Vector3.DOWN*0.98+Vector3.RIGHT*0.65
	var cue := hunter.caption(actor)
	_check(cue.priority == 4 and "LEFT" in cue.text and not "SEAMSTRESS" in cue.text,"anchor direction never locates a hidden caster")
	game._update_hud()
	_check(game.ui.hunt_panel.visible and "[ E ]" in game.ui.hunt_prompt.text,"cut prompt remains with sound off")
	_check(cue.cut and "Cut the filament first" in game.ui.hint_label.text,"only the actual E action is offered")
	actor.guarding = true
	_check(not hunter.caption(actor).get("cut",false),"no cut while guarding")
	actor.guarding = false
	actor.global_position.z -= 1.14
	_check(hunter.caption(actor).is_empty() and not hunter.cut(actor),"no prompt or cut through a solid wall")
	actor.global_position.z += 1.14
	wall.queue_free()
	game._interact_player()
	_check(hunter.state == "recover" and hunter.snare == null,"cut disarms both anchors")
	game._update_hud()
	_check("filament" not in game.ui.hint_label.text,"interaction restored after confirmed cut")
	await _spawn("Seamstress")
	game._update_shadows(0.03)
	actor.crouching = true
	game._update_shadows(1.1)
	game._update_shadows(0.3)
	_check(hunter.state == "thread" and hunter.snare.armed and actor.health == 100,"crouch crosses an active line")
	actor.crouching = false
	game._update_shadows(0.02)
	_check(hunter.hits == 1 and hunter.snare == null and actor.health < 100,"contact discharges once")


func _inclines() -> void:
	cases += 1
	const Plan = preload("res://scripts/realm_plan.gd")
	for side in [-1,1]:
		await _spawn("Seamstress")
		var centre := Plan.landing("carnival",side)
		centre.y *= 0.5
		centre.z = -(Plan.RUN+Plan.LANDING)*0.5
		_place(centre)
		hunter.global_position = actor.global_position+Vector3.RIGHT*1.35+Vector3.UP*0.03
		hunter._prepare(actor)
		for step in 6:
			game._update_shadows(1.0/60)
		var normal := hunter.get_floor_normal()
		_check(hunter.is_on_floor() and absf(normal.z) > 0.4,"real gallery incline")
		_check(hunter.signal_ring.global_basis.y.dot(normal) > 0.999 and hunter.anchor.global_basis.y.normalized().dot(normal) > 0.999,"pulse and edge follow ramp")
		var wire := hunter.snare
		_check(wire != null and absf(wire.left.y-wire.right.y) > 1.6,"pins at different elevations")
		if wire == null:
			continue
		_check(absf(normal.dot(wire.right-wire.left)) < 0.01,"both anchors keep the same height over the incline")
		wire.arm()
		_check(wire.touches(actor),"upright survivor crosses thread")
		actor.crouching = true
		_check(not wire.touches(actor),"crouching under thread on the ramp")
		actor.global_position = wire.right+Vector3.DOWN*0.94
		_check(hunter.cut(actor) and hunter.snare == null,"cut at a sloping endpoint")


func _guard() -> void:
	cases += 1
	await _spawn("Usher")
	var at := hunter.global_position
	game._update_shadows(0.25)
	_check(hunter.state == "watch" and "STAND STILL" in hunter.caption(actor).text,"guard declares silence")
	_check(hunter.signal_ring.visible and hunter.signal_ring.material_override == game.arena.mats.bone,"visible quiet boundary before provoking guard")
	actor.noise = 0.61
	game._update_shadows(0.24)
	_check(hunter.state == "windup" and hunter.signal_ring.material_override == game.arena.mats.amber,"footsteps break silence")
	actor.noise = 0.0
	game._update_shadows(1.2)
	_check(actor.health == 100 and hunter.global_position.slide(Vector3.UP).is_equal_approx(at.slide(Vector3.UP)),"guard holds position and respects silence")


func _selection() -> void:
	cases += 1
	game.start_match("eye","Keeper","story",1,"first")
	var event := InputEventKey.new()
	event.physical_keycode = KEY_R
	event.pressed = true
	for i in Hunter.KINDS.size():
		var energy: float = game.director.energy
		game._unhandled_input(event)
		game._update_hud()
		_check(game.summon_kind == (i+1)%Hunter.KINDS.size(),"Eye cycles to next species")
		_check(game.director.energy == energy and game.shadows.is_empty(),"selection is free")
		_check(Hunter.KINDS[game.summon_kind].to_upper() in game.ui.command_rows.summon.title.text,"command row names current species")
	_check(not game.ui.hunt_panel.visible,"no survivor caption in Eye mode")
	var bot: EyesSurvivor = game.bots[0].actor
	bot.set_physics_process(false)
	bot.global_position = Vector3(0,0.06,5)
	var guard := Hunter.new()
	game.add_child(guard)
	guard.setup(game,Vector3(0,0,3),"Usher")
	guard.locked = bot
	guard._enter("windup",1.02)
	guard.left = 0.87
	bot.rotation.y = 0
	guard._warn_bot()
	_check(bot.hush_left == 0,"bots cannot anticipate telegraphs")
	guard.left = 0.54
	bot.rotation.y = PI
	guard._warn_bot()
	_check(bot.hush_left == 0,"bots cannot read cues behind their backs")
	bot.rotation.y = 0
	guard._warn_bot()
	_check(bot.hush_left > guard.left,"forward tell leaves time to duck")
	guard.queue_free()

func _shapes() -> void:
	cases += 1
	for kind in Hunter.KINDS:
		var form := Hunter.Form.new()
		game.add_child(form)
		form.build(game.arena,kind)
		var dressed: bool = kind in ["Hollow","Seamstress","Usher"]
		_check((form.suit != null) == dressed,kind+" uses the correct pose rig")
		if dressed:
			_check(form.suit.garment.skin.get_bind_count() == 9 and form.suit.garment.mesh.get_surface_count() == 1,kind+" continuous garment")
		for state in ["stalk","windup","strike"]:
			var valid := true
			for i in 12:
				form.pose(1./30.,2.6 if state == "stalk" else 0.,state,i/11.,false)
				valid = valid and form.used <= form.parts.instance_count
				if dressed:
					for bone in 9:
						var transform := form.suit.get_bone_pose(bone)
						valid = valid and transform.is_finite() and transform.basis.determinant() > 0.04
					for shoulder in [0,4]:
						valid = valid and is_equal_approx(form.suit.get_bone_pose_scale(shoulder).y,0.48)
						valid = valid and is_equal_approx(form.suit.get_bone_pose_scale(shoulder+1).y,0.43)
			_check(valid,kind+" keeps bounded instances and limb lengths during "+state)
		form.queue_free()
