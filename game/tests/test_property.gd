extends "res://tests/test_second_world.gd"
## Swap every possible decoy pair. Exercise the six shelf footprints on
## live floor rays and keep the physical dispatch and camera model in sync.

const Index = preload("res://scripts/card_index.gd")
const Lobby = preload("res://scripts/observance_rules.gd")
var arrangements := {}


func _run() -> void:
	_permutations()
	_loan()
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	await _register()
	await _powers()
	await _practice()
	paused = false
	Input.action_release("interact")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Memory Vault: %d cases, %d orders, %d assertions, %d failures"%[cases,arrangements.size(),assertions,failures])
	quit(1 if failures>0 else 0)


func _decoys(s: Rules) -> Array[int]:
	var ids: Array[int] = []
	for i in 6:
		if i not in s.vault_targets:
			ids.append(i)
	return ids


func _permutations() -> void:
	cases += 1
	var s := Rules.new()
	for match_seed in 5362:
		s.configure(match_seed,"second")
		s.set_live(true)
		var order := s.vault_targets.duplicate()
		if arrangements.has(order):
			continue
		arrangements[order] = match_seed
		var ids := _decoys(s)
		_check(ids.size()==2 and s.warn_decoy(ids[0]) and not s.warn_decoy(ids[1]),"one pair of surplus effects")
		s.step(2.398)
		_check(s.cards.rack[ids[0]]==ids[0],"never early")
		s.step(.01)
		_check(s.cards.rack[ids[0]]==ids[1] and s.cards.rack[ids[1]]==ids[0] and s.vault_targets==order,"decoys exchange their addresses alone")
		for i in 4:
			var item: int = order[i]
			_check(not s.warn_decoy(item) and s.cards.rack[item]==item and s.relic_available(item),"all targets remain obtainable")
			_check(s.pickup_relic(i+1,item) and s.deposit_relic(i+1,i) and not s.deposit_relic(i+1,i),"exactly one placement")
		_check(s.completed.silent and s.vault_cradles==order,"sealed")
		if arrangements.size()==360:
			break
	_check(arrangements.size()==360,"six choose four in all orders")


func _loan() -> void:
	cases += 1
	var s := Rules.new()
	s.configure(271126,"second")
	s.set_live(true)
	var ids := _decoys(s)
	var c := s.cards
	c.timed = true
	c.team = true
	_check(s.read_vault() and c.split and c.copies==1 and c.left==120.,"first live team reading")
	_check(s.mark_cradle(13) and s.mark_cradle(14) and not s.mark_cradle(15) and c.held.values()==[0,1],"cannot pin an unseen target")
	s.step(4.)
	_check(not c.seen(0) and c.seen(3) and s.mark_cradle(15) and s.mark_cradle(16),"second pair")
	_check(s.read_vault() and c.shown==4. and c.copies==1,"overlap does not reset or bypass")
	s.step(4.)
	_check(not s.mark_cradle(15) and s.read_vault() and not c.split and c.copies==2,"full replay after both pairs")
	_check(s.warn_decoy(ids[0]) and s.pickup_relic(4,ids[1]),"collect during warning")
	s.release_actor(4)
	s.step(3.)
	_check(c.requested<0 and c.rack[ids[0]]==ids[0],"no stale shift")
	_check(s.pickup_relic(5,s.vault_targets[1]) and s.deposit_relic(5,1) and not c.held.has(14),"one exact bank clears pinned row")
	_check(s.pickup_relic(6,s.vault_targets[2]) and s.weigh_relic(6),"carry and compare")
	_check(not s.deposit_relic(6,0) and s.carried_relic(6)==s.vault_targets[2] and c.refused==0,"wrong cradle keeps the item")
	_check(not s.deposit_relic(6,2),"short global actor delay")
	s.step(c.left-.001)
	_check(c.left>0. and s.carried_relic(6)>=0,"replay did not reset the deadline")
	s.step(.002)
	_check(c.left==0. and c.held.is_empty() and s.vault_carriers.is_empty() and s.vault_cradles[1]==s.vault_targets[1],"expired loans returned, locks permanent")
	_check(s.pickup_relic(31,ids[0]) and c.left==120.,"new checkout")
	for i in [0,2,3]:
		_check(s.pickup_relic(41+i,s.vault_targets[i]) and s.deposit_relic(41+i,i),"safe recovery")
	_check(s.completed.silent and s.vault_carriers.is_empty() and c.left==0. and c.held.is_empty(),"no spare cargo stranded on seal")


