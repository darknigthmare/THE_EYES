extends CharacterBody3D
## A creature pursues a *sample*, never a hidden actor's current position.
## Only a committed windup holds a victim. Range, hearing rules and sight
## are checked again at contact. Actors and traps keep their own authority.

const Form = preload("res://scripts/hunter_form.gd")
const Filament = preload("res://scripts/snare.gd")
const KINDS := ["Hollow","Listener","Reflection","Seamstress","Usher"]
const RADIUS := {"Hollow":2.04,"Listener":2.05,"Reflection":1.92,"Seamstress":3.35,"Usher":4.05}
const SPEED := {"Hollow":3.12,"Listener":3.72,"Reflection":2.84,"Seamstress":2.53,"Usher":0.0}
const CAST := {"story":1.32,"standard":1.02,"ruthless":0.84}
const DAMAGE := {"story":18.0,"standard":23.0,"ruthless":27.0}
const WARNING := {"Hollow":"LEAVE THE RING","Listener":"CROUCH","Reflection":"LOOK AT ITS MASK",
	"Seamstress":"CROUCH OR CUT","Usher":"STAND STILL OR CROUCH"}

var game
var demonstration := false
var called_by_bell := false
var kind: String
var form := Form.new()
var anchor: MeshInstance3D
var arrival: Label3D
var signal_ring: MeshInstance3D
var snare: Filament
var clock := 0.0
var state := "arrive"
var duration := 2.0
var left := 2.0
var warmup := 2.0
var locked: EyesSurvivor
var evidence := Vector3.ZERO
var memory := 0.0
var hearing := 0.0
var certainty := 0.0
var think := 0.0
var route := {"path":PackedVector2Array(),"index":0}
var observed := 0
var steps := 0.0
var hits := 0
var aimed := false
var stalled := 0.0
var check_position := Vector3.ZERO
var flanking := false
var handed_off := 0


func setup(controller, point: Vector3, species: String) -> void:
	game = controller
	kind = species
	collision_layer = 0
	collision_mask = 1
	global_position = point+Vector3.UP*0.06
	evidence = point
	check_position = global_position
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.07 if kind == "Listener" else 1.8
	col.position.y = shape.height/2.0
	col.shape = shape
	add_child(col)
	add_child(form)
	form.build(game.arena,kind)
	anchor = game.arena.ring(Vector3.UP*0.044,0.65,0.74,game.arena.mats.red,self)
	arrival = game.arena.inscription(kind.to_upper()+"  /  2.0 s",Vector3.UP*2.39,Color("edab89"),23,self)
	var radius: float = RADIUS[kind]
	signal_ring = game.arena.ring(Vector3.UP*0.059,radius-0.09,radius,game.arena.mats.amber,self)
	signal_ring.hide()


func _enter(next: String, seconds: float = 0.0) -> void:
	state = next
	duration = seconds
	left = seconds
	if kind == "Usher" and next in ["watch","ambush"]:
		signal_ring.material_override = game.arena.mats.bone
		signal_ring.show()
	if next in ["recover","dissolve"]:
		locked = null
		observed = 0
		memory = 0.0
		hearing = 0.0
		if is_instance_valid(snare):
			snare.queue_free()
			snare = null
		signal_ring.hide()
		arrival.hide()


func _valid(actor: EyesSurvivor) -> bool:
	return is_instance_valid(actor) and actor.active and not actor.eliminated and not actor.downed \
		and actor in game.actors and not (actor == game.player and game.punishment)


func _clear(actor: EyesSurvivor) -> bool:
	var height := 0.67 if kind == "Listener" else 1.39
	return game.has_sight(global_position+Vector3.UP*height,actor.target_point())


func _loud(actor: EyesSurvivor) -> bool:
	return actor.noise > 0.28 and not actor.crouching and not (actor.archetype == "Veil" and actor.ability_left > 0.0)


