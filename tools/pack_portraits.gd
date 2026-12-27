extends SceneTree
## Convert the temporary bake to a native resource. UV2 stores the local
## pivot slot and its influence until the head is sewn into a costume.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		quit(1)
		return
	var file := FileAccess.open(args[0], FileAccess.READ)
	if file == null:
		quit(1)
		return
	var bank := ArrayMesh.new()
	for i in 24:
		var count := file.get_32()
		var elements := file.get_32()
		if count < 100 or count > 90000 or elements < 300 or elements > 600000:
			quit(1)
			return
		var data := file.get_buffer(count*14*4).to_float32_array()
		var index := file.get_buffer(elements*4).to_int32_array()
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var uv := PackedVector2Array()
		var color := PackedColorArray()
		var weights := PackedVector2Array()
		for j in range(0,data.size(),14):
			vertices.append(Vector3(data[j],data[j+1],data[j+2]))
			normals.append(Vector3(data[j+3],data[j+4],data[j+5]).normalized())
			uv.append(Vector2(data[j+6],data[j+7]))
			color.append(Color(data[j+8],data[j+9],data[j+10],data[j+11]))
			weights.append(Vector2(data[j+12],data[j+13]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_COLOR] = color
		arrays[Mesh.ARRAY_TEX_UV2] = weights
		arrays[Mesh.ARRAY_INDEX] = index
		bank.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	if file.get_position() != file.get_length() or bank.get_surface_count() != 24:
		quit(1)
		return
	var result := ResourceSaver.save(bank,"res://assets/portraits.res",ResourceSaver.FLAG_COMPRESS)
	print("Portrait surfaces ",bank.get_surface_count()," result ",result)
	quit(result)
