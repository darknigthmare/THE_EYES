extends RefCounted
## Physical solo recovery. A contract and seed select one published exercise.
## No eye observation, hints or attacks can enter this room.

const NAMES := ["SECOND SIGHT","SERVICE DESCENT","THE LEDGER"]
const INSTRUCTIONS := [
	"Match three beats. E as the needle reaches the pale band.",
	"Walk downhill. E on each illuminated landing in order.",
	"Read the clerk's line. E beside each matching stamp in order."
]
const STAMPS := ["BELL","CROWN","BONE"]
var kind := 0
var marks: Array[Vector3] = []
var rings: Array[MeshInstance3D] = []
var sequence := [0,1,2]
var needle: Node3D
var labels: Array[Label3D] = []
var game


func begin(controller) -> void:
	game = controller
	var arena: EyesArena = game.arena
	var room: Node3D = game.punishment_room
	kind = posmod(game.seed_value,3) if game.session_rules.get("kind")=="custom" else 0
	game.punishment_left = 25.0 if kind == 0 else 35.0
	arena.box(Vector3(0,-0.3,0),Vector3(10,0.6,10),arena.mats.dark,true,room)
	for x in [-5,5]:
		arena.box(Vector3(x,3,0),Vector3(0.4,6,10),arena.mats.stone,true,room)
		for y in [0.24,2.4,4.6]:
			arena.box(Vector3(x*0.95,y,0),Vector3(0.15,0.12,9.85),arena.mats.iron,false,room)
	for z in [-5,5]:
		arena.box(Vector3(0,3,z),Vector3(10,6,0.4),arena.mats.stone,true,room)
	arena.box(Vector3(0,6,0),Vector3(10,0.4,10),arena.mats.dark,true,room)
	for i in range(-4,5):
		arena.box(Vector3(i,3,-4.72),Vector3(0.088,6.0,0.13),arena.mats.iron,false,room)
	arena.inscription(NAMES[kind],Vector3(0,2.1 if kind==1 else 4.0,-3.7),Color("d7c5a6"),31,room)
	arena.light(Vector3(0,4.7,1),Color("e9cfaa"),4.0,10,room)
	arena.light(Vector3(0,2.4,-3.5),Color("a8c6ba"),2.5,6.0,room)
	match kind:
		0: _beats(arena,room)
		1: _descent(arena,room)
		2: _ledger(arena,room)
	game.ui.toast("One reprieve. "+INSTRUCTIONS[kind],5.0)
	update()


func _beats(arena: EyesArena, room: Node3D) -> void:
	var center := Vector3(0,2.1,-3.8)
	game.punishment_ring = arena.ring(center,1.15,1.35,arena.mats.amber,room)
	game.punishment_ring.rotation_degrees.x = 90
	needle = Node3D.new()
	room.add_child(needle)
	needle.position = center+Vector3.BACK*0.15
	arena.box(Vector3(0,0.56,0),Vector3(0.07,1.23,0.1),arena.mats.bone,false,needle)
	for i in 40:
		var tick := Node3D.new()
		room.add_child(tick)
		tick.position = center
		tick.rotation.z = -TAU*i/40.0
		var safe := i>=24 and i<=36
		arena.box(Vector3(0,1.44,0),Vector3(0.115 if safe else 0.044,0.18 if safe else 0.08,0.052),
			arena.mats.cyan if safe else arena.mats.iron,false,tick)


func _descent(arena: EyesArena, room: Node3D) -> void:
	var ramp := arena.box(Vector3(0,0.79,0),Vector3(8.9,0.2,9.75),arena.mats.iron,true,room)
	ramp.rotation.x = -atan(0.18)
	game.player.global_position.y = room.global_position.y+1.48
	game.player.pitch = -0.5
	game.player.head.rotation.x = game.player.pitch
	for side in [-1,1]:
		arena.box(Vector3(4.3*side,0.72,0),Vector3(0.15,1.45,9.6),arena.mats.brass,true,ramp)
	for i in 3:
		var local := Vector3([-1.42,2.1,-1.42][i],0.125,1.12-i*2.34)
		arena.cylinder(local-Vector3.UP*0.012,1.0,0.024,arena.mats.dark,ramp)
		for j in 8:
			var bolt := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/8)*0.82
			arena.cylinder(local+bolt,0.036,0.02,arena.mats.iron,ramp)
		var ring := arena.ring(local,0.91,0.97,arena.mats.amber,ramp)
		rings.append(ring)
		marks.append(ring.global_position)
		labels.append(arena.inscription("0%d"%(i+1),local+Vector3.UP*0.72,Color("d0c3ac"),22,ramp))
	for i in 18:
		arena.box(Vector3(0,0.105,i*0.51-4.34),Vector3(8.37,0.012,0.09),arena.mats.dark,false,ramp)


