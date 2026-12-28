extends RefCounted
## Only stable, opaque surfaces write to the distance field. All other
## illuminated geometry can receive light without leaving a stale silhouette.
const STRUCTURE := &"FixedRadiance"
const CASCADES := 3
const CELL := .16
var requested := false
var room: Node
var world: Environment


static func fixed(shape: GeometryInstance3D) -> void:
	shape.add_to_group(STRUCTURE)
	shape.gi_mode = GeometryInstance3D.GI_MODE_STATIC


static func available(level: int, reactive: bool) -> bool:
	return level==3 and reactive and RenderingServer.get_current_rendering_method()=="forward_plus" and RenderingServer.get_rendering_device()!=null


func configure(game, level: int, reactive: bool) -> void:
	requested = available(level,reactive)
	if not requested:
		reset()
	elif game.mode!="menu":
		begin(game)


func begin(game) -> void:
	if requested:
		open(game,game.arena.environment,game.hall==null)


func open(parent: Node, env: Environment, sky: bool) -> void:
	if room!=parent or world!=env:
		reset()
		room = parent
		world = env
		for surface in room.find_children("*","GeometryInstance3D",true,false):
			_admit(surface)
		room.get_tree().node_added.connect(_admit)
		room.tree_exiting.connect(reset)
		world.sdfgi_cascades = CASCADES
		world.sdfgi_min_cell_size = CELL
		world.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT
		world.sdfgi_use_occlusion = true
		world.sdfgi_bounce_feedback = .42
		world.sdfgi_normal_bias = 1.24
		world.sdfgi_probe_bias = 1.16
		world.sdfgi_energy = .84
	world.sdfgi_read_sky_light = sky
	world.sdfgi_enabled = true


func _admit(node: Node) -> void:
	if not node is GeometryInstance3D or not room.is_ancestor_of(node):
		return
	if node.gi_mode!=GeometryInstance3D.GI_MODE_DISABLED:
		node.gi_mode = GeometryInstance3D.GI_MODE_STATIC if node.is_in_group(STRUCTURE) else GeometryInstance3D.GI_MODE_DYNAMIC


func reset() -> void:
	if is_instance_valid(room):
		var tree := room.get_tree()
		if tree!=null and tree.node_added.is_connected(_admit):
			tree.node_added.disconnect(_admit)
		if room.tree_exiting.is_connected(reset):
			room.tree_exiting.disconnect(reset)
	if world!=null:
		world.sdfgi_enabled = false
	room = null
	world = null
