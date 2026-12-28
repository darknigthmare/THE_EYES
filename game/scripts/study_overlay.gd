extends RefCounted
## Opt-in instruments for offline drills. The same fixtures, reach rules and
## cover tests run with or without these markings. Never read a puzzle answer.

const Tools = preload("res://scripts/third_world.gd")
const STEP := 1.0/15.0
const HINTS := {
	"vault_read":"Memory desk","vault_deposit":"Cradle","vault_pickup":"Shelf",
	"ember_pickup":"Ember","ritual_light":"Vessel","clock_turn":"Lever","clock_confirm":"Clock",
	"light_align":"Lamp","light_pickup":"Cell","strings_read":"Clue","strings_cut":"Rope",
	"chimes_read":"Score","chimes_strike":"Bell"
}
var panel: Panel
var heading: Label
var readout: Label
var footer: Label
var marks: Node3D
var rings: Array[MeshInstance3D] = []
var circle: ImmediateMesh
var enabled := false
var next := 0.0
var state := {}


func build(ui) -> void:
	panel = ui.panel(ui.hud,Vector2(36,408),Vector2(345,139),Color("0c191af0"),Color("526763"))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading = ui.label(panel,"",Vector2(16,12),Vector2(313,25),14,ui.GOLD,ui.mono_font)
	readout = ui.label(panel,"",Vector2(16,45),Vector2(313,59),17,ui.PAPER)
	footer = ui.label(panel,"",Vector2(16,108),Vector2(313,21),13,ui.MINT,ui.mono_font)
	panel.hide()


func reset() -> void:
	if is_instance_valid(marks):
		marks.hide()
		marks.queue_free()
		marks = null
	rings.clear()
	circle = null
	panel.hide()
	enabled = false
	state.clear()


func toggle(game) -> bool:
	if not game.director.is_live() and not game.director.training:
		return false
	if game.direct.active or (not game.director.is_practice() and game.lesson==null) or game.director.phase=="ended" or game.echo_open or game.get_tree().paused:
		return false
	if enabled:
		reset()
	else:
		marks = Node3D.new()
		game.add_child(marks)
		circle = _band(0.885 if game.lesson!=null else 0.971)
		enabled = true
		next = 0.0
		step(game,0.0)
	return true


func _band(inner: float) -> ImmediateMesh:
	# Two triangles per segment. Leave a small interval between the engraved
	# segments so the footprint remains distinct in a monochrome view.
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		var a := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/48.0)
		var b := Vector3.RIGHT.rotated(Vector3.UP,(i+0.78)*TAU/48.0)
		for point in [a,b,a*inner,a*inner,b,b*inner]:
			mesh.surface_add_vertex(point)
	mesh.surface_end()
	return mesh


func _ring(point: Vector3, radius: float, color: Color, normal := Vector3.UP) -> void:
	var index: int = state.rings.size()
	if index>=rings.size():
		var ink := StandardMaterial3D.new()
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.cull_mode = BaseMaterial3D.CULL_DISABLED
		var disc := MeshInstance3D.new()
		disc.mesh = circle
		disc.material_override = ink
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marks.add_child(disc)
		rings.append(disc)
	var active := rings[index]
	active.material_override.albedo_color = color
	active.global_transform = Transform3D(Basis(Quaternion(Vector3.UP,normal)).scaled(Vector3.ONE*radius),point+normal*0.055)
	active.show()
	state.rings.append([point,radius,color])


func _trace(game) -> void:
	var ui: EyesInterface = game.ui
	var origin: Vector3 = game.eye_origin()
	var endpoint: Vector3 = origin+game.eye_forward*62
	var query := PhysicsRayQueryParameters3D.create(origin,endpoint,1)
	var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(query)
	var normal := Vector3.UP
	var label := "No surface"
	var color := ui.MUTED
	if not hit.is_empty():
		endpoint = hit.position
		normal = hit.normal if hit.normal.is_normalized() else -game.eye_forward
		label = "Floor" if normal.y>0.71 else "Solid cover"
		color = ui.GOLD if label=="Floor" else ui.ROSE
	# Use the actual aim validator. A hidden witness cannot shorten this ray.
	var aiming_at_plate: bool = game.lesson.lesson==4
	var index: int = game._aimed_trap() if aiming_at_plate else -1
	var actor: EyesSurvivor = null if aiming_at_plate else game._aimed_actor()
	var power := "trap" if aiming_at_plate else "mark"
	if actor!=null:
		endpoint = actor.target_point()
		normal = -game.eye_forward
		label = "Visible survivor"
		color = ui.MINT
	elif index>=0:
		endpoint = game.trap_points[index]+Vector3.UP*0.18
		normal = Vector3.UP
		label = "Visible plate"
		color = ui.MINT
	var distance := origin.distance_to(endpoint)
	if not hit.is_empty() or index>=0 or actor!=null:
		# The face plate on the monument stands proud of its masonry.
		# Offset the marker towards us while keeping the map hit precise.
		_ring(endpoint-game.eye_forward*0.23,clampf(distance*0.042,0.20,0.92),color,normal)
	var cost := int(TrialDirector.POWER_SPECS[power].cost)
	var status := "No target" if index<0 and actor==null else "Ready" if game.director.can_use(power) else "Wait"
	heading.text = "TRAINING    /    AIM TRACE"
	readout.text = "%s   ·   %.1f m\n%s   ·   %s   ·   %d energy"%[label,distance,status,power.capitalize(),cost]
	state.from = origin
	state.to = endpoint
	state.label = label
	state.ink = color


