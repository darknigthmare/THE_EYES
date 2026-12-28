extends "res://tests/test_controls.gd"
## Play, review, close and reload through the normal result writer. All
## records, including failed writes and fallbacks, stay in the QA namespace.

const Track = preload("res://scripts/review_track.gd")
const MatchFile = preload("res://scripts/result_file.gd")
const Book = preload("res://scripts/chronicle.gd")
var ledger_path := path+".report"
var review
var written := ""


func _store(location: String, data: Variant) -> void:
	var handle := FileAccess.open(location,FileAccess.WRITE)
	handle.store_string(JSON.stringify(data))
	handle.close()


func _live_review() -> void:
	cases += 1
	game.start_match("survivor","Veil","standard",271126)
	game.player.set_physics_process(false)
	var d: TrialDirector = game.director
	var trace: Track = game.track
	_check(trace.frames.size()==1 and trace.events==[[0,"begin"]],"initial state")
	game.elapsed = 8.0
	game.player.respawn_shield = 0
	d.step(8.0)
	for i in 200:
		game.player_seen = i%60>=30
		game.player.gaze = i%60
		game.elapsed += 0.25
		game.player.global_position = Vector3(sin(i*0.1)*12,0,20-i*0.2)
		if i==53:
			game._hurt(game.player,25,"Impact")
		if i%85==1:
			d._complete_seal(["silent","echoes","relay"][i/85])
		trace.sample(game)
	d.register_escape()
	_check(trace.stopped and Track.valid(trace.data),"valid survivor run")
	_check(trace.frames.size()==201,"4 Hz sampling, terminal tick replaces the last")
	_check(trace.last_time.has("wound") and trace.last_time.has("escape") and trace.last_time.has("hidden"),"observed hit, gaze lost and door")
	var frame_count := trace.frames.size()
	var events := trace.events.size()
	trace.mark(game.elapsed,"seen")
	trace.sample(game,true)
	_check(trace.frames.size()==frame_count and trace.events.size()==events,"end freezes review")
	_check(game.match_file.last_error.is_empty() and FileAccess.file_exists(ledger_path),"saved match report")
	var restored := MatchFile.new(ledger_path)
	var persisted := restored.review()
	if persisted.is_empty():
		_check(false,"report absent "+restored.last_error)
		return
	written = FileAccess.get_sha256(ledger_path)
	_check(persisted==JSON.parse_string(JSON.stringify(trace.data)),"all data round trips")
	_check(review.current.is_visible_in_tree() and not review.layer.visible,"optional results button")
	review.current.pressed.emit()
	await process_frame
	_check(review.layer.visible and review.play.has_focus() and not game.ui.result_return.has_focus(),"review takes focus")
	var before: Dictionary = game.chronicle.snapshot()
	_tap(_key(KEY_DOWN))
	_check(review.selected==1 and review.clock==8000,"step to hunt")
	_tap(_key(KEY_LEFT))
	_check(review.clock==3000 and not review.playing,"rewind five seconds")
	_tap(_button(JOY_BUTTON_RIGHT_SHOULDER))
	_check(review.clock==8000,"controller seek")
	review.speed.pressed.emit()
	review.play.pressed.emit()
	review.tick(0.5)
	_check(review.clock==10000 and review.playing,"4x playback")
	_tap(_key(KEY_END))
	_check(review.cursor==frame_count-1 and review.selected==events-1 and not review.playing,"seek to last event")
	review._row(0)
	_check(review.clock<game.elapsed*1000,"click event")
	_tap(_key(KEY_F1))
	_check(not game.ui.help_panel.visible,"modal owns input")
	_tap(_key(KEY_ESCAPE))
	await process_frame
	_check(not review.layer.visible and game.ui.result_panel.visible and review.current.has_focus(),"back to result")
	_check(before==game.chronicle.snapshot() and d.phase=="ended" and written==FileAccess.get_sha256(ledger_path),"review cannot award again")
	game._return_to_menu()
	review.saved = {}
	game.match_file = restored
	game._open_register()
	_check(review.archive.is_visible_in_tree(),"available after reopen")
	_check(not review.archive.get_rect().intersects(game.ui.register_view.seed_field.get_rect()),"report button clears seed editor")
	await process_frame
	review.archive.pressed.emit()
	_tap(_key(KEY_END))
	_check(review.selected==events-1 and review.track.role=="survivor","resume historical report")
	_tap(_button(JOY_BUTTON_B))
	await process_frame
	_check(game.ui.register_view.sheet.visible and review.archive.has_focus(),"return to Register")
	game._return_to_menu()


