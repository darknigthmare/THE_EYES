extends "res://tests/test_direct_stations.gd"
## Third Observance over the private protocol. Mirrors the real host order
## of work, heat, then per-body tap or hold resolution.
const Bay = preload("res://scripts/third_apparatus.gd")
var beats := 0
var t: ThirdTrials


func _tick(seconds: float, renew := true) -> void:
	var ticket: int = fx.ref.leases.get(1,{}).get("id",0)
	if renew and ticket>0:
		beats += 1
		_check(fx.ref.heartbeat(BODY,fx.room.seats[1].epoch,beats,ticket,game.elapsed),"active hold pulse")
	_advance(seconds)
	fx.ref.work(game.elapsed,seconds)
	game.trial_world.step(seconds)


func _place_at(at: Vector3) -> void:
	actor.global_position = at+Vector3.BACK*.91
	actor.velocity = Vector3.ZERO
	_tick(.35,false)


func _hold_progress(label: String, kind: String) -> void:
	_send("use")
	_check(fx.ref.leases.get(1,{}).get("kind","")==kind,"fresh lease for "+label)
	for i in 5:
		_tick(.21)
	_store(label)
	var own: Dictionary = fx.states[BODY][-1].own
	_check(own.work==kind and absf(own.seconds-1.05)<.001,"one integration of "+label)
	for i in 5:
		_tick(.21)
	_check(not fx.ref.leases.has(1),"completed hold is retired")


func _refuges() -> void:
	cases += 1
	_store("start")
	_check(_body().strings[12]==-1 and _body().chimes.slice(15).count(-1)==4,"no remote clues at spawn")
	_place_at(Bay.CELL_POSITIONS[0])
	_send("use")
	_tick(6.1)
	game.socket_warning_left = .4
	_store("cold")
	game.socket_warning_left = 0.
	_check(_body().light[0]>5000 and _body().light[5]==1 and _body().light[4]<80000,"private charge, sector and cold")
	_check(fx.states[EYE][-1].devices.light[5]==-2,"covered socket contains no carrier")
	_place_at(Bay.LAMP_POSITIONS[1])
	_send("use",false)
	_check(fx.ref.leases.is_empty(),"no lease at the wrong refuge")
	_place_at(Bay.LAMP_POSITIONS[0])
	_send("use")
	_tick(.25)
	_tick(.46,false)
	_check(fx.ref.leases.is_empty() and t.light_holds.is_empty() and not t.light_lit[0],"stale hold interrupted")
	_send("use")
	_tick(.25)
	actor.velocity = Vector3.RIGHT
	_tick(.25)
	_check(fx.ref.leases.is_empty() and t.light_holds.is_empty(),"movement interrupted")
	actor.velocity = Vector3.ZERO
	_send("use")
	_tick(.25)
	actor.health -= 1.
	_tick(.25)
	_check(fx.ref.leases.is_empty() and t.light_holds.is_empty(),"wound interrupted")
	# A broken connection between two samples returns the cell and
	# destroys the old hold, even if its heartbeat is still in flight.
	_send("use")
	_tick(.25)
	var before := fx.room.welcome(BODY)
	var previous: int = fx.ref.leases[1].id
	fx.room.leave(BODY,game.elapsed)
	fx.ref.disconnect_seat(1)
	_check(t.light_holds.is_empty() and t.cell_available(0) and fx.ref.leases.is_empty(),"disconnect returns cell and releases partial work")
	var request := "/".join([Link.Room.VERSION,fx.room.invitation,"survivor",before.ticket])
	_check(fx.room.admit(BODY,request,game.elapsed).is_empty() and fx.room.confirm(BODY,game.elapsed),"same guest returns")
	fx.ref.connect_seat(1)
	_check(not fx.ref.heartbeat(BODY,before.epoch,beats+1,previous,game.elapsed),"expired channel stays inactive")
	_place_at(Bay.CELL_POSITIONS[0])
	_send("use")
	_place_at(Bay.BASE_REFUGE)
	_tick(3.)
	_check(is_equal_approx(t.charge_for(actor.get_instance_id()),100.),"recharge even after a broken hold")
	for i in 3:
		if i>0:
			_place_at(Bay.CELL_POSITIONS[i])
			_send("use")
		_place_at(Bay.LAMP_POSITIONS[i])
		_hold_progress("lamp"+str(i),"light_align")
		_check(t.light_lit[i] and not game.trial_world.has_cargo(actor),"lamp lit by guest")
	_check(game.director.seals.silent,"all three refuges")


