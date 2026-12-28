extends Node3D
## Aiming and travel share one ballistic curve. Recheck every travelled
## segment so a gate closing after release still stops the throw.

const Pattern = preload("res://scripts/glove_pattern.gd")
static var metals: Dictionary = {}
const GRAVITY := Vector3.DOWN*18.0
const STEP := 1.0/15.0
const SEGMENTS := 30
var game
var actor: EyesSurvivor
var dots := MultiMeshInstance3D.new()
var weight: MeshInstance3D
var held: MeshInstance3D
var aiming := false
var flying := false
var probe := false
var origin := Vector3.ZERO
var velocity := Vector3.ZERO
var time := 0.0
var preview := Vector3.ZERO
var last_impact := Vector3.INF
var heard := false
var ready_left := 0.0


static func metal(iron: bool) -> ShaderMaterial:
	if not metals.has(iron):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://assets/materials/plummet.gdshader")
		mat.set_shader_parameter("patina",preload("res://assets/materials/oxide_base.png"))
		mat.set_shader_parameter("cuts",preload("res://assets/materials/oxide_normal.png"))
		mat.set_shader_parameter("probe",iron)
		metals[iron] = mat
	return metals[iron]


func configure(controller, carrier: EyesSurvivor = null) -> void:
	game = controller
	actor = game.player if carrier==null else carrier
	weight = game.arena.sphere(Vector3.ZERO,0.067,metal(false),self)
	add_child(dots)
	if actor!=game.player:
		reset()
		return
	var sphere := SphereMesh.new()
	sphere.radius = 0.03
	sphere.height = 0.06
	sphere.radial_segments = 8
	sphere.rings = 4
	var path := MultiMesh.new()
	path.transform_format = MultiMesh.TRANSFORM_3D
	path.mesh = sphere
	path.instance_count = SEGMENTS
	dots.multimesh = path
	dots.material_override = EyesArena.material(Color("e2d5a5"),0.6,0.0,0.65)
	dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	held = game.arena.sphere(Pattern.WEIGHT,Pattern.WEIGHT_RADIUS,metal(false),game.gloves.wrists[1])
	(held.mesh as SphereMesh).radial_segments = 40
	(held.mesh as SphereMesh).rings = 20
	held.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reset()


func _point(t: float) -> Vector3:
	return origin+velocity*t+GRAVITY*(t*t*0.5)


func _hit(a: Vector3, b: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))


func aim(as_probe: bool) -> bool:
	if flying or ready_left>0.0:
		return false
	aiming = true
	probe = as_probe
	if actor!=game.player:
		return true
	held.show()
	game.gloves.gripping = true
	held.material_override = metal(probe)
	dots.show()
	return true


func _preview() -> void:
	origin = actor.camera.global_position
	velocity = -actor.camera.global_basis.z*(8.2 if probe else 12.0)+Vector3.UP*2.7
	if actor!=game.player:
		return
	var previous := origin
	for i in SEGMENTS:
		preview = _point((i+1)*STEP)
		var hit := _hit(previous,preview)
		if not hit.is_empty():
			preview = hit.position
		# Cap visual angle near the camera so the first beads do not mask the landing.
		var radius := clampf(preview.distance_to(origin)*0.078,0.06,1.0)
		if not hit.is_empty():
			radius *= 2.0
		dots.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*radius),preview))
		dots.multimesh.visible_instance_count = i+1
		if not hit.is_empty():
			break
		previous = preview


func release() -> bool:
	if not aiming:
		return false
	# A quick tap may not have had a physics frame to draw its preview.
	_preview()
	cancel_aim()
	time = 0.0
	heard = false
	flying = true
	last_impact = Vector3.INF
	if actor==game.player:
		game.gloves.let_go()
	weight.material_override = metal(probe)
	weight.global_position = origin
	weight.show()
	return true


func _land(point: Vector3) -> void:
	last_impact = point
	flying = false
	weight.hide()
	ready_left = 3.0 if probe else 10.0
	game.soundscape.play_at("probe" if probe else "pebble",point,0.96 if probe else 1.08,-4.0)
	game.arena.spray(point,Color("d9b677"),0.24)
	if probe:
		if game.hazards.probe(point):
			return
		if game.hall!=null and game.inspection.operator==actor and not game.inspection.travelling:
			var rules = game.hall.rules
			if rules.probe(game.hall.to_local(point)):
				game.hall._present(true)
				return
		if actor==game.player:
			game.ui.toast("Solid impact. Test a bridge tile or a cracking plate.",2.2)
		return
	# A loud impact gives the Eye a place to investigate. The location
	# cannot be marked or targeted without the usual line-of-sight test.
	game.last_noise = point+Vector3.UP*0.16
	game.noise_memory = 4.0
	for entry in game.shadows:
		var hunter = entry.node
		hunter.hear(game.last_noise,1.3)
		if hunter.hearing > 0.0 and hunter.evidence == game.last_noise:
			heard = true


func cancel_aim() -> void:
	if is_instance_valid(held):
		held.hide()
	if actor==game.player and is_instance_valid(game.gloves):
		game.gloves.gripping = false
	aiming = false
	dots.hide()


func reset() -> void:
	cancel_aim()
	flying = false
	weight.hide()


func step(delta: float) -> void:
	ready_left = maxf(0.0,ready_left-delta)
	if aiming:
		_preview()
	if not flying:
		return
	var end := minf(SEGMENTS*STEP,time+delta)
	while time<end:
		time = minf(end,time+STEP)
		var to := _point(time)
		var hit := _hit(weight.global_position,to)
		if not hit.is_empty():
			_land(hit.position)
			return
		weight.global_position = to
	if time>=SEGMENTS*STEP:
		# A lost weight is recalled. A miss cannot create sound in the void.
		reset()
		ready_left = 3.0
