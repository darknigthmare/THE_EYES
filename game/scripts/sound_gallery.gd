extends "res://scripts/hall_works.gd"
## Felt pockets, wired panes and open frames. Only live steel stops a ray.
const Wave = preload("res://scripts/acoustic_wave.gd")
const Front = preload("res://assets/materials/pressure_wave.gdshader")
enum { FRAME, FELT, CHEEK, PANE, HORN, SWITCH }
const CASTINGS := ["sound_frame","sound_felt","sound_cheek","sound_pane","sound_horn","sound_switch"]
var wave: Wave
var banks: Array[Node3D] = []
var captions: Array[Label3D] = []
var wire: Array[Node3D] = []
var leaf: Array[Node3D] = []
var backs: Array[StaticBody3D] = []
var ears: Array[Node3D] = []
var stops: Array[StaticBody3D] = []
var lamps: Array[MeshInstance3D] = []
var zones: Array[MeshInstance3D] = []
var splinters: Array[MultiMeshInstance3D] = []
var fronts: Array[MeshInstance3D] = []
var hour: MeshInstance3D
var handle: Label3D
var line: Label3D
var assister: EyesSurvivor
var waiting := 0.
var guards := {}
var last := 0
var hits := 0


func configure() -> void:
	wave = rules.wave
	var pane := arena.material(Color(.27,.415,.399,.27),.16,.33)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.normal_enabled = true
	pane.normal_texture = preload("res://assets/materials/oxide_normal.png")
	pane.normal_scale = .063
	pane.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rim := Fittings.new()
	var pieces := arena.material(Color("9aaca9"),.13,.49,.032)
	var sliver := PrismMesh.new()
	sliver.size = Vector3.ONE
	sliver.left_to_right = .173
	var rng := RandomNumberGenerator.new()
	rng.seed = 906
	for row in 3:
		var bank := Node3D.new()
		bank.name = "Shutter%d"%(row+1)
		bank.position.z = Wave.station(row,1).z
		root.add_child(bank)
		banks.append(bank)
		for index in 3:
			var at := Vector3((index-1)*6.,0,Wave.BACK)
			var frame := mount(models[FRAME],"Panel%d"%index,at,bank)
			captions.append(stamp(frame,"",Vector3(0,2.284,.081),.136))
			rim.block(bank.position+at,Vector3(3.2,.027,.483))
			if index==wave.home[row]:
				_pocket(frame,row)
			elif index==(wave.home[row]+1)%3:
				var threads := mount(models[PANE],"SafetyWire",Vector3.ZERO,frame)
				wire.append(threads)
				arena.box(Vector3(0,1.08,-.023),Vector3(2.61,1.99,.034),pane,false,threads)
				var foot := Vector3.BACK*(-Wave.BACK)
				zones.append(arena.ring(foot+Vector3.UP*.049,Wave.REACH-.046,Wave.REACH,arena.mats.amber,frame))
				var glass := Fittings.new()
				for i in 117:
					var d := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*sqrt(rng.randf())*1.59
					var axes := Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-.42,.19))
					var length := rng.randf_range(.023,.16)
					var size := Vector3(length,length*rng.randf_range(.22,1.18),rng.randf_range(.004,.012))
					glass.block(foot+d+Vector3.UP*.027,size,axes*Basis(Vector3.RIGHT,PI*.5))
				splinters.append(glass.mount(arena,frame,"LooseGlass",pieces,false,sliver))
	rim.mount(arena,root,"Slides",arena.mats.iron)
	for side: int in [-1,1]:
		var mouth := Wave.horn(side)
		var horn := mount(models[HORN],"Projector"+str(side),mouth+Vector3.UP*1.706)
		horn.rotation.y = -side*.27
		lamps.append(arena.sphere(Vector3(0,0,.336),.071,arena.mats.amber,horn))
		cabinet(mouth+Vector3.FORWARD*.234,Vector3(2.17,2.56,.993))
	var desk := Vector3(0,0,-14.327)
	var panel := mount(models[SWITCH],"Stop",desk)
	handle = stamp(panel,"CUT POWER",Vector3(0,1.679,.189),.169)
	cabinet(desk,Vector3(1.59,1.5,.877))
	for i in 2:
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(21.9,8.52)
		mesh.center_offset = Vector3(0,0,-3.04)
		var front := MeshInstance3D.new()
		front.name = "Return" if i else "Pulse"
		front.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shader := ShaderMaterial.new()
		shader.shader = Front
		shader.set_shader_parameter("imitation",i!=0)
		shader.set_shader_parameter("patina",preload("res://assets/materials/oxide_orm.png"))
		front.mesh = mesh
		front.material_override = shader
		root.add_child(front)
		fronts.append(front)
	hour = arena.box(Vector3.ZERO,Vector3(1.96,.061,.051),arena.mats.amber,false,root)
	line = stamp(root,"",Vector3.ZERO,.121)
	line.outline_size = 6


