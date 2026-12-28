extends Node3D
## A side loop carries the completed seal back to the south vestibule.
## Its floor contacts are checked against physical sight, not just map cells.
const Plan = preload("res://scripts/realm_plan.gd")
const Gallery = preload("res://scripts/realm_gallery.gd")
const Barrier = preload("res://scripts/breakaway.gd")
const Wing = preload("res://scripts/record_wing.gd")
var rooms: Array[Wing] = []
const Art = preload("res://scripts/realm_art.gd")

var hall
var arena: EyesArena
var id: String
var width: int
var gates := {}
var shortcut := false
var floor_name := ""
var flooring := ShaderMaterial.new()
var finish: ShaderMaterial
var obstacles: Array[Rect2]
var targets: Array[Vector3] = []
var station: Node3D
var plaque: Label3D
var arrow: MeshInstance3D
var lamps: Array[OmniLight3D] = []
var index := 0
var side := 0
var wing := ""
var crossings := 0
var casts: Array[Transform3D] = []
var near_casts := false
var _cast_batch: MultiMesh
var _cast_radii := PackedFloat32Array()
var _cast_mask := -1
const Masks = preload("res://scripts/hunter_wardrobe.gd")


func build(room, realm: String) -> void:
	hall = room
	arena = room.arena
	id = realm
	name = "RealmPassage"
	var inside: int = Plan.WIDTH[id]
	width = inside+Plan.EXTENSION+Wing.Plan.DEPTH
	obstacles = Plan.walls(id)
	var m := arena.mats
	flooring.shader = preload("res://assets/materials/deck.gdshader")
	flooring.set_shader_parameter("pattern",{"carnival":0,"archive":1,"dollhouse":2,"void":3}[id])
	flooring.set_shader_parameter("patina",m.floor.albedo_texture)
	flooring.set_shader_parameter("relief",m.floor.normal_texture)
	flooring.set_shader_parameter("wear",m.floor.ao_texture)
	finish = preload("res://scripts/revetment.gd").make(arena,id)
	var tint := Color(Plan.TINT[id])
	# The structural dividing walls and the obstacles along the return paths
	# use the same extents as the map and path planner.
	for rect in obstacles:
		var centre := rect.get_center()
		var top := 7.0 if absf(centre.x) == 11.5 else 4.45
		var bottom := -3.4 if centre.x > inside else 0.0
		var size := Vector3(rect.size.x,top-bottom,rect.size.y)
		arena.box(Vector3(centre.x,(top+bottom)/2.0,centre.y),size,m.stone,true,self).material_override = finish
	for direction: int in [-1,1]:
		var lane := direction*(12.0+inside)*0.5
		Gallery.build(self,arena,id,direction,flooring)
		var gate := Barrier.new()
		add_child(gate)
		gate.build(arena,Plan.barricade(id,direction))
		obstacles.append(gate.footprint)
		gates[direction] = gate
		arena.box(Vector3(lane,3.4,0),Vector3(Plan.GATE_WIDTH,1.8,0.7),m.dark,true,self)
		arena.box(Vector3(lane,4.35,0),Vector3(inside-12.0,0.4,31),m.iron,true,self)
		var corridor: String = Plan.WINGS[id][0 if direction < 0 else 1]
		for z in [-Plan.APERTURE,Plan.APERTURE]:
			var frame := Vector3(direction*11.5,5.25,z)
			arena.box(frame,Vector3(1.05,3.5,5),m.dark,true,self)
			arena.box(frame-Vector3.UP*1.72,Vector3(1.22,0.12,5.15),m.brass,false,self)
			var signpost := arena.inscription(corridor.to_upper(),Vector3(direction*10.86,3.99,z),tint,25,self)
			signpost.visibility_range_begin = 5.0
			signpost.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			signpost.rotation.y = -direction*PI/2
			var lamp := arena.light(Vector3(lane,3.2,z),tint,2.1,8.0,self)
			lamps.append(lamp)
			arena.box(Vector3(lane,4.1,z),Vector3(1.6,0.14,0.35),m.enamel,false,self)
			arena.light_column(self,Vector3(lane,2.0,z),Vector3(1.3,2.0,1.1),tint)
			arena.ring(Vector3(lane,0.04,z),1.08,1.15,m.brass,self)
		for end in [-1,1]:
			var sconce := Vector3(lane,2.37,0.44*end)
			arena.box(sconce,Vector3(0.58,0.12,0.16),m.iron,false,self)
			arena.box(sconce-Vector3.UP*0.063,Vector3(0.49,0.067,0.17),m.amber,false,self)
			var bulb := arena.light(sconce+Vector3(0,-0.29,end*0.79),Color("e1ac79"),1.71,4.35,self)
			bulb.add_to_group("Practical")
		for edge in [12.16,float(inside)-0.25]:
			arena.box(Vector3(direction*edge,0.025,0),Vector3(0.06,0.04,30),m.brass,false,self)
		_details(direction)
		var room_wing := Wing.new()
		add_child(room_wing)
		room_wing.build(self,direction)
		rooms.append(room_wing)
	casts = Art.build(self,arena,id)
	if not casts.is_empty():
		_cast_batch = get_node("Porcelain").multimesh
		var bounds := _cast_batch.mesh.get_aabb().merge(Masks.mask("Reflection",1).get_aabb())
		for i in casts.size():
			var frame := casts[i]
			var box := frame*bounds
			# Enclose both moulds around the pivot, even on a tilted mount.
			_cast_radii.append((box.get_center()-frame.origin).length()+0.5*box.size.length()+0.04)
	station = Node3D.new()
	add_child(station)
	arrow = Art.return_plate(station,arena,id)
	plaque = arena.inscription("",Vector3.UP*1.85,Color("d8e6c6"),25,station)
	station.hide()


