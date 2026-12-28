extends "res://tests/test_inspection_hall.gd"
## Verify the same scene authority and role projections used by ENet.
const Room = preload("res://scripts/direct/room.gd")
const Referee = preload("res://scripts/direct/referee.gd")
const Views = preload("res://scripts/direct/projection.gd")
const BODY := 113
const EYE := 281
var room: Room
var referee: Referee
var views := Views.new()
var body: EyesSurvivor
var seq := {BODY:0,EYE:0}
var beats := 0
var sockets := 0


func _hello(role: String, ticket := "") -> String:
	return "/".join([Room.VERSION,room.invitation,role,ticket])


func _join(id: int, role: String) -> void:
	_check(room.admit(id,_hello(role),0.0).is_empty() and room.confirm(id,0.0),"admit "+role)
	var welcome := room.welcome(id)
	_check(room.set_ready(id,welcome.epoch,1,true,0.0),"ready "+role)


func _membership() -> void:
	cases += 1
	for ip in ["127.0.0.1","10.0.16.55","172.16.3.8","172.31.0.7","192.168.10.2"]:
		_check(Room.allowed_address(ip),"private address "+ip)
	for ip in ["","localhost","0.0.0.0","255.255.255.255","172.15.3.1","172.32.0.1","192.169.5.1","192.168.1.255","10.256.1.2","::1"]:
		_check(not Room.allowed_address(ip),"reject non-local or ambiguous endpoints")
	for size in [5,6,7]:
		room = Room.new(size)
		_check(Room.Lobby.problem(Room.rules(size,127))=="","valid private preset")
		_check(not room.begin(),"no unaccompanied start")
		_check(room.admit(1,_hello("survivor"),0.)!="" and room.admit(26,"old/invalid/eye/",0.)!="","protocol and host boundary")
		_check(room.admit(26,_hello("eye").replace(room.invitation,"wrong"),0.)!="","wrong invitation")
		_join(EYE,"eye")
		_check(room.admit(20,_hello("eye"),0.)!="","singular Eye")
		for i in range(1,size):
			_join(40+i,"survivor")
		_check(room.admit(75,_hello("survivor"),0.)!="","no extra bodies")
		var welcome := room.welcome(41)
		var public := JSON.stringify(room.roster())
		_check(not welcome.ticket in public and not room.invitation in public and not "ticket" in public,"redact credentials")
		_check(room.begin() and not room.begin(),"lock once")
		_check(room.admit(48,_hello("survivor"),0.)!="","no uninvited replacements")
		var epoch: int = welcome.epoch
		_check(not room.validate(41,epoch,"move",1000000,1.0),"ignore huge sequence")
		for i in 20:
			_check(room.validate(41,epoch,"move",i+1,1.04),"movement within budget")
		_check(not room.validate(41,epoch,"move",21,1.05) and not room.validate(41,epoch,"move",21,3.0),"rate rejection cannot be replayed")
		_check(room.validate(41,epoch,"move",22,3.03),"rolling budget renews")
		_check(room.leave(41,5.)==1 and not room.online(1),"reserve disconnected survivor")
		_check(room.admit(49,_hello("eye",welcome.ticket),8.)!="","return ticket is role bound")
		_check(room.admit(49,_hello("survivor",welcome.ticket),8.)=="" and room.confirm(49,8.),"reclaim same seat")
		_check(room.slot_of(49)==1 and not room.validate(49,epoch,"act",1,9.),"old epoch cannot issue commands")
		room.leave(49,10.)
		_check(room.admit(50,_hello("survivor",welcome.ticket),70.)!="","60 second reservation is bounded")


func _send(peer: int, action: String, arg := 0, attempt := 0) -> String:
	var stream := "socket" if action=="socket" else "act"
	if stream=="socket":
		sockets += 1
	else:
		seq[peer] += 1
	var index: int = sockets if stream=="socket" else seq[peer]
	var epoch: int = room.seats[room.slot_of(peer)].epoch
	return referee.command(peer,epoch,index,action,arg,attempt,game.elapsed)


func _advance(seconds: float) -> void:
	game.elapsed += seconds
	referee.prepare(game.elapsed)


func _pulse(step: float, keep := true) -> float:
	var held: int = referee.leases.get(1,{}).get("id",0)
	if keep and held>0:
		beats += 1
		_check(referee.heartbeat(BODY,room.seats[1].epoch,beats,held,game.elapsed),"active lease refresh")
	_advance(step)
	var rate := referee.work(game.elapsed,step)
	if game.director.phase!="ended":
		game.director.charge_relay(step*minf(1.8,rate) if rate>0.0 else step,rate>0.0)
	return rate