func _register() -> void:
	cases += 1
	var lobby := Lobby.preset("custom",286)
	lobby.contract = "second"
	lobby.eye = "ai"
	lobby.count = 5
	lobby.recovery = "final"
	_check(game.start_observance(lobby,"Veil",false)=="","real Register")
	game.set_physics_process(false)
	for actor: EyesSurvivor in game.actors:
		actor.active = false
	game.director.step(25.01)
	await physics_frame
	var s: Rules = game.director.trial_set
	var w = game.trial_world
	var props: Props = game.apparatus
	var model := props.office
	var a: EyesSurvivor = game.player
	_place(a,Props.VAULT_DESK,Vector3.BACK*2.)
	_check(w.interact(a) and s.cards.split and s.cards.left==120.,"first reading in a real squad")
	props.refresh(.38)
	_check(w.interact(a,-1) and s.cards.held[a.get_instance_id()]==0,"pin via reverse key")
	for j in 8:
		_check(model.samples[j].visible==(j%4<2),"paired windows on both faces")
	s.step(4.05)
	props.refresh(.3)
	_check(not model.samples[1].visible and model.samples[7].visible,"second half")
	_place(a,Props.RELIC_POSITIONS[2])
	_check(not w.perform(a,"vault_note"),"no remote pin or replay")
	s.step(4.)
	_place(a,Props.VAULT_DESK,Vector3.BACK*1.99)
	_check(w.interact(a) and s.cards.seen(0) and s.cards.seen(3),"replay")
	game.ui.settings.large_text = true
	game._apply_settings(game.ui.settings,false)
	game._update_hud()
	await process_frame
	var detail: Label = game.ui.objective_label
	_check(detail.get_line_count()==detail.get_visible_line_count(),"all four in large text")
	game.ui.settings.large_text = false
	game._apply_settings(game.ui.settings,false)
	var first := s.vault_targets[0]
	_place(a,Props.RELIC_POSITIONS[first])
	_check(w.interact(a) and "CRADLE  1" in w.vault_display(a),"the pinned comparison travels")
	_check(w.interact(a,-1) and s.cards.inspecting.has(a.get_instance_id()),"inspect in place")
	s.step(3.6)
	_check(s.cards.inspecting.is_empty(),"return to carry position")
	_place(a,Props.CRADLE_POSITIONS[1])
	_check(w.interact(a) and s.cards.refused==1 and w.has_cargo(a),"wrong pan")
	props.refresh(.1)
	_check(model.cradles[2].text=="REFUSED" and model.cradles[3].text=="REFUSED","wrong feedback on either side")
	_place(a,Props.CRADLE_POSITIONS[0])
	s.step(.36)
	_check(w.interact(a) and s.vault_cradles[0]==first,"input after slight delay")
	props.refresh(.44)
	_check(props.cradle_objects[0].visible and model.jaws[0].rotation.z>.11,"visible locked pan")


func _target(slot: int) -> Vector3:
	for socket in [2,3,1,0]:
		game._set_socket(socket,true)
		for j in 12:
			var point := Props.RELIC_POSITIONS[slot]+Vector3.BACK.rotated(Vector3.UP,j*TAU/12.)*1.47
			var ray: Vector3 = point-game.socket_points[socket]
			game.eye_yaw = atan2(-ray.x,-ray.z)
			game.eye_pitch = atan2(ray.y,Vector2(ray.x,ray.z).length())
			game._update_eye_rotation()
			var hit: Dictionary = game._aimed_floor()
			if not hit.is_empty() and game.powers.preview("witness",hit.position)=="forgery" and game.powers.shelf_at(hit.position)==slot:
				return hit.position
	return Vector3.INF