# These casts share one MultiMesh and cast no shadows. Geometry wholly
# outside the current view cannot contribute to this draw. Keep the original
# transforms to restore the full set when a spectator changes cameras.
func _update_casts(local: Vector3, camera: Camera3D) -> void:
	var planes: Array[Plane] = []
	if camera!=null:
		planes = camera.get_frustum()
	var close := false
	var distance := 8.8 if near_casts else 7.5
	var mask := 0
	for i in casts.size():
		var center := to_global(casts[i].origin)
		var outside := false
		for plane in planes:
			if plane.distance_to(center)>_cast_radii[i]:
				outside = true
				break
		if outside:
			continue
		mask |= 1<<i
		if casts[i].origin.distance_squared_to(local)<distance*distance:
			close = true
	if mask!=_cast_mask:
		_cast_mask = mask
		var count := 0
		for i in casts.size():
			if mask & (1<<i):
				_cast_batch.set_instance_transform(count,casts[i])
				count += 1
		_cast_batch.visible_instance_count = count
	if close!=near_casts:
		near_casts = close
		_cast_batch.mesh = Masks.mask("Reflection",1 if close else 2)


func update_visibility(observer: Vector3, camera: Camera3D = null) -> void:
	var local := to_local(observer)
	if not casts.is_empty():
		_update_casts(local,camera)
	for room in rooms:
		var details := room.works.furnishings
		var exposed := room.plan.entrance_visible(local,Wing.Works.HEADROOM)
		if details.visible!=exposed:
			details.visible = exposed


func _details(direction: int) -> void:
	# Keep the edge dressing out of the walking lane. One GPU batch per side.
	var transforms: Array[Transform3D] = []
	for n in range(-3,4):
		var origin := Vector3(direction*(Plan.WIDTH[id]-0.09),1.86,n*2)
		match id:
			"carnival":
				var tilt := Basis(Vector3.RIGHT,0.32 if n%2 else -0.32)
				transforms.append(Transform3D(tilt*Basis.from_scale(Vector3(0.12,4,0.11)),origin))
			"archive":
				for y in range(7):
					transforms.append(Transform3D(Basis.from_scale(Vector3(0.18,0.44,1.92)),origin+Vector3.UP*(y-3)*0.51))
			"dollhouse":
				for j in 3:
					transforms.append(Transform3D(Basis.from_scale(Vector3(0.15,3.8,0.61)),origin+Vector3.BACK*(j-1)*0.66))
			"void":
				var pillar := Basis.from_scale(Vector3(0.17,2.8+cos(n)*0.86,0.31))
				transforms.append(Transform3D(pillar,origin))
	arena._place_batch(self,"Wing%d" % direction,Vector3.ZERO,arena._box_batch(Vector3.ONE,transforms),arena.mats.iron)


func mark_grid(grid: AStarGrid2D, centre: Vector2i) -> void:
	for wall in obstacles:
		_mark_wall(grid,centre,wall,true)


func _mark_wall(grid: AStarGrid2D, centre: Vector2i, wall: Rect2, solid: bool) -> void:
	var margin := wall.grow(0.8)
	for x in range(floori(margin.position.x),ceili(margin.end.x)+1):
		for z in range(floori(margin.position.y),ceili(margin.end.y)+1):
			var cell := centre+Vector2i(x,z)
			if grid.is_in_boundsv(cell) and margin.has_point(Vector2(x,z)):
				grid.set_point_solid(cell,solid)


# The floor of a wing has a single elevation at each map cell. This is
# also the reference for an AI cast that has no camera ray to snap to.
func floor_height(world: Vector3) -> float:
	var point := to_local(world)
	if absf(point.x)>=Plan.WIDTH[id]+Plan.EXTENSION:
		return -signf(point.x)*Plan.HEIGHT
	if absf(point.x) < Plan.WIDTH[id]:
		return 0.0
	var fraction := clampf(inverse_lerp(Plan.RUN,Plan.LANDING,absf(point.z)),0.0,1.0)
	return -signf(point.x)*Plan.HEIGHT*fraction