func hear(point: Vector3, loudness: float) -> void:
	if state in ["windup","strike","thread","recover","dissolve"] or kind == "Usher" or loudness < 0.28:
		return
	if state == "stalk" and kind != "Listener":
		return
	var reach := (23.0 if kind == "Listener" else 14.0)*clampf(loudness*1.9,0.48,1.3)
	var distance := point.distance_to(global_position)
	if distance > reach or (distance > reach*0.62 and not game.has_sight(global_position+Vector3.UP,point)):
		return
	evidence = point
	memory = 4.1+(warmup if called_by_bell or demonstration else 0.)
	hearing = 2.5
	if kind == "Listener" and state in ["watch","ambush"]:
		_enter("listen",0.67)
		game.soundscape.play_at("locate",global_position,1.0,-13)
	elif state in ["watch","ambush"]:
		_enter("search")
	think = minf(think,0.1)


func _watching(actor: EyesSurvivor) -> bool:
	var origin := actor.target_point() if actor.is_bot else actor.camera.global_position
	var to_mask := form.mask.global_position-origin
	var forward := -actor.global_basis.z if actor.is_bot else -actor.camera.global_basis.z
	return to_mask.length() < 7.7 and forward.dot(to_mask.normalized()) > 0.86 and game.has_sight(origin,form.mask.global_position)


func _exposed(delta: float) -> bool:
	aimed = false
	for actor in game.actors:
		if _valid(actor) and _watching(actor):
			aimed = true
			break
	certainty = move_toward(certainty,1.0 if aimed else 0.0,delta*(1.72 if aimed else 2.2))
	if certainty >= 1.0:
		_enter("dissolve",0.41)
		game.soundscape.play_at("short",global_position,0.77,-14)
		return true
	return false


# Only competing claims are shared. Each hunter still needs its own
# visual (and, for a Listener, acoustic) evidence of every candidate.
func _claim(actor: EyesSurvivor) -> String:
	if not game.director.extended:
		return ""
	var claimed := false
	for entry in game.shadows:
		var other = entry.node
		if other==self or not is_instance_valid(other):
			continue
		if other.locked==actor and other.state in ["windup","strike","thread"]:
			return "committed"
		if other.state=="stalk" and other.observed==actor.get_instance_id():
			claimed = true
	return "pursued" if claimed else ""


func _perceive() -> EyesSurvivor:
	if demonstration:
		return null
	var nearest := 14.0
	var reserve: EyesSurvivor
	var reserve_distance := 14.0
	flanking = false
	var choice: EyesSurvivor
	for actor in game.actors:
		if not _valid(actor):
			continue
		if kind == "Reflection" and actor.mask_left>0.0:
			continue
		var offset: Vector3 = actor.global_position-global_position
		var distance := offset.length()
		if distance >= nearest:
			continue
		if kind == "Listener":
			# Recent sound is required even if the actor is in front.
			if hearing <= 0.0 or actor.global_position.distance_to(evidence) > 3.25 or not _loud(actor):
				continue
		elif kind == "Usher":
			if distance > RADIUS.Usher or not _loud(actor):
				continue
		elif distance > 4.4 and (-global_basis.z).dot(offset.normalized()) < 0.14:
			continue
		if not _clear(actor):
			continue
		match _claim(actor):
			"committed":
				handed_off += 1
			"pursued":
				if distance<reserve_distance:
					reserve_distance = distance
					reserve = actor
			_:
				choice = actor
				nearest = distance
	if reserve!=null:
		if choice!=null:
			handed_off += 1
		else:
			flanking = kind not in ["Listener","Usher"] and reserve_distance>4.8
			return reserve
	return choice


func _face(point: Vector3, delta: float) -> void:
	var direction := point-global_position
	if direction.slide(Vector3.UP).length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y,atan2(-direction.x,-direction.z),minf(delta*8.0,1.0))