func _authority() -> void:
	cases += 1
	room = Room.new(5)
	_join(BODY,"survivor")
	_join(EYE,"eye")
	_check(room.begin(),"all three seats ready")
	game.start_observance(Room.rules(5,18465),"Keeper",false)
	game.set_physics_process(false)
	for actor in game.actors:
		actor.set_physics_process(false)
	await physics_frame
	referee = Referee.new()
	referee.configure(game,room)
	views.configure(referee)
	body = game.actors[1]
	_check(body.remote and not game.actors[2].remote and game.actors.size()==5,"one AI gives up one existing body")
	var epoch: int = room.seats[1].epoch
	_check(_send(BODY,"use")==Referee.LOCKED and _send(EYE,"plate")==Referee.LOCKED,"no actions during preparation")
	_check(not referee.navigate(BODY,epoch,1,Vector2(1,1),Vector2.ZERO,1,0,0.),"no diagonal overspeed")
	_check(not referee.navigate(BODY,epoch,1,Vector2.ZERO,Vector2(NAN,0),1,0,0.),"nonfinite aim")
	_check(referee.navigate(BODY,epoch,1,Vector2(0,-0.6),Vector2(0.1,0.1),1,0,0.),"valid body intent")
	_advance(0.01)
	_check(body.bot_sprint and body.remote_move.length()>0.5,"sprint and partial tilt")
	var before := body.global_position
	body._physics_process(1.0/60)
	_check(body.global_position.distance_to(before)<0.2 and body.global_position.z<before.z,"authoritative capsule integrates displacement")
	_advance(0.30)
	_check(not body.bot_sprint and body.remote_move.is_zero_approx(),"stale motion becomes neutral")
	game.director.step(25.0)
	game.squad_world.state.set_live(true)
	_advance(25.)
	_check(_send(BODY,"focus")==Referee.DENY and _send(EYE,"use")==Referee.DENY,"roles cannot exchange powers")
	_check(_send(BODY,"use")==Referee.MISS,"server determines spatial target")
	_check(referee.command(BODY,epoch,seq[BODY],"use",0,0,game.elapsed)==Referee.LOST,"duplicates rejected")
	_check(referee.command(BODY,epoch,15,"finish",0,0,game.elapsed)==Referee.DENY,"no outcome RPC")
	_check(views.for_peer(9999).is_empty(),"outsider cannot read play")


func _eye_and_privacy() -> void:
	cases += 1
	_advance(1.1)
	var d: TrialDirector = game.director
	var initial := d.energy
	_check(_send(EYE,"socket",7)!=Referee.SUCCESS and d.energy==initial,"unregistered socket is free rejection")
	_check(_send(EYE,"socket",1)==Referee.SUCCESS and d.energy==initial-8,"ordinary socket charge")
	_check(views.for_peer(EYE).actors.is_empty(),"no observation during blink")
	_check(views.for_peer(EYE).eye.motes.is_empty() and views.for_peer(BODY).team.motes.size()==3,"socket transit hides loose objectives only from the Eye")
	_check(_send(EYE,"socket",2)!=Referee.SUCCESS and d.energy==initial-8,"recovery lock")
	var epoch: int = room.seats[Room.EYE].epoch
	_check(not referee.navigate(EYE,epoch,1,Vector2.ZERO,Vector2.ZERO,0,0,game.elapsed),"late aim from old socket")
	game.socket_warning_left = 0.0
	d.step(1.0)
	_advance(1.1)
	for actor in game.actors:
		actor.global_position = Vector3(-12,0.1,0)
	_check(not game.eye_sees(body.target_point()),"central monument occludes the body")
	var blocked := views.for_peer(EYE)
	_check(blocked.actors.is_empty() and not blocked.eye.commands.mark,"occluded body never transmitted")
	initial = d.energy
	_check(_send(EYE,"focus",1)!=Referee.SUCCESS and d.energy==initial,"failed mark spends no energy")
	body.global_position = Vector3(9,0.1,0)
	var direction: Vector3 = (body.target_point()-game.socket_points[1]).normalized()
	var aim := Vector2(atan2(-direction.x,-direction.z),asin(direction.y))
	_check(referee.navigate(EYE,epoch,1,Vector2.ZERO,aim,0,1,game.elapsed),"aim at visible survivor")
	game.arena.place_mote(0,Vector3(-12,0,0))
	game.arena.place_mote(1,Vector3(9,0,0))
	var seen := views.for_peer(EYE)
	var exposed := []
	for row in seen.eye.motes:
		exposed.append(row[0])
	_check(0 not in exposed and 1 in exposed,"dropped glass observes the same real sight ray as its carrier")
	_check(views.for_peer(BODY).team.motes.size()==3,"squad may recover unseen drops")
	game.whispers.reset(game)
	_check(seen.actors.size()==1 and seen.actors[0].size()==5 and seen.actors[0][0]==1,"limited pose without exact health")
	_check(_send(EYE,"focus",1)==Referee.SUCCESS and d.energy==initial-20,"mark resolves through the ordinary gaze path")
	var own := views.for_peer(BODY)
	_check(own.effects.iris==[game.elapsed,false] and views.for_peer(EYE).effects.iris==own.effects.iris,"the light tell carries time and band only")
	_check(own.own.marked>0 and not own.has("eye") and not seen.has("team") and not seen.has("own"),"owner-only resources and squad communication")
	for row in [own,seen]:
		_check(var_to_bytes(row).size()<Views.MAX_BYTES,"bounded steady snapshot")
		var raw := JSON.stringify(row)
		for forbidden in ["echo_sequence","answer","invitation","seed","ticket","memory","lease_target","peer"]:
			_check(not forbidden in raw,"no internal "+forbidden)
	var ticket: String = room.welcome(EYE).ticket
	var paid := d.energy
	referee.disconnect_seat(room.leave(EYE,game.elapsed))
	_check(room.admit(EYE,_hello("eye",ticket),game.elapsed)=="" and room.confirm(EYE,game.elapsed),"return Eye")
	referee.connect_seat(Room.EYE)
	_check(d.energy==paid and d.cooldowns.mark>0,"reconnect keeps energy and cooldown")