func _ledger(arena: EyesArena, room: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = game.seed_value
	sequence[0] = rng.randi_range(0,2)
	sequence[1] = (sequence[0]+rng.randi_range(1,2))%3
	sequence[2] = 3-sequence[0]-sequence[1]
	arena.inscription(_clue(),Vector3(0,2.6,-4.05),Color("bfddd0"),25,room)
	for i in 3:
		var center := Vector3(2.6*i-2.6,0,-1.7)
		arena.box(center+Vector3.UP*0.51,Vector3(0.69,1.02,0.69),arena.mats.iron,true,room)
		for h in [0.09,0.16,0.92]:
			arena.box(center+Vector3.UP*h,Vector3(0.742,0.042,0.742),arena.mats.brass,false,room)
		arena.box(center+Vector3(0,0.6,0.35),Vector3(0.55,0.3,0.022),arena.mats.brass,false,room)
		for x in [-0.225,0.225]:
			arena.sphere(center+Vector3(x,0.6,0.37),0.033,arena.mats.iron,room)
		arena.cylinder(center+Vector3.UP*1.1,0.33,0.16,arena.mats.brass,room)
		var teeth := i+2
		for j in teeth:
			arena.cylinder(center+Vector3(0.13*(j-(teeth-1)*0.5),1.31,0),0.041,0.3,arena.mats.bone,room)
		marks.append(room.to_global(center))
		rings.append(arena.ring(center+Vector3.UP*0.018,0.78,0.83,arena.mats.amber,room))
		labels.append(arena.inscription(STAMPS[i],center+Vector3.UP*1.78,Color("d0c3ac"),18,room))


func _clue() -> String:
	return "%s   /   %s   /   %s" % [STAMPS[sequence[0]],STAMPS[sequence[1]],STAMPS[sequence[2]]]


func _in_band() -> bool:
	var beat: float = fmod(game.punishment_beat,2.0)
	return beat >= 1.2 and beat <= 1.8


func _nearest() -> int:
	var pos: Vector3 = game.player.global_position
	for i in marks.size():
		if pos.distance_to(marks[i]) <= (1.1 if kind == 1 else 1.38) and game.player.is_on_floor():
			return i
	return -1


func confirm() -> bool:
	if kind==0:
		return _in_band()
	var near := _nearest()
	if near<0 or near != sequence[game.punishment_hits]:
		return false
	game.soundscape.play_at("stamp" if kind==2 else "ratchet",marks[near],0.92,-9)
	return true


func update() -> void:
	var hits: int = game.punishment_hits
	var offer := ""
	if kind==0:
		if not game.player.motion_reduced:
			needle.rotation.z = -TAU*fmod(game.punishment_beat,2.0)*0.5
		else:
			needle.hide()
		game.punishment_ring.material_override = game.arena.mats.cyan if _in_band() else game.arena.mats.amber
		offer = "[ E ]  NOW — GREEN" if _in_band() else "Wait for the green ring"
	else:
		var near := _nearest()
		for i in rings.size():
			var done := sequence.find(i)<hits
			var lit: bool = kind==1 and sequence[hits]==i
			rings[i].material_override = game.arena.mats.bone if done else (game.arena.mats.cyan if lit else game.arena.mats.amber)
			labels[i].modulate = Color("98e7d2") if lit else Color("d0c3ac")
			if done:
				labels[i].text = "SEALED"
		if kind==1:
			offer = "Step on landing 0%d"%(hits+1)
			if near==sequence[hits]:
				offer = "[ E ]  Secure landing"
		else:
			offer = _clue()+"   /   "+("Approach a stamp" if near<0 else "[ E ]  Stamp "+STAMPS[near])
	game.active_hint = "%s  /  %d of 3\n%s  ·  %ds remaining" % [NAMES[kind],hits,offer,ceili(game.punishment_left)]


func return_anchor(spawn: Vector3) -> Vector3:
	# The original anchor wins ties. Reject missing floors, occupied volumes
	# and active rings, then maximize separation from pursuing creatures.
	var anchor := Vector3.INF
	var clearance := -INF
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	for distance in [0.0,2.4,4.2,6.4]:
		for i in (1 if distance==0.0 else 8):
			var at := spawn+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8)*float(distance)
			var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.5,at-Vector3.UP*0.4,1))
			if floor_hit.is_empty() or floor_hit.normal.y<0.92 or not game.player.can_stand(floor_hit.position,true):
				continue
			at = floor_hit.position
			if distance>0 and not game.has_sight(spawn+Vector3.UP,at+Vector3.UP):
				continue
			var margin := 6.0
			for j in game.traps.size():
				if game.traps[j].state in ["warning","active"]:
					margin = minf(margin,at.distance_to(game.trap_points[j])-3.4)
			for shadow in game.shadows:
				margin = minf(margin,at.distance_to(shadow.node.global_position)-1.0)
			if margin>=5.0:
				return at
			if margin>clearance:
				clearance = margin
				anchor = at
	return anchor
