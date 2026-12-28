extends Node3D
## The inscription and the hit test share the same selection. A plate can
## change only before purchase. Pending damage remembers its original socket.

const Rig = preload("res://scripts/hazard_rig.gd")
const ORDER := ["needles","press","cinder","arm","burst","floor","chain","rewind","siphon","thread"]
const NAMES := {"needles":"Needle bed","press":"Shutter press","cinder":"Cinder jet","arm":"Pendulum arm",
	"burst":"Resonance","floor":"False floor","chain":"Chain surge","rewind":"Rewind clutch",
	"siphon":"Light siphon","thread":"Delay thread"}
const ESCAPE := {"needles":"Leave ring","press":"Leave jaws","cinder":"Leave strip","arm":"Crouch",
	"burst":"Hold U to shield","floor":"Probe or flee","chain":"Reach teal anchor",
	"rewind":"Clutch, brace or cut","siphon":"L  Lamp","thread":"Duck or cut"}
const SOUNDS := {"needles":"trap","press":"press","cinder":"cinder","arm":"arm",
	"burst":"resonance","floor":"splinter","chain":"chain","rewind":"reversal","siphon":"siphon","thread":"thread"}
const DAMAGE := {"needles":35.0,"press":33.0,"cinder":29.0,"arm":28.0,"burst":18.0,"floor":24.0,"chain":23.0}
const ACTIVE := 1.2
const COOL := 3.0
const DEBT := 2.0
var game
var types: Array[String] = []
var rigs := {}
var last_counter := ""
var last_id := -1


func configure(controller) -> void:
	game = controller
	for i in game.traps.size():
		var key: String = ORDER[posmod(game.seed_value+i*3,ORDER.size())] if game.director.extended else "needles"
		if key=="rewind" and not _conduit(i):
			key = "press"
		types.append(key)


func _conduit(index: int) -> bool:
	return game.hall==null and index in [2,3] and game.director.trial_for_slot("relay")=="relay"


func isolated(index: int) -> bool:
	return index in TrialSet.GearTrain.SECTORS and game.hall==null and game.director.seals.relay and game.director.trial_for_slot("relay")=="clock"


func disconnect_clock() -> void:
	for i: int in TrialSet.GearTrain.SECTORS:
		if i<game.traps.size() and isolated(i):
			clear(i)
			game.traps[i] = {"state":"idle","left":0.,"hit":[]}
			game.arena.set_trap(i,"safe")
			game.soundscape.play_at("switchgear",game.trap_points[i],.79,-13.)


func allowed(index: int, key: String) -> bool:
	return index>=0 and index<types.size() and not isolated(index) and key in ORDER and (key!="rewind" or _conduit(index))


func select(index: int, key: String) -> bool:
	if not allowed(index,key) or game.traps[index].state!="idle":
		return false
	types[index] = key
	return true


func cycle(index: int, notify := true) -> bool:
	if isolated(index):
		if notify:
			game.ui.toast("The clock isolated this sector.",1.8)
		return false
	if index<0 or index>=types.size() or game.traps[index].state!="idle":
		if notify:
			game.ui.toast("Aim at an idle brass plate.",1.8)
		return false
	var current := ORDER.find(types[index])
	for j in ORDER.size():
		var next: String = ORDER[(current+1+j)%ORDER.size()]
		if select(index,next):
			if notify:
				game.ui.toast("G    /    "+NAMES[next]+"    ·    "+ESCAPE[next],2.2)
			return true
	return false


func arm(index: int) -> void:
	var key := types[index]
	var trap: Dictionary = game.traps[index]
	trap.kind = key
	trap.socket = game.director.eye_socket
	trap.fired = false
	if key=="needles":
		return
	var rig := Rig.new()
	add_child(rig)
	rig.build(game.arena,game.trap_points[index],key)
	rigs[index] = rig


func clear(index: int) -> void:
	if rigs.has(index):
		rigs[index].hide()
		rigs[index].queue_free()
		rigs.erase(index)


func reset() -> void:
	for index in rigs.keys():
		clear(index)


func tell(index: int) -> Dictionary:
	var t: Dictionary = game.traps[index]
	var result := {"state":t.state,"left":t.left}
	if t.get("kind","needles")!="needles":
		result.title = NAMES[t.kind].to_upper()
		result.escape = ESCAPE[t.kind].to_upper()
	return result


func disrupt(actor: EyesSurvivor) -> bool:
	for i in game.traps.size():
		var t: Dictionary = game.traps[i]
		var point: Vector3 = game.trap_points[i]
		if t.state!="warning" or t.get("kind","") not in ["thread","chain","rewind"]:
			continue
		if actor.global_position.distance_squared_to(point)>9.0 or not game.has_sight(actor.target_point(),point+Vector3.UP*0.49):
			continue
		_neutralize(i,"cut")
		return true
	return false


func probe(at: Vector3) -> bool:
	for i in game.traps.size():
		var t: Dictionary = game.traps[i]
		if t.state=="warning" and t.get("kind","")=="floor" and at.distance_to(game.trap_points[i])<EyesArena.TRAP_RADIUS:
			_neutralize(i,"probe")
			return true
	return false


