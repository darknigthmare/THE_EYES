extends SceneTree
## The power budget, geometry, tells and local presentation share one clock.

const Lobby = preload("res://scripts/observance_rules.gd")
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


func _authority() -> void:
	var rules := Lobby.preset("classic",233)
	var d := TrialDirector.new()
	_check(d.configure_lobby(rules),"configure")
	_check(not d.try_use("witness") and not d.try_use("blackout"),"grace")
	d.step(34)
	_check(d.terror==0.0,"no resting escalation")
	d.notice(1,0.2,false)
	d.notice(1,0.2,false)
	_check(d.terror==4.0,"one contact")
	d.notice(1,0.2,true)
	_check(is_equal_approx(d.terror,4.32),"contesting")
	d.step(14.1)
	d.notice(1,0.1,false)
	_check(is_equal_approx(d.terror,8.32),"lost and reacquired")
	for key in ["witness","blackout"]:
		_check(not d.try_use(key,false) and d.energy==100.0,"visibility "+key)
	d.energy = 17.99
	_check(not d.try_use("witness"),"funds")
	d.energy = 100
	_check(d.try_use("witness") and d.energy==82 and d.cooldowns.witness==17,"place the figure")
	_check(not d.switch_socket(1) and not d.try_use("blackout") and not d.try_use("trap"),"shared recovery")
	d.step(0.65)
	_check(d.try_use("blackout") and d.cooldowns.blackout==24 and not d.try_use("witness"),"release one command")
	var before := d.energy
	d._change_phase("escape")
	_check(d.rage and d.energy==before+20.0,"single rage refill")
	d._change_phase("escape")
	_check(d.energy==before+20.0,"duplicate transition ignored")
	d.step(1)
	_check(is_equal_approx(d.energy,before+25.0),"rage regeneration")
	d.step(20)
	_check(d.energy==100,"rage cap")
	d.configure_lobby(Lobby.preset("training",44))
	d.step(6)
	_check(not d.rage and d.command_left==0 and not d.can_use("blackout") and not d.can_use("witness"),"training has no borrowed powers")


func _look(at: Vector3) -> void:
	var ray: Vector3 = at-game.socket_points[game.director.eye_socket]
	game.eye_yaw = atan2(-ray.x,-ray.z)
	game.eye_pitch = clampf(atan2(ray.y,Vector2(ray.x,ray.z).length()),-1.4,0.35)
	game._update_eye_rotation()


func _find_floor() -> Vector3:
	for x in [-2,2,-3,3,-4,4]:
		for z in [15,16,14,13,12]:
			_look(Vector3(x,0,z))
			var hit: Dictionary = game._aimed_floor()
			if not hit.is_empty() and game.powers.status("witness",hit.position)=="ready":
				return hit.position
	return Vector3.INF


