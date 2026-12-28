extends SceneTree
## Every hazard is bought through the same gaze check and spends at most
## once per occupant, including when a single frame spans the full sweep.

const Lobby = preload("res://scripts/observance_rules.gd")
const Hazards = preload("res://scripts/hazard_array.gd")
const I := 2
var checks := 0
var failures := 0
var game
var actor: EyesSurvivor
var bank: Hazards
var plate := EyesArena.TRAP_POSITIONS[I]


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _aim(index: int) -> void:
	game._set_socket(2,true)
	var ray: Vector3 = game.trap_points[index]-game.socket_points[2]
	game.eye_yaw = atan2(-ray.x,-ray.z)
	game.eye_pitch = atan2(ray.y,Vector2(ray.x,ray.z).length())
	game._update_eye_rotation()


func _arm(key: String) -> bool:
	actor.health = 100
	actor.respawn_shield = 0.0
	actor.invulnerability = 0.0
	actor.crouching = false
	actor.clear_effects()
	actor.global_position = plate+Vector3.RIGHT*0.095
	game.director.step(10.0)
	game._update_traps(4.0)
	_aim(I)
	if not bank.select(I,key) or not game._activate_trap(I):
		_check(false,"arm "+key)
		return false
	return true


func _strike(key: String) -> void:
	if not _arm(key):
		return
	_check(game.traps[I].state=="warning" and game.traps[I].left==EyesArena.TRAP_WARNING,"full tell "+key)
	_check(not bank.select(I,"needles") and not game._activate_trap(I),"locked purchase "+key)
	game._update_traps(1.47)
	game._update_hud()
	_check(actor.health==100 and game.ui.trap_alert_panel.visible and not game.arena.trap_spikes[I].visible,"last warning "+key)
	if key!="needles":
		_check(game.ui.trap_alert_label.text.contains(Hazards.ESCAPE[key].to_upper()),"visible counter "+key)
		_check(bank.rigs[I].find_children("*","CollisionObject3D",true,false).is_empty(),"no blocking props "+key)
	game._update_traps(0.03)
	_check(game.traps[I].state=="active" and game.arena.trap_spikes[I].visible==(key=="needles"),"live shape "+key)
	game._update_traps(0.98)
	if Hazards.DAMAGE.has(key):
		_check(is_equal_approx(actor.health,100.0-Hazards.DAMAGE[key]),"hit "+key)
	elif key=="rewind":
		_check(is_equal_approx(game.director.relay_progress,1./3.) and actor.health==100,"bank protected")
	elif key=="thread":
		_check(actor.thread_left==2.0 and actor.health==100,"time debt")
	elif key=="siphon":
		_check(actor.siphon_left==3.0 and actor.health==100,"light debt")
		game.kit.toggle_lamp()
		game.kit.step(0.1)
		_check(actor.siphon_left==0.0,"lamp counter")
		game.kit.toggle_lamp()
	actor.invulnerability = 0.0
	var health := actor.health
	game._update_traps(0.24)
	_check(actor.health==health and game.traps[I].hit.size()<=1,"one spend "+key)
	_check(game.traps[I].state=="cooling" and not bank.rigs.has(I),"retract "+key)
	game._update_traps(3.1)
	_check(game.traps[I].state=="idle" and not game.arena.trap_ticks[I].visible,"reset "+key)


