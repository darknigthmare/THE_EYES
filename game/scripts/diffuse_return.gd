extends RefCounted
## Low-rate, single-bounce approximation for the Compatibility renderer.
## Each return samples a visible surface under a real fixture. No light
## participates in sight, threat, concealment or the noise simulation.

const SLOTS := 2
const STEP := 0.18
const TESTS := 4
const DISTANCE := 13.0
const FLOOR := {
	"archive":Color("83948b"),"carnival":Color("b38f6b"),
	"dollhouse":Color("ab7660"),"void":Color("82929c")
}
var lights: Array[SpotLight3D] = []
var sources: Array[Light3D] = []
var weights: Array[float] = []
var next := -1.0
var enabled := false
var queries := 0


func configure(parent: Node3D, active: bool) -> void:
	enabled = active
	if not active:
		reset()
		return
	if lights.is_empty():
		for i in SLOTS:
			var light := SpotLight3D.new()
			light.name = "DiffuseReturn%d"%i
			light.light_energy = 0.0
			light.light_specular = 0.0
			light.light_volumetric_fog_energy = 0.0
			light.spot_range = 4.15
			light.spot_angle = 77.0
			light.spot_angle_attenuation = 0.62
			light.shadow_enabled = false
			light.hide()
			parent.add_child(light)
			lights.append(light)
			sources.append(null)
			weights.append(0.0)
	next = -1.0


func reset() -> void:
	for i in lights.size():
		lights[i].hide()
		lights[i].light_energy = 0.0
		sources[i] = null
		weights[i] = 0.0
	next = -1.0
	queries = 0


func _sample(space: PhysicsDirectSpaceState3D, eye: Vector3, lamp: Light3D, realm: String) -> Dictionary:
	var origin := lamp.global_position
	var radius: float = lamp.spot_range if lamp is SpotLight3D else lamp.omni_range
	queries += 1
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin,origin+Vector3.DOWN*radius,1))
	if hit.is_empty() or hit.normal.y<0.7:
		return {}
	var contact: Vector3 = hit.position+hit.normal*0.095
	var distance := contact.distance_to(origin)
	if distance<0.57 or distance>=radius:
		return {}
	queries += 1
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,contact,1)).is_empty():
		return {}
	var mesh := hit.collider.get_parent() as MeshInstance3D
	var albedo := Color("778584")
	if mesh!=null:
		if mesh.material_override is StandardMaterial3D:
			albedo = mesh.material_override.albedo_color
		elif mesh.material_override is ShaderMaterial:
			albedo = FLOOR.get(realm,albedo)
	# Diffuse reflection, no fake specular highlight at floor level.
	var falloff := 1.0-pow(distance/radius,2.0)
	var weight: float = 0.18*hit.normal.y*falloff*falloff
	var reflected := lamp.light_color*albedo
	return {"origin":contact,"tint":reflected,"normal":hit.normal,"weight":weight}


func _choose(camera: Camera3D, fixtures: Array[Light3D], realm: String) -> void:
	var eye := camera.global_position
	var space := camera.get_world_3d().direct_space_state
	var ranking := {}
	for lamp in fixtures:
		if not is_instance_valid(lamp) or not lamp.is_visible_in_tree() or lamp.light_energy<=0.0:
			continue
		var offset := lamp.global_position-eye
		if offset.length_squared()>DISTANCE*DISTANCE:
			continue
		# Prefer stable contacts and the forward hemisphere. A camera can
		# look at a pool of light without seeing the ceiling fitting itself.
		var away := maxf(offset.dot(camera.global_basis.z),0.0)
		var cost := offset.length_squared()+away*away*2.0
		ranking[lamp] = cost*(0.78 if lamp in sources else 1.0)
	var order := ranking.keys()
	order.sort_custom(func(a,b): return ranking[a]<ranking[b])
	var chosen := {}
	for i in mini(TESTS,order.size()):
		var sample := _sample(space,eye,order[i],realm)
		if not sample.is_empty():
			chosen[order[i]] = sample
		if chosen.size()>=SLOTS:
			break
	for i in lights.size():
		if not chosen.has(sources[i]):
			weights[i] = 0.0
			if lights[i].light_energy<0.015 or not is_instance_valid(sources[i]):
				sources[i] = null
				lights[i].hide()
	for lamp in chosen:
		var slot := sources.find(lamp)
		if slot<0:
			slot = sources.find(null)
		if slot<0:
			continue
		var sample: Dictionary = chosen[lamp]
		sources[slot] = lamp
		weights[slot] = sample.weight
		var light := lights[slot]
		light.global_position = sample.origin
		light.look_at(sample.origin+sample.normal,Vector3.FORWARD)
		light.light_color = sample.tint
		light.show()


func step(now: float, delta: float, view: Camera3D, fixtures: Array[Light3D], realm: String) -> void:
	queries = 0
	if not enabled:
		return
	if now>=next:
		_choose(view,fixtures,realm)
		next = now+STEP
	for i in lights.size():
		var lamp := sources[i]
		var energy := lamp.light_energy*weights[i] if is_instance_valid(lamp) and lamp.is_visible_in_tree() else 0.0
		var light := lights[i]
		light.light_energy = lerpf(light.light_energy,energy,1.0-exp(-delta*15.0))
		if energy==0.0 and light.light_energy<0.01:
			light.hide()
