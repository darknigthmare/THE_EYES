class_name EyesSurvivor
extends CharacterBody3D

signal footstep(loudness: float)

const SurvivorRig = preload("res://scripts/survivor_rig.gd")
const ALTERNATES := {"Veil":"Ivo Mercer","Tinker":"Tomas Venn","Runner":"Elias Rook","Keeper":"Soren Bell"}
const ABILITIES := {
	"Veil":"Quiet Step   /   Quieter for 5s. The Eye can still see you.",
	"Tinker":"Overclock   /   8s of faster Relay work or a Clock hint.",
	"Runner":"Second Wind   /   Move 25% faster for 5s. Still vulnerable.",
	"Keeper":"Mend   /   Up to 30 health. Rescue a downed ally first."
}
const COOLDOWNS := {"Veil":25.0,"Tinker":25.0,"Runner":22.0,"Keeper":35.0}
const DURATIONS := {"Veil":5.0,"Tinker":8.0,"Runner":5.0,"Keeper":1.0}
const SPRINT_COST := 18.0
const STAMINA_GAIN := 15.0
const STAMINA_DELAY := 1.0
const SPRINT_RESUME := 20.0
const JUMP_COST := 8.0
const STANDING_HEIGHT := 1.7
const EYE_HEIGHT := 1.6
const ARCHETYPES: Dictionary = {
	"Veil":{"name":"Mara Vale","speed":4.4,"sprint":7.0,"noise":0.55,"stamina":100.0,"color":Color("7bcbbd")},
	"Tinker":{"name":"Nadiya Sayegh","speed":4.2,"sprint":6.6,"noise":0.9,"stamina":100.0,"color":Color("d4ad68")},
	"Runner":{"name":"June Arlen","speed":4.6,"sprint":8.0,"noise":1.0,"stamina":135.0,"color":Color("c296c9")},
	"Keeper":{"name":"Ada Fen","speed":4.3,"sprint":6.9,"noise":0.85,"stamina":100.0,"color":Color("89b9da")}
}

var active: bool = false
var controls_locked: bool = false
var is_bot: bool = false
var archetype: String = "Veil"
var tow_drag := 1.
var worn_face := -1
var mask_left := 0.0
var guarding := false
var thread_left := 0.0
var siphon_left := 0.0
var health: float = 100.0
var stamina: float = 100.0
var winded := false
var rest_left := 0.0
var gaze: float = 0.0
var noise: float = 0.0
var crouching: bool = false
var carrying: int = -1
var eliminated: bool = false
var downed: bool = false
var can_crawl := false
var under_care := false
var aiding := false
var rescued_left := 0.0
const CRAWL_SPEED := 0.82
var clearance := CapsuleShape3D.new()
var team_id: int = 0
var display_name: String = "Mara Vale"
var invulnerability: float = 0.0
var ability_left: float = 0.0
var ability_cooldown: float = 0.0
var respawn_shield: float = 0.0
var facing: float = 0.0
var move_target: Vector3 = Vector3.ZERO
var bot_sprint: bool = false
var bot_jump: bool = false
# A remote survivor uses the same server-side capsule, stamina and damage
# paths. The local input map never drives the remote body.
var lamp: SpotLight3D
var remote := false
var remote_move := Vector2.ZERO
var bot_crouch: bool = false
var hush_left := 0.0
var bot_hold: bool = false
var mouse_sensitivity: float = 0.0022
var invert_y: bool = false
var motion_reduced: bool = false
const Bindings = preload("res://scripts/controls.gd")
var bindings: Bindings
var impact_left := 0.0
var release_wheel := false
var wheel_break := 0.
var head: Node3D
var camera: Camera3D
var body_mesh: Node3D
var collider: CollisionShape3D
var pitch: float = 0.0
var step_accumulator: float = 0.0
var bob_time: float = 0.0
var params: Dictionary = ARCHETYPES.Veil
var rig: SurvivorRig
var detail_bias := 1.0
var pose_elapsed := 0.0
var marker: MeshInstance3D
var tag: Label3D

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	collider = CollisionShape3D.new()
	var capsule = CapsuleShape3D.new()
	capsule.radius = 0.34
	clearance.radius = capsule.radius
	clearance.height = STANDING_HEIGHT-0.03
	capsule.height = STANDING_HEIGHT
	collider.shape = capsule
	collider.position.y = STANDING_HEIGHT*0.5
	add_child(collider)
	head = Node3D.new()
	head.position.y = EYE_HEIGHT
	add_child(head)
	camera = Camera3D.new()
	camera.fov = 79
	camera.near = 0.05
	camera.far = 170
	head.add_child(camera)
	_visual_body()