func _powers() -> void:
	cases += 1
	await _start_isolated("second","eye")
	var p = game.powers
	var s: Rules = game.director.trial_set
	var w = game.trial_world
	var props: Props = game.apparatus
	var a: EyesSurvivor = game.bots[0].actor
	var ids := _decoys(s)
	for slot in 6:
		_check(_target(slot).is_finite(),"both decoys and genuine items can host a forgery at shelf %d"%slot)
	var at := _target(ids[0])
	if not at.is_finite():
		return
	var before: float = game.director.energy
	_check(p.issue("witness",at) and s.cards.requested==ids[0],"real false copy and shift")
	_near(game.director.energy,before-18.,"same price")
	var copy: MeshInstance3D = p.witness.forgery
	_check(copy!=null and copy.mesh==props.office.models[props.office.GOODS[ids[0]]] and p.witness.find_children("*","CollisionObject3D",true,false).is_empty(),"same geometry, no physical claim")
	p.step(.65)
	_check(copy.visible and s.relic_available(ids[0]),"phantom does not claim")
	_check(p.preview("blackout",at)=="aisle" and p.issue("blackout",at),"pay for name cover")
	_check(s.cards.covered<0,"announced label cover")
	s.step(2.42)
	p.step(2.42)
	props.refresh(.46)
	var pos := Props.RELIC_POSITIONS[ids[0]]
	var j := ids[0]*2
	_check(s.cards.covered==ids[0] and not props.office.names[j].visible and props.office.symbols[j].visible,"covered address still shows a stamp")
	_check(w.shelf(ids[1])==pos and props.relic_nodes[ids[1]].position.slide(Vector3.UP)==pos,"model follows new shelf")
	_place(a,pos)
	_check(not w.perform(a,"vault_pickup",ids[0]) and "obscured" in w.hint(a),"previous identity rejected without leaking its new name")
	_check(w.interact(a) and s.carried_relic(a.get_instance_id())==ids[1],"retrieve new occupant")
	a.global_position.y = -4.
	w.step(.2)
	_check(s.relic_available(ids[1]),"out-of-world return")
	p.step(7.21)
	props.refresh(.27)
	_check(s.cards.covered<0 and props.office.names[j].text==Index.NAMES[ids[1]] and props.office.names[j].visible,"new name after outage")


func _practice() -> void:
	cases += 1
	game.start_match("practice","Tinker","story",286,"second","vault")
	game.set_physics_process(false)
	game.ui.settings.quality = 0
	game._apply_settings(game.ui.settings,false)
	await physics_frame
	var w = game.trial_world
	var s: Rules = game.director.trial_set
	var props: Props = game.apparatus
	var a: EyesSurvivor = game.player
	_place(a,Props.VAULT_DESK,Vector3.BACK*2.15)
	_check(w.interact(a) and s.cards.shown==12. and s.cards.left==0. and not s.cards.split,"extended practice window")
	s.step(9.)
	props.refresh(.6)
	_check(props.office.samples[0].visible and props.office.samples[7].visible,"complete reference at nine seconds")
	for i in 6:
		_place(a,Props.RELIC_POSITIONS[i])
		var sign := props.office.symbols[2*i]
		_check(sign.visible and sign.mesh==props.office.models[props.office.SIGNS[i]] and props.office.names[i*2].text==Index.NAMES[i] and Index.MARKS[i] in w.hint(a),"low detail cues for shelf %d"%i)
		_check(w.interact(a) and w.cargo_source(a).get_child(0).mesh==props.office.models[props.office.GOODS[i]],"carry the actual model")
		w.release(a)