func _plan() -> void:
	var subject := _perceive()
	var delay := 0.18
	think = delay
	if subject != null:
		var sample := subject.global_position
		var dist := global_position.distance_to(sample)
		var heading := (sample-evidence).slide(Vector3.UP)
		if kind != "Listener":
			evidence = sample
			memory = 3.6
		if dist < float(RADIUS[kind])-(0.0 if kind == "Usher" else 0.32) and subject.respawn_shield <= 0:
			_prepare(subject)
			return
		var same := observed == subject.get_instance_id()
		observed = subject.get_instance_id()
		_enter("stalk")
		var intercept := evidence
		if same and heading.length() > 0.23 and game.director.difficulty != "story" and kind != "Listener":
			intercept += (heading*2.3).limit_length(2.4)
		if flanking:
			# Opposite approaches for two independent sightings. Decline
			# lateral routes through a solid cell or an unseen wall.
			var flank := Vector3.UP.cross(sample-global_position).normalized()
			if game.shadows[0].node!=self:
				flank = -flank
			var turn := intercept+flank*1.93
			var cell := Vector2i(roundi(turn.x),roundi(turn.z))
			if game.navigation.is_in_boundsv(cell) and not game.navigation.is_point_solid(cell) and game.has_sight(sample+Vector3.UP,turn+Vector3.UP):
				intercept = turn
			else:
				flanking = false
		route.path = game._path(global_position,intercept)
		route.index = 0
	elif state != "ambush":
		observed = 0
		if memory > 0.0 and global_position.slide(Vector3.UP).distance_to(evidence.slide(Vector3.UP)) > 0.65:
			_enter("search")
			route.path = game._path(global_position,evidence)
			route.index = 0
		elif state in ["stalk","search","listen"]:
			_enter("ambush",2.3)
		else:
			_enter("watch")


func _prepare(actor: EyesSurvivor) -> void:
	if game.director.extended:
		# Never add a second unavoidable timing instruction to a plate.
		if _claim(actor)=="committed":
			return
		for i in game.traps.size():
			if game.traps[i].state in ["warning","active"] and game._in_trap(actor,i):
				_enter("ambush",0.48)
				return
	if kind == "Seamstress":
		var across := Vector3.UP.cross(actor.global_position-global_position).normalized()
		if across.length_squared() < 0.1:
			across = Vector3.RIGHT
		snare = Filament.new()
		add_child(snare)
		if not snare.place(game,actor.global_position+Vector3.UP*Filament.HEIGHT,across):
			_enter("recover",1.17)
			return
	locked = actor
	_enter("windup",CAST[game.director.difficulty])
	signal_ring.material_override = game.arena.mats.amber
	signal_ring.show()
	_face(actor.global_position,1.0)
	var sound := "rattle" if kind in ["Listener","Seamstress"] else "inhale"
	game.soundscape.play_at(sound,global_position,0.92 if kind == "Usher" else 1.0,-8)


func _warn_bot() -> void:
	# A visible tell buys the same crouch response as the HUD. A flanking
	# summon, blind corner or committed jump can still catch an AI survivor.
	if kind not in ["Listener","Usher"] or duration-left < 0.36 or not _valid(locked):
		return
	if not locked.is_bot or locked.bot_jump or locked.hush_left > 0.0:
		return
	var toward := (global_position-locked.global_position).slide(Vector3.UP).normalized()
	if (-locked.global_basis.z).dot(toward) > 0.42 and _clear(locked):
		locked.hush_left = left+0.18


func _impact() -> void:
	# Locking a target cannot transfer a hit to a passer-by.
	if kind == "Seamstress":
		snare.arm()
		_enter("thread",4.0)
		signal_ring.hide()
		return
	_enter("strike",0.24)
	signal_ring.material_override = game.arena.mats.red
	game.soundscape.play_at("lunge",global_position,1.0,-13)
	if not _valid(locked) or locked.global_position.distance_to(global_position) > RADIUS[kind] or not _clear(locked):
		return
	if kind == "Listener" and (locked.crouching or locked.archetype == "Veil" and locked.ability_left > 0):
		return
	if kind == "Usher" and not _loud(locked):
		return
	_hit(locked)


