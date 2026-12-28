extends RefCounted
## The case is keyed by cradle, its samples by identity and its shelving
## by address. No render step chooses a target or advances the shared clock.

const Index = preload("res://scripts/card_index.gd")
const GOODS = [preload("res://assets/works/relic0.res"),preload("res://assets/works/relic1.res"),
	preload("res://assets/works/relic2.res"),preload("res://assets/works/relic3.res"),
	preload("res://assets/works/relic4.res"),preload("res://assets/works/relic5.res")]
const SIGNS = [preload("res://assets/works/stamp0.res"),preload("res://assets/works/stamp1.res"),
	preload("res://assets/works/stamp2.res"),preload("res://assets/works/stamp3.res"),
	preload("res://assets/works/stamp4.res"),preload("res://assets/works/stamp5.res")]
const PALE := Color("f6dcad")
const ERROR := Color("f59b72")
const FIXED := Color("bee7c1")
var samples: Array[Node3D] = []
var screens: Array[Node3D] = []
var rows: Array[Label3D] = []
var footer: Array[Label3D] = []
var names: Array[Label3D] = []
var symbols: Array[MeshInstance3D] = []
var bin_labels: Array[Label3D] = []
var shutters: Array[Node3D] = []
var jaws: Array[MeshInstance3D] = []
var cradles: Array[Label3D] = []
var first := true


func _stand(parent: Node3D, at: Vector3, angle := 0.) -> Node3D:
	var part := Node3D.new()
	parent.add_child(part)
	part.position = at.rotated(Vector3.UP,angle)
	part.rotation.y = angle
	return part


func _goods(shop, parent: Node3D, id: int, y: float) -> Node3D:
	var model := _stand(parent,Vector3.UP*y)
	model.name = Index.NAMES[id]
	shop.mount(model,GOODS[id],"Relic")
	return model


func _sample(item: MeshInstance3D, id: int) -> void:
	item.mesh = GOODS[id]
	item.scale = Vector3.ONE*(.222/item.get_aabb().get_longest_axis_size())
	item.position = Vector3(-.707,0,.104)-item.scale*item.get_aabb().get_center()


func _reveal(sample: Node3D, id: int) -> void:
	# A private guest first learns a row when its shutter opens in sight.
	var item: MeshInstance3D = sample.get_child(0)
	if item.mesh!=GOODS[id]:
		_sample(item,id)
		sample.get_child(1).mesh = SIGNS[id]
		sample.get_child(2).text = Index.NAMES[id]
		sample.get_child(3).text = Index.MARKS[id]


func build(props) -> void:
	var arena: EyesArena = props.arena
	var shop = arena.workshop
	var s: TrialSet = props.state
	var desk: Node3D = props._root_at(props.VAULT_DESK)
	desk.name = "PropertyOffice"
	shop.mount(desk,preload("res://assets/works/bureau.res"),"Catalogue")
	for side in 2:
		var face := _stand(desk,Vector3.ZERO,PI*side)
		var heading := "OFFICE    /    LOST EFFECTS"
		var title: Label3D = shop.legend(face,Vector3(0,3.346,.213),heading,.109)
		if side==0:
			props.vault_reference = title
		footer.append(shop.legend(face,Vector3(0,1.676,.207),"",.084))
		for i in 4:
			var id := s.vault_targets[i]
			var y := 3.018-.349*i
			shop.legend(face,Vector3(-1.024,y,.224),str(i+1),.124)
			var sample := _stand(face,Vector3(0,y,.226))
			var item: MeshInstance3D = shop.mount(sample,GOODS[id],"Miniature")
			_sample(item,id)
			var stamp: MeshInstance3D = shop.mount(sample,SIGNS[id],"Sign",Vector3(.961,0,.014))
			stamp.scale = Vector3.ONE*.77
			shop.legend(sample,Vector3(-.177,0,0),Index.NAMES[id],.108)
			shop.legend(sample,Vector3(.478,0,0),Index.MARKS[id],.093)
			samples.append(sample)
			var lid := _stand(face,Vector3(.149,y+.134,.25))
			shop.mount(lid,preload("res://assets/works/chart_flap.res"),"Shutter")
			screens.append(lid)
			rows.append(shop.legend(lid,Vector3(0,-.139,.066),"",.091))
	for i in 6:
		var at: Vector3 = props.RELIC_POSITIONS[i]
		var stall: Node3D = props._root_at(at)
		stall.name = "Shelf%d"%(i+1)
		shop.mount(stall,preload("res://assets/works/property.res"),"Shelf")
		var item := _goods(shop,props,i,.973)
		props.relic_nodes.append(item)
		for side in 2:
			var face := _stand(stall,Vector3.ZERO,PI*side)
			names.append(shop.legend(face,Vector3(.113,.639,.415),"",.083))
			symbols.append(shop.mount(face,SIGNS[i],"Stamp",Vector3(-.265,.634,.407)))
			bin_labels.append(shop.legend(face,Vector3(0,.35,.401),"",.067))
			var shutter := _stand(face,Vector3(.113,.754,.429))
			shop.mount(shutter,preload("res://assets/works/name_cover.res"),"NameCover")
			shutters.append(shutter)
	for i in 4:
		var base: Node3D = props._root_at(props.CRADLE_POSITIONS[i])
		base.name = "Cradle%d"%(i+1)
		shop.mount(base,preload("res://assets/works/reliquary.res"),"Pan")
		props.cradle_objects.append(_goods(shop,base,s.vault_targets[i],.795))
		for side in 2:
			var face := _stand(base,Vector3.ZERO,PI*side)
			shop.legend(face,Vector3(0,.501,.422),"%02d"%(i+1),.151)
			cradles.append(shop.legend(face,Vector3(0,.338,.44),"",.063))
			jaws.append(shop.mount(face,preload("res://assets/works/catch.res"),"Clasp",Vector3(.399,.815,0)))