func _visual_body() -> void:
	body_mesh = Node3D.new()
	add_child(body_mesh)
	marker = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.34
	ring.outer_radius = 0.36
	ring.rings = 24
	ring.ring_segments = 6
	marker.layers = 2
	marker.mesh = ring
	marker.position.y = 0.025
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body_mesh.add_child(marker)
	tag = Label3D.new()
	tag.name = "NameTag"
	tag.layers = 2
	tag.font_size = 24
	tag.pixel_size = 0.0025
	tag.outline_size = 5
	tag.position.y = 1.94
	tag.visibility_range_end = 22.0
	tag.visibility_range_end_margin = 3.0
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	body_mesh.add_child(tag)

func _process(delta: float) -> void:
	if rig == null or not body_mesh.visible or eliminated:
		return
	# Keep shadows moving at 15 Hz behind the camera. In front, animate
	# distant bones at 30 Hz and nearby poses at full frame rate. The grace
	# distance keeps a whole body clear of the near plane before throttling.
	pose_elapsed += delta
	var view := get_viewport().get_camera_3d()
	if view != null:
		var offset := global_position - view.global_position
		var distance_squared := offset.length_squared()
		rig.choose_detail(distance_squared*detail_bias,view.fov)
		if not motion_reduced:
			var behind := view.global_basis.z.dot(offset) > 2.0
			var interval := 1.0/30.0 if distance_squared > tag.visibility_range_end**2 else 0.0
			if pose_elapsed < (1.0/15.0 if behind else interval):
				return
	tag.position.y = rig.pose(self,pose_elapsed)
	pose_elapsed = 0.0

func reset_body(at: Vector3, role: String, bot: bool, alternate := false) -> void:
	global_position = at
	archetype = role if ARCHETYPES.has(role) else "Veil"
	params = ARCHETYPES[archetype]
	is_bot = bot
	# The local body survives a return to the menu. A partial stride
	# must not change when the next Eye or Listener hears the first step.
	step_accumulator = 0.0
	bob_time = 0.0
	noise = 0.0
	crouching = false
	hush_left = 0.0
	bot_crouch = false
	bot_jump = false
	bot_sprint = false
	bot_hold = false
	can_crawl = false
	under_care = false
	aiding = false
	rescued_left = 0.0
	tow_drag = 1.
	worn_face = -1
	mask_left = 0.0
	guarding = false
	thread_left = 0.0
	siphon_left = 0.0
	health = 100.0
	restore_stamina()
	gaze = 0.0
	carrying = -1
	eliminated = false
	downed = false
	team_id = 0
	display_name = ALTERNATES[archetype] if alternate else params.name
	invulnerability = 0.0
	respawn_shield = 4.0
	ability_left = 0.0
	ability_cooldown = 0.0
	velocity = Vector3.ZERO
	move_target = at
	pitch = 0.0
	facing = 0.0
	rotation = Vector3.ZERO
	impact_left = 0.0
	release_wheel = false
	wheel_break = 0.
	camera.rotation = Vector3.ZERO
	head.rotation = Vector3.ZERO
	head.position.y = EYE_HEIGHT
	(collider.shape as CapsuleShape3D).height = STANDING_HEIGHT
	collider.position.y = STANDING_HEIGHT*0.5
	body_mesh.visible = bot
	body_mesh.scale = Vector3.ONE
	tag.modulate = params.color
	marker.material_override = EyesArena.material(params.color.darkened(0.25),0.4,0.2,0.26)
	camera.current = not bot
	controls_locked = false
	active = true
	visible = true
	set_character_name(display_name)

func set_character_name(value: String) -> void:
	display_name = value
	tag.text = display_name
	if is_bot:
		if rig != null:
			body_mesh.remove_child(rig)
			rig.queue_free()
		pose_elapsed = 0.0
		rig = SurvivorRig.new()
		body_mesh.add_child(rig)
		rig.build(archetype,params.color,value != params.name)
		tag.position.y = rig.pose(self,0.0)

func can_stand(at: Vector3, include_others := false) -> bool:
	# Leave three centimetres at the feet so a floor contact never counts as a roof.
	var check := PhysicsShapeQueryParameters3D.new()
	check.shape = clearance
	check.transform.origin = at + Vector3.UP*((STANDING_HEIGHT+0.03)*0.5)
	check.collision_mask = 3 if include_others else 1
	check.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(check,1).is_empty()

func clear_effects() -> void:
	ability_left = 0.0
	tow_drag = 1.
	worn_face = -1
	mask_left = 0.0
	guarding = false
	thread_left = 0.0
	siphon_left = 0.0
	hush_left = 0.0
	bot_sprint = false
	bot_jump = false
	aiding = false
	under_care = false
	gaze = 0.0
	noise = 0.0