func _hit(actor: EyesSurvivor) -> void:
	var before: int = game.metrics.wounds
	var amount: float = DAMAGE[game.director.difficulty]
	if kind in ["Reflection","Seamstress"]:
		amount *= 0.72
	game._hurt(actor,amount,kind+"  /  "+WARNING[kind])
	if game.metrics.wounds > before:
		hits += 1


func cut(actor: EyesSurvivor, reach := 1.53) -> bool:
	if not _valid(actor) or not is_instance_valid(snare) or not snare.reachable_pin(actor,reach).is_finite():
		return false
	game.soundscape.play_at("cut",actor.global_position,0.86,-12)
	_enter("recover",3.9)
	return true


func _thread() -> void:
	if left <= 0.0:
		_enter("recover",2.8)
		return
	for actor in game.actors:
		if not _valid(actor):
			continue
		if actor.is_bot and cut(actor):
			return
		if snare.touches(actor):
			_hit(actor)
			_enter("recover",3.4)
			return


func _stalk(delta: float) -> Vector3:
	if state == "listen":
		_face(evidence,delta)
		if left > 0.0:
			return Vector3.ZERO
		_enter("search")
		think = 0.0
	if state == "ambush" and left <= 0:
		_enter("watch")
	if think <= 0:
		_plan()
	if state == "watch":
		if kind not in ["Listener","Usher"]:
			rotation.y += delta*0.63
		return Vector3.ZERO
	if state not in ["stalk","search"]:
		return Vector3.ZERO
	var move: Vector3 = game._path_direction(global_position,route)
	_face(global_position+move,delta)
	var pace: float = SPEED[kind]*(0.72 if state == "search" else 1.0)
	if demonstration:
		pace *= .62
	steps += delta*pace
	if steps > 2.35:
		steps = 0.0
		if kind != "Reflection":
			game.soundscape.play_at("drag" if kind != "Listener" else "locate",global_position,0.83+0.12*sin(clock),-21)
	return move*pace


func advance(delta: float) -> bool:
	# A timed-out phrase releases the Listener it attracted. Paid summons
	# remain independent, including their windup and contact checks.
	if called_by_bell and game.director.trial_set.third.bells.rest>0. and state!="dissolve":
		_enter("dissolve",.45)
	clock += delta
	left = maxf(0.0,left-delta)
	think -= delta
	memory = maxf(0.0,memory-delta)
	hearing = maxf(0.0,hearing-delta)
	warmup = maxf(0.0,2.0-clock)
	if clock >= 19.55 and state != "dissolve":
		_enter("dissolve",0.45)
	if state == "dissolve" and (left <= 0.0 or clock >= 20.0):
		return false
	if kind == "Reflection" and state not in ["arrive","dissolve"] and _exposed(delta):
		return true
	var motion := Vector3.ZERO
	match state:
		"arrive":
			arrival.text = "%s  /  %.1f s" % [kind.to_upper(),ceilf(warmup*10.0)/10.0]
			anchor.scale = Vector3.ONE if game.arena.reduced_motion else Vector3.ONE*(1.0+warmup*0.45)
			if warmup <= 0:
				anchor.scale = Vector3.ONE
				anchor.hide()
				arrival.hide()
				_enter("watch")
				if kind == "Listener" and hearing > 0.0:
					_enter("listen",0.67)
					game.soundscape.play_at("locate",global_position,1.0,-13)
		"windup":
			if left <= 0.0:
				_impact()
			else:
				_warn_bot()
		"thread":
			_thread()
		"strike":
			if left <= 0.0:
				_enter("recover",3.15 if game.director.difficulty != "ruthless" else 2.42)
		"recover":
			if left <= 0:
				if hits >= (1 if game.director.difficulty == "story" else 2):
					_enter("dissolve",0.45)
				else:
					_enter("ambush",1.14)
		"dissolve":
			pass
		_:
			motion = _stalk(delta)
	velocity = motion+Vector3.DOWN*2.0
	move_and_slide()
	if game.director.extended:
		_check_progress(delta)
	# Follow the contact plane, even while the hunter turns to track a victim.
	# The radius is measured in world space, just like the contact check.
	if is_on_floor() and (signal_ring.visible or anchor.visible or state == "windup"):
		var tilt := Basis(Quaternion(Vector3.UP,get_floor_normal().normalized()))
		signal_ring.global_basis = tilt
		anchor.global_basis = tilt
	var progress := 1.0-left/duration if duration > 0.0 else 0.0
	# Keep the outer boundary honest. Only the inner ripple expands.
	if state == "windup" and not game.arena.reduced_motion:
		anchor.show()
		anchor.scale = Vector3.ONE*lerpf(0.35,float(RADIUS[kind])/0.74,progress)
	elif state != "arrive":
		anchor.scale = Vector3.ONE
		anchor.hide()
	form.pose(delta,motion.length(),state,progress,game.arena.reduced_motion)
	return true

