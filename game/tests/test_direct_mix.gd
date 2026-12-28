extends "res://tests/test_inspection_hall.gd"
## Every triple goes through launch, selection, both host projections,
## compression and a fresh private guest. No fixed puzzle seed on the wire.
const Fixture = preload("res://tests/direct_fixture.gd")
const Link = preload("res://scripts/direct/link.gd")
const Room = Link.Room
const Shape = preload("res://scripts/direct/frame_shape.gd")
var peak := 0


func _layout(bays: PackedByteArray) -> void:
	cases += 1
	var title := str(bays)
	var seats := Fixture.new()
	var rules := Room.rules(7,193,"mix",bays)
	_check(Room.accepts("mix",bays) and Room.Lobby.problem(rules)=="",title+" validated custom selection")
	for i in 3:
		_check(Room.accepts(Room.CONTRACTS[i],bays)==(bays.count(i)==3),title+" use only negotiated layouts")
	await seats.setup(game,"mix",bays)
	game.director.step(25.)
	game.squad_world.state.set_live(true)
	game.elapsed = 25.
	_check(seats.bays==bays and game.contract=="mix",title+" host layout")
	seats._store()
	for peer in seats.states:
		var frame: Dictionary = seats.states[peer][0]
		var packet := Link.encode(frame)
		peak = maxi(peak,packet.size())
		_check(Shape.valid(Link.decode(packet),seats.room.slot_of(peer),7) and packet.size()<=Link.PAYLOAD,title+" role frame")
		for i in 3:
			var id: String = rules.trials[i]
			_check(frame.devices.has(id)==(bays[i]!=0),title+" only installed mechanisms "+id)
			_check(not frame.has("seed") and not frame.devices.has("seed"),title+" no puzzle key")
	game._return_to_menu()
	var recipient := Fixture.BODY if cases%2==1 else Fixture.EYE
	var wire := seats.connect_view(game,recipient)
	_check(seats.show(game,recipient,0),title+" guest sees chosen room")
	var view: TrialSet = game.director.trial_set
	_check(Room.layout(view)==bays and not view.live,title+" same physical selection with no guest authority")
	var client = game.direct.replica
	if client!=null:
		var frame: Dictionary = seats.states[recipient][0].duplicate(true)
		frame.rev += 1
		frame.devices.bays[0] = (bays[0]+1)%3
		_check(not client.apply(frame) and Room.layout(view)==bays,title+" no mid-match replacement")
		var props: EyesTrialApparatus = game.apparatus
		_check((props.office!=null)==(bays[0]==1) and (props.third.light_board!=null)==(bays[0]==2),title+" northwest assembly")
		_check((props.candles!=null)==(bays[1]==1) and (props.third.strings_board!=null)==(bays[1]==2),title+" northeast assembly")
		_check((props.regulator!=null)==(bays[2]==1) and (props.third.chimes_board!=null)==(bays[2]==2),title+" south assembly")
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
	for bad in [[],[0],[1,1],[1,1,1,1],[1,1,3],[255,1,2]]:
		_check(not Room.accepts("mix",PackedByteArray(bad)),"invalid layout")
	for i in 3:
		for j in 3:
			for k in 3:
				await _layout(PackedByteArray([i,j,k]))
		print("Private combinations played: ",cases)
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Private Mix: %d layouts, %d peak B, %d assertions, %d failures"%[cases,peak,assertions,failures])
	quit(1 if failures>0 else 0)
