extends RefCounted
## Each cast carries two real inscriptions. The shroud rotates on the
## same pivot as the sight test and never shoves or pins an actor.

const V = preload("res://scripts/vigil.gd")
const Witness = preload("res://scripts/false_witness.gd")
const TOKENS := [preload("res://assets/works/token0.res"),preload("res://assets/works/token1.res"),
	preload("res://assets/works/token2.res"),preload("res://assets/works/token3.res"),preload("res://assets/works/token4.res")]
const LIT := Color("f6ae66")
const COLD := Color("d4c7b5")
const BANK := Color("c2d7b4")
const HUE := Color("eeb168")
const LANES := [Vector3(-6.14,0,-.16),Vector3(6.14,0,.24)]
var bowls: Array[Node3D] = []
var status: Array[Label3D] = []
var engraved: Array[Label3D] = []
var marks: Array[Label3D] = []
var margin: Array[Label3D] = []
var wick: Array[OmniLight3D] = []
var castings: Array[Label3D] = []
var ledger: Array[Label3D] = []
var veil: Node3D
var cloth: MeshInstance3D
var warning: MeshInstance3D
var smoke: MeshInstance3D
var lit := ShaderMaterial.new()
var cinder := ShaderMaterial.new()
var bounce: OmniLight3D
var passage := 0
var walkers: Array[Witness] = []
var brushed := false
var footfalls := 0
var previous := ""
var time := 0.


func _volume(parent: Node3D, mat: Material, base: float, size: Vector3) -> MeshInstance3D:
	var volume := MeshInstance3D.new()
	volume.mesh = BoxMesh.new()
	volume.position.y = base+size.y*.5
	volume.scale = size
	volume.material_override = mat
	volume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(volume)
	return volume


func build(props) -> void:
	var arena: EyesArena = props.arena
	var shop = arena.workshop
	var s: TrialSet = props.state
	for mat in [lit,cinder]:
		mat.shader = preload("res://assets/materials/vigil.gdshader")
		mat.set_shader_parameter("grain",preload("res://assets/materials/oxide_base.png"))
	cinder.set_shader_parameter("smoke",true)
	var stand: Node3D = props._root_at(props.RITUAL_CENTER)
	stand.name = "Vigil"
	shop.mount(stand,preload("res://assets/works/missal.res"),"Tablet")
	shop.mount(stand,preload("res://assets/works/canopy.res"),"OuterTrack")
	props.hold_ring = arena.ring(Vector3.UP*.096,2.707,2.749,arena.mats.brass,stand)
	for side in 2:
		var a := PI*side
		ledger.append(shop.legend(stand,Vector3(0,2.916,.163),"THE  VIGIL",.114,a))
		margin.append(shop.legend(stand,Vector3(0,1.638,.163),"",.071,a))
		for pos in 5:
			var y := 2.71-.204*pos
			var id := s.ritual_sequence[pos]
			shop.legend(stand,Vector3(-.663,y,.157),["I","II","III","IV","V"][pos],.093,a)
			engraved.append(shop.legend(stand,Vector3(-.041,y,.157),s.vigil.label(id),.092,a))
			marks.append(shop.legend(stand,Vector3(.603,y,.157),"",.059,a))
	props.ritual_reference = ledger[0]
	veil = Node3D.new()
	stand.add_child(veil)
	cloth = shop.mount(veil,preload("res://assets/works/shroud.res"),"Veil",Vector3.BACK*V.DISTANCE)
	warning = arena.box(Vector3(0,.086,V.DISTANCE),Vector3(V.WIDTH,.041,.087),arena.mats.amber,false,veil)
	for i in 5:
		var vessel: Node3D = props._root_at(props.VESSEL_POSITIONS[i])
		vessel.name = "Font%d"%(i+1)
		bowls.append(vessel)
		vessel.look_at(props.RITUAL_CENTER,Vector3.UP,true)
		shop.mount(vessel,preload("res://assets/works/tallow.res"),"Tallow")
		for side in 2:
			var a := PI*side
			var token: MeshInstance3D = shop.mount(vessel,TOKENS[i],"Token%d"%side,Vector3(0,.97,.266).rotated(Vector3.UP,a))
			token.rotation.y = a
			shop.legend(vessel,Vector3(0,.759,.255),s.vigil.label(i),.064,a)
			castings.append(shop.legend(vessel,Vector3(0,.557,.24),s.vigil.inscription(s.ritual_sequence,i),.052,a))
			status.append(shop.legend(vessel,Vector3(0,1.172,.254),"",.051,a))
		props.vessel_flames.append(_volume(vessel,lit,1.44,Vector3(.366,.496,.366)))
		wick.append(arena.light(Vector3.UP*1.67,HUE,.87,2.94,vessel))
	smoke = _volume(stand,cinder,1.42,Vector3.ONE)
	var cradle: Node3D = props._root_at(props.EMBER_POSITION)
	shop.mount(cradle,preload("res://assets/works/ember_cup.res"),"Stoup")
	for side in 4:
		shop.legend(cradle,Vector3(0,.616,.228),"EMBER",.07,side*PI*.5)
	props.ember = Node3D.new()
	props.ember.name = "Ember"
	props.ember.position.y = .976
	cradle.add_child(props.ember)
	shop.mount(props.ember,preload("res://assets/works/brazier.res"),"Brazier")
	_volume(props.ember,lit,.295,Vector3(.336,.263,.336))
	bounce = arena.light(props.EMBER_POSITION+Vector3.UP*1.436,HUE,.89,2.47,props)