func _pocket(frame: Node3D,row: int) -> void:
	var base := mount(models[FELT],"Padding",Vector3.ZERO,frame)
	var low := row==1
	base.scale.y = Wave.LOW/(Wave.HIGH*.5) if low else 1.
	var top := mount(models[FELT],"Shutter",Vector3.UP*(Wave.HIGH*.5),frame)
	leaf.append(top)
	backs.append(solid(frame,Vector3.UP*(Wave.HIGH*.5),Vector3(Wave.HALF*2.,Wave.HIGH,.148)))
	for edge: int in [-1,1]:
		var at := Vector3(edge*Wave.CHEEK,0,.95)
		var cheek := mount(models[CHEEK],"Return"+str(edge),at,frame)
		ears.append(cheek)
		stops.append(solid(frame,at+Vector3.UP*(Wave.HIGH*.5),Vector3(.12,Wave.HIGH,Wave.DEPTH)))


func replaces(kind: String) -> bool:
	return kind in ["shield","line","lever"]


func target(power: String, local: Vector3) -> String:
	if wave.row>=3 or wave.off:
		return ""
	if power=="blackout":
		if wave.arm<=0. and not wave.broken&(1<<wave.row) and local.distance_to(wave.screen())<=Wave.REACH:
			return "fracture"
		if not wave.active and wave.side==0:
			for side: int in [-1,1]:
				if local.distance_to(Wave.horn(side)+Vector3.BACK*1.32)<1.86:
					return "west" if side<0 else "east"
	elif power=="witness" and not wave.false_used and (not wave.active or rules._remaining>2.42):
		if absf(local.z-Wave.station(wave.row,1).z)<4.4 and absf(local.x)<9.:
			return "reflect"
	return ""


func order(choice: String,_local: Vector3) -> void:
	wave.order(rules,choice)
	hall._refresh()


func hint(index: int) -> String:
	if wave.row>=3 or index<0:
		return ""
	if wave.holds(index):
		return "[ R ]  Raise shutter" if wave.active else "[ E ]  Pulse    [ R ]  Raise shutter"
	if wave.active:
		return "Keep low" if wave.panel(index)==Wave.Masking.LOW else ("Sheltered" if index==wave.home[wave.row] else "Get behind the felt")
	return "[ E ]  Launch paired wave"


func alternate(actor: EyesSurvivor, index: int) -> bool:
	if not wave.holds(index):
		return false
	if actor==game.player and game.squad_world!=null and assister==null:
		assister = partner(hall.points[index].position)
		if assister!=null:
			rules.feedback = "%s will raise the shutter. R again for manual."%assister.display_name
			waiting = 12.
			return true
	assister = null
	return wave.shutter(rules,index)


func assist(data: Dictionary, delta: float) -> bool:
	var mate: EyesSurvivor = data.actor
	if mate!=assister or not _eligible(mate) or mate==game.inspection.operator or wave.row!=1:
		return false
	var index := wave.home[1]
	var at: Vector3 = hall.to_global(hall.points[index].position+Vector3.BACK*.73)
	if data.task!="shutter":
		data.repath = 0.
		data.task = "shutter"
	game.squad_world._move(data,at,delta,mate.global_position.distance_to(at)>4.)
	if hall._nearest(mate)==index:
		wave.shutter(rules,index)
		assister = null
	return true



func _contact(actor: EyesSurvivor, amount: float, reason: String) -> void:
	if actor.downed or actor.eliminated or not actor.active or actor.guarding or actor.health<=1.:
		return
	game._hurt(actor,minf(amount,actor.health-1.),reason)


func _clear(actor: EyesSurvivor, step: Vector3) -> bool:
	var start := actor.global_position
	if actor.test_move(actor.global_transform,step):
		return false
	for i in game.traps.size():
		if game.traps[i].state in ["active","warning"]:
			var trap: Vector3 = game.trap_points[i]
			if (start+step).distance_to(trap)<EyesArena.TRAP_RADIUS+.56:
				return false
	return true


