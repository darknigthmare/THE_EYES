extends RefCounted
## Remote scenery. Animate the mechanisms, never run damage, perception,
## collision decisions, trial inputs or the Eye's energy budget on this peer.
const Views = preload("res://scripts/direct/projection.gd")
const Hazard = preload("res://scripts/hazard_array.gd")
const Hunter = preload("res://scripts/hunter.gd")
const Witness = preload("res://scripts/false_witness.gd")
const Kit = preload("res://scripts/field_kit.gd")
var game
var casts := {}
var signals := {}
var weights := {}
var impacts := []
var since := 0.0


func apply(snapshot: Dictionary, bodies: Array) -> void:
	since = 0.0
	_hunters(snapshot.hunters)
	_illusions(snapshot.effects)
	_hazards(snapshot.traps)
	var present: Array = snapshot.effects.get("impacts",[])
	for hit in present:
		if not hit in impacts:
			game.soundscape.play_at("probe" if hit[1] else "pebble",hit[0],0.96 if hit[1] else 1.08,-4.0)
			game.arena.spray(hit[0],Color("d9b677"),0.24)
	impacts = present
	if snapshot.has("team"):
		_supplies(snapshot.team)
		_motes(snapshot.team.motes)
		_markers(snapshot.team.signals,bodies)
	else:
		_motes(snapshot.eye.motes)


func _supplies(team: Dictionary) -> void:
	var present := []
	for row in team.weights:
		var id: int = row[0]
		present.append(id)
		if not weights.has(id):
			var material: Material = preload("res://scripts/signal_throw.gd").metal(row[2])
			weights[id] = game.arena.sphere(row[1],0.067,material,game.kit)
		weights[id].global_position = row[1]
	for id in weights.keys():
		if id not in present:
			weights[id].queue_free()
			weights.erase(id)
	var kit: Kit = game.kit
	if kit.brace==null:
		return
	if team.brace>0 and not kit.brace.visible:
		game.soundscape.play_at("clamp",EyesArena.STATIONS.relay,0.89,-9)
	game.director.brace_left = team.brace
	kit.brace.visible = team.brace>0.0
	kit.tell.text = "BRACED  /  %ds"%ceili(team.brace)


func _motes(list: Array) -> void:
	# The display only knows which capsules may be seen. Absence can
	# mean carried, banked, in transit or outside this socket's view.
	game.motes_state.fill(game.whispers.CARRIED)
	for row in list:
		game.motes_state[row[0]] = game.whispers.AVAILABLE
		game.arena.place_mote(row[0],row[1])
	for i in 3:
		if game.motes_state[i]!=game.whispers.AVAILABLE:
			game.arena.motes[i].hide()


func _markers(list: Array, bodies: Array) -> void:
	var present := []
	for row in list:
		var slot: int = row[0]
		present.append(slot)
		var is_new := not signals.has(slot)
		if is_new:
			var point: Vector3 = row[1]+Vector3.UP*0.28
			var node: Label3D = game.arena.inscription("",point,Color("eed4a5"),22,game.kit)
			node.no_depth_test = false
			node.fixed_size = true
			node.pixel_size = 0.00155
			signals[slot] = node
		var text: String = bodies[slot].display_name+"   /   "+Kit.PINGS[row[2]].to_upper()
		signals[slot].text = Kit.PINGS[row[2]].to_upper()
		if is_new:
			game.ui.toast(text,2.1)
			if not game.controls.options.mute_signals:
				game.soundscape.play_at("echo",row[1],1.3,-16)
	for id in signals.keys():
		if id not in present:
			signals[id].queue_free()
			signals.erase(id)


func _hazards(rows: Array) -> void:
	var present := []
	for row in rows:
		var index: int = row[0]
		present.append(index)
		var entry: Dictionary = game.traps[index]
		var key: String = Hazard.ORDER[row[3]]
		var next: String = Views.PLATES[row[1]]
		var changed: bool = entry.state!=next
		var rig: bool = next in ["active","warning"]
		if rig and (entry.state not in ["active","warning"] or entry.get("kind")!=key):
			game.hazards.clear(index)
			game.hazards.types[index] = key
			game.hazards.arm(index)
		entry.left = row[2]
		entry.state = next
		entry.kind = key
		if changed:
			game.arena.set_trap(index,next)
			if next=="warning":
				game.soundscape.play_at("tension",game.trap_points[index],1.0,-13)
			elif next=="active":
				game.hazards.fire(index,false)
			else:
				game.hazards.clear(index)
		if next=="warning":
			game.arena.update_trap_warning(index,entry.left)
		if rig:
			game.hazards.animate(index)
	for index in game.traps.size():
		if index not in present and game.traps[index].state!="idle":
			game.traps[index] = {"state":"idle","left":0.0,"hit":[]}
			game.hazards.clear(index)
			game.arena.set_trap(index,"idle")