func set_downed(value: bool) -> void:
	clear_effects()
	rescued_left = 0.0
	downed = value
	velocity = Vector3.ZERO
	move_target = global_position
	controls_locked = false
	tag.text = "%s\nDOWNED" % display_name if downed else display_name
	tag.modulate = Color("e3a46c") if downed else params.color
	marker.material_override = EyesArena.material(tag.modulate.darkened(0.25),0.4,0.2,0.26)

func _unhandled_input(event: InputEvent) -> void:
	if not active or is_bot or eliminated or controls_locked:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		turn(event.relative*mouse_sensitivity)


func turn(angles: Vector2) -> void:
	rotation.y -= angles.x
	pitch = clampf(pitch-angles.y*(-1.0 if invert_y else 1.0),-1.35,1.35)
	head.rotation.x = pitch


func held(action: String) -> bool:
	if controls_locked:
		return false
	return bindings.active(action) if bindings!=null else Input.is_action_pressed(action)


func move_input() -> Vector2:
	return bindings.move() if bindings!=null else Input.get_vector("move_left","move_right","move_forward","move_back")


func _camera_motion(delta: float, horizontal: float) -> void:
	if bindings==null:
		return
	impact_left = maxf(0.0,impact_left-delta)
	if motion_reduced or downed or eliminated or controls_locked:
		camera.rotation = Vector3.ZERO
		impact_left = 0.0
		return
	# Cosmetic camera transform only. Reach, gaze and aim rays stay on
	# the unmodified head. Both extra effects are opt-in.
	var t := impact_left/0.32
	var kick: float = sin(t*PI)*t*bindings.options.impact
	var lean: float = horizontal*bindings.options.roll
	camera.rotation.z = lerpf(camera.rotation.z,-lean*0.026,1.0-exp(-delta*7.0))
	camera.rotation.x = -kick*0.022

func restore_stamina() -> void:
	stamina = params.stamina
	winded = false
	rest_left = 0.0


func _spend(amount: float) -> void:
	stamina -= amount
	if stamina <= 0.00001:
		stamina = 0.0
		winded = true


# A held sprint is a request. Only actual sprinting restarts the delay.
# Integrate the part of this step after the one-second rest boundary.
func take_stride(wants_sprint: bool, delta: float) -> bool:
	if wants_sprint and not winded and stamina>0.0:
		_spend(delta*SPRINT_COST)
		rest_left = STAMINA_DELAY
		return true
	var recovering := maxf(0.0,delta-rest_left)
	rest_left = maxf(0.0,rest_left-delta)
	stamina = minf(params.stamina,stamina+recovering*STAMINA_GAIN)
	if winded and stamina+0.00001>=SPRINT_RESUME:
		stamina = maxf(stamina,SPRINT_RESUME)
		winded = false
	return false