func read(props, delta: float) -> void:
	var s: TrialSet = props.state
	var cards := s.cards
	var speed := 4. if first or props.arena.reduced_motion else delta*8.
	var bottom := "SHOW   /   FOUR OBJECTS"
	if cards.left>0.:
		bottom = "ARCHIVE   /   %ds"%ceili(cards.left)
	if cards.shown>0.:
		var part := "CRADLES   1–2" if cards.seen(0) else "CRADLES   3–4"
		bottom = "%s     /     %ds"%[part if cards.split else "MEMORIZE",ceili(cards.shown)]
	elif s.completed.silent:
		bottom = "PROPERTY   RESTORED"
	for label in footer:
		if label.text!=bottom:
			label.text = bottom
	for j in 8:
		var i := j%4
		var banked := s.vault_cradles[i]>=0
		var seen := cards.seen(i) and not banked and s.vault_targets[i]>=0
		if seen:
			_reveal(samples[j],s.vault_targets[i])
		samples[j].visible = seen
		# Retract the slats into the case so the row below never casts
		# across a miniature when the reader looks up from normal height.
		screens[j].rotation.x = move_toward(screens[j].rotation.x,1.56 if seen else 0.,speed)
		screens[j].visible = screens[j].rotation.x<1.55
		var a := "IN PLACE" if banked else "NOTED" if cards.held.values().has(i) else "SEALED"
		if rows[j].text!=a:
			rows[j].text = a
			rows[j].modulate = FIXED if banked else PALE
		rows[j].visible = not seen
	for slot in 6:
		var id := cards.rack[slot]
		var piece: Node3D = props.relic_nodes[id]
		piece.visible = s.relic_available(id)
		piece.position = props.RELIC_POSITIONS[slot]+Vector3.UP*.973
		var covered := cards.covered==slot
		var shifting := id==cards.requested or id==cards.partner
		var bin := "SHELF  %02d   /   %s"%[slot+1,Index.MARKS[id] if piece.visible else "OUT"]
		if shifting:
			bin = "SHIFT    /    %.1fs"%cards.warning
		for side in 2:
			var j := slot*2+side
			var label := bin_labels[j]
			if label.text!=bin:
				label.text = bin
				label.modulate = ERROR if shifting else PALE
			if symbols[j].mesh!=SIGNS[id]:
				symbols[j].mesh = SIGNS[id]
			if names[j].text!=Index.NAMES[id]:
				names[j].text = Index.NAMES[id]
			names[j].visible = not covered
			shutters[j].rotation.x = move_toward(shutters[j].rotation.x,0. if covered else 1.53,speed)
			shutters[j].visible = shutters[j].rotation.x<1.52
	for i in 4:
		var id := s.vault_cradles[i]
		var wrong := cards.refused==i
		props.cradle_objects[i].visible = id>=0
		if id>=0 and props.cradle_objects[i].get_child(0).mesh!=GOODS[id]:
			props.cradle_objects[i].get_child(0).mesh = GOODS[id]
		var state: String = Index.NAMES[id] if id>=0 else "REFUSED" if wrong else "OPEN"
		for side in 2:
			var j := i*2+side
			if cradles[j].text!=state:
				cradles[j].text = state
				cradles[j].modulate = FIXED if id>=0 else ERROR if wrong else PALE
			var angle := .12 if id>=0 else -1.09
			if wrong and not props.arena.reduced_motion:
				angle += .52*sin(cards.refusal*15.)*cards.refusal
			jaws[j].rotation.z = move_toward(jaws[j].rotation.z,angle,speed)
	first = false
