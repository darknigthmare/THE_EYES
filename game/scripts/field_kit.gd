extends Node3D
## One utility slot, a rechargeable inspection light and limited dressings.
## All positions are in the live arena. Nothing here changes a trial's answer.

const Throw = preload("res://scripts/signal_throw.gd")
const SUPPLY_RANGE := 2.85
const DRESS_SECONDS := 3.0
const LIGHT_TIME := 35.0
const LIGHT_CONE := 33.
const SOLO_CONE := 46.
const REFILL_PER_SECOND := 4.
const PINGS := ["Danger","Need help","Objective","Follow","Wait","Item","Ready"]
const TOOLS := {
	"pebble":"Signal pebble","probe":"Probe weight","brace":"Mechanical brace",
	"cutter":"Thread cutter","mask":"Porcelain mask","vessel":"Time vessel"
}
const DIRECTIONS := {
	"pebble":"Hold T to aim. Release to draw attention.",
	"probe":"Hold T to aim at a tile. Release to test it.",
	"brace":"T at the Relay preserves work for 8s.",
	"cutter":"T beside a thread anchor cuts from 3m.",
	"mask":"T hides you from Reflections for 6s.",
	"vessel":"T adds 4s in a live time field. One charge."
}
var game
var actor: EyesSurvivor
var rack: Node3D
var guest := false
var feedback := ""
var thrower := Throw.new()
var beam := SpotLight3D.new()
var brace: Node3D
var tell: Label3D
var ping: Label3D
var utility := "pebble"
var available: Array[String] = []
var battery := LIGHT_TIME
var dressing := 0.0
var bandages := 0
var start := Vector3.ZERO
var start_health := 0.0
var recharge := 0.0
var extra_charge := 1
var ping_index := 0
var ping_left := 0.0
var next_ping := 0.0
var disruption := 0.0
var last_ping := Vector3.ZERO
var brass: Material


func configure(controller, carrier: EyesSurvivor = null) -> void:
	game = controller
	actor = game.player if carrier==null else carrier
	guest = actor!=game.player
	var arena: EyesArena = game.arena
	var lobby: Dictionary = game.session_rules
	var endless: bool = lobby.get("kind")=="endless"
	# Earn a new field dressing at each bank, with space for two.
	bandages = mini(2,int(lobby.stage)-1) if endless else 0
	available.assign(["pebble","cutter","mask"])
	if game.director.trial_for_slot("relay")=="relay":
		available.append("brace")
	if game.director.extended or "illusions" in game.director.trial_set.slot_trials.values():
		available.append("probe")
	if "time" in game.director.trial_set.slot_trials.values():
		available.append("vessel")
	add_child(thrower)
	thrower.configure(game,actor)
	attach_lamp(actor,beam,not guest)
	if game.director.trial_for_slot("silent")=="light" and game.actors.size()==1:
		beam.spot_angle = SOLO_CONE
	if guest:
		# One physical supply station and one braced wheel per chamber.
		rack = game.kit.rack
		brace = game.kit.brace
		return
	rack = Node3D.new()
	add_child(rack)
	rack.global_position = (game.hall.to_global(TrialSet.Annex.SPAWN) if game.hall!=null else EyesArena.SPAWN)+Vector3(-1.97,0,1.55)
	rack.rotation.y = 2.18
	brass = arena.mats.brass
	arena.box(Vector3(0,0.44,0),Vector3(0.82,0.88,0.49),arena.mats.dark,false,rack)
	arena.box(Vector3(0,0.855,0),Vector3(0.86,0.06,0.53),brass,false,rack)
	for h in [0.26,0.62]:
		arena.box(Vector3(0,h,0.254),Vector3(0.7,0.28,0.026),arena.mats.iron,false,rack)
		arena.box(Vector3(0,h+0.03,0.278),Vector3(0.19,0.028,0.041),brass,false,rack)
	for i in available.size():
		var at := Vector3(-0.31+float(i)*0.63/(available.size()-1),0.954,0)
		arena.cylinder(at,0.055,0.14,brass if i else arena.mats.cyan,rack)
		arena.cylinder(at+Vector3.UP*0.076,0.049,0.012,arena.mats.iron,rack)
	var plate := arena.inscription("FIELD KIT   /   J",Vector3(0,1.31,0),Color("c5dbc7"),16,rack)
	plate.pixel_size = 0.005
	plate.visibility_range_end = 8.0
	ping = arena.inscription("",Vector3.ZERO,Color("d8c998"),18,self)
	ping.no_depth_test = false
	ping.fixed_size = true
	ping.pixel_size = 0.00175
	ping.hide()
	if available.has("brace"):
		brace = Node3D.new()
		add_child(brace)
		brace.position = EyesArena.STATIONS.relay+Vector3(0.7,1.1,0.58)
		for y in [-0.28,0.28]:
			arena.box(Vector3(0,y,0),Vector3(0.4,0.08,0.16),brass,false,brace)
		arena.cylinder(Vector3.ZERO,0.061,0.61,arena.mats.iron,brace)
		tell = arena.inscription("BRACED",Vector3.UP*0.58,Color("dbca91"),19,brace)
		brace.hide()


