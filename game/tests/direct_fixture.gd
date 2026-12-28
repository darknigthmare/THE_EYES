extends RefCounted
## Stage display states with the real projection, then reuse the same world
## for the client. Never create an ENet peer in a rendering/unit fixture.
const Link = preload("res://scripts/direct/link.gd")
const Hunter = preload("res://scripts/hunter.gd")
const Witness = preload("res://scripts/false_witness.gd")
const BODY := 113
const EYE := 281
var room := Link.Room.new(7)
var ref := Link.Referee.new()
var views := Link.Views.new()
var states := {BODY:[],EYE:[]}
var ids := PackedByteArray()
var bays := PackedByteArray()


class Wire extends Link:
	var inputs := []
	var pulses := []
	var turns := []

	func send_action(action: String, arg := 0, attempt := 0) -> int:
		inputs.append([action,arg,attempt])
		return inputs.size()

	func send_heartbeat(id: int) -> void:
		pulses.append(id)

	func send_motion(stick: Vector2, aim: Vector2, buttons: int, socket: int, held := 0) -> void:
		turns.append([stick,aim,buttons,socket,held])


func _store() -> void:
	for peer in states:
		states[peer].append(views.for_peer(peer))


func setup(game, contract := "first", chosen := PackedByteArray()) -> void:
	room.contract = contract
	game.set_physics_process(false)
	game.ui.settings.audio = false
	game.start_observance(Link.Room.rules(7,72946,contract,chosen),"Keeper",true)
	for actor in game.actors:
		actor.set_physics_process(false)
	await game.get_tree().physics_frame
	for peer in states:
		var role := "eye" if peer==EYE else "survivor"
		var hello := "/".join([Link.Room.VERSION,room.invitation,role,""])
		room.admit(peer,hello,0.0)
		room.confirm(peer,0.0)
		room.set_ready(peer,room.welcome(peer).epoch,1,true,0.0)
	room.begin()
	ref.configure(game,room)
	views.configure(ref)
	ids = views.roster()
	bays = Link.Room.layout(game.director.trial_set)


func stage(game) -> void:
	await setup(game)
	_store()
	var actor: EyesSurvivor = game.actors[1]
	var d: TrialDirector = game.director
	d.step(25.0)
	game.squad_world.state.set_live(true)
	game.elapsed = 25.0
	actor.global_position = Vector3(1,0.1,17.4)
	actor.health = 73.0
	actor.gaze = 37
	actor.pitch = -0.07
	actor.rotation.y = 0.21
	actor.velocity = Vector3(0,0,-1.7)
	game.actors[2].global_position = Vector3(-2,0.1,15.2)
	game.actors[2].rotation.y = -2.63
	game.actors[3].global_position = Vector3(-6,0.1,-13)
	game.actors[4].global_position = Vector3(2.5,0.1,-13)
	ref.signals[2] = {"index":2,"point":Vector3(0,1.1,14),"until":29.0}
	game.marked_until[actor.get_instance_id()] = 31.0
	game.hazards.types[2] = "rewind"
	game.traps[2].state = "warning"
	game.traps[2].left = 1.15
	game.hazards.arm(2)
	game.powers.warn(Vector3(-5,0,14))
	game.powers.witness = Witness.new()
	game.powers.add_child(game.powers.witness)
	game.powers.witness.appear(Vector3(2,0,10),"Veil",false,10.0,-2.83)
	var h := Hunter.new()
	game.add_child(h)
	h.setup(game,Vector3(-3.1,0,10.8),"Seamstress")
	h.snare = Hunter.Filament.new()
	h.add_child(h.snare)
	h.snare.display(game,Vector3(-1,1,13),Vector3(-3,1,13))
	h._enter("windup",0.85)
	game.shadows.append({"node":h,"cast":55})
	_store()
	game.elapsed = 28.1
	h.snare.arm()
	h._enter("thread",4.4)
	game.powers.warned = 0
	game.powers.dark_left = 6.0
	game.traps[2].state = "active"
	d.relay_progress = 0.51
	actor.global_position = EyesArena.STATIONS.echoes+Vector3(0,0.1,2.1)
	ref.echo_slot = 1
	ref._restart_echo(game.elapsed-0.8)
	_store()
	game.elapsed += 4.65
	game.shadows.clear()
	h.queue_free()
	game.powers.reset()
	game.traps[2].state = "idle"
	ref.signals.clear()
	_store()
	ref._end_echo()
	game.elapsed += 2.0
	d.echo_index = 4
	d.seals.echoes = true
	actor.global_position = EyesArena.STATIONS.relay+Vector3(0,0.1,2.1)
	ref._hold(1,"relay",game.elapsed)
	_store()
	ref.leases.clear()
	game.elapsed += 9.0
	d.motes_delivered = 3
	d.relay_progress = 1.0
	d.seals.silent = true
	d.seals.relay = true
	d.phase = "ended"
	d.winner = "survivors"
	d.outcome_reason = "first_escape"
	_store()
	game._return_to_menu()


func connect_view(game, peer: int) -> Wire:
	var wire := Wire.new()
	wire.name = "Fixture"
	game.direct.add_child(wire)
	game.direct.link = wire
	wire.seat = room.welcome(peer)
	wire.seat.bays = bays
	wire.playing = true
	game.direct._begin(ids)
	return wire


func show(game, peer: int, index: int) -> bool:
	var client = game.direct.replica
	if client==null:
		return false
	var packet := Link.encode(states[peer][index])
	var ok: bool = client.apply(Link.decode(packet))
	if ok and not game.direct.finished:
		client.tick(1.0/60)
		client.hud()
	return ok
