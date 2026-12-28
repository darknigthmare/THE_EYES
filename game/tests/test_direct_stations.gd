extends "res://tests/test_inspection_hall.gd"
## Give a participant the real host controls. Save both views, tear down
## the authority and reconstruct each side from its own wire data alone.
const Fixture = preload("res://tests/direct_fixture.gd")
const Shape = preload("res://scripts/direct/frame_shape.gd")
const Link = preload("res://scripts/direct/link.gd")
const Props = preload("res://scripts/trial_apparatus.gd")
const BODY := Fixture.BODY
const EYE := Fixture.EYE
var fx := Fixture.new()
var seq := 0
var peak := 0
var actor: EyesSurvivor
var snapshots := {}
var order: Array[int] = []


func _advance(seconds: float) -> void:
	game.elapsed += seconds
	game.director.step(seconds)
	fx.ref.prepare(game.elapsed)


func _send(action: String, expect := true) -> void:
	seq += 1
	# Irrelevant parameters cannot select a shelf, lever or vessel.
	var result := fx.ref.command(BODY,fx.room.seats[1].epoch,seq,action,7,0,game.elapsed)
	_check((result==Link.Referee.SUCCESS)==expect,"%s at %s / %s"%[action,actor.global_position,result])


func _store(key: String) -> void:
	snapshots[key] = fx.states[BODY].size()
	fx._store()
	for peer in fx.states:
		var frame: Dictionary = fx.states[peer][-1]
		var packet := Link.encode(frame)
		peak = maxi(peak,packet.size())
		_check(not packet.is_empty() and packet.size()<=Link.PAYLOAD,key+" fits one normal packet")
		_check(Shape.valid(Link.decode(packet),fx.room.slot_of(peer),7),key+" passes validation for "+str(peer))
		var info: Dictionary = frame.devices
		_check(not info.has("seed") and not frame.has("seed") and not info.has("targets"),"private puzzle remains on server")
		if peer==EYE:
			_check(not info.has("board") and not info.has("hint") and frame.eye.motes.is_empty(),"no private prompts or inactive whispers for Eye")
		else:
			_check(frame.team.motes.is_empty() and frame.own.meter.is_empty() and frame.own.echo.is_empty(),"no legacy overlays")


func _body() -> Dictionary:
	return fx.states[BODY][-1].devices


func _lamp() -> void:
	cases += 1
	actor.global_position = Vector3(-17,0,-10.65)
	var puppet := Fixture.Witness.new()
	game.powers.add_child(puppet)
	game.powers.witness = puppet
	puppet.appear(actor.global_position+Vector3.BACK*2.35,"Veil",false,10.,0.)
	puppet.carry_copy(game.apparatus.relic_nodes[3])
	var beam := actor.lamp
	beam.show()
	var chest := puppet.global_position+Vector3.UP*1.17
	beam.look_at(chest)
	_check(game.player.camera.global_position.distance_to(chest)>beam.spot_range,"observer is beyond the beam")
	_check(game.trial_world.illuminated(chest),"guest has its own lamp origin and clear sight")
	game.powers.step(.62)
	_check(puppet.exposed>.99 and puppet.life<2.,"guest light breaks the witness")
	beam.hide()
	_store("forgery")
	_check(_body().vault[13]==3 and _body().vault[11]==63,"copy has no effect on stock")
	game.powers.reset()


func _vault() -> void:
	cases += 1
	var s: TrialSet = game.director.trial_set
	order.assign(s.vault_targets)
	actor.global_position = Vector3.ZERO
	_send("use",false)
	_store("away")
	_check(_body().vault.slice(24).count(-1)==4,"no order on closed desk")
	_advance(.4)
	actor.global_position = Props.VAULT_DESK+Vector3.BACK*2.
	_send("use")
	_store("open")
	_check(_body().vault.slice(24)==PackedInt32Array([order[0],order[1],-1,-1]),"first pair only")
	_check(_body().get("board","").contains(Props.RELIC_NAMES[order[1]]) and _body().get("hint","").contains("Pin"),"real prompt and reading")
	_advance(.4)
	_send("reverse")
	actor.global_position = Vector3.ZERO
	game.socket_warning_left = .4
	_store("note")
	_check(_body().vault.slice(24)==PackedInt32Array([order[0],-1,-1,-1]),"team note retained at distance")
	_check(fx.states[EYE][-1].devices.vault.slice(24).count(-1)==4,"team pin never appears in shuttered view")
	game.socket_warning_left = 0.
	_advance(4.)
	actor.global_position = Props.VAULT_DESK+Vector3.BACK*2.
	_store("half")
	_check(_body().vault.slice(24)==PackedInt32Array([order[0],-1,order[2],order[3]]),"later pair plus the team's note")
	_advance(4.)
	actor.global_position = game.trial_world.shelf(order[0])+Vector3.BACK
	_send("use")
	_advance(.4)
	_send("reverse")
	_store("held")
	_check(_body().vault[9]==order[0] and _body().vault[10]==1 and _body().board.contains("CRADLE  1"),"inspect actual pickup")
	_advance(.4)
	_send("drop")
	_check(not game.trial_world.has_cargo(actor),"return to shelf")
	for i in 4:
		_advance(.4)
		actor.global_position = game.trial_world.shelf(order[i])+Vector3.BACK
		_send("use")
		_advance(.4)
		actor.global_position = Props.CRADLE_POSITIONS[i]+Vector3.BACK
		_send("use")
		_store("bank"+str(i))
		_check(_body().vault[20+i]==order[i] and _body().vault[9]<0,"cradle secured")
	_check(game.director.seals.silent,"guest secured all four objects")