func _illusions(effects: Dictionary) -> void:
	var powers = game.powers
	if effects.has("dark"):
		var cut: Array = effects.dark
		if not powers.rim.visible or powers.zone!=cut[0]:
			powers._restore()
			powers.warn(cut[0])
		powers.warned = cut[1]
		if cut[2]>0 and powers.dark_left<=0:
			powers._lower()
		powers.dark_left = cut[2]
	elif powers.rim.visible:
		powers._restore()
		game.soundscape.play_at("ratchet",powers.zone,0.72,-17)
	if effects.has("witness"):
		var data: Array = effects.witness
		if powers.witness==null:
			powers.witness = Witness.new()
			powers.add_child(powers.witness)
			var role: String = EyesSurvivor.ARCHETYPES.keys()[data[4]%4]
			powers.witness.appear(data[0],role,data[4]>=4,data[3],data[1])
			game.soundscape.play_at("witness",data[0],0.92,-13)
		powers.witness.age = data[2]
		powers.witness.life = data[3]
		powers.witness.exposed = data[5]
	elif powers.witness!=null:
		powers.witness.queue_free()
		powers.witness = null


func _hunters(list: Array) -> void:
	var present := []
	for row in list:
		var id: int = row[8]
		present.append(id)
		if not casts.has(id):
			var node := Hunter.new()
			game.add_child(node)
			node.setup(game,row[1],Hunter.KINDS[row[0]])
			node.global_position = row[1]
			casts[id] = {"node":node,"row":row,"cast":id,"anchor":node.anchor,"arrival":node.arrival,"warmup":node.warmup}
			game.shadows.append(casts[id])
			game.soundscape.play_at("shadow",row[1],1.0,-12)
		var hunter: Hunter = casts[id].node
		casts[id].row = row
		if hunter.state!=row[4]:
			if row[4]=="windup":
				var sound := "rattle" if hunter.kind in ["Listener","Seamstress"] else "inhale"
				game.soundscape.play_at(sound,row[1],1.0,-8)
			elif row[4]=="strike":
				game.soundscape.play_at("lunge",row[1],1.0,-13)
			elif row[4]=="listen":
				game.soundscape.play_at("locate",row[1],1.0,-13)
		hunter.state = row[4]
		hunter.left = row[5]
		hunter.duration = row[6]
		hunter.arrival.visible = hunter.state=="arrive"
		hunter.signal_ring.visible = hunter.state in ["windup","strike"] or (
			hunter.kind=="Usher" and hunter.state in ["watch","ambush"])
		hunter.signal_ring.material_override = game.arena.mats.red if hunter.state=="strike" else (
			game.arena.mats.amber if hunter.state=="windup" else game.arena.mats.bone)
		var wire: Array = row[7]
		if wire.is_empty():
			if hunter.snare!=null:
				hunter.snare.queue_free()
				hunter.snare = null
		else:
			if hunter.snare==null:
				hunter.snare = Hunter.Filament.new()
				hunter.add_child(hunter.snare)
				hunter.snare.display(game,wire[0],wire[1])
			if wire[2] and not hunter.snare.armed:
				hunter.snare.arm()
	for id in casts.keys():
		if id not in present:
			game.shadows.erase(casts[id])
			casts[id].node.queue_free()
			casts.erase(id)


func tick(delta: float) -> void:
	since += delta
	if since>0.35:
		return
	game.powers.step(delta)
	for entry in casts.values():
		var hunter: Hunter = entry.node
		var row: Array = entry.row
		var blend := 1.0-exp(-delta*19.0)
		hunter.global_position = hunter.global_position.lerp(row[1],blend)
		hunter.rotation.y = lerp_angle(hunter.rotation.y,row[2],blend)
		var left := maxf(0.0,hunter.left-since)
		var progress := 1.0-left/hunter.duration if hunter.duration>0 else 0.0
		var arriving := hunter.state=="arrive"
		hunter.anchor.visible = arriving or hunter.state=="windup" and not game.arena.reduced_motion
		if arriving:
			hunter.arrival.text = "%s  /  %.1f s"%[hunter.kind.to_upper(),ceilf(left*10.0)/10.0]
			hunter.anchor.scale = Vector3.ONE*(1.0 if game.arena.reduced_motion else 1.0+left*0.45)
		elif hunter.anchor.visible:
			hunter.anchor.scale = Vector3.ONE*lerpf(0.35,float(Hunter.RADIUS[hunter.kind])/0.74,progress)
		hunter.form.pose(delta,row[3],hunter.state,progress,game.arena.reduced_motion)