static func attach_lamp(user: EyesSurvivor, light: SpotLight3D, shadows: bool) -> void:
	user.lamp = light
	user.camera.add_child(light)
	light.position = Vector3(0.14,-0.12,0)
	light.light_color = Color("e6dcb6")
	light.light_energy = 3.1
	light.spot_angle = LIGHT_CONE
	light.spot_range = 12.0
	light.spot_angle_attenuation = 2.4
	light.shadow_enabled = shadows
	light.hide()


func shutdown() -> void:
	actor.lamp = null
	beam.hide()
	beam.queue_free()
	actor.mask_left = 0.0
	hide()
	queue_free()


func _sound(event: String, pitch: float, volume: float) -> void:
	if guest:
		game.soundscape.play_at(event,actor.target_point(),pitch,volume)
	else:
		game.soundscape.play(event,pitch,volume)


func _hint(text: String, seconds: float) -> void:
	feedback = text
	if not guest:
		game.ui.toast(text,seconds)


func at_rack() -> bool:
	return actor.global_position.distance_to(rack.global_position)<=SUPPLY_RANGE and game.has_sight(actor.target_point(),rack.global_position+Vector3.UP)


func change_tool() -> bool:
	if not at_rack() or thrower.flying or dressing>0.0:
		_hint("Return to the brass field kit at the entrance.",2.2)
		return false
	thrower.cancel_aim()
	utility = available[(available.find(utility)+1)%available.size()]
	battery = LIGHT_TIME
	_hint(TOOLS[utility]+"   /   "+DIRECTIONS[utility],4.0)
	_sound("ratchet",0.82,-15)
	return true


func toggle_lamp() -> void:
	if not beam.visible and battery<=0.0:
		var refuges: bool = game.director.trial_for_slot("silent")=="light"
		_hint("Lamp empty. Use a lit refuge or the entrance kit." if refuges else "Lamp empty. Return to the entrance field kit.",2.2)
		return
	beam.visible = not beam.visible
	_sound("shutter",1.04 if beam.visible else 0.84,-13)


func _utility() -> bool:
	if actor.guarding or dressing>0.0 or actor.carrying>=0 or game.trial_world.has_cargo(actor):
		_hint("Free your hands first. G returns a carried item.",2.2)
		return false
	if utility in ["pebble","probe"]:
		return thrower.aim(utility=="probe")
	if recharge>0.0:
		return false
	match utility:
		"brace":
			var point: Vector3 = EyesArena.STATIONS.relay
			if brace==null or actor.global_position.distance_to(point)>3.2 or not game.has_sight(actor.target_point(),point+Vector3.UP*1.65) or not game.director.fit_brace():
				_hint("Brace the Relay where unfinished work would decay.",2.2)
				return false
			brace.show()
			recharge = 29.0
			_sound("clamp",0.89,-9)
		"cutter":
			var cut: bool = game.hazards.disrupt(actor)
			for shadow in game.shadows:
				if cut:
					break
				if shadow.node.cut(actor,3.0):
					cut = true
					break
			if not cut:
				_hint("Approach a visible filament anchor within 3m.",2.2)
				return false
			recharge = 5.0
		"mask":
			actor.mask_left = 6.0
			recharge = 26.0
			_sound("porcelain",0.86,-14)
		"vessel":
			if game.inspection==null or game.inspection.operator!=actor or game.inspection.travelling or extra_charge<=0 or not game.hall.rules.feed_vessel():
				_hint("The vessel needs a running time field and an unused charge.",2.6)
				return false
			extra_charge -= 1
			_sound("escapement",0.91,-11)
			_hint("Vessel coupled. Four seconds restored.",2.2)
	if not guest:
		game.gloves.action_left = 0.46
	return true


