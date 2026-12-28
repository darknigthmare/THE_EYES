extends RefCounted
## The two shoulders and their overhead shade belong to the south pump.
## Only the director owns timers. One collision volume follows the leading
## edge of the twenty slats, above a standing or jumping character's head.

const DURATION = TrialDirector.RUN
const TITLES := ["CLUTCH","SHADE"]
const RADIUS := 1.44
const SLATS := 20
const PITCH := .225
const FEED := .065
const HEIGHT := 3.716
const DEPLOY := .55
const WIDTH := 3.162
const AXLE := Vector3(1.055,1.692,.406)
var housing: MeshInstance3D
var handles: Array[MeshInstance3D] = []
var lights: Array[MeshInstance3D] = []
var curtain: MultiMeshInstance3D
var roof: StaticBody3D
var lamp: OmniLight3D
var box := BoxShape3D.new()
var length := -1.
var states := [-1,-1]
var metal: Material
var hot: Material
var cold: Material


static func centre(index: int) -> Vector3:
	return EyesArena.STATIONS.relay + Vector3(-AXLE.x if index==0 else AXLE.x,0,AXLE.z)


static func side(at: Vector3) -> int:
	var local: Vector3 = at-EyesArena.STATIONS.relay
	if absf(local.x)<1.12 or local.z<-.28:
		return -1
	var index := 0 if local.x<0. else 1
	return index if at.distance_squared_to(centre(index))<=RADIUS*RADIUS else -1


static func lever_at(game, actor: EyesSurvivor) -> int:
	if game.director.trial_for_slot("relay")!="relay" or game.director.seals.relay or game.director.training:
		return -1
	var id := side(actor.global_position)
	if id<0 or actor.guarding or not game.trial_world._within(actor,centre(id),RADIUS):
		return -1
	return id


static func prompt(d: TrialDirector, i: int) -> String:
	if d.lever_time(i)>0.:
		return "%s   /   %.1f s left"%[TITLES[i],d.lever_time(i)]
	if d.levers[i]>0.:
		return "%s   /   Resetting  %d s"%[TITLES[i],ceili(d.levers[i])]
	if i==0:
		return "CLUTCH   /   Brace in use" if d.brace_left>0. else "[ E ]  Lock loose work for 6 s"
	return "[ E ]  Draw the overhead shade for 7.5 s"


static func wheel(d: TrialDirector) -> String:
	var info := "[ HOLD E ]  Turn wheel   /   %d%%"%int(d.relay_progress*100)
	for i in 2:
		var left := d.lever_time(i)
		if left>0.:
			info += "   %s %d s"%[TITLES[i],ceili(left)]
	return info


func build(arena, works, pump: Node3D) -> void:
	housing = works.mount(pump,preload("res://assets/works/auxiliaries.res"),"Auxiliaries")
	metal = arena.mats.iron
	hot = arena.mats.amber
	cold = arena.mats.cyan
	for i in 2:
		var sign_x := float(2*i-1)
		var pin: MeshInstance3D = works.mount(housing,preload("res://assets/works/lever.res"),TITLES[i],AXLE*Vector3(sign_x,1,1))
		handles.append(pin)
		var light: MeshInstance3D = arena.sphere(Vector3(sign_x*AXLE.x,2.088,.276),.043,metal,housing)
		light.scale.z = .54
		light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(light.mesh as SphereMesh).radial_segments = 12
		(light.mesh as SphereMesh).rings = 6
		lights.append(light)
	lamp = arena.light(Vector3(-.05,3.368,1.103),Color("ffdbad"),1.,2.94,housing)
	lamp.name = "TaskLight"
	lamp.shadow_enabled = false
	lamp.omni_attenuation = .85
	var blades := MultiMesh.new()
	blades.mesh = preload("res://assets/works/slat.res")
	blades.transform_format = MultiMesh.TRANSFORM_3D
	blades.instance_count = SLATS
	blades.visible_instance_count = 0
	blades.custom_aabb = AABB(Vector3(-1.7,HEIGHT-.1,FEED-PITCH),Vector3(3.4,.2,PITCH*(SLATS+1)))
	curtain = MultiMeshInstance3D.new()
	curtain.name = "VenetianShade"
	curtain.multimesh = blades
	curtain.material_override = works.cast
	housing.add_child(curtain)
	var shape := CollisionShape3D.new()
	shape.shape = box
	roof = StaticBody3D.new()
	roof.name = "PumpShade"
	roof.collision_layer = 0
	roof.collision_mask = 0
	roof.add_child(shape)
	arena.add_child(roof)
	reset()


