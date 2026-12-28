extends "res://tests/test_inspection_hall.gd"
## Four consecutive acts through the Register, Classic with seven people,
## then regroup into two new Endless sets. All trials and damage are live.
## The human stays in the spawn area and issues the normal Work command.
const Lobby = preload("res://scripts/observance_rules.gd")
const Book = preload("res://scripts/chronicle.gd")
const BASE := 1
var earned := 0


func _run() -> void:
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.chronicle = Book.new()
	game.ui.seed_select.value = BASE
	game.ui.role_select.select(7)
	var journal: Dictionary = game.practice_journal.duplicate(true)
	var old_ledger := _ledger()
	var old_file := FileAccess.get_sha256(Book.PATH) if FileAccess.file_exists(Book.PATH) else ""
	await _campaign()
	game._return_to_menu()
	await process_frame
	var classic := Lobby.preset("classic",271126)
	classic.count = 7
	_check(game.start_observance(classic,"Keeper",true).is_empty(),"Classic opens")
	await _play_live(classic)
	game._return_to_menu()
	await process_frame
	await _endless()
	_check(journal==game.practice_journal and old_ledger==_ledger(),"regroup and chapter changes leave journal and match file intact")
	_check((FileAccess.get_sha256(Book.PATH) if FileAccess.file_exists(Book.PATH) else "")==old_file,"no persistent QA merit")
	var stats: Dictionary = game.chronicle.snapshot()
	_check(stats.matches==8 and stats.victories==8 and stats.merit==earned and cases==8,"one result and one merit sum per match")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Register routes: %d sessions, %d assertions, %d failures"%[cases,assertions,failures])
	quit(1 if failures>0 else 0)


func _campaign() -> void:
	var ui = game.ui
	var view = ui.register_view
	game._open_register()
	for stage in range(1,5):
		_check(view.sheet.visible and view.stage_field.selected==stage-1,"Register advances to the next act")
		view.launch.pressed.emit()
		_check(game.mode=="menu" and not view.lobby.accepted().is_empty(),"Ready holds on the rule summary")
		view.launch.pressed.emit()
		if not await _play_live(Lobby.preset("campaign",BASE,stage)):
			return
		_check(game.chronicle.snapshot().acts==stage,"campaign records exactly one act")
		_check(ui.continue_button.visible==(stage<4),"continue only with remaining chapters")
		if stage<4:
			ui.continue_button.pressed.emit()
			await process_frame


func _endless() -> void:
	var bank := 0
	var ui = game.ui
	_check(game.start_observance(Lobby.preset("endless",BASE),"Keeper",true).is_empty(),"Endless opens")
	for stage in range(1,4):
		var rules := Lobby.preset("endless",BASE,stage)
		_check(game.kit!=null and game.kit.bandages==stage-1,"fresh field supply at new tier")
		if not await _play_live(rules):
			return
		bank += game.report.total
		_check(game.report.bank==bank and game.chronicle.snapshot().best_set==stage,"bank adds only successful sets")
		_check(ui.continue_button.visible and ui.result_return.text.contains("EXTRACT"),"regroup supports voluntary extraction")
		if stage<3:
			ui.continue_button.pressed.emit()
			await process_frame
	ui.result_return.pressed.emit()
	await process_frame
	_check(game.mode=="menu" and game.chronicle.snapshot().best_set==3,"extraction preserves the best set")


func _play_live(rules: Dictionary) -> bool:
	cases += 1
	var title := "%s %d "%[rules.kind,rules.stage]
	if game.session_rules!=rules or game.director==null or game.squad_world==null:
		_check(false,title+"unexpected lobby "+str(game.session_rules))
		return false
	_check(game.seed_value==Lobby.match_seed(rules) and game.actors.size()==rules.count,title+"published seed and population")
	var actor: EyesSurvivor = game.player
	_check(actor.display_name!=actor.params.name and actor.archetype=="Keeper",title+"preserves the alternate survivor")
	for down in [true,false]:
		var event := InputEventAction.new()
		event.action = "squad_work"
		event.pressed = down
		Input.parse_input_event(event)
		await physics_frame
	_check(game.squad_world.order=="work",title+"delegate via B")
	var director: TrialDirector = game.director
	var progress := -1
	var changed := 0.0
	while director.phase!="ended" and game.elapsed<rules.hunt+120.0:
		await physics_frame
		var stage: int = director.seals.values().count(true)*100
		if game.inspection!=null:
			stage += director.annex.stage*10
			if game.inspection.travelling:
				stage += game.hall.passage.index
		if progress!=stage:
			changed = game.elapsed
			progress = stage
		if game.elapsed-changed>190:
			break
	var seals: int = director.seals.values().count(true)
	var terminals := 0
	for event in game.event_log:
		if event.kind=="result":
			terminals += 1
	if game.inspection!=null and game.hall.passage!=null:
		_check(game.hall.passage.crossings==2,title+"crosses both galleries")
	print("REGISTER_ROUTE ",title,rules.contract," ",director.trial_set.slot_trials.values(),
		" seals=",seals," elapsed=",snappedf(game.elapsed,0.01)," wounds=",game.metrics.wounds," winner=",director.winner)
	if seals!=3 or director.winner!="survivors" or game.report.is_empty():
		_check(false,title+"reached the door")
		if game.inspection!=null:
			print("INSPECTION ",director.phase," ",director.annex.hint()," ",game.inspection.travelling)
		for ally in game.bots:
			print("ALLY ",ally.actor.display_name," ",ally.actor.global_position," -> ",ally.actor.move_target," HP ",ally.actor.health)
		return false
	_check(terminals==1 and director.escaped_count==1 and game.report.won,title+"one victory")
	var review: Dictionary = game.ui.review.live
	_check(game.track.stopped and game.track.valid(review) and review.events[-1][1]=="first_escape",title+"review frozen with terminal result")
	_check(review.areas.size()==(3 if game.inspection!=null else 1),title+"map follows active layouts")
	_check(game.report.kind==rules.kind and game.report.stage==rules.stage and game.report.identity==7,title+"correct result")
	_check(game.report.total>=30 and game.report.sources.get("Shared seals")==18,title+"accounts for all three seals")
	earned += game.report.total
	await process_frame
	return true