func relabel(s: TrialSet) -> void:
	previous = ""
	for pos in 5:
		var id := s.ritual_sequence[pos]
		for side in 2:
			engraved[side*5+pos].text = s.vigil.label(id)
			castings[id*2+side].text = s.vigil.inscription(s.ritual_sequence,id)


func read(props, delta: float) -> void:
	var s: TrialSet = props.state
	var v := s.vigil
	var reduced: bool = props.arena.reduced_motion
	if not reduced:
		time += delta
	lit.set_shader_parameter("time_s",time)
	cloth.visible = v.turning>0.
	warning.visible = v.opening>0.
	if cloth.visible or warning.visible:
		veil.rotation.y = v.heading()
	smoke.visible = v.smoke>=0 and v.spent>0.
	if smoke.visible:
		var progress := 1.-v.spent/1.65
		cinder.set_shader_parameter("time_s",time)
		cinder.set_shader_parameter("ash",progress)
		smoke.scale = Vector3(.84,1.14,.84)*(1. if reduced else .48+progress*.73)
		smoke.position = bowls[v.smoke].position-props.RITUAL_CENTER+Vector3.UP*(1.55 if reduced else 1.53+progress*1.04)
	props.ember.visible = s.ember_owner==0 and s.ritual_index<5
	bounce.visible = s.ritual_index<5 and s.ember_owner>=0
	if props.ember.visible:
		bounce.position = props.EMBER_POSITION+Vector3.UP*1.436
	for i in 5:
		if wick[i].visible:
			wick[i].light_energy = 0.87 if reduced else 0.87+.095*sin(time*6.8+i*12.)+.066*sin(time*9.43+i*7.3)
	var key := "%d:%d:%d:%d:%d:%d"%[s.ritual_index,s.ritual_bank,v.threatened,v.marked,ceili(v.left),int(s.completed.echoes)]
	if key==previous:
		return
	previous = key
	var tail := "PAIRS   /   II  +  IV" if s.ritual_index<5 else "MOVE INSIDE   /   8 SEC"
	if v.left>0.:
		tail = "BANK   %d     /     %ds"%[s.ritual_bank,ceili(v.left)]
	if s.completed.echoes:
		tail = "THE SEAL IS BROKEN"
	for label in margin:
		label.text = tail
	for pos in 5:
		var id := s.ritual_sequence[pos]
		var sealed: bool = pos<s.ritual_bank or s.completed.echoes
		var burning := pos<s.ritual_index
		props.vessel_flames[id].visible = burning
		wick[id].visible = burning
		var word := "SNUFF" if v.threatened==id else "BANK" if sealed else "LIT" if burning else "MARK" if v.marked==id else "—"
		var hue := Color("fb9579") if v.threatened==id else BANK if sealed else LIT if burning or v.marked==id else COLD
		for side in 2:
			marks[side*5+pos].text = word
			marks[side*5+pos].modulate = hue
			status[id*2+side].text = word if word!="—" else ""
			status[id*2+side].modulate = hue
	props.hold_ring.material_override = props.arena.mats.amber if s.ritual_index>=5 else props.arena.mats.brass


func _retire() -> void:
	for walker in walkers:
		if walker!=null:
			walker.hide()
			walker.queue_free()
	walkers.clear()


func procession(game, carrier: EyesSurvivor, delta: float) -> void:
	var props = game.apparatus
	var v: V = props.state.vigil
	if carrier!=null:
		bounce.global_position = carrier.target_point()+carrier.global_basis*Vector3(.158,-.16,-.25)
	if v.approach<=0. or v.approach>V.PROCESSION:
		if not walkers.is_empty():
			_retire()
		return
	var camera: Camera3D = game.get_viewport().get_camera_3d()
	if camera==null:
		return
	var centre: Vector3 = props.RITUAL_CENTER
	if passage!=v.passage:
		_retire()
		passage = v.passage
		brushed = false
		footfalls = 0
		for i in (1 if game.director.is_practice() else 2):
			var walker := Witness.new()
			props.add_child(walker)
			var start: Vector3 = centre+LANES[i]
			walker.appear(start,"Keeper" if i==0 else "Veil",true,v.approach,signf(LANES[i].x)*PI*.5)
			walkers.append(walker)
	var play_steps := V.PROCESSION-v.approach>=footfalls*2.35
	if play_steps:
		footfalls += 1
	var distance := 4.65*(1.-v.approach/V.PROCESSION)
	for i in walkers.size():
		var walker := walkers[i]
		if walker==null:
			continue
		var forward := -signf(LANES[i].x)*Vector3.RIGHT
		var pos: Vector3 = centre+LANES[i]+forward*distance
		walker.advance(pos,forward,distance)
		if play_steps and walker.exposed<.5:
			game.soundscape.play_at("shuffle",pos,.87+.19*i,-12.)
		var revealed: bool = game.trial_world.illuminated(pos+Vector3.UP*1.17)
		if not walker.step(delta,camera,revealed,game.arena.reduced_motion):
			walker.hide()
			walker.queue_free()
			walkers[i] = null
			continue
		if brushed or game.director.is_practice() or game.direct.replica!=null or walker.exposed>.35:
			continue
		for actor: EyesSurvivor in game.actors:
			if actor.eliminated or actor.downed or actor.crouching or actor.global_position.distance_squared_to(pos)>.71:
				continue
			if game.has_sight(actor.target_point(),pos+Vector3.UP):
				brushed = true
				game.last_noise = pos
				game.noise_memory = maxf(game.noise_memory,2.4)
				game.soundscape.play_at("witness",pos,.69,-17)
				break
