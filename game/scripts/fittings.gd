extends RefCounted
## Local instances for a single rigid assembly. Do not mix rooms: the
## compatibility renderer picks local lights per batch, not per instance.

var pieces: Array[Transform3D] = []


func block(at: Vector3, size: Vector3, axes := Basis.IDENTITY) -> void:
	pieces.append(Transform3D(axes.scaled_local(size),at))


func mount(arena: EyesArena, parent: Node3D, label: String, finish: Material, casts := false, mesh: Mesh = null) -> MultiMeshInstance3D:
	if pieces.is_empty():
		return null
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh if mesh!=null else BoxMesh.new()
	batch.instance_count = pieces.size()
	for i in pieces.size():
		batch.set_instance_transform(i,pieces[i])
	pieces.clear()
	var node := arena._place_batch(parent,label,Vector3.ZERO,batch,finish)
	if not casts:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