func _cages() -> void:
	cases += 1
	var id := actor.get_instance_id()
	for i in 3:
		_place_at(Bay.STRINGS_DESK+Vector3.BACK)
		if i==0:
			_check(not _body().has("seed"),"no puzzle key")
			t.clue_cover = 4.
			_store("covered")
			_check(_body().strings[12]<0,"front shutter obscures the clue")
			_place_at(Bay.STRINGS_DESK+Vector3.FORWARD*2.7)
		_send("use")
		_store("read"+str(i))
		_check(_body().strings[12]>=0 and _body().strings[13]==1,"copy at actual readable face")
		_check(game.trial_world.third.examined.has(id) and not game.trial_world.third.examined.has(game.player.get_instance_id()),"separate readers")
		var rope := t.strings_answer()
		_place_at(Bay.ROPE_POSITIONS[rope])
		_send("reverse")
		_store("chalk"+str(i))
		_check(_body().strings[7]==rope and fx.states[EYE][-1].devices.strings[7]==-1,"team chalk only")
		_tick(.38)
		if i==0:
			_send("use")
			_tick(.28)
			_place_at(Bay.ROPE_POSITIONS[(rope+1)%4])
			_check(fx.ref.leases.is_empty() and t.strings_holds.is_empty(),"hold cannot slide to another rope")
			_place_at(Bay.ROPE_POSITIONS[rope])
			_check(t.rattle(),"arm real jolt")
			_tick(1.87)
			_send("use")
			for pulse in 4:
				_tick(.2)
			_check(t.strings_stage==0 and t.strings_holds.is_empty() and fx.ref.leases.is_empty(),"jolt cuts work, not the rope")
			_tick(1.)
		_hold_progress("cut"+str(i),"strings_cut")
		_check(t.strings_stage==i+1 and not t.must_release(id),"bank and release one stage")
		_tick(.41)
		_check(t.strings_holds.is_empty(),"held packet cannot begin next round")
	_check(game.director.seals.echoes,"cage open")


func _brass() -> void:
	cases += 1
	for body: EyesSurvivor in game.actors:
		body.global_position = Vector3(9,0,-13)
	for i in 2:
		_place_at(Bay.CHIMES_DESK+Vector3.BACK*.95)
		_send("use")
		_store("score"+str(i))
		_check(_body().chimes.slice(15)==PackedInt32Array(t.chimes_sequences[i]) and _body().chimes[14]==1,"copy current phrase")
		_check(game.trial_world.third.keeper.seen==-1 and _body().board.contains("REPLAY"),"guest read does not fill the host's score")
		_tick(.81)
		if i==0:
			_check(t.mark_rail(0),"arm a carriage")
		for j in 4:
			var bell: int = t.chimes_sequences[i][j]
			_place_at(t.bells.position(bell))
			_send("reverse")
			_tick(.26)
			_send("use")
			_store("strike%d%d"%[i,j])
			_check(t.damper==bell,"remote damper")
		_check(t.chimes_phrase==i+1,"phrase banked")
		if i==0:
			actor.global_position = Vector3(14,0,9)
			_tick(2.6)
			_store("move")
			_check(t.bells.moving>0. and _body().chimes.slice(15).count(-1)==4,"no next phrase in the distance")
			_tick(1.46)
			_check(t.bells.travel==ThirdTrials.Bells.RAIL,"physical relocation")
	_check(game.director.phase=="escape" and game.director.seals.relay,"remote escape phase")