func _trials() -> void:
	cases += 1
	_advance(1.1)
	var d: TrialDirector = game.director
	for i in 3:
		body.global_position = game._mote_position(i)+Vector3(0,0.1,1)
		_check(_send(BODY,"use")==Referee.SUCCESS and body.carrying==i,"pick up mote at its world position")
		if i==0:
			body.health = 42.0
			var other: EyesSurvivor = game.player
			var source: Vector3 = body.global_position
			for turn in 3:
				game._report_step(body,0.95)
				game.whispers.step(game,0.25)
			var meter: Array = views.for_peer(BODY).own.meter
			_check(meter.size()==5 and meter[2]>0 and meter[0]<120.,"only the remote carrier sees their needle")
			var spectator := views.for_peer(EYE)
			_check(not spectator.eye.has("meter") and not spectator.effects.has("bell"),"no private audio or pressure in Eye view")
			_check(game.whispers.clock.view(other.carrying)[1]==0.,"no personal needle leak to the host")
			for turn in 5:
				game._report_step(body,0.95)
				game.whispers.step(game,0.25)
			var signal_data: Array = views.for_peer(EYE).effects.bell
			_check(signal_data.size()==2 and signal_data[0]==1 and signal_data[1]!=source and signal_data[1]!=body.target_point(),"a single public approximate sound with no ID")
			_check(signal_data==views.for_peer(BODY).effects.bell,"the same source for both roles")
			var ticket: String = room.welcome(BODY).ticket
			referee.disconnect_seat(room.leave(BODY,game.elapsed))
			_check(not body.remote and body.carrying==-1 and game.motes_state[i]==0,"carrier disconnect releases cargo before AI takeover")
			_check(game.whispers.reachable(game,body,i) and game.arena.mote_heights[i]<0.4,"disconnected carrier leaves a reachable floor drop")
			room.admit(BODY,_hello("survivor",ticket),game.elapsed)
			room.confirm(BODY,game.elapsed)
			referee.connect_seat(1)
			_check(body.remote and body.carrying==-1 and body.health==42.0,"reconnect cannot heal or duplicate cargo")
			_check(_send(BODY,"use")==Referee.SUCCESS and body.carrying==i,"reclaim after reconnect takes an explicit request")
		_check(views.for_peer(BODY).team.motes.size()==2-i,"consumed and carried capsules disappear from the floor")
		body.global_position = EyesArena.STATIONS.silent+Vector3(0,0.1,2)
		_check(_send(BODY,"use")==Referee.SUCCESS,"deliver to altar")
		var replay := referee.command(BODY,room.seats[1].epoch,seq[BODY],"use",0,0,game.elapsed)
		_check(replay==Referee.LOST and d.motes_delivered==i+1,"duplicate deposit has no effect")
		_advance(0.5)
	_check(d.seals.silent,"first public seal")
	body.global_position = EyesArena.STATIONS.echoes+Vector3(0,0.1,2)
	_check(_send(BODY,"use")==Referee.SUCCESS and referee.echo_slot==1,"one remote operator")
	var old := referee.attempt
	_check(_send(BODY,"echo",0,old)==Referee.DENY,"no early answer")
	game.recital.plant(game.elapsed,10.,2)
	_advance(2.51)
	_check(views.for_peer(BODY).own.echo==[old,2,-2,0],"the recipient can distinguish a forged beat")
	_check(referee.cue(2,game.elapsed).is_empty() and not views.for_peer(EYE).has("own"),"a decoy reveals no other seat's cue")
	_advance(1.86)
	_check(_send(BODY,"echo",d.echo_sequence[0],old)==Referee.DENY and d.echo_index==0,"reject the old 4.25 second deadline during a cut")
	_advance(.8)
	_check(_send(BODY,"repeat",0,old)==Referee.SUCCESS and old!=referee.attempt,"fresh attempt")
	_advance(0.72)
	for i in 4:
		var cue: Array = views.for_peer(BODY).own.echo
		_check(cue.size()==4 and cue[1]==d.echo_sequence[i] and cue[2]==i,"one presented symbol per cue")
		_check(referee.cue(2,game.elapsed).is_empty() and not views.for_peer(EYE).has("own"),"other seats never receive teaching cues")
		_advance(0.9)
	_check(_send(BODY,"echo",d.echo_sequence[0],old)==Referee.LOST and d.echo_index==0,"discard old attempt")
	for i in 4:
		_check(_send(BODY,"echo",d.echo_sequence[i],referee.attempt)==Referee.SUCCESS,"accept current attempt")
	_check(d.seals.echoes and referee.echo_slot==Room.ABSENT,"echo ownership released on seal")
	_advance(1.1)
	body.global_position = EyesArena.STATIONS.relay+Vector3(0,0.1,2)
	_check(_send(BODY,"use")==Referee.SUCCESS and referee.leases.has(1),"start server lease")
	var lease: int = referee.leases[1].id
	_pulse(0.4,false)
	_pulse(0.35,false)
	_check(is_equal_approx(d.relay_progress,Referee.LEASE/TrialDirector.RELAY_SECONDS),"lost release grants at most six tenths of a second")
	_check(not referee.leases.has(1) and not referee.heartbeat(BODY,room.seats[1].epoch,7,lease,game.elapsed),"old heartbeat cannot reopen expired lease")
	var epoch: int = room.seats[1].epoch
	_check(referee.navigate(BODY,epoch,2,Vector2.ZERO,Vector2.ZERO,0,1,game.elapsed,lease) and not referee.leases.has(1),"movement cannot resurrect a dead lease")
	_send(BODY,"use")
	var current: int = referee.leases[1].id
	var expiry: float = referee.leases[1].until
	_pulse(0.25,false)
	_check(not referee.navigate(BODY,epoch-1,3,Vector2.ZERO,Vector2.ZERO,0,1,game.elapsed,current),"old seat cannot carry a hold")
	_check(referee.navigate(BODY,epoch,3,Vector2.ZERO,Vector2.ZERO,0,1,game.elapsed,lease) and referee.leases[1].until==expiry,"old intent on fresh motion is inert")
	_check(referee.navigate(BODY,epoch,4,Vector2.ZERO,Vector2.ZERO,0,1,game.elapsed,current) and referee.leases[1].until>expiry,"current intent on fresh motion refreshes the lease")
	expiry = referee.leases[1].until
	_pulse(0.1,false)
	beats += 1
	_check(referee.heartbeat(BODY,epoch,beats,current,game.elapsed) and referee.leases[1].until==expiry,"a duplicate path cannot spend a second refresh")
	_pulse(0.21,false)
	_check(not referee.navigate(BODY,epoch,4,Vector2.ZERO,Vector2.ZERO,0,1,game.elapsed,current) and referee.leases[1].until==expiry,"a replay does not renew")
	_check(referee.navigate(BODY,epoch,5,Vector2.ZERO,Vector2.ZERO,0,1,game.elapsed) and referee.leases[1].until==expiry,"ordinary motion does not extend an action")
	body.global_position += Vector3.RIGHT*4
	_check(_pulse(0.1,false)==0 and not referee.leases.has(1),"leaving volume cancels work")
	body.global_position -= Vector3.RIGHT*4
	_send(BODY,"use")
	for i in 66:
		if d.seals.relay:
			break
		_pulse(0.21)
	_check(d.phase=="escape" and d.seals.relay,"lease integration reaches the third bank")
	_advance(1.1)
	body.global_position = EyesArena.EXIT_POSITION+Vector3(0,0.1,1)
	_check(_send(BODY,"use")==Referee.SUCCESS,"open exit lease")
	for i in 8:
		_pulse(0.21)
	_check(d.winner=="survivors" and d.phase=="ended","shared victory on the authority")
	var team := views.for_peer(BODY)
	var eye := views.for_peer(EYE)
	_check(team.seals==7 and team.winner==eye.winner and team.phase==eye.phase and team.deadline==eye.deadline,"consistent result for both roles")
	d.register_escape()
	_check(d.escaped_count==1 and _send(BODY,"use")==Referee.DENY,"terminal result commits once")


