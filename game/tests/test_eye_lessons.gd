extends SceneTree
## No forged visibility or injected collider. All aims go through the live
## world. The command at the closed wall must fail without paying energy.

const Book = preload("res://scripts/chronicle.gd")
const Rules = preload("res://scripts/observance_rules.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.set_physics_process(false)
	game.chronicle = Book.new("user://fixture-lesson-%d.json" % Time.get_ticks_usec())
	game.chronicle.load_records()
	_check(game.start_observance(Rules.preset("training",44),"Veil",false)=="","enter training")
	for stage in range(1,5):
		await physics_frame
		await physics_frame
		var lesson = game.lesson
		if lesson == null:
			_check(false,"missing lesson")
			break
		_check(lesson.lesson==stage and game.actors.size()==1,"single staged witness")
		_check(not lesson.command(MOUSE_BUTTON_RIGHT),"preparation is locked")
		game.director.step(2.0)
		game._physics_process(1./60)
		game._update_hud()
		_check(game.director.phase=="hunt" and game.ui.timer_label.text=="NO TIME LIMIT","no match timer")
		game._hurt(lesson.witness,300.0,"test")
		_check(lesson.witness.health==100.0,"no lethal training")
		if stage<=2:
			_check(not game.eye_sees(lesson.witness.target_point()),"hidden behind actual stone")
			if stage==2:
				_check(lesson.heard,"footstep cue")
			_check(not lesson.command(MOUSE_BUTTON_RIGHT) and lesson.refused,"blocked mark teaches sight")
			_check(game.director.energy==100.0 and game.marked_until.is_empty(),"no illegal spend")
			_check(game._set_socket(2) and game.director.energy==92.0,"paid transfer")
			lesson._look(lesson.witness.target_point())
			_check(not game.eye_sees(lesson.witness.target_point()) and not lesson.command(MOUSE_BUTTON_RIGHT),"new angle is closed during transfer")
			game.director.step(TrialDirector.OPENING)
			_check(game.eye_sees(lesson.witness.target_point()),"same body visible from other side")
		if stage==3:
			_check(game._aimed_actor()==lesson.witness and not lesson.command(MOUSE_BUTTON_RIGHT),"exposed operator, not enough energy")
			game.director.step(4.0)
		if stage<4:
			var before: float = game.director.energy
			_check(lesson.command(MOUSE_BUTTON_RIGHT) and is_equal_approx(game.director.energy,before-20.0),"legal mark purchased")
		else:
			game.director.step(1000)
			_check(game.director.phase=="hunt","no timeout")
			_check(game._set_socket(0),"north socket reachable")
			lesson._look(game.trap_points[0]+Vector3.UP*0.2)
			_check(not lesson.command(MOUSE_BUTTON_LEFT) and game.traps[0].state=="idle","cannot buy a hazard behind closed lids")
			game.director.step(TrialDirector.OPENING)
			lesson._look(game.trap_points[1]+Vector3.UP*0.2)
			_check(not lesson.command(MOUSE_BUTTON_LEFT) and game.traps[1].state=="idle","rejected other lane")
			lesson._look(game.trap_points[0]+Vector3.UP*0.2)
			_check(lesson.command(MOUSE_BUTTON_LEFT) and game.traps[0].state=="warning","real authorized trap")
		_check(lesson.passed and game.director.phase=="ended" and game.director.winner=="","pass outside competitive flow")
		_check(game.chronicle.snapshot().matches==0 and game.report.is_empty(),"no match or rewards")
		_check(not lesson.command(MOUSE_BUTTON_RIGHT),"no double pass")
		if not lesson.passed:
			break
		game.ui.continue_button.pressed.emit()
	_check(game.ui.register_view.sheet.visible and game.chronicle.snapshot().lessons==15,"all four lessons checked off")
	game._return_to_menu()
	game.start_observance(Rules.preset("training",45,4),"Keeper",false)
	await physics_frame
	game.director.step(2.0)
	game._set_socket(0)
	game.director.step(TrialDirector.OPENING)
	game.lesson._look(game.trap_points[1]+Vector3.UP*0.2)
	_check(game.lesson.command(MOUSE_BUTTON_LEFT),"other seed teaches east route")
	game.start_match("eye","Veil","standard",7)
	game._update_hud()
	_check(game.lesson==null and game.ui.objective_box.visible and not game.director.training,"return to a regular match")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Eye lessons: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)
