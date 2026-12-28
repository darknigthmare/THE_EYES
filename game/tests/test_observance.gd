extends SceneTree

const Lobby = preload("res://scripts/observance_rules.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _rules() -> void:
	var director := TrialDirector.new()
	for kind: String in Lobby.NAMES:
		var proposal := Lobby.preset(kind,4271)
		_check(Lobby.problem(proposal) == "",kind+" has valid defaults")
		_check(director.configure_lobby(proposal),kind+" loads into the director")
		_check(director.alive_count == proposal.count,kind+" population")
	var lobby := Lobby.new()
	var custom := Lobby.preset("custom",123)
	custom.trials = ["light","echoes","clock"]
	lobby.revise(custom)
	_check(lobby.accepted().is_empty(),"ready before launching")
	_check(lobby.ready_up().is_empty() and lobby.accepted() == custom,"confirmation")
	var copy := lobby.accepted()
	copy.trials[2] = "chimes"
	_check(lobby.accepted().trials[2]=="clock","accepted snapshot independent")
	lobby.revise(copy)
	_check(lobby.accepted().is_empty(),"trial change invalidates confirmation")
	var text := JSON.stringify(custom)
	_check(Lobby.decode(text).data==custom,"custom preset round trip")
	for invalid in ["[]","{","null",text.replace("123","4.1"),text.replace("123","false"),"x".repeat(2050),JSON.stringify(Lobby.preset("classic",123))]:
		_check(not Lobby.decode(invalid).error.is_empty(),"reject malformed or non-custom import")
	_check(director.configure_lobby(custom),"custom roster")
	_check(director.trial_set.slot_trials.values()==custom.trials,"selected trials installed before generation")
	_check(director.grace_left == 25.0 and director.time_left == 720.0 and director.escape_left == 90.0,"published windows")
	var original := director.trial_set
	for bad in [{"count":2},{"count":8},{"count":1},{"eye":"human"},{"trials":["light","echoes"]},
			{"trials":["silent","clock","ritual"]},{"contract":"archive"},{"contract":"new_path"},
			{"seed":0},{"seed":1.2},{"kind":"season"},{"stage":-1},{"hunt":15},{"hunt":361},
			{"trials":42},{"temptation":"yes"},{"script":"res://scripts/main.gd"},
			{"recovery":"punishment"},{"eye":"human","recovery":"final","temptation":true}]:
		var broken := custom.merged(bad,true)
		_check(not Lobby.problem(broken).is_empty() and not director.configure_lobby(broken),"invalid draft "+str(bad))
		_check(director.trial_set==original,"invalid draft preserves active match")
	custom.contract = "void"
	custom.trials = ["abyss","time","bone"]
	_check(not Lobby.problem(custom).is_empty(),"keep a listening rest in the Void")
	custom.trials = ["abyss","whispers","bone"]
	_check(director.configure_lobby(custom) and director.annex.trial_id=="abyss","fixed compatible realm selection")
	custom.trials = ["whispers","whispers","bone"]
	_check(not Lobby.problem(custom).is_empty(),"no duplicates")
	var seeds := {}
	for stage in range(1,101):
		var endless := Lobby.preset("endless",999999,stage)
		_check(Lobby.problem(endless)=="" and Lobby.tier(endless)<=4 and endless.hunt>=420,"bounded Endless")
		seeds[Lobby.match_seed(endless)] = true
	_check(seeds.size()==100,"deterministic distinct successive seeds")
	for i in 4:
		var chapter := Lobby.preset("campaign",9,i+1)
		_check(chapter.contract==Lobby.CHAPTERS[i] and director.configure_lobby(chapter),"ordered act")
		chapter.contract = "first"
		_check(not director.configure_lobby(chapter),"no map substitution in campaign")


func _run() -> void:
	_rules()
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "fixture-only"
	game.qa_done = true
	game.ui.settings.audio = false
	game.set_physics_process(false)
	for population in [5,6,7]:
		for card in ["first","carnival"]:
			var rules := Lobby.preset("classic",132)
			rules.count = population
			rules.contract = card
			_check(game.start_observance(rules,"Veil",true)=="","start a classic match")
			_check(game.actors.size()==population and game.bots.size()==population-1,"classic count")
			var seen := {}
			for actor: EyesSurvivor in game.actors:
				seen[actor.display_name] = true
			_check(seen.size()==population and seen.has("Ivo Mercer"),"unique names and chosen lead")
			game.director.step(25.0)
			game._physics_process(1./60)
			game._update_hud()
			_check(game.ui.squad_rows[population-1].panel.visible,"last member visible")
			_check(game.squad_world.set_order("hold"),"hold order")
			_check(game.squad_world.set_order("follow"),"follow order")
			game._physics_process(1./60)
			var original: TrialDirector = game.director
			_check(game.start_observance(rules.merged({"count":12},true),"Veil",false)!="" and original==game.director,"invalid match keeps session")
			game._return_to_menu()
			await process_frame
	var custom := Lobby.preset("custom",5)
	custom.count = 7
	custom.recovery = "final"
	custom.hunt = 375
	custom.contract = "first"
	_check(game.start_observance(custom,"Tinker",false) == "","final fall custom")
	game.director.step(25.0)
	game._physics_process(1./60)
	game.player.respawn_shield = 0.0
	game._hurt(game.player,110,"Test fall")
	_check(game.player.eliminated and not game.player.downed,"final fall skips rescue")
	game._switch_spectator(5)
	_check(game.spectator_index==5 and game.spectator_camera.current,"sixth ally spectatable")
	custom.eye = "human"
	_check(game.start_observance(custom,"Keeper",false) == "","human Eye")
	_check(game.bots.size()==7 and game.actors.size()==7 and game.director.time_left==375.0,"seven bots and selected clock")
	game.director.step(25.0)
	game._physics_process(1./60)
	_check(game.bots[6].task!="","seventh task assigned")
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Observance: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)