func _physics_process(delta: float) -> void:
	var requested_jump := bot_jump
	bot_jump = false
	if not active or eliminated:
		return
	if bindings!=null:
		bindings.expire(global_position,delta)
		if downed:
			bindings.latched.clear()
			bindings.jump_left = 0.0
			_camera_motion(delta,0.0)
	invulnerability = maxf(0.0,invulnerability-delta)
	wheel_break = maxf(0.,wheel_break-delta)
	respawn_shield = maxf(0.0,respawn_shield-delta)
	ability_left = maxf(0.0,ability_left-delta)
	ability_cooldown = maxf(0.0,ability_cooldown-delta)
	rescued_left = maxf(0.0,rescued_left-delta)
	thread_left = maxf(0.0,thread_left-delta)
	siphon_left = maxf(0.0,siphon_left-delta)
	if downed:
		var crawl := Vector3.ZERO
		if can_crawl and (not is_bot or remote) and not controls_locked and not under_care:
			var stick := remote_move if remote else move_input()
			crawl = transform.basis*Vector3(stick.x,0,stick.y)*CRAWL_SPEED
		velocity.x = crawl.x
		velocity.z = crawl.z
		crouching = false
		if not is_on_floor():
			velocity.y -= 21.0*delta
		move_and_slide()
		(collider.shape as CapsuleShape3D).height = 0.7
		collider.position.y = 0.35
		head.position.y = lerpf(head.position.y,0.55,minf(1.0,delta*10.0))
		noise = 0.06 if crawl.length_squared()>0.05 else 0.0
		bob_time += delta*get_real_velocity().length()*3.1 if is_on_floor() else 0.0
		return
	var movement = Vector3.ZERO
	var sprinting = false
	hush_left = maxf(0.0,hush_left-delta)
	crouching = (bot_crouch or hush_left > 0.0) if is_bot else (not controls_locked and held("crouch"))
	if not crouching and collider.position.y <= 0.51 and not can_stand(global_position):
		crouching = true
	if remote:
		movement = transform.basis*Vector3(remote_move.x,0,remote_move.y)
		sprinting = bot_sprint
	elif is_bot:
		movement = move_target-global_position
		movement.y = 0
		if movement.length() > 0.25:
			movement = movement.normalized()
			rotation.y = lerp_angle(rotation.y,atan2(-movement.x,-movement.z),delta*7)
		else:
			movement = Vector3.ZERO
		sprinting = bot_sprint
	elif not controls_locked:
		var input_dir := move_input()
		movement = transform.basis*Vector3(input_dir.x,0,input_dir.y)
		if movement.length_squared()>0.999:
			movement = movement.normalized()
		sprinting = held("sprint")
	sprinting = take_stride(sprinting and not crouching and movement.length() > 0.1,delta)
	var speed: float = params.speed
	if crouching:
		speed = 2.25
	elif sprinting:
		speed = params.sprint
	if archetype == "Runner" and ability_left > 0:
		speed *= 1.25
	if carrying >= 0:
		speed *= 0.90
	if thread_left>0:
		speed *= 0.65
	if guarding:
		speed *= 0.72
	if gaze >= 70:
		speed *= 0.85
	speed *= tow_drag
	velocity.x = move_toward(velocity.x,movement.x*speed,delta*25.0)
	velocity.z = move_toward(velocity.z,movement.z*speed,delta*25.0)
	if not is_on_floor():
		velocity.y -= 21.0*delta
	elif not controls_locked and (requested_jump if is_bot else Input.is_action_just_pressed("jump") or (bindings!=null and bindings.jump_left>0.0)) and stamina >= JUMP_COST:
		if bindings!=null:
			bindings.jump_left = 0.0
		velocity.y = 6.2
		_spend(JUMP_COST)
	move_and_slide()
	# Crouching changes both the physical profile and the target used by gaze rays.
	var h: float = 1.0 if crouching else STANDING_HEIGHT
	(collider.shape as CapsuleShape3D).height = h
	collider.position.y = h/2.0
	var actual_speed = Vector2(velocity.x,velocity.z).length()
	noise = (0.12 if crouching else (0.95 if sprinting else 0.42))*params.noise if actual_speed > 0.3 else 0.0
	if archetype == "Veil" and ability_left > 0:
		noise *= 0.15
	if worn_face==0 and not sprinting:
		noise *= preload("res://scripts/face_cycle.gd").WALK_NOISE
	step_accumulator += actual_speed*delta
	if step_accumulator > (2.4 if crouching else 2.0):
		step_accumulator = 0.0
		footstep.emit(noise)
	bob_time += delta*actual_speed*1.8
	var bob = sin(bob_time)*0.025 if not motion_reduced and is_on_floor() else 0.0
	if bindings!=null:
		bob *= bindings.options.bob
		_camera_motion(delta,movement.dot(transform.basis.x))
	head.position.y = lerpf(head.position.y,(0.9 if crouching else EYE_HEIGHT)+bob,delta*10.0)

func target_point() -> Vector3:
	return global_position+Vector3(0,0.45 if downed else (0.65 if crouching else 1.2),0)

func damage(amount: float) -> bool:
	if eliminated or downed or not is_finite(amount) or amount <= 0 or invulnerability > 0 or respawn_shield > 0:
		return false
	health = maxf(0.0,health-amount)
	wheel_break = .32
	if not is_bot and held("interact"):
		release_wheel = true
	if bindings!=null:
		impact_left = 0.32
		bindings.latched.erase("interact")
		bindings.latched.erase("dress")
	if rig != null and not motion_reduced:
		rig.recoil = 1.0
	invulnerability = 1.35
	return true

func use_ability(healing_target: EyesSurvivor = null) -> bool:
	if ability_cooldown > 0 or eliminated or downed:
		return false
	var recipient: EyesSurvivor = self if healing_target == null else healing_target
	if archetype == "Keeper" and recipient != self:
		if not is_instance_valid(recipient) or recipient.eliminated or recipient.downed or team_id == 0 or recipient.team_id != team_id or global_position.distance_to(recipient.global_position) > 4.0:
			return false
		var query = PhysicsRayQueryParameters3D.create(target_point(),recipient.target_point(),1)
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			return false
	ability_cooldown = COOLDOWNS[archetype]
	ability_left = DURATIONS[archetype]
	if archetype == "Keeper":
		recipient.health = minf(100.0,recipient.health+30.0)
	return true
