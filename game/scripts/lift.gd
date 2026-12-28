extends RefCounted
## The shutter and locking spindle follow Escape. The safety grille is
## permanent. Its solid face keeps even sprinting actors inside the world.

const FOOT := Vector3(0,0,-23.48)
const RELEASE := 0.39
const TRAVEL := 1.24

var shutter: MeshInstance3D
var lock: MeshInstance3D
var cage_light: OmniLight3D
var dogs := {}
var lifted := false
var age := 0.0


func build(arena) -> void:
	var works = arena.workshop
	for x in [-2.8,2.8]:
		arena.box(Vector3(x,3.6,-22.8),Vector3(1,7.2,1.6),arena.mats.dark,true)
		var bar: MeshInstance3D = arena.box(FOOT+Vector3(x,3.54,1.59),Vector3(0.113,5.86,0.034),arena.mats.brass)
		arena.door_trim.append(bar)
	arena.portal = arena.box(FOOT+Vector3.UP*3.4,Vector3(4.6,6.8,0.28),works.cast,true)
	arena.portal.name = "SafetyGrille"
	arena.portal.mesh = preload("res://assets/works/cage.res")
	works.mount(arena,preload("res://assets/works/lintel.res"),"Lift",FOOT)
	shutter = works.mount(arena,preload("res://assets/works/shutter.res"),"Shutter",FOOT)
	lock = works.mount(shutter,preload("res://assets/works/spindle.res"),"Spindle",Vector3(0,1.91,0.381))
	lock.scale.z = 0.62
	var plaque: Label3D = arena.inscription("THE UNSEEN DOOR",Vector3(0,3.007,0.272),Color("d6c5a1"),56,shutter)
	plaque.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	plaque.outline_size = 0
	plaque.pixel_size = 0.0044
	plaque.visibility_range_end = 16.0
	for i in 3:
		var lens: MeshInstance3D = arena.sphere(FOOT+Vector3(0.88*(i-1),4.10,1.418),0.212,arena.mats.amber)
		lens.scale.z = 0.45
		(lens.mesh as SphereMesh).radial_segments = 24
		(lens.mesh as SphereMesh).rings = 12
		var key: String = arena.STATIONS.keys()[i]
		arena.door_seals[key] = lens
		# Locked lamps are barred. Shape also signals progress without hue.
		dogs[key] = arena.box(lens.position+Vector3.BACK*0.116,Vector3(0.536,0.093,0.043),arena.mats.iron)
	cage_light = arena.light(FOOT+Vector3(0,2.45,-1.62),Color("b9e2cf"),4.6,9.0)
	cage_light.hide()
	var service: OmniLight3D = arena.light(FOOT+Vector3(0,4.52,3.35),Color("edc793"),1.38,7.8)
	service.name = "LiftLamp"
	service.add_to_group("Practical")


func set_open(opened: bool, instant: bool) -> void:
	lifted = opened
	cage_light.visible = opened
	if not opened or instant:
		age = RELEASE+TRAVEL if opened else 0.0
		_pose()


func step(delta: float, steady: bool) -> void:
	if not lifted or age>=RELEASE+TRAVEL:
		return
	age = RELEASE+TRAVEL if steady else minf(age+delta,RELEASE+TRAVEL)
	_pose()


func _pose() -> void:
	lock.rotation.z = -TAU/6*smoothstep(0.0,RELEASE,age)
	var height := smoothstep(RELEASE,RELEASE+TRAVEL,age)
	shutter.position.y = height*3.55
	shutter.visible = height<1.0
