extends RefCounted
## Matched pattern for the camera rig and the offline tailor. In rest space
## the forearm and digits extend down -Y, the index is on the -Z edge and
## the palm faces inward. Measurements are millimetres until binding.
const STRIDE := 18
const WEIGHT := Vector3(-.065,-.076,-.004)
const WEIGHT_RADIUS := .045
const FOREARM := 253.0
const WEB := 77.
const LENGTH := [Vector3(39,26,20),Vector3(43,28,21),Vector3(40,26,20),Vector3(33,21,17),Vector3(28,28,23)]
const ROOT := [Vector3(0,-79,-33),Vector3(2,-83,-10.7),Vector3(1,-80,11),Vector3(-3,-72,31.5),Vector3(-17,-18,-27)]
const SKIN := ["bc896c","985e42","784735","c89279","a96d51","bd8561","845539","ac785b"]

var parent := PackedInt32Array([-1])
var offset := PackedVector3Array([Vector3.ZERO])
var rest := PackedVector3Array([Vector3.ZERO])


func _init() -> void:
	for side in [-1,1]:
		var arm := parent.size()
		_add(0,Vector3.ZERO)
		_add(arm,Vector3.DOWN*FOREARM)
		_add(arm+1,Vector3.DOWN*WEB)
		for index in 5:
			var at: Vector3 = ROOT[index]
			at.x *= side
			var first := parent.size()
			if index==4:
				_add(arm+1,at)
			else:
				_add(arm+2,at+Vector3.UP*WEB)
			_add(first,Vector3.DOWN*LENGTH[index].x)
			_add(first+1,Vector3.DOWN*LENGTH[index].y)


func _add(bone: int, point: Vector3) -> void:
	parent.append(bone)
	offset.append(point)
	rest.append(rest[bone]+point)
