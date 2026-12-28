extends SceneTree
## Start through the actual menu for each identity, then exercise the view rig.

var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _glove_mesh(hand) -> void:
	var model: ArrayMesh = hand.costume.mesh
	var data := model.surface_get_arrays(0)
	var joints: PackedInt32Array = data[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
	var tangents: PackedFloat32Array = data[Mesh.ARRAY_TANGENT]
	var vertices: int = data[Mesh.ARRAY_VERTEX].size()
	_check(hand.joints.size()==37 and hand.skeleton.get_bone_count()==37,"37 matching rig pivots")
	var low: bool = model==hand.ECONOMY
	var budget := 14500 if low else 55000
	var limit := 9000 if low else 35000
	_check(model.get_surface_count()==1 and data[Mesh.ARRAY_INDEX].size()/3<budget and vertices<limit,"one shared close-up mesh inside the geometry budget")
	_check(hand.costume.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no shadow in the play space")
	_check(joints.size()==vertices*4 and weights.size()==vertices*4 and tangents.size()==vertices*4,"four weights and tangent frame per vertex")
	var covered := {}
	var valid := true
	for i in vertices:
		var total := 0.
		for j in 4:
			var at := i*4+j
			if not is_finite(tangents[at]) or joints[at]<0 or joints[at]>=37:
				valid = false
			if weights[at]>0.:
				covered[joints[at]] = true
			total += weights[at]
		if absf(total-1.)>.0001 or not data[Mesh.ARRAY_NORMAL][i].is_normalized():
			valid = false
			break
	_check(valid and covered.size()==36,"all moving bones are weighted and finite")


func _contact(hand, glass: bool) -> void:
	var to_grip: Transform3D = hand.global_transform.affine_inverse()
	var centre: Vector3 = hand.cargo.position
	_check(hand.contact.size()==30,"one rotation for each of the 30 phalanges")
	for i in 2:
		for d in 5:
			var first: int = 4+hand.Pattern.STRIDE*i+3*d
			var pivot: Node3D = hand.joints[first+2]
			var tip: Vector3 = to_grip*pivot.to_global(Vector3.DOWN*hand.Pattern.LENGTH[d].z*.001)-centre
			var side := 1. if i==1 else -1.
			_check(tip.is_finite() and tip.x*side>.006,"fingers keep their side of the grip")
			if glass:
				_check(tip.length()>hand.half.x and tip.length()<hand.half.x+.013,"pads contact the outer glass")
				_check((tip.z>0.)==(d==4),"thumb opposes four fingers")
			for k in 3:
				var joint: Node3D = hand.joints[first+k]
				_check(joint.basis.determinant()>.999 and joint.basis.determinant()<1.001,"no scaling at a phalanx")


func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.set_physics_process(false)
	var cast: Dictionary = {}
	_check(game.ui.role_select.item_count == 8,"eight people offered")
	game.ui.settings.quality = 0
	game._apply_settings(game.ui.settings,false)
	for i in 8:
		game.ui.role_select.select(i)
		game.ui.role_select.item_selected.emit(i)
		game.ui._start("squad")
		var actor: EyesSurvivor = game.player
		_check(actor.archetype == EyesSurvivor.ARCHETYPES.keys()[i%4],"role matches selection")
		_check(actor.params == EyesSurvivor.ARCHETYPES[actor.archetype],"no change to stats")
		cast[actor.display_name] = true
		var unique := {}
		for member: EyesSurvivor in game.actors:
			unique[member.display_name] = true
		_check(unique.size()==5 and game.bots.size()==4,"duplicate-free squad")
		var hand = game.gloves
		if i==0:
			_check(hand.costume.mesh==hand.ECONOMY,"low detail takes effect at first spawn")
			_glove_mesh(hand)
			var skin: Skin = hand.costume.skin
			game.ui.settings.quality = 2
			game._apply_settings(game.ui.settings,false)
			_check(hand.costume.mesh==hand.FIELD and hand.costume.skin==skin,"high detail keeps the same skeleton")
			_glove_mesh(hand)
		_check(hand.expression.get_shader_parameter("identity")==i,"skin and clothing follow identity")
		_check(hand.identity == i and hand.get_parent() == actor.camera,"matching clothing and hand rig")
		_check(hand.costume.mesh.get_surface_count()==1 and hand.find_children("*","CollisionObject3D",true,false).is_empty(),"one cosmetic surface")
		hand.step(actor,0.3,true,false,false)
		_check(hand.visible and hand.display_pose=="carry" and hand.fingers[0].rotation.z > 0.45,"grip while carrying")
		hand.step(actor,0.3,false,true,false)
		_check(hand.display_pose=="rescue" and hand.extension.y>0.8,"revive gesture")
		hand.step(actor,0.3,true,true,true)
		_check(not hand.visible,"no hands over a puzzle")
		actor.motion_reduced = true
		actor.health -= 10
		hand.step(actor,0.1,false,false,false)
		_check(not hand.visible,"reduced motion suppresses flinch")
		hand.step(actor,0.01,true,false,false)
		var frame: Transform3D = hand.elbows[1].transform
		actor.bob_time += 1.7
		hand.step(actor,0.01,true,false,false)
		_check(hand.elbows[1].transform == frame,"still hands when motion reduced")
		actor.set_downed(true)
		hand.step(actor,0.1,true,false,false)
		_check(not hand.visible,"no stale carry after down")
		game._return_to_menu()
		await process_frame
		_check(game.gloves == null and not is_instance_valid(hand),"view rig released")
	_check(cast.size()==8 and cast.has("Ivo Mercer") and cast.has("Soren Bell"),"distinct players")
	for contract in ["first","second","third"]:
		game.start_match("survivor","Tinker","standard",271126,contract)
		game.director.step(8.0)
		var id: int = game.player.get_instance_id()
		var state = game.director.trial_set
		var items: Array = ["whisper"] if contract == "first" else (["crown","ember"] if contract == "second" else ["cell"])
		for item in items:
			match item:
				"whisper":
					game.player.global_position = game._mote_position(1)+Vector3.BACK
					_check(game._pickup(game.player,1),"take an owned whisper")
				"crown": _check(state.pickup_relic(id,4),"pick up crown")
				"ember": _check(state.take_ember(id),"pick up ember")
				"cell": _check(state.third.pickup_cell(id,0),"pick up lantern")
			var source: Node3D = game.trial_world.cargo_source(game.player)
			_check(source != null,item+" has a physical source")
			var original: Transform3D = source.global_transform
			game.gloves.show_cargo(source)
			game.gloves.step(game.player,0.5,true,false,false)
			_check(game.gloves.cargo.visible and game.gloves.cargo.get_child_count()>0,item+" visible while carrying")
			_contact(game.gloves,item=="whisper")
			var pose: Array = game.gloves.contact.duplicate()
			game.gloves.detail(0)
			_check(game.gloves.costume.mesh==game.gloves.ECONOMY and game.gloves.cargo.get_child_count()>0,"lowering detail retains the prop")
			game.gloves.detail(2)
			game.player.bob_time += 1.17
			game.gloves.step(game.player,0.2,true,false,false)
			_check(game.gloves.contact==pose,"the solve stays stable during travel")
			_check(source.global_transform == original,item+" shelf unchanged")
			_check(game.gloves.cargo.find_children("*","CollisionObject3D",true,false).is_empty(),item+" no helper colliders")
			game.trial_world.release(game.player)
			game.gloves.show_cargo(game.trial_world.cargo_source(game.player))
			await process_frame
			_check(game.gloves.cargo.get_child_count()==0,item+" model released")
	game.ui._start("eye")
	_check(game.gloves == null,"no survivor hands on an Eye socket")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Cast: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)