func _neutralize(index: int, action: String) -> void:
	var t: Dictionary = game.traps[index]
	if game.mode=="eye":
		game.ledger.disarmed += 1
	if game.track!=null:
		game.track.mark(game.elapsed,"cleared")
	last_counter = action
	last_id = index
	t.state = "cooling"
	t.left = COOL
	game.arena.set_trap(index,"idle")
	clear(index)
	game.soundscape.play_at("cut" if action=="cut" else "slate",game.trap_points[index],1.4,-12)
	game.ui.toast(NAMES[t.kind]+" isolated. Cross now.",2.2)


func animate(index: int) -> void:
	if not rigs.has(index):
		return
	var t: Dictionary = game.traps[index]
	var active: bool = t.state=="active"
	var total := ACTIVE if active else EyesArena.TRAP_WARNING
	rigs[index].animate(active,1.0-clampf(t.left/total,0.0,1.0))


func fire(index: int, apply_effect := true) -> void:
	var t: Dictionary = game.traps[index]
	var key: String = t.get("kind","needles")
	var point: Vector3 = game.trap_points[index]
	if key!="needles":
		game.arena.trap_spikes[index].hide()
		animate(index)
	game.soundscape.play_at(SOUNDS[key],point)
	game.arena.spray(point+Vector3.UP*0.35,Color("f49e58") if key!="siphon" else Color("98a9af"),0.55)
	if apply_effect and key=="rewind" and not t.fired:
		t.fired = true
		var lost: float = game.director.rewind_relay()
		game.ui.toast("Rewind stopped at the last bank." if lost==0.0 else "Clutch reversed %.1fs of unbanked work."%lost,2.2)


func _swept(local: Vector3, start: float, finish: float) -> bool:
	# Solve a full angular interval so even a long frame cannot skip a body.
	var azimuth := fposmod(atan2(-local.z,local.x),PI)
	var from := PI*start
	var to := PI*finish
	var distance := minf(absf(azimuth-clampf(azimuth,from,to)),minf(PI-azimuth+from,PI+azimuth-to))
	return Vector2(local.x,local.z).length()*sin(minf(distance,PI*0.5))<0.296


func strikes(key: String, local: Vector3, actor: EyesSurvivor, start: float, finish: float) -> bool:
	if absf(local.y)>1.25 or Vector2(local.x,local.z).length()>=EyesArena.TRAP_RADIUS:
		return false
	match key:
		"press":
			if absf(local.z)>1.0 or absf(local.x)>1.55:
				return false
			var jaw_start := 1.49-1.32*smoothstep(0.0,0.31,start)
			var jaw_end := 1.49-1.32*smoothstep(0.0,0.31,finish)
			return absf(local.x)+0.29>=jaw_end and absf(local.x)-0.29<=jaw_start
		"cinder":
			return absf(local.x)<Rig.LANE and absf(local.z)<Rig.HALF
		"arm":
			return not actor.crouching and _swept(local,start,finish)
		"burst":
			var radius := local.slide(Vector3.UP).length()
			return not actor.guarding and radius>=start*1.73-0.31 and radius<=finish*1.73+0.31
		"floor":
			return local.y<=0.17 and finish>=0.18
		"chain":
			return local.slide(Vector3.UP).distance_to(Rig.SHELTER)>Rig.SAFE_RADIUS and finish>=0.29
		"rewind":
			return false
		"siphon":
			return not (is_instance_valid(actor.lamp) and actor.lamp.visible)
		"thread":
			return absf(local.z)<Rig.STRAND and absf(local.x)<1.78 and not actor.crouching
	return key=="needles"


func resolve(index: int, delta: float) -> void:
	var t: Dictionary = game.traps[index]
	var key: String = t.get("kind","needles")
	var from := clampf(1.0-(t.left+delta)/ACTIVE,0.0,1.0)
	var to := clampf(1.0-t.left/ACTIVE,0.0,1.0)
	animate(index)
	for actor: EyesSurvivor in game.actors:
		var id := actor.get_instance_id()
		if actor.eliminated or actor.downed or t.hit.has(id) or (actor==game.player and game.punishment):
			continue
		var point: Vector3 = game.trap_points[index]
		if not strikes(key,actor.global_position-point,actor,from,to):
			continue
		if key!="needles" and not game.has_sight(point+Vector3.UP*0.32,actor.target_point()):
			continue
		t.hit.append(id)
		if actor.respawn_shield>0 or actor.invulnerability>0:
			continue
		if key=="thread":
			actor.thread_left = DEBT
			if actor==game.player:
				game.ui.toast("Delay thread. Slower for two seconds.",2.0)
		elif key=="siphon":
			if game.trial_world.third.in_refuge(actor):
				continue
			actor.siphon_left = 3.0
			if actor==game.player:
				game.ui.toast("Light siphon. L restores local light.",2.6)
		else:
			game._hurt(actor,DAMAGE[key],NAMES[key]+". "+ESCAPE[key]+".",true,t.get("socket",game.director.eye_socket))


func feedback(actor: EyesSurvivor, result: Dictionary) -> void:
	if actor.thread_left>0.0 and str(result.notice).is_empty():
		result.notice = "THREAD DEBT    /    %.1fs"%actor.thread_left
	if actor.siphon_left>0.0:
		result.fade = maxf(result.fade,smoothstep(0.0,0.5,actor.siphon_left)*0.84)
		if str(result.notice).is_empty():
			result.notice = "SIPHON   /   %.1fs     L   LAMP"%actor.siphon_left