func _ritual() -> void:
	cases += 1
	var s: TrialSet = game.director.trial_set
	_advance(.4)
	actor.global_position = Props.RITUAL_CENTER+Vector3.BACK*1.6
	_send("use")
	_advance(.4)
	actor.global_position = Props.EMBER_POSITION+Vector3.BACK
	_send("use")
	game.socket_warning_left = .6
	_store("ember")
	_check(_body().ritual[8]==1 and _body().ritual[10]>0,"shared ember and printed copy")
	_check(fx.states[EYE][-1].devices.ritual[8]==-2 and fx.states[EYE][-1].devices.ritual[10]==0,"no hidden bearer or copy")
	game.socket_warning_left = 0.
	for i in 5:
		var id := s.ritual_sequence[i]
		_advance(.4)
		actor.global_position = Props.VESSEL_POSITIONS[id]+Vector3.BACK*.9
		if i==0:
			_send("reverse")
			_store("mark")
			_check(_body().ritual[11]==id and fx.states[EYE][-1].devices.ritual[11]==-1,"only the team sees marks")
			_advance(.4)
		_send("use")
		_store("light"+str(i))
		_check(_body().ritual[5]==i+1,"the remote wick changes")
	actor.global_position = Props.RITUAL_CENTER+Vector3.BACK*2.15
	_advance(2.)
	game.trial_world.step(2.)
	_store("walk")
	_advance(6.)
	game.trial_world.step(6.)
	_store("hold")
	_check(game.director.seals.echoes and _body().ritual[20]>0,"host checks occupied circle and slow effect")


func _clock() -> void:
	cases += 1
	var s: TrialSet = game.director.trial_set
	_advance(.4)
	actor.global_position = Props.CLOCK_CENTER+Vector3.BACK*1.55
	_send("reverse")
	_store("preview")
	_check(_body().clock[14]==0,"safe sample")
	_advance(.4)
	_send("reset_trial")
	_store("reset")
	_check(_body().clock[14]==-1,"restore clears example")
	var way := s.clock_solution()
	for i in way.size():
		var turn: Vector2i = way[i]
		_advance(.4)
		actor.global_position = Props.CLOCK_LEVERS[turn.x]+Vector3.BACK*.85
		_send("use" if turn.y==1 else "reverse")
		_store("gear"+str(i))
	_check(s.clock_hands==s.clock_target,"guest reaches target")
	_advance(.4)
	actor.global_position = Props.CLOCK_CENTER+Vector3.BACK*1.55
	_send("use")
	_store("escape")
	_check(game.director.phase=="escape" and game.director.seals.relay,"all three rooms open the north exit")