func _options(game) -> Array:
	var id: String = game.practice_entry.trial_id
	var actor: EyesSurvivor = game.player
	var options := []
	if game.hall!=null:
		for point in game.hall.points:
			options.append([game.hall.to_global(point.position),game.hall.REACH,"Station",0.75])
	elif id=="silent" and actor.carrying<0:
		for i in game.motes_state.size():
			if game.motes_state[i]==0:
				options.append([game._mote_position(i),game.whispers.REACH,"Whisper mote",game.arena.mote_heights[i]])
	elif id in ["silent","echoes","relay"]:
		options.append([EyesArena.STATIONS[id],3.0,{"silent":"Altar","echoes":"Shrine","relay":"Wheel"}[id],1.65 if id=="silent" else 0.0])
	elif id=="ritual" and game.director.trial_set.ritual_index>=5:
		options.append([EyesTrialApparatus.RITUAL_CENTER,EyesTrialWorld.RITUAL_RADIUS,"Final ring",0.0])
	else:
		for option in game.trial_world.apparatus_options(actor):
			options.append([option.point,option.radius,HINTS.get(option.kind,"Apparatus"),1.65])
	return options


func _reach(game) -> void:
	var actor: EyesSurvivor = game.player
	var ui: EyesInterface = game.ui
	var nearest := INF
	var name := ""
	var radius := 0.0
	var inside := false
	var best_score := INF
	for option in _options(game):
		var point: Vector3 = option[0]
		var distance := actor.global_position.distance_to(point)
		if option[3]>0.0 and not game.has_sight(actor.target_point(),point+Vector3.UP*option[3]):
			continue
		var within: bool = distance<=option[1]
		if option[2] in ["Wheel","Shrine"]:
			within = distance<option[1]
		if option[2]=="Final ring":
			within = Vector2(point.x,point.z).distance_to(Vector2(actor.global_position.x,actor.global_position.z))<=option[1] and absf(actor.global_position.y)<=0.5
		_ring(point,option[1],ui.MINT if within else ui.GOLD)
		var score := distance-(10.0 if within else 0.0)
		if score<best_score:
			best_score = score
			nearest = distance
			name = option[2]
			radius = option[1]
			inside = within
	heading.text = "WORKSHOP    /    REACH"
	readout.text = "Move around the cover.\nNo station in clear sight."
	if not name.is_empty():
		readout.text = "%s   ·   %.1f m away\n%s   ·   %.2f m"%[name,nearest,"In range" if inside else "Reach",radius]
	state.nearest = name
	state.inside = inside
	if game.practice_entry.trial_id=="light":
		var sources := [EyesThirdApparatus.BASE_REFUGE]
		for i in 3:
			if game.director.trial_set.third.light_lit[i]:
				sources.append(EyesThirdApparatus.LAMP_POSITIONS[i])
		for source: Vector3 in sources:
			if game.has_sight(actor.target_point(),source+Vector3.UP*1.65):
				_ring(source,Tools.REFUGE_RADIUS,Color("98c4ec"))
		state.refuge = game.trial_world.third.in_refuge(actor)
		heading.text = "INSIDE REFUGE" if state.refuge else "OUTSIDE REFUGE"
		heading.text += "   /   %.1f m"%Tools.REFUGE_RADIUS


func step(game, delta: float) -> void:
	if not enabled:
		return
	if game.director.phase=="ended":
		reset()
		return
	if game.echo_open:
		panel.hide()
		marks.hide()
		return
	next -= delta
	if next>0.0:
		return
	next = STEP
	state = {"rings":[]}
	panel.show()
	marks.show()
	var controls = game.controls
	readout.add_theme_font_size_override("font_size",19 if controls.options.large_text else 17)
	footer.text = controls.describe("study")+"   /   Hide instruments"
	if game.lesson!=null:
		_trace(game)
	else:
		_reach(game)
	for i in range(state.rings.size(),rings.size()):
		rings[i].hide()


func draw_map(map: Control, centre: Vector2, scale: float, offset := Vector3.ZERO) -> void:
	if not enabled or not panel.visible:
		return
	if state.has("from"):
		var a: Vector3 = state.from
		var b: Vector3 = state.to
		var start := centre+Vector2(a.x,a.z)*scale
		var end := centre+Vector2(clampf(b.x,-27,27),clampf(b.z,-24,24))*scale
		map.draw_dashed_line(start,end,state.ink,1.8,5.0)
		map.draw_circle(end,4,state.ink,false,2.0)
		return
	for ring in state.rings:
		var p: Vector3 = ring[0]-offset
		map.draw_arc(centre+Vector2(p.x,p.z)*scale,ring[1]*scale,0,TAU,32,ring[2],1.7,true)
