extends Node3D
## A side loop carries the completed seal back to the south vestibule.
## Its floor contacts are checked against physical sight, not just map cells.
const Plan = preload("res://scripts/realm_plan.gd")
const Art = preload("res://scripts/realm_art.gd")

var hall
var arena: EyesArena
var id: String
var width: int
var obstacles: Array[Rect2]
var targets: Array[Vector3] = []
var station: Node3D
var plaque: Label3D
var lamps: Array[OmniLight3D] = []
var index := 0
var side := 0
var wing := ""
var crossings := 0


func build(room, realm: String) -> void:
	hall = room
	arena = room.arena
	id = realm
	name = "RealmPassage"
	width = Plan.WIDTH[id]
	obstacles = Plan.walls(id)
	var m := arena.mats
	var tint := Color(Plan.TINT[id])
	# The structural dividing walls and the obstacles along the return paths
	# use the same extents as the map and path planner.
	for rect in obstacles:
		var centre := rect.get_center()
		var height := 7.0 if absf(centre.x) == 11.5 else (2.7 if id == "carnival" else 4.25)
		var size := Vector3(rect.size.x,height,rect.size.y)
		arena.box(Vector3(centre.x,height/2,centre.y),size,m.stone,true,self)
		if height < 7:
			arena.box(Vector3(centre.x,height,centre.y),Vector3(size.x+0.06,0.12,size.z+0.06),m.iron,false,self)
	for direction: int in [-1,1]:
		var lane := direction*(11.5+width)*0.5
		arena.box(Vector3((width+0.5)*direction,3.5,0),Vector3(1,7,32),m.dark,true,self)
		arena.box(Vector3(lane,4.35,0),Vector3(width-11.0,0.4,31),m.iron,true,self)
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
		arena.light(Vector3(lane,3.2,0),tint,2.4,7.5,self)
		for edge in [12.16,float(width)-0.25]:
			arena.box(Vector3(direction*edge,0.025,0),Vector3(0.06,0.04,30),m.brass,false,self)
		_details(direction)
	Art.build(self,arena,id)
	station = Node3D.new()
	add_child(station)
	arena.ring(Vector3.UP*0.095,0.94,1.06,m.cyan,station)
	arena.cylinder(Vector3.UP*0.025,0.92,0.04,m.iron,station)
	plaque = arena.inscription("",Vector3.UP*1.85,Color("d8e6c6"),25,station)
	station.hide()


func _details(direction: int) -> void:
	# Keep the edge dressing out of the walking lane. One GPU batch per side.
	var transforms: Array[Transform3D] = []
	for n in range(-7,8):
		var origin := Vector3(direction*(width-0.09),1.86,n*2)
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
		var margin := wall.grow(0.8)
		for x in range(floori(margin.position.x),ceili(margin.end.x)+1):
			for z in range(floori(margin.position.y),ceili(margin.end.y)+1):
				var cell := centre+Vector2i(x,z)
				if grid.is_in_boundsv(cell) and margin.has_point(Vector2(x,z)):
					grid.set_point_solid(cell)


func begin() -> void:
	index = 0
	side = Plan.signs(id,hall.game.seed_value)[crossings]
	wing = Plan.WINGS[id][0 if side < 0 else 1]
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
	plaque.text = "RETURN" if index == 2 else wing.to_upper()+"  /  "+str(index+1)
	hall.points.assign([{"label":plaque.text,"position":station.position,"lit":true,"danger":false}])
	for i in lamps.size():
		var on_route := index < 2 and i == (0 if side < 0 else 2)+index
		lamps[i].light_energy = 4.3 if on_route else 2.1
		lamps[i].light_color = Color("98ebd0") if on_route else Color(Plan.TINT[id])


func objective() -> String:
	if index == 2:
		return "Return to the south vestibule to start the next trial."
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
	hall.game.soundscape.play_at("checkpoint",station.global_position,0.85+0.12*index,-13)
	arena.spray(station.global_position+Vector3.UP*0.5,Color("a5e0bb"),0.55)
	index += 1
	if index < targets.size():
		_mark()
		return false
	station.hide()
	targets.clear()
	crossings += 1
	return true