func _schema() -> void:
	cases += 1
	var base: Dictionary = fx.states[BODY][snapshots.away]
	for key in ["vault","ritual","clock"]:
		var corrupt := base.duplicate(true)
		corrupt.devices.erase(key)
		_check(not Shape.valid(corrupt,1,7),key+" must be complete")
		for i in base.devices[key].size():
			corrupt = base.duplicate(true)
			corrupt.devices[key][i] = 1000000000
			_check(not Shape.valid(corrupt,1,7),key+" out of range field "+str(i))
	for key in ["seed","route","phantom","score"]:
		var fake := base.duplicate(true)
		fake.devices[key] = "malformed"
		_check(not Shape.valid(fake,1,7),"no additional field "+key)
	var closed := base.duplicate(true)
	closed.devices.vault[24] = 3
	_check(not Shape.valid(closed,1,7),"no hidden order on the wire")
	var dirty := base.duplicate(true)
	dirty.devices.vault[14] = dirty.devices.vault[15]
	_check(not Shape.valid(dirty,1,7),"one address per relic")
	dirty = base.duplicate(true)
	dirty.devices.ritual[0] = dirty.devices.ritual[2]
	_check(not Shape.valid(dirty,1,7),"inscription must be a permutation")
	for fake in [[],PackedInt32Array([1]),PackedInt32Array([1,1000,0,0,0]),PackedInt32Array([1,2,-1,0,0]),PackedInt32Array([1,3,4,0,0])]:
		dirty = base.duplicate(true)
		dirty.devices.sounds = fake
		_check(not Shape.valid(dirty,1,7),"no invalid bell address")
	dirty = fx.states[EYE][snapshots.mark].duplicate(true)
	dirty.devices.ritual[11] = 2
	_check(not Shape.valid(dirty,-1,7),"protected marks cannot be decoded by Eye")


func _seat(peer: int) -> void:
	cases += 1
	var wire := fx.connect_view(game,peer)
	var client = game.direct.replica
	_check(client!=null and game.contract=="second","selected observance at both ends")
	if client==null:
		return
	var s: TrialSet = game.director.trial_set
	var copy: Dictionary = fx.states[peer][0].duplicate(true)
	copy.erase("devices")
	_check(not client.apply(copy) and client.last.is_empty(),"no upgrade or downgrade during play")
	for key in snapshots:
		var frame: Dictionary = fx.states[peer][snapshots[key]]
		var info: Dictionary = frame.devices
		_check(fx.show(game,peer,snapshots[key]),key+" restored")
		if client.last.is_empty():
			continue
		_check(not s.live and s.clock_hands==Array(info.clock.slice(0,3)),key+" real hands and passive replica")
		_check(s.ritual_sequence==Array(info.ritual.slice(0,5)) and s.ritual_index==info.ritual[5],key+" procession")
		_check(s.vault_targets==Array(info.vault.slice(24)),key+" no dummy answers")
		var remembered: int = client.stations.sounds.serial
		_check(client.apply(frame) and remembered==client.stations.sounds.serial,"no repeated cue")
		if peer==EYE:
			continue
		match key:
			"forgery":
				var puppet = game.powers.witness
				_check(puppet!=null and puppet.exposed>.94 and puppet.forgery!=null,"lamp and false copy restored")
			"open":
				for i in 4:
					var item: Node3D = game.apparatus.office.samples[i]
					_check(item.visible==(i<2),"paired shutters")
					if i<2:
						_check(item.get_child(0).mesh==game.apparatus.office.models[game.apparatus.office.GOODS[order[i]]],"the right miniature")
				_check(client._prompt().contains("Pin"),"hint authorized by host")
			"held":
				_check(game.gloves.examining and game.trial_world.cargo_source(game.player)==game.apparatus.relic_nodes[order[0]],"hands show correct relic")
			"bank3":
				for i in 4:
					_check(game.apparatus.cradle_objects[i].get_child(0).mesh==game.apparatus.office.models[game.apparatus.office.GOODS[order[i]]],"banked mesh")
			"ember":
				_check(game.trial_world.cargo_source(game.player)==game.apparatus.ember,"local slot maps to correct hand")
			"walk":
				_check(game.apparatus.candles.walkers.size()==2,"both approaching witnesses")
			"escape":
				_check(game.director.seals.values().count(true)==3 and game.director.phase=="escape","exit open on replica")
	if peer==BODY:
		for key in ["reverse","reset_trial","drop"]:
			var event := InputEventAction.new()
			event.action = key
			event.pressed = true
			client.input(event)
			_check(not wire.inputs.is_empty() and wire.inputs[-1][0]==key,key+" crosses the ordinary input path")
	game._return_to_menu()
	wire.queue_free()
	game.direct.link = null
	await process_frame


func _run() -> void:
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "private-test"
	game.qa_done = true
	await fx.setup(game,"second")
	actor = game.actors[1]
	_advance(25.)
	game.squad_world.state.set_live(true)
	_lamp()
	_vault()
	_ritual()
	_clock()
	_schema()
	game._return_to_menu()
	await _seat(BODY)
	await _seat(EYE)
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Private stations: %d cases, %d views, %d peak B, %d assertions, %d failures"%[cases,snapshots.size()*2,peak,assertions,failures])
	quit(1 if failures>0 else 0)