func resolve(actor: EyesSurvivor) -> void:
	if wave.miss==hits:
		return
	hits = wave.miss
	if actor==null:
		return
	_contact(actor,Wave.PULSE_HIT,"The front hit outside the baffle.")
	if actor.downed or actor.guarding or actor.eliminated or actor.motion_reduced:
		return
	var local: Vector3 = hall.to_local(actor.global_position)
	var to := Wave.station(wave.row,wave.home[wave.row])+Vector3.BACK*1.12-local
	var step := to.slide(Vector3.UP).limit_length(.75)
	if _clear(actor,step):
		actor.move_and_collide(step)


func unattended(delta: float) -> void:
	# Continue a paid intervention during a rescue. An absent operator can
	# never capture a bank just because the previous player stood in cover.
	if wave.row<3:
		wave.step(rules,delta,Rules.SPAWN,false)
		hits = wave.miss
		hall._present(false,delta)


func _shards() -> void:
	if wave.row>=3 or wave.debris<=0.:
		guards.clear()
		return
	var at: Vector3 = hall.to_global(wave.screen())
	for actor: EyesSurvivor in game.actors:
		var id := actor.get_instance_id()
		if not guards.has(id) and actor.active and actor.global_position.distance_to(at)<Wave.REACH:
			guards[id] = true
			_contact(actor,Wave.CHIP_HIT,"Shards cut through the marked area.")


func _body(proxy: StaticBody3D,height: float,live: bool) -> void:
	var y := height*.5
	if proxy.position.y!=y:
		proxy.position.y = y
		proxy.get_child(0).shape.size.y = height
	proxy.collision_layer = 1 if live else 0
	proxy.collision_mask = 2 if live else 0


func _bank(row: int, delta: float) -> void:
	var live := row==wave.row
	var locked := row<wave.row
	var shield := wave.home[row]
	var short := row==1 and wave.latch<=0.
	var height := Wave.LOW if short else Wave.HIGH
	var closed := live and wave.active
	var bank := banks[row]
	if locked:
		bank.position.y = move_toward(bank.position.y,-2.61,2.61 if arena.reduced_motion else delta*3.1)
		bank.visible = bank.position.y> -2.57
	leaf[row].visible = not short
	wire[row].visible = not wave.broken&(1<<row)
	splinters[row].visible = not wire[row].visible
	zones[row].visible = live and (wave.arm>0. or wave.debris>0.)
	if zones[row].visible:
		zones[row].material_override = arena.mats.red if wave.debris>0. else arena.mats.amber
	_body(backs[row],height,live)
	for i in range(2*row,2*row+2):
		ears[i].visible = closed
		ears[i].scale.y = height/Wave.HIGH
		_body(stops[i],height,closed)
	for index in 3:
		var text := captions[row*3+index]
		var label: String = Wave.LABEL[wave.panel(index)] if live else ("SEALED" if locked else "STANDBY")
		if text.text!=label:
			text.text = label
		text.modulate = STOP if live and index!=shield and (closed or label=="FRACTURE") else READY if closed and index==shield else PAPER


func _display() -> void:
	var live := wave.row<3
	var active := wave.active
	var t := wave.play/wave.duration() if active else wave.phase/Wave.PERIOD
	for i in 2:
		var lit := live and ((wave.source()<0)==(i==0))
		lamps[i].material_override = arena.mats.amber if lit else arena.mats.iron
		fronts[i].visible = live and (i==0 or (wave.echo and active and t<.755))
		if fronts[i].visible:
			fronts[i].position = Wave.station(wave.row,1)+Vector3.UP*(.058+.002*i)
			var shader: ShaderMaterial = fronts[i].material_override
			shader.set_shader_parameter("travel",t if i==0 else t/.755)
			shader.set_shader_parameter("side",wave.source() if i==0 else -wave.source())
			shader.set_shader_parameter("shield",Wave.station(wave.row,wave.home[wave.row]).x)
			shader.set_shader_parameter("armed",active)
			shader.set_shader_parameter("quiet",arena.reduced_motion)
	handle.visible = not live and not wave.off
	line.visible = live
	hour.visible = live and active
	if live:
		var at := Wave.station(wave.row,wave.home[wave.row])
		hour.position = at+Vector3(-t*.98,2.546,-1.14)
		hour.scale.x = maxf(.001,1.-t)
		line.position = at+Vector3(0,2.778,-1.128)
		line.text = ("WEST" if wave.source()<0 else "EAST")+"   /   "+("%.1f s"%rules._remaining if active else "DEMO")


func sync(delta: float) -> void:
	if assister!=null:
		waiting -= delta
		if wave.row!=1 or waiting<=0. or not _eligible(assister):
			assister = null
	if last!=wave.row:
		last = wave.row
		guards.clear()
	_shards()
	for row in 3:
		_bank(row,delta)
	_display()