func room_at(actor: EyesSurvivor, margin := 0.0) -> Wing:
	if actor!=null and actor.active and not actor.eliminated:
		for room in rooms:
			if room.in_area(actor.global_position,margin):
				return room
	return null


func cargo(actor: EyesSurvivor) -> Node3D:
	for room in rooms:
		if room.held>=0:
			return room.cargo(actor)
	return null


func drop(actor: EyesSurvivor, reclaim := false) -> bool:
	for room in rooms:
		if room.release(actor,reclaim):
			return true
	return false


func can_break(actor: EyesSurvivor) -> bool:
	if index != 1 or shortcut or targets.is_empty() or get_tree().paused:
		return false
	if actor == null or actor.eliminated or actor.downed or not actor.active:
		return false
	if actor != hall.game.inspection.operator or not gates[side].closed:
		return false
	var gate: Barrier = gates[side]
	var local := gate.to_local(actor.global_position)
	var face := gate.to_global(Vector3(0,1.1,signf(local.z)*0.19))
	return absf(local.x) < 1.28 and absf(local.y) < 0.55 and absf(local.z) < 1.95 and hall.game.has_sight(actor.target_point(),face)


func break_boards(actor: EyesSurvivor) -> bool:
	if not can_break(actor):
		return false
	var gate: Barrier = gates[side]
	gate.collapse(arena.reduced_motion)
	var game = hall.game
	shortcut = true
	obstacles.erase(gate.footprint)
	hall.cover.erase(gate.footprint)
	var centre := Vector2i(int(hall.position.x),int(hall.position.z))
	_mark_wall(game.navigation,centre,gate.footprint,false)
	mark_grid(game.navigation,centre)
	game.ui.map_route.clear()
	for data in game.bots:
		data.repath = 0.0
	targets[index] = gate.position
	_mark()
	var point := gate.global_position+Vector3.UP
	game._report_noise(point,1.4)
	game.last_noise = point
	game.noise_memory = 7.0
	game.soundscape.play_at("splinter",point,1.0,-7)
	arena.spray(point,Color("89613f"),0.77,true)
	game.ui.toast("The boards give way. Something heard you.",2.7)
	return true


func begin() -> void:
	index = 0
	side = Plan.signs(id,hall.game.seed_value)[crossings]
	wing = Plan.WINGS[id][0 if side < 0 else 1]
	floor_name = Plan.FLOORS[id][0 if side < 0 else 1]
	shortcut = false
	targets = Plan.route(id,side)
	for fixture in hall.fixtures:
		fixture.root.hide()
	for rail in hall.rails:
		rail.hide()
	if hall.sled != null:
		hall.sled.hide()
	station.show()
	_mark()


func _mark() -> void:
	station.position = targets[index]
	arrow.hide()
	if index+1 < targets.size() and hall.game.mode != "eye":
		# Point along the first walkable segment, not through the divider.
		var path: PackedVector2Array = hall.game._path(station.global_position,to_global(targets[index+1]))
		if path.size() > 1:
			var heading := path[mini(3,path.size()-1)]-path[0]
			arrow.rotation.y = atan2(-heading.x,-heading.y)
			arrow.show()
	plaque.text = [wing.to_upper()+"  /  N","BREACH" if shortcut else floor_name.to_upper(),wing.to_upper()+"  /  S","RETURN"][index]
	hall.points.assign([{"kind":"plate","label":plaque.text,"position":station.position,"lit":true,"danger":false}])
	for i in lamps.size():
		var on_route := index in [0,2] and i == (0 if side < 0 else 2)+(1 if index == 2 else 0)
		lamps[i].light_energy = 4.3 if on_route else 2.1
		lamps[i].light_color = Color("98ebd0") if on_route else Color(Plan.TINT[id])


func objective() -> String:
	if index == 3:
		return "Return to the south vestibule to start the next trial."
	if index == 1:
		if shortcut:
			return "Step through the broken boards."
		var grade := "Climb" if side < 0 else "Descend"
		return "%s   /   %s\n%s the outer ramp or find a weak panel." % [wing,floor_name,grade]
	var compass := "WEST" if side < 0 else "EAST"
	var gate := "north" if index == 0 else "south"
	return "%s  /  %s\nStep on the %s plate. TAB shows the route." % [compass,wing,gate]


func arrive(actor: EyesSurvivor) -> bool:
	if actor == null or actor.eliminated or actor.downed or not actor.active or get_tree().paused:
		return false
	if actor.global_position.distance_to(station.global_position) > 1.15:
		return false
	if not hall.game.has_sight(actor.target_point(),station.global_position+Vector3.UP*0.6):
		return false
	hall.game.soundscape.play_at(EyesSoundscape.PLATE_FINISH[id],station.global_position,0.94+0.04*index,-9)
	arena.spray(station.global_position+Vector3.UP*0.5,Color("a5e0bb"),0.55)
	index += 1
	if index < targets.size():
		_mark()
		return false
	station.hide()
	targets.clear()
	crossings += 1
	return true