func _start_dressing() -> bool:
	if bandages<=0 or actor.health>=100.0 or actor.invulnerability>0.0:
		_hint("Earn dressings at seals. Use one while injured and safe.",2.2)
		return false
	if actor.carrying>=0 or game.trial_world.has_cargo(actor):
		_hint("Put down the cargo before dressing a wound.",2.0)
		return false
	if thrower.aiming or dressing>0.0:
		return false
	start = actor.global_position
	start_health = actor.health
	dressing = DRESS_SECONDS
	_sound("gauze",0.86,-13)
	return true


func mark_world() -> bool:
	if next_ping>0.0 or actor.eliminated or game.get_tree().paused:
		return false
	var kind: String = "Need help" if actor.downed else PINGS[ping_index]
	var point := actor.target_point()
	if kind not in ["Need help","Follow","Wait","Ready"]:
		var to := point-actor.camera.global_basis.z*19.0
		var query := PhysicsRayQueryParameters3D.create(point,to,1)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		point = point.lerp(to,0.28) if hit.is_empty() else hit.position+hit.normal*0.1
	last_ping = point
	ping.global_position = point+Vector3.UP*0.28
	ping.text = actor.display_name+"   /   "+kind.to_upper()
	ping.show()
	ping_left = 4.0
	next_ping = 6.0
	if not game.controls.options.mute_signals:
		game.soundscape.play_at("echo",point,1.3,-16)
	_hint("SIGNAL   /   "+kind,2.1)
	if game.squad_world!=null and not actor.downed:
		if kind == "Follow":
			game.squad_world.set_order("follow")
		elif kind == "Wait":
			game.squad_world.set_order("hold")
		elif kind == "Objective":
			game.squad_world.set_order("work")
	return true


func input(event: InputEvent) -> bool:
	if actor.eliminated or not actor.active or game.echo_open or game.punishment or game.get_tree().paused or not game.director.phase in ["preparation","hunt","escape"]:
		return false
	if event.is_action_pressed("ping"):
		mark_world()
		return true
	if actor.downed:
		return false
	if event.is_action_pressed("next_ping"):
		ping_index = (ping_index+1)%PINGS.size()
		_hint("P   /   "+PINGS[ping_index],1.6)
	elif event.is_action_pressed("take_tool"):
		change_tool()
	elif event.is_action_pressed("lamp"):
		toggle_lamp()
	elif event.is_action_pressed("tool") and game.director.is_live():
		_utility()
	elif event.is_action_released("tool") and thrower.aiming:
		if actor.carrying>=0 or game.trial_world.has_cargo(actor) or not game.director.is_live():
			thrower.cancel_aim()
		elif thrower.release():
			game.gloves.action_left = 0.41
	elif event.is_action_pressed("dress") and game.director.is_live():
		_start_dressing()
	else:
		return false
	return true


func cancel() -> void:
	thrower.cancel_aim()
	dressing = 0.0
	actor.guarding = false


func bank() -> void:
	bandages = mini(2,bandages+1)
	if disruption>0.0 and game.squad_world!=null:
		game.ledger.distracted = true