func reset() -> void:
	states = [-1,-1]
	for i in 2:
		handles[i].rotation.z = .52*(1-2*i)
		lights[i].material_override = cold
	_set_length(0.)


func _set_length(metres: float) -> void:
	if length==metres:
		return
	length = metres
	lamp.visible = metres>0.
	lamp.light_energy = 1.19*smoothstep(0.,1.314,metres)
	var count := clampi(ceili(metres/PITCH),0,SLATS)
	roof.collision_layer = 1 if count>0 else 0
	curtain.visible = count>0
	curtain.multimesh.visible_instance_count = count
	if count==0:
		return
	for i in count:
		var z := FEED+metres-PITCH*(i+.5)
		curtain.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(0,HEIGHT,z)))
	box.size = Vector3(WIDTH,.04,maxf(.001,metres))
	roof.position = EyesArena.STATIONS.relay+Vector3(0,HEIGHT,FEED+metres*.5)


func read(d: TrialDirector, reduced: bool) -> void:
	if d.seals.relay or d.training or not housing.is_visible_in_tree() or not d.is_live():
		if length>0. or states[0]!=-1 or states[1]!=-1:
			reset()
		return
	for i in 2:
		var left := d.lever_time(i)
		var state := 2 if left>0 else (1 if d.levers[i]>0 else 0)
		if state!=states[i]:
			lights[i].material_override = [cold,metal,hot][state]
			states[i] = state
		var pull := 1. if left>0 else 0.
		if not reduced:
			pull = smoothstep(0.,.23,left)*smoothstep(0.,.19,DURATION[i]-left)
		var rotation := lerpf(.52,-1.92,pull)*(1-2*i)
		if not is_equal_approx(handles[i].rotation.z,rotation):
			handles[i].rotation.z = rotation
	var open := d.lever_time(1)
	var fraction := smoothstep(0.,DEPLOY,open)*smoothstep(0.,DEPLOY,DURATION.y-open)
	_set_length(PITCH*SLATS*fraction)


# Only a spare operator may leave the wheel for a lever. Judge from
# observable danger at the pump, never from future commands or cooldowns
# belonging to the Eye. Stay off adjacent plates.
static func support(game, data: Dictionary) -> bool:
	var d: TrialDirector = game.director
	var actor: EyesSurvivor = data.actor
	var hub: Vector3 = EyesArena.STATIONS.relay
	if d.seals.relay or actor.global_position.distance_squared_to(hub)>8.*8.:
		return false
	var rewinding := false
	for i in [2,3]:
		var plate: Dictionary = game.traps[i]
		if plate.state=="warning" and plate.get("kind")=="rewind":
			rewinding = true
	var threatened := false
	var operator := false
	for ally: EyesSurvivor in game.actors:
		if actor==ally or ally.downed or ally.eliminated or ally.guarding:
			continue
		var distance := ally.global_position.distance_squared_to(hub)
		if distance>=3.*3. or side(ally.global_position)>=0:
			continue
		if not game.has_sight(actor.target_point(),ally.target_point()):
			continue
		operator = true
		if ally.gaze>10. or game.player_seen and ally==game.player:
			threatened = true
	var i := -1
	if rewinding and d.can_rewind() and d.levers.x<=0.:
		i = 0
	elif operator and threatened and d.eye_socket==2 and d.levers.y<=0.:
		i = 1
	if i<0:
		return false
	for other in game.bots:
		if other.actor!=actor and other.task=="lever" and other.get("lever")==i and not other.actor.downed and not other.actor.eliminated:
			return false
	data.task = "lever"
	data.lever = i
	data.target = centre(i)+Vector3((2*i-1)*.84,0,.62)
	data.think = .3
	return true
