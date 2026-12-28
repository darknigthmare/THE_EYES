extends Node3D
## One transient mechanism for an armed plate. The shared floor dial remains
## active at every graphics setting. Dimensions match the hit tests.

const LANE := 0.48
const HALF := 1.68
const STRAND := 0.21
const SHELTER := Vector3(1.33,0,0)
const SAFE_RADIUS := 0.49
var arena: EyesArena
var key := ""
var a: Node3D
var b: Node3D
var strand: MeshInstance3D
var embers: MeshInstance3D
var flames := ShaderMaterial.new()
var spark: OmniLight3D
var reduced := false


func build(room: EyesArena, point: Vector3, id: String) -> void:
	arena = room
	key = id
	global_position = point
	var m := arena.mats
	match key:
		"press":
			a = _jaw(-1)
			b = _jaw(1)
		"cinder":
			for side in [-1,1]:
				arena.box(Vector3(side*LANE,0.158,0),Vector3(0.051,0.029,HALF*2),m.amber,false,self)
			for i in 12:
				var p := Vector3(0,0.162,(i-5.5)*0.27)
				arena.box(p,Vector3(0.83,0.079,0.14),m.iron,false,self)
				arena.box(p+Vector3.UP*0.044,Vector3(0.7,0.016,0.045),m.amber,false,self)
			_vent_sheets()
		"arm":
			a = Node3D.new()
			add_child(a)
			arena.cylinder(Vector3.UP*0.73,0.12,1.35,m.iron,a)
			arena.cylinder(Vector3.UP*1.36,0.17,0.12,m.brass,a)
			arena.box(Vector3.UP*1.23,Vector3(3.66,0.19,0.19),m.iron,false,a)
			for side in [-1,1]:
				arena.cylinder(Vector3(side*1.58,1.24,0),0.24,0.22,m.brass,a)
			strand = arena.box(Vector3.UP*1.34,Vector3(3.56,0.04,0.066),m.amber,false,a)
		"burst":
			a = arena.ring(Vector3.UP*0.28,1.69,1.81,m.amber,self)
			arena.cylinder(Vector3.UP*0.42,0.24,0.6,m.iron,self)
			for i in 4:
				arena.cylinder(Vector3.UP*(0.28+0.129*i),0.26+0.02*i,0.043,m.brass,self)
		"floor":
			a = Node3D.new()
			add_child(a)
			for i in 9:
				var spoke := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/9.0)
				var fin := arena.box(spoke*0.946+Vector3.UP*0.18,Vector3(1.33,0.07,0.49),m.iron,false,a)
				fin.rotation.y = i*TAU/9.0
				arena.box(Vector3(0,0.043,0.16),Vector3(1.22,0.03,0.024),m.amber,false,fin)
			arena.cylinder(Vector3.UP*0.167,0.286,0.05,m.brass,self)
		"chain":
			arena.ring(SHELTER+Vector3.UP*0.166,SAFE_RADIUS-0.085,SAFE_RADIUS,m.cyan,self)
			arena.cylinder(SHELTER+Vector3.UP*0.37,0.094,0.47,m.brass,self)
			a = Node3D.new()
			add_child(a)
			for i in 19:
				var link := arena.ring(Vector3(1.31-i*0.158,0.32,0),0.056,0.087,m.iron,a)
				link.scale.x = 1.6
				link.rotation.x = i%2*PI/2
			b = arena.sphere(Vector3.ZERO,0.088,m.amber,self)
		"rewind":
			a = Node3D.new()
			a.position.y = 0.27
			add_child(a)
			arena.ring(Vector3.ZERO,0.99,1.11,m.brass,a)
			for i in 12:
				var tooth := arena.box(Vector3.RIGHT.rotated(Vector3.UP,i*PI/6)*1.13,Vector3(0.38,0.12,0.12),m.iron,false,a)
				tooth.rotation.y = i*PI/6
			arena.box(Vector3(0,0.052,-0.46),Vector3(0.09,0.09,1.1),m.amber,false,a)
			arena.cylinder(Vector3.ZERO,0.13,0.25,m.iron,a)
		"siphon":
			a = arena.ring(Vector3.UP*0.25,1.62,1.71,m.amber,self)
			arena.cylinder(Vector3.UP*0.37,0.125,0.44,m.iron,self)
			arena.sphere(Vector3.UP*0.63,0.158,m.cyan,self)
		"thread":
			for side in [-1,1]:
				arena.cylinder(Vector3(side*1.78,0.74,0),0.046,1.36,m.brass,self)
				arena.sphere(Vector3(side*1.78,1.31,0),0.081,m.red,self)
				arena.box(Vector3(0,0.16,side*STRAND),Vector3(3.39,0.03,0.034),m.amber,false,self)
			strand = arena.box(Vector3.UP*1.31,Vector3(3.56,0.026,0.023),m.amber,false,self)
	spark = arena.light(Vector3.UP*0.91,Color("d7773a"),0.48,3.8,self)
	spark.shadow_enabled = false
	animate(false,0.0)


func _vent_sheets() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 6:
		for i in 12:
			var z := 3.34*i/12.0-1.67
			var x := 0.138*(row-2.5)
			for k in [0,1,2,2,1,3]:
				var u := float(k%2)
				var v := floorf(k/2.0)
				var bend := sin((i+u)*2.74+float(row))*0.062
				surface.set_uv(Vector2(u,v))
				surface.add_vertex(Vector3(x+v*bend,0.21+v*1.55,z+u*3.34/12.0))
	embers = MeshInstance3D.new()
	add_child(embers)
	embers.mesh = surface.commit()
	flames.shader = preload("res://assets/materials/cinder.gdshader")
	embers.material_override = flames
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	embers.hide()


func _jaw(side: int) -> Node3D:
	var joint := Node3D.new()
	add_child(joint)
	arena.box(Vector3(0,0.89,0),Vector3(0.15,1.44,1.98),arena.mats.iron,false,joint)
	for i in 6:
		arena.box(Vector3(-0.09*side,0.89,(i-2.5)*0.35),Vector3(0.05,1.43,0.12),arena.mats.brass,false,joint)
	arena.box(Vector3(0,1.65,0),Vector3(0.17,0.049,2.01),arena.mats.amber,false,joint)
	return joint


func animate(active: bool, phase: float) -> void:
	reduced = arena.reduced_motion
	var stroke := smoothstep(0.0,0.31,phase) if active else 0.0
	var preview := clampf(phase,0.0,1.0)
	spark.light_energy = (1.38 if active else 0.48) if key!="siphon" else 0.7
	if strand!=null:
		strand.material_override = arena.mats.red if active else arena.mats.amber
	match key:
		"press":
			a.position.x = -1.49+1.32*stroke
			b.position.x = -a.position.x
		"cinder":
			embers.visible = active
			if active:
				flames.set_shader_parameter("height",0.86 if reduced else 0.48+0.69*stroke)
				flames.set_shader_parameter("pulse",0.0 if reduced else phase)
				spark.light_energy = 2.2
		"arm":
			a.rotation.y = PI*preview if active else 0.0
		"burst":
			var radius := preview if active else 1.0-0.6*preview
			a.scale = Vector3.ONE*maxf(0.11,radius)
		"floor":
			a.position.y = -0.339*stroke
		"chain":
			b.position = Vector3(1.3-2.9*preview,0.39,0)
			a.position.y = 0.13*stroke
		"rewind":
			a.rotation.y = (TAU if active else PI)*preview if not reduced else 0.0
		"siphon":
			a.position.y = 0.26+stroke*0.94