func step(delta: float) -> void:
	if not guest:
		actor.guarding = actor.held("shield") and not actor.aiding and game.director.is_live() and actor.carrying<0 and not game.trial_world.has_cargo(actor)
	if actor.guarding:
		thrower.cancel_aim()
		dressing = 0.0
	next_ping = maxf(0.0,next_ping-delta)
	ping_left = maxf(0.0,ping_left-delta)
	if not guest:
		ping.visible = ping_left>0.0
	recharge = maxf(0.0,recharge-delta)
	disruption = maxf(0.0,disruption-delta)
	if not guest and brace!=null:
		brace.visible = game.director.brace_left>0.0
		if brace.visible:
			tell.text = "BRACED  /  %ds" % ceili(game.director.brace_left)
	if (game.echo_open and not guest) or game.punishment or actor.eliminated or actor.downed:
		beam.hide()
		cancel()
		if game.punishment or actor.eliminated:
			thrower.reset()
	if actor.carrying>=0 or game.trial_world.has_cargo(actor):
		cancel()
	if actor.mask_left>0.0:
		actor.mask_left = maxf(0.0,actor.mask_left-delta)
	if beam.visible:
		actor.siphon_left = 0.0
		battery = maxf(0.0,battery-delta)
		if battery<=0.0:
			beam.hide()
			_sound("shutter",0.73,-13)
	if not beam.visible and (battery<LIGHT_TIME or actor.siphon_left>0.):
		if game.trial_world.third.in_refuge(actor):
			actor.siphon_left = 0.
			battery = minf(LIGHT_TIME,battery+delta*REFILL_PER_SECOND)
		elif at_rack():
			battery = minf(LIGHT_TIME,battery+delta*12.)
	if not guest and thrower.aiming:
		game.gloves.action_left = 0.17
	if not guest and dressing>0.0:
		advance_dressing(delta,actor.held("dress"),actor.move_input().length()>0.05 or Input.is_action_pressed("jump"))
	if dressing<=0.0 and actor.bindings!=null:
		actor.bindings.latched.erase("dress")
	var was_flying := thrower.flying
	thrower.step(delta)
	if was_flying and not thrower.flying and thrower.heard:
		disruption = 6.0


func advance_dressing(delta: float, held: bool, moving: bool) -> void:
	if dressing<=0.0:
		return
	if moving or actor.aiding or not held or start.distance_to(actor.global_position)>0.3 or actor.health<start_health or actor.health>=100 or actor.invulnerability>0.0:
		dressing = 0.0
		return
	dressing = maxf(0.0,dressing-delta)
	if not guest:
		game.gloves.action_left = 0.28
	if dressing<=0.0:
		bandages -= 1
		if game.track!=null:
			game.track.mark(game.elapsed,"dressed")
		actor.health = minf(100.,actor.health+24.)
		if guest:
			game.soundscape.play_at("recover",actor.target_point(),1.0,-15.0)
		else:
			game.soundscape.play("recover")
		_hint("Dressing secured.",2.0)


func hud() -> String:
	if actor.eliminated or game.echo_open or game.punishment:
		return ""
	if actor.downed:
		return "P   Need help   /   "+("Ready" if next_ping<=0 else "%ds" % ceili(next_ping))
	if actor.guarding:
		return "SHIELDED   /   Resonance\nRelease U to lower hands."
	if dressing>0:
		return "DRESSING   /   %.1fs\nHold K and stay still." % dressing
	if thrower.aiming:
		return "RELEASE T   /   "+TOOLS[utility].to_upper()+"\nAim at a surface."
	var left := thrower.ready_left if utility in ["pebble","probe"] else recharge
	var tool: String = TOOLS[utility]
	if actor.mask_left>0.0:
		tool = "Masked  %ds" % ceili(actor.mask_left)
	elif utility=="vessel" and extra_charge==0:
		tool = "Vessel empty"
	elif left>0.0:
		tool += "  %ds" % ceili(left)
	var second := "L  Lamp %ds     K  Dressing ×%d" % [ceili(battery),bandages]
	var swap := "   /   J  Swap" if at_rack() else ""
	return "T  %s%s\n%s" % [tool,swap,second]