func _run() -> void:
	_authority()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.set_physics_process(false)
	var rules := Lobby.preset("custom",286)
	rules.eye = "human"
	rules.count = 6
	rules.contract = "first"
	rules.recovery = "final"
	_check(game.start_observance(rules,"Veil",false)=="","seat the Eye")
	game.director.step(25.01)
	game._set_socket(2,true)
	await physics_frame
	var powers = game.powers
	var at := _find_floor()
	_check(at.is_finite(),"real command target")
	if not at.is_finite():
		quit(1)
		return
	game._update_hud()
	_check(game.ui.command_rows.witness.target.text=="AIM OK" and game.ui.command_rows.blackout.target.text=="AIM OK","preview")
	_check(not powers.issue("witness",Vector3.INF) and not powers.issue("blackout",at-Vector3.UP*3.0),"floor only")
	game.socket_warning_left = 0.3
	_check(not powers.issue("blackout",at),"eyelid remains closed")
	game.socket_warning_left = 0
	var cover = game.arena.box(at+Vector3.UP*0.92,Vector3(1,1.84,0.81),game.arena.mats.iron,true)
	await physics_frame
	_check(not powers.issue("witness",at) and game.director.energy==100,"solid blocks without cost")
	cover.queue_free()
	await physics_frame
	await physics_frame
	var press := InputEventAction.new()
	press.action = "witness"
	press.pressed = true
	game._unhandled_input(press)
	_check(powers.witness!=null and game.director.energy==82 and game.actors.size()==6,"physical witness key")
	if powers.witness!=null:
		var puppet = powers.witness.puppet
		_check(puppet.costume.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"shadowless")
		_check(powers.witness.find_children("*","CollisionObject3D",true,false).is_empty(),"no hit or block")
		powers.step(0.65)
		var observer: EyesSurvivor = game.bots[0].actor
		observer.global_position = at+Vector3.BACK*2
		observer.rotation.y = 0
		observer.respawn_shield = 0
		_check(powers.distracted(observer,1.2) and not powers.distracted(observer,0.1),"bounded hesitation")
	_check(not powers.issue("blackout",at),"cannot send simultaneous commands")
	game.director.step(0.66)
	_check(powers.issue("blackout",at),"area confirmed")
	var fixture: OmniLight3D = game.picture.fixtures[2]
	var before := fixture.light_energy
	powers.step(2.39)
	_check(fixture.light_energy==before and powers.dark_left==0.0 and powers.spare.visible,"2.4s tell with emergency light")
	powers.step(1.0)
	_check(fixture.light_energy<before*0.35 and fixture.light_energy>0.0 and powers.dark_left>5.9,"interruption, no full darkness")
	var remaining: float = powers.dark_left
	paused = true
	powers.step(1.)
	_check(powers.dark_left==remaining,"simulation frozen")
	paused = false
	game._update_hud()
	_check(game.ui.sector_label.visible and game.ui.sector_label.text.contains("SECTOR"),"Eye sees sector state")
	powers.step(7.5)
	_check(not powers.spare.visible and not powers.rim.visible and fixture.light_energy==before,"fixture restored")
	_check(powers.witness==null and powers.attention.is_empty(),"illusion removed")
	game._return_to_menu()
	await process_frame
	_check(not is_instance_valid(powers),"no stale nodes")
	game.start_match("survivor","Tinker","standard",271126)
	game.director.step(8.1)
	game._set_socket(2,true)
	await physics_frame
	at = _find_floor()
	powers = game.powers
	game.player.set_physics_process(false)
	game.player.global_position = at+Vector3.BACK*2.7
	game.player.head.rotation.x = -0.13
	game.player.respawn_shield = 0
	_check(powers.issue("blackout",at) and powers.issue("witness",at),"same authority for automated Eye")
	_check(powers.view(game.player,false).notice.contains("LEAVE"),"counter text")
	powers.step(3.55)
	var dark: float = powers.view(game.player,false).fade
	_check(dark>0.92,"local outage")
	game.kit.toggle_lamp()
	powers.step(0.62)
	_check(powers.view(game.player,false).fade<dark*0.32,"inspection beam cuts the veil")
	_check(powers.witness.exposed>=0.99 and powers.witness.life<6.0,"lamp exposes ash double")
	powers.step(1.05)
	_check(powers.witness==null and game.player.health==100,"dissipated without damage")
	game._return_to_menu()
	_check(fixture.light_energy==before,"shutdown during outage restores lamps")
	rules.count = 1
	rules.eye = "ai"
	rules.recovery = "punishment"
	_check(game.start_observance(rules,"Tinker",false)=="","automated Eye")
	game.director.step(25.1)
	game._set_socket(2,true)
	game.player.respawn_shield = 0.0
	game.player.global_position = Vector3(-3,0,13)
	_look(game.player.target_point())
	game.elapsed = 45
	_check(not game.powers.consider(game.player),"no pressure without evidence")
	game.director.notice(game.player.get_instance_id(),0.05,false)
	game.socket_warning_left = 0.35
	_check(not game.powers.consider(game.player),"honour closed eyelid")
	game.socket_warning_left = 0
	_check(game.powers.consider(game.player) and game.powers.witness!=null,"AI uses a real target")
	_check(not game.powers.consider(game.player) and game.director.energy==82.0,"no stacking")
	game.director.step(39.0)
	game.elapsed += 39.0
	game.powers.step(39.0)
	_check(game.powers.consider(game.player) and game.powers.warned>2.3,"AI must forecast an outage")
	game.start_match("practice","Tinker","standard",271126,"first","relay")
	_check(game.powers==null,"no intervention in the workshop")
	game._return_to_menu()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Eye powers: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 or checks<40 else 0)
