extends RefCounted
## The two outboard galleries have no overlapping walkable floors. Every
## entrance is flat for the turn. Rendered surfaces are also the colliders.

const Plan = preload("res://scripts/realm_plan.gd")
const Works = preload("res://scripts/record_works.gd")


static func build(parent: Node3D, arena: EyesArena, id: String, side: int, flooring: Material) -> void:
	var m := arena.mats
	var inside: int = Plan.WIDTH[id]
	var outside := inside+Plan.EXTENSION
	var middle := (inside+outside)*0.5*side
	var deck := Plan.landing(id,side)
	var finish := preload("res://scripts/revetment.gd").make(arena,id,deck.y,parent.global_position.x+side*outside)
	var tint := Color(Plan.TINT[id]).lerp(Color("d4d7b8" if side < 0 else "93b8b2"),0.54 if side < 0 else 0.79)
	var span := float(Plan.EXTENSION)
	var wing := Node3D.new()
	wing.name = "Loft" if side < 0 else "Cellar"
	parent.add_child(wing)
	# A solid return wall remains above and below the small record arch.
	for end in [-1,1]:
		arena.box(Vector3(side*(outside+0.5),1.75,end*9),Vector3(1,10.5,14),m.stone,true,wing).material_override = finish
	# The room floor and lintel close the remaining height up to the ceiling.
	for limits: Vector2 in [Vector2(-3.5,deck.y-Works.THICKNESS),Vector2(deck.y+Works.HEIGHT,7.0)]:
		var y := (limits.x+limits.y)*0.5
		arena.box(Vector3(side*(outside+0.5),y,0),Vector3(1,limits.y-limits.x,4),m.stone,true,wing).material_override = finish
	arena.box(Vector3(middle,deck.y-0.18,0),Vector3(span,0.36,Plan.LANDING*2),flooring,true,wing)
	if side > 0:
		arena.box(Vector3(middle,0.6,0),Vector3(span,0.4,Plan.LANDING*2),m.dark,true,wing)
	var rail: Array[Transform3D] = []
	var bulbs: Array[Transform3D] = []
	for end: int in [-1,1]:
		var edge := Vector3(middle,0,end*Plan.RUN)
		var upper := Vector3(middle,deck.y,end*Plan.LANDING)
		var turn := Vector3(middle,-0.18,end*(Plan.RUN+16)*0.5)
		arena.box(turn,Vector3(span,0.36,16-Plan.RUN),flooring,true,wing)
		var slope := -atan(deck.y/(end*(Plan.LANDING-Plan.RUN)))
		var basis := Basis(Vector3.RIGHT,slope)
		var midpoint := (edge+upper)*0.5
		var distance := edge.distance_to(upper)
		var panel := arena.box(midpoint-basis.y*0.18,Vector3(span,0.36,distance),flooring,true,wing)
		panel.basis = basis
		if side > 0:
			# Low ceilings hug the descent. A person standing anywhere on
			# the ramp has enough clearance without needing a crouch input.
			var roof := arena.box(midpoint+Vector3.UP*3.4,Vector3(span,0.35,distance),m.dark,true,wing)
			roof.basis = basis
		for i in 12:
			var at := edge.lerp(upper,(i+0.5)/12.0)
			rail.append(Transform3D(basis.scaled_local(Vector3(span-1.0,0.028,0.078)),at+Vector3.RIGHT*side*0.4))
		for signum: int in [-1,1]:
			var x := deck.x+signum*2.35
			for i in 5:
				var p := edge.lerp(upper,i/4.0)
				rail.append(Transform3D(Basis.from_scale(Vector3(0.055,1.04,0.055)),Vector3(x,p.y+0.51,p.z)))
			for y in [0.25,1.04]:
				rail.append(Transform3D(basis.scaled_local(Vector3(0.078,0.075,distance+0.06)),Vector3(x,midpoint.y+y,midpoint.z)))
			if end == 1 and signum!=side:
				rail.append(Transform3D(Basis.from_scale(Vector3(0.078,0.075,Plan.LANDING*2)),Vector3(x,deck.y+1.04,0)))
		# A practical light at each turn indicates which way is up.
		var turn_lamp := Vector3(deck.x,2.88,end*9.18)
		_fixture(turn_lamp,6.8,rail,bulbs)
		var turn_light := arena.light(turn_lamp-Vector3.UP*0.18,tint,2.72,7.7,wing)
		turn_light.add_to_group("Practical")
		# Overhead girders, return pipes and their brackets recede up the slope.
		for i in 4:
			var z := end*(2.36+1.53*i)
			var roof_y := 6.66 if side < 0 else 0.32+(absf(z)-Plan.LANDING)*Plan.HEIGHT/(Plan.RUN-Plan.LANDING)
			var pos := Vector3(deck.x,roof_y,z)
			rail.append(Transform3D(Basis.from_scale(Vector3(5.2,0.16,0.12)),pos))
			for signum: int in [-1,1]:
				rail.append(Transform3D(Basis.from_scale(Vector3(0.39,0.29,0.16)),pos+Vector3(signum*1.82,-0.09,0)))
		for signum: int in [-1,1]:
			var conduit := Vector3(deck.x+1.82*signum,6.43 if side < 0 else midpoint.y+2.94,midpoint.z)
			var pitch := Basis.IDENTITY if side < 0 else basis
			rail.append(Transform3D(pitch.scaled_local(Vector3(0.25,0.22,4.84 if side < 0 else distance+0.07)),conduit))
			if end == 1:
				conduit.y = 6.43 if side < 0 else 0.14
				conduit.z = 0.0
				rail.append(Transform3D(Basis.from_scale(Vector3(0.25,0.22,4.55)),conduit))
		var label := arena.inscription("UP   /   +2.8" if side < 0 else "DOWN   /   -2.8",
				Vector3(side*(outside-0.08),2.06,end*9.95),Color("decca2"),21,wing)
		label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		label.rotation.y = -side*PI/2
	_fixture(deck+Vector3.UP*2.88,6.8 if side < 0 else 0.4,rail,bulbs)
	arena._place_batch(wing,"Treads",Vector3.ZERO,arena._box_batch(Vector3.ONE,rail),m.iron)
	var lamp := arena.light(deck+Vector3.UP*2.74,tint,3.8,8.4,wing)
	lamp.name = "DeckLamp"
	lamp.add_to_group("Practical")
	var glass := arena.material(tint,0.18,0.0,1.67)
	var tubes := arena._place_batch(wing,"Tubes",Vector3.ZERO,arena._box_batch(Vector3.ONE,bulbs),glass)
	tubes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena.light_column(wing,deck+Vector3.UP*1.48,Vector3(1.04,1.47,1.1),tint)
	arena.ring(deck+Vector3.UP*0.042,1.08,1.15,m.brass,wing)

static func _fixture(at: Vector3, ceiling: float, steel: Array[Transform3D], bulbs: Array[Transform3D]) -> void:
	var drop := ceiling-at.y
	steel.append(Transform3D(Basis.from_scale(Vector3(1.61,0.076,0.37)),at+Vector3.UP*0.075))
	for side: int in [-1,1]:
		var cable := Vector3(side*0.57,drop*0.5,0)
		steel.append(Transform3D(Basis.from_scale(Vector3(0.016,drop,0.016)),at+cable))
		steel.append(Transform3D(Basis.from_scale(Vector3(0.072,0.16,0.35)),at+Vector3.RIGHT*0.738*side))
		steel.append(Transform3D(Basis.from_scale(Vector3(1.53,0.061,0.031)),at+Vector3.BACK*0.174*side))
		bulbs.append(Transform3D(Basis.from_scale(Vector3(1.42,0.054,0.066)),at+Vector3.BACK*0.066*side))
	for i in range(-6,7):
		steel.append(Transform3D(Basis.from_scale(Vector3(0.014,0.016,0.33)),at+Vector3(i*0.107,-0.055,0)))
