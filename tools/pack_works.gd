extends SceneTree
## Convert the Blender bake to compressed ArrayMesh resources, including
## two coarse index buffers. All distance levels share a single vertex bank.

const ROOT := "res://assets/works/"
const STRIDE := 18

func _initialize() -> void:
	var files := OS.get_cmdline_user_args()
	if files.is_empty():
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ROOT)
	for path in files:
		if not _pack(path):
			push_error("Cannot pack "+path)
			quit(1)
			return
	quit(0)


func _pack(path: String) -> bool:
	var file := FileAccess.open(path,FileAccess.READ)
	if file==null:
		return false
	var count := file.get_32()
	var low := file.get_32()
	var middle := low+file.get_32()
	var high := middle+file.get_32()
	if count<3 or count>350000 or low<3 or high>1800000 or low%3 or middle%3 or high%3:
		return false
	if file.get_length()!=16+4*(count*STRIDE+high):
		return false
	var data := file.get_buffer(count*STRIDE*4).to_float32_array()
	var index := file.get_buffer(high*4).to_int32_array()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	var finish := PackedVector2Array()
	for i in range(0,data.size(),STRIDE):
		vertices.append(Vector3(data[i],data[i+1],data[i+2]))
		normals.append(Vector3(data[i+3],data[i+4],data[i+5]))
		for k in range(i+6,i+10):
			tangents.append(data[k])
		uv.append(Vector2(data[i+10],data[i+11]))
		colors.append(Color(data[i+12],data[i+13],data[i+14],data[i+15]))
		finish.append(Vector2(data[i+16],data[i+17]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV2] = finish
	arrays[Mesh.ARRAY_INDEX] = index
	var levels := {}
	if middle<high:
		levels[0.0065] = index.slice(0,middle)
	if low<middle:
		levels[0.023] = index.slice(0,low)
	var model := ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],levels)
	var target := ROOT+path.get_file().get_basename()+".res"
	print(target," ",count," vertices, ",high/3," triangles, ",levels.size()," coarser levels")
	return model.get_surface_count()==1 and ResourceSaver.save(model,target,ResourceSaver.FLAG_COMPRESS)==OK