func _check_progress(delta: float) -> void:
	if state not in ["stalk","search"] or kind=="Usher" or (evidence-global_position).slide(Vector3.UP).length()<1.45 \
			or (global_position-check_position).slide(Vector3.UP).length()>0.68:
		stalled = 0.0
		check_position = global_position
		return
	stalled += delta
	if stalled>=3.1:
		# A broken path costs the summon. Never warp a body into range.
		_enter("dissolve",0.45)


func _direction(offset: Vector3) -> String:
	if absf(offset.x) > absf(offset.z):
		return "LEFT" if offset.x < 0 else "RIGHT"
	return "BACK" if offset.z > 0 else "AHEAD"


# A wire can be around the corner from its creator. Describe only the
# visible part. E has the same rescue priority here and in _interact_player.
func _wire_caption(actor: EyesSurvivor) -> Dictionary:
	var pin := snare.reachable_pin(actor)
	if pin.is_finite() and (actor == game.player or actor.remote) and not actor.guarding and (game.squad_world == null or game.squad_world.nearby_downed(actor) == null):
		var direction := _direction(actor.to_local(pin))
		return {"text":"FILAMENT  /  "+direction+"   [ E ]   CUT","priority":4,"amount":1.0,"cut":true}
	var point := snare.closest_section(actor)
	var offset := actor.to_local(point)
	if offset.length() > 5.0 or not game.has_sight(actor.target_point(),point):
		return {}
	var label := "FILAMENT  /  "+_direction(offset)
	if state == "windup":
		var remaining := ceilf(left*10.0)/10.0
		return {"text":"%s    %.1f s   /   CROUCH" % [label,remaining],"priority":3,"amount":1.0-left/duration}
	return {"text":label+"   /   CROUCH UNDER THREAD","priority":2,"amount":left/duration}


# Never put an unobserved location or another player's locked state on the Eye's map.
func caption(actor: EyesSurvivor) -> Dictionary:
	if not _valid(actor):
		return {}
	if is_instance_valid(snare):
		return _wire_caption(actor)
	if actor.global_position.distance_to(global_position) > 10.0 or not _clear(actor):
		return {}
	var offset := actor.to_local(global_position)
	var nameplate := kind.to_upper()+"  /  "+_direction(offset)
	if state == "windup" and locked == actor:
		var remaining := ceilf(left*10.0)/10.0
		return {"text":"%s    %.1f s   /   %s" % [nameplate,remaining,WARNING[kind]],"priority":3,"amount":1.0-left/duration}
	if kind == "Reflection" and state not in ["arrive","dissolve"] and (aimed or offset.length() < 4.0):
		return {"text":nameplate+"   /   HOLD ITS GAZE","priority":2,"amount":certainty}
	if state == "listen" or kind == "Usher" and offset.length() < 6.0 and state == "watch":
		return {"text":nameplate+"   /   "+WARNING[kind],"priority":1,"amount":0.0}
	return {}