func _third_schema() -> void:
	cases += 1
	var initial: Dictionary = fx.states[BODY][0]
	for key in ["light","strings","chimes"]:
		for i in initial.devices[key].size():
			var state := initial.duplicate(true)
			state.devices[key][i] = 10000000
			_check(not Shape.valid(state,1,7),key+" reject out of range field "+str(i))
	var invalid := initial.duplicate(true)
	invalid.devices.chimes[15] = 0
	_check(not Shape.valid(invalid,1,7),"no partial or stale phrase")
	invalid = initial.duplicate(true)
	invalid.devices.strings[1] = invalid.devices.strings[3]
	_check(not Shape.valid(invalid,1,7),"unique physical badges")
	invalid = initial.duplicate(true)
	invalid.devices.light[5] = 1
	invalid.devices.light[8] = 1
	_check(not Shape.valid(invalid,1,7),"no second cell per player")
	invalid = fx.states[EYE][snapshots.cold].duplicate(true)
	invalid.devices.light[5] = 1
	_check(not Shape.valid(invalid,-1,7),"no hidden owner on a blind socket")
	invalid = initial.duplicate(true)
	for key in ["echo","cargo","work"]:
		var other := initial.duplicate(true)
		other.own[key] = {"echo":[1,1,1,0],"cargo":1,"work":"relay"}[key]
		_check(not Shape.valid(other,1,7),"no dormant "+key)
	invalid.own.work = "strings_cut"
	_check(not Shape.valid(invalid,1,7),"no anonymous hold")


func _seat(peer: int) -> void:
	cases += 1
	var wire := fx.connect_view(game,peer)
	var client = game.direct.replica
	_check(client!=null and game.contract=="third","third selection")
	if client==null:
		return
	var view: ThirdTrials = game.director.trial_set.third
	for key in snapshots:
		var frame: Dictionary = fx.states[peer][snapshots[key]]
		var info: Dictionary = frame.devices
		_check(fx.show(game,peer,snapshots[key]),key+" display on "+str(peer))
		if client.last.is_empty():
			continue
		_check(not view.live and view.strings_stage==info.strings[4],key+" passive and in step")
		_check(view.chimes_phrase==info.chimes[0] and view.chimes_index==info.chimes[1],key+" current phrase")
		_check(view.chimes_phrase==2 or view.chimes_sequences[view.chimes_phrase]==Array(info.chimes.slice(15)),key+" revealed keys")
		if peer==EYE:
			continue
		var dial = game.ui.work_dial
		dial.step(game)
		if key.begins_with("lamp") or key.begins_with("cut"):
			var action := "CUT" if key.begins_with("cut") else "ALIGN"
			_check(dial.visible and dial.title==action and dial.percent in [50,52],"accepted work on replica "+key)
		match key:
			"cold":
				var meter: Dictionary = game.trial_world.third.meter(game.player)
				_check(meter.get("time",0.)>=6. and meter.get("level",0.)>70.,"guest HUD shows real lantern")
				_check(game.trial_world.cargo_source(game.player)==game.apparatus.third.cell_nodes[0],"own carried cell")
			"lamp0":
				_check(game.apparatus.third.lamp_levels[0]>.5,"moving physical alignment")
			"covered":
				_check(game.apparatus.third.strings_board.text.is_empty(),"no prior hint")
			"score0":
				_check(view.chimes_sequences[1].count(-1)==4 and game.trial_world.third.keeper.seen==0,"future phrase hidden")
			"move":
				_check(not game.apparatus.third.belfry.keys[0].visible,"keys actually hidden in geometry")
			"strike13":
				_check(view.completed.values().count(true)==3 and game.director.phase=="escape","three visible banks")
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
	await fx.setup(game,"third")
	actor = game.actors[1]
	t = game.director.trial_set.third
	_advance(25.)
	game.squad_world.state.set_live(true)
	_refuges()
	_cages()
	_brass()
	_third_schema()
	game._return_to_menu()
	await _seat(BODY)
	await _seat(EYE)
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Private Third: %d cases, %d views, %d peak B, %d assertions, %d failures"%[cases,snapshots.size()*2,peak,assertions,failures])
	quit(1 if failures>0 else 0)