func _care() -> void:
	cases += 1
	const RIVAL := 114
	const PATIENT := 115
	seq[RIVAL] = 0
	seq[BODY] = 0
	beats = 0
	room = Room.new(5)
	_join(BODY,"survivor")
	_join(RIVAL,"survivor")
	_join(PATIENT,"survivor")
	_join(EYE,"eye")
	_check(room.begin(),"reserve two remote responders")
	game.start_observance(Room.rules(5,18465),"Keeper",false)
	game.set_physics_process(false)
	for actor in game.actors:
		actor.set_physics_process(false)
	await physics_frame
	referee = Referee.new()
	referee.configure(game,room)
	game.director.step(25.0)
	game.squad_world.step(0.35)
	_advance(25.0)
	body = game.actors[1]
	var rival: EyesSurvivor = game.actors[2]
	var casualty: EyesSurvivor = game.actors[3]
	casualty.global_position = Vector3(9,0,11)
	body.global_position = casualty.global_position-Vector3.RIGHT*1.28
	rival.global_position = casualty.global_position+Vector3.RIGHT*1.28
	for actor in [casualty,body,rival]:
		actor.invulnerability = 0.0
		actor.respawn_shield = 0.0
		actor.velocity = Vector3.ZERO
	game._hurt(casualty,100.0,"Casualty")
	var member: Dictionary = game.squad_world.state.members[casualty.get_instance_id()]
	_check(_send(BODY,"use")==Referee.SUCCESS and member.reviver==body.get_instance_id() and member.revive_progress==0.0,"reservation is atomic before the first tick")
	_check(_send(RIVAL,"use")!=Referee.SUCCESS and referee.leases.size()==1,"simultaneous second responder receives no grant")
	_pulse(0.16)
	_check(is_equal_approx(member.revive_progress,0.16) and body.aiding,"only one source of work")
	var aid := Views.new()
	aid.configure(referee)
	var reserve: Dictionary = aid.for_peer(BODY).own
	_check(is_equal_approx(reserve.seconds,.16) and reserve.seconds==aid.for_peer(PATIENT).own.rescue,"both ends read accepted aid")
	body.take_stride(true,10.)
	_check(aid.for_peer(BODY).own.winded and not aid.for_peer(RIVAL).own.winded,"exhaustion follows the correct body")
	body.restore_stamina()
	var lost: int = referee.leases[1].id
	game._hurt(body,1,"Interrupted")
	_pulse(0.05,false)
	_check(not body.aiding and member.revive_progress==0.0 and referee.leases.is_empty(),"a real wound ends the first reservation")
	_check(aid.for_peer(BODY).own.seconds==0. and aid.for_peer(PATIENT).own.rescue==0.,"both readings cancelled")
	_check(_send(RIVAL,"use")==Referee.SUCCESS and member.reviver==rival.get_instance_id(),"new assistance can start after interruption")
	_check(not referee.heartbeat(BODY,room.seats[1].epoch,2,lost,game.elapsed),"the previous helper cannot refresh a replacement")
	_advance(0.22)
	referee.work(game.elapsed,0.22)
	_check(is_equal_approx(member.revive_progress,0.22),"new helper starts at zero")
	referee.disconnect_seat(room.leave(RIVAL,game.elapsed))
	_check(member.reviver==0 and member.revive_progress==0.0 and not casualty.under_care,"leaving releases both the body and the timer")


func _run() -> void:
	_membership()
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "private-test"
	game.qa_done = true
	await _authority()
	_eye_and_privacy()
	_trials()
	await _care()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Direct authority: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)