func _counters() -> void:
	for key in Hazards.ORDER:
		_check(not bank.strikes(key,Vector3.RIGHT*1.86,actor,0,1),"outer edge "+key)
		_check(not bank.strikes(key,Vector3.UP*2.7,actor,0,1),"other floor "+key)
	_check(not bank.strikes("cinder",Vector3.RIGHT*0.49,actor,0,1),"off-axis escape")
	_check(not bank.strikes("press",Vector3.FORWARD*1.25,actor,0,1),"outside jaws")
	_check(not bank.strikes("chain",Hazards.Rig.SHELTER,actor,0,1),"anchor refuge")
	_check(not bank.strikes("floor",Vector3.UP*0.41,actor,0,1),"jumping")
	for angle in 12:
		var offset := Vector3.RIGHT.rotated(Vector3.UP,TAU*angle/12.0)*1.6
		_check(bank.strikes("arm",offset,actor,0,1),"continuous sweep %d"%angle)
	actor.crouching = true
	_check(not bank.strikes("arm",Vector3.ZERO,actor,0,1) and not bank.strikes("thread",Vector3.ZERO,actor,0,1),"duck under cast")
	actor.crouching = false
	if _arm("burst"):
		Input.action_press("shield")
		game.kit.step(0.1)
		game.gloves.step(actor,0.2,false,false,false)
		_check(actor.guarding and game.gloves.display_pose=="shield","covering ears")
		game._update_traps(1.51)
		game._update_traps(1.22)
		_check(actor.health==100,"shield in action")
		Input.action_release("shield")
		game.kit.step(0.1)
		_check(not actor.guarding,"shield released")
	if _arm("floor"):
		_check(not bank.probe(plate+Vector3.BACK*2.),"off-plate probe")
		game.kit.thrower.probe = true
		game.kit.thrower._land(plate)
		_check(bank.last_counter=="probe" and game.traps[I].state=="cooling","probe contact")
	for key in ["thread","chain","rewind"]:
		if key=="rewind":
			game.director.charge_relay(0.9,true)
		if _arm(key):
			actor.global_position = plate+Vector3.BACK*3.1
			_check(not bank.disrupt(actor),"tool out of reach "+key)
			actor.global_position = plate+Vector3.BACK*1.4
			game.kit.utility = "cutter"
			game.kit.recharge = 0.0
			_check(game.kit._utility() and bank.last_counter=="cut" and game.traps[I].state=="cooling","cut "+key)
	if _arm("rewind"):
		var before: float = game.director.relay_progress
		_check(game.director.fit_brace(),"fit brace during warning")
		game._update_traps(1.51)
		game._update_traps(1.33)
		_check(game.director.relay_progress==before,"no regression during brace")
	_check(not bank.allowed(4,"rewind") and not bank.allowed(-1,"thread") and not bank.select(0,"unknown"),"legal domains")


func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.set_physics_process(false)
	var rules := Lobby.preset("custom",661)
	rules.contract = "first"
	rules.count = 1
	rules.recovery = "punishment"
	_check(game.start_observance(rules,"Tinker",false)=="","open plate range")
	actor = game.player
	actor.set_physics_process(false)
	bank = game.hazards
	await physics_frame
	_aim(I)
	game.director.step(25.1)
	_check(bank.types.size()==8 and "probe" in game.kit.available,"live selection")
	_check(bank.select(I,"rewind") and not game._activate_trap(I) and game.director.energy==100,"no dormant clutch spend")
	for key in Hazards.ORDER:
		if key=="rewind":
			game.director.charge_relay(6.7,true)
		_strike(key)
	_counters()
	game._return_to_menu()
	await process_frame
	_check(not is_instance_valid(bank),"released array")
	rules.eye = "human"
	rules.count = 5
	rules.recovery = "final"
	_check(game.start_observance(rules,"Tinker",false)=="","seated range")
	await physics_frame
	game.director.step(25.1)
	_aim(I)
	var index: int = game._aimed_trap()
	_check(index==I,"visible plate")
	var prior: String = game.hazards.types[I]
	var event := InputEventAction.new()
	event.action = "mechanism"
	event.pressed = true
	game._unhandled_input(event)
	_check(game.hazards.types[I]!=prior and game.director.energy==100,"cycle before cost")
	_check(game.hazards.select(I,"arm") and game._activate_trap(I),"paid arm")
	actor = game.bots[0].actor
	actor.global_position = plate
	actor.respawn_shield = 0.0
	game._set_socket(0,true)
	game._update_traps(1.5)
	game._update_traps(1.23)
	_check(game.ledger.sockets.has(2) and not game.ledger.sockets.has(0),"socket credited at purchase")
	game._return_to_menu()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Hazard array: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 or checks<155 else 0)