func _different_roles() -> void:
	cases += 1
	game.qa_capture = "review-only"
	game.start_match("eye","Keeper","standard",1234)
	game.director.step(8.0)
	game.elapsed = 9.0
	game.track.pressure = true
	game.track.sample(game)
	game.director.switch_socket(2)
	game.elapsed += 1.0
	game.director._finish("eye","hunt_timeout")
	_check(Track.valid(review.live) and review.live.role=="eye","Eye timeline")
	_check(game.track.last_time.has("blink") and game.track.last_time.has("seen"),"Eye contacts and transfer")
	for frame in game.track.frames:
		var at: Vector3 = game.socket_points[frame[5]]
		_check(frame[1]==roundi(at.x*100) and frame[2]==roundi(at.z*100) and frame.size()==10,"only Eye socket position in the frame")
	var watch: Dictionary = review.live.duplicate(true)
	game._return_to_menu()
	game.controls.options.pace = 0.75
	for id in ["relay","mirrors"]:
		_check(game.start_practice(id,"Keeper",454),"practice "+id)
		game.elapsed = 4.0
		game.track.sample(game)
		if id=="relay":
			game.director._complete_seal("relay")
		else:
			game.director.annex.completed = true
			game.director.settle_annex()
		_check(Track.valid(review.live) and review.live.role=="practice" and review.live.trial==id,"drill replay "+id)
		_check(review.drill.is_visible_in_tree() and not review.current.visible,"only drill review")
		await process_frame
		review.drill.pressed.emit()
		await process_frame
		_check(review.layer.visible and review.track.pace==75,"assisted speed labelled")
		_tap(_key(KEY_ESCAPE))
		_check(review.saved==watch and FileAccess.get_sha256(ledger_path)==written,"practice leaves last match and rewards untouched")
		game._return_to_menu()
	for stage in range(1,5):
		game.start_match("survivor","Keeper","standard",8811,Ruleset.CHAPTERS[stage-1])
		game.elapsed = 4.0
		game.track.sample(game)
		_check(Track.valid(game.track.data) and game.track.areas[0][3].size()>0,"layout for "+game.contract)
		game._return_to_menu()
	game.start_observance(Ruleset.preset("training",34),"Runner",false)
	_check(game.track==null and not review.drill.visible and not review.current.visible,"no competitive report for lessons")
	game._return_to_menu()


func _reader() -> void:
	cases += 1
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ledger_path))
	var original: Dictionary = doc.review
	var bad := ledger_path+".invalid"
	for key in ["contract","seed","areas","events","frames","role","pace","version","condensed"]:
		var corrupt := original.duplicate(true)
		corrupt[key] = {"wrong":key}
		_check(not Track.valid(corrupt),"reject "+key)
	var object := original.duplicate(true)
	object.events[0][1] = "untrusted"
	_check(not Track.valid(object),"event vocabulary")
	object = original.duplicate(true)
	object.frames[2][0] = 0
	_check(not Track.valid(object),"frame order")
	object = original.duplicate(true)
	object.frames[2][7] = 99
	_check(not Track.valid(object),"area reference")
	var old := doc.duplicate(true)
	old.erase("review")
	_store(bad,old)
	var file := MatchFile.new(bad)
	_check(file.load_records() and file.review().is_empty(),"schema 3 without timeline accepted")
	_check(file.store(doc) and FileAccess.file_exists(bad+".bak"),"atomic replacement with old copy")
	var future := doc.duplicate(true)
	future.schema_version = 12
	for location in [bad+".bak",bad]:
		_store(location,future)
		var primary := FileAccess.get_sha256(bad)
		var backup := FileAccess.get_sha256(bad+".bak")
		_check(not file.store(doc) and FileAccess.get_sha256(bad)==primary and FileAccess.get_sha256(bad+".bak")==backup,"preserve future data during play")
		file = MatchFile.new(bad)
	_store(bad,{"schema_version":3,"result":{},"events":[],"session_mode":"eye","review":object})
	_check(not file.load_records() and file.read_only,"damaged review protected")


func _bounds() -> void:
	cases += 1
	game.start_match("survivor","Runner","standard",271126)
	var trace: Track = game.track
	for i in range(1,Track.MAX_FRAMES+50):
		game.elapsed = i*0.25
		trace.sample(game)
		if i%4==0:
			trace.mark(game.elapsed,"seen")
	trace.finish(game,"hunt_timeout")
	_check(Track.valid(trace.data) and trace.data.condensed and trace.interval==500,"long session bounded")
	_check(trace.frames[0][0]==0 and trace.frames[-1][0]==roundi(game.elapsed*1000),"both endpoints retained")
	_check(trace.events.size()==Track.MAX_EVENTS and trace.events[0][1]=="begin" and trace.events[-1][1]=="hunt_timeout","no unbounded event list")
	game._return_to_menu()


func _run() -> void:
	game = MAIN_SCENE.instantiate()
	game.settings_path = path+".cfg"
	game.controls = Controls.new(path)
	game.practice_records = PracticeRecords.new(path+".book")
	game.chronicle = Book.new(path+".account")
	game.match_file = MatchFile.new(ledger_path)
	root.add_child(game)
	await process_frame
	review = game.ui.review
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	await _live_review()
	if not written.is_empty():
		await _different_roles()
		_reader()
		_bounds()
	paused = false
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	for stem in [ledger_path,ledger_path+".invalid",path+".account"]:
		for suffix in ["",".bak",".tmp"]:
			if FileAccess.file_exists(stem+suffix):
				DirAccess.remove_absolute(stem+suffix)
	_clear_files()
	print("Review: %d cases, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 or written.is_empty() else 0)
