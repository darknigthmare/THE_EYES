extends Node3D
## The playable local slice. TrialDirector owns match authority; this scene
## verifies world interactions, simulates physical actors and presents feedback.

var direct := preload("res://scripts/direct/session.gd").new()
const Strategy = preload("res://scripts/eye_strategy.gd")
var strategy: Strategy
const Powers = preload("res://scripts/eye_powers.gd")
var powers: Powers
const Hazards = preload("res://scripts/hazard_array.gd")
var hazards: Hazards
const Perceptions = preload("res://scripts/perceptions.gd")
var perceptions: Perceptions
const FieldKit = preload("res://scripts/field_kit.gd")
var kit: FieldKit
const Guidance = preload("res://scripts/match_guidance.gd")
var guidance: Guidance
const Lesson = preload("res://scripts/eye_lesson.gd")
var lesson: Lesson
const Lobby = preload("res://scripts/observance_rules.gd")
const Chronicle = preload("res://scripts/chronicle.gd")
const MatchLedger = preload("res://scripts/match_ledger.gd")
const Track = preload("res://scripts/review_track.gd")
var track: Track
var match_file := preload("res://scripts/result_file.gd").new()
var chronicle := Chronicle.new()
var ledger := MatchLedger.new()
var report := {}
var run_score := 0
var session_rules := {}
const HandRig = preload("res://scripts/survivor_hands.gd")
var gloves: HandRig
const Hunter = preload("res://scripts/hunter.gd")
const PracticeRecords = preload("res://scripts/practice_records.gd")
const PracticeState = preload("res://scripts/practice_state.gd")
const EyesPracticeGuide = preload("res://scripts/practice_guide.gd")

var settings_path := "user://settings.cfg"
var controls := preload("res://scripts/controls.gd").new()
var picture := preload("res://scripts/picture.gd").new()
var arena: EyesArena
var apparatus: EyesTrialApparatus
var trial_world: EyesTrialWorld
var squad_world: EyesSquadWorld
var contract: String = "first"
var qa_contract: String = "first"
var ui: EyesInterface
var soundscape: EyesSoundscape
var director: TrialDirector
var player: EyesSurvivor
var actors: Array[EyesSurvivor] = []
var bots: Array[Dictionary] = []
var eye_camera: Camera3D
var menu_camera: Camera3D
var spectator_camera: Camera3D
var spectator_index: int = 0
var mode: String = "menu"
var session_mode: String = "menu"
var seed_value: int = 271126
var elapsed: float = 0.0
var menu_elapsed: float = 0.0
var tracking := preload("res://scripts/eye_tracking.gd").new()
var eye_forward: Vector3 = Vector3.FORWARD
var eye_yaw: float = 0.0
var eye_pitch: float = -0.25
var eye_switch_left: float = 0.0
var ai_decision_left: float = 0.0
var last_noise: Vector3 = Vector3.ZERO
var noise_memory: float = 0.0
var last_seen: Vector3 = Vector3.ZERO
var sight_memory: float = 0.0
var iris_at := -INF
var iris_heavy := false
var socket_warning_left: float:
	get:
		return director.opening_left if director!=null else 0.0
	set(value):
		if director!=null:
			director.opening_left = value
var mote_notice_left: float = 0.0
var traps: Array[Dictionary] = []
var shadows: Array[Dictionary] = []
var hunter_serial := 0
var summon_kind := 0
var motes_state: Array[int] = [0,0,0]
var whispers := preload("res://scripts/whisper_route.gd").new()
const Relay = preload("res://scripts/relay_controls.gd")
const Reel = preload("res://scripts/echo_reel.gd")
var recital := Reel.new()
var echo_open: bool = false
var echo_showing: bool = false
var echo_play_time: float = 0.0
var echo_last_step: int = -1
var escape_hold: float = 0.0
var operating_wheel := false
var navigation: AStarGrid2D
const Reprieve = preload("res://scripts/reprieve.gd")
var recovery_room: Reprieve
var punishment: bool = false
var punishment_used: bool = false
var punishment_left: float = 25.0
var punishment_hits: int = 0
var punishment_beat: float = 0.0
const REPRIEVE := Vector3(48,0,50)
var punishment_room: Node3D
var punishment_ring: MeshInstance3D
var active_hint: String = ""
var marked_until: Dictionary = {}
var player_seen := false
var pressure_second := 0
var metrics: Dictionary = {}
var event_log: Array[Dictionary] = []
var profiling := false
var qa_capture: String = ""
var qa_view: String = "menu"
var qa_age: float = 0.0
var qa_done: bool = false
var mute_requested: bool = false
var qa_trial: String = "silent"
var practice_pace := 1.0
var practice_records = PracticeRecords.new()
var practice_journal: Dictionary = {}
var practice_entry: Dictionary = {}
const InspectionMatch = preload("res://scripts/inspection_match.gd")
var inspection: InspectionMatch
var socket_points: Array[Vector3] = EyesArena.SOCKETS
var trap_points: Array[Vector3] = EyesArena.TRAP_POSITIONS
var hall: InspectionHall
const InspectionHall = preload("res://scripts/inspection_hall.gd")
var last_practice_trial: String = "silent"
var last_practice_archetype: String = "Veil"
var last_practice_seed: int = 271126

func _ready() -> void:
	get_tree().auto_accept_quit = false
	_register_input()
	_build_navigation()
	arena = EyesArena.new()
	add_child(arena)
	apparatus = EyesTrialApparatus.new()
	add_child(apparatus)
	soundscape = EyesSoundscape.new()
	add_child(soundscape)
	menu_camera = Camera3D.new()
	menu_camera.fov = 65
	menu_camera.set_cull_mask_value(2,false)
	menu_camera.far = 200
	add_child(menu_camera)
	_frame_title()
	menu_camera.current = true
	eye_camera = Camera3D.new()
	eye_camera.fov = 85
	eye_camera.near = 0.1
	eye_camera.far = 180
	add_child(eye_camera)
	spectator_camera = Camera3D.new()
	spectator_camera.near = 0.05
	spectator_camera.far = 170
	spectator_camera.fov = 79
	add_child(spectator_camera)
	player = EyesSurvivor.new()
	player.bindings = controls
	add_child(player)
	player.active = false
	player.visible = false
	ui = EyesInterface.new()
	ui.bindings = controls
	add_child(ui)
	direct.name = "PrivateSession"
	add_child(direct)
	direct.configure(self)
	ui.shortcuts.chosen.connect(_quick_choice)
	ui.start_requested.connect(_start_from_menu)
	ui.register_requested.connect(_open_register)
	ui.register_view.requested.connect(_begin_draft)
	ui.register_view.finish_requested.connect(_choose_finish)
	ui.continue_requested.connect(_continue_run)
	ui.resume_requested.connect(_resume)
	ui.menu_requested.connect(_return_to_menu)
	ui.echo_pressed.connect(_echo_input)
	ui.echo_replay_requested.connect(_replay_echo)
	ui.echo_close_requested.connect(_close_echo)
	ui.settings_changed.connect(_apply_settings)
	ui.practice_start_requested.connect(start_practice)
	ui.practice_restart_requested.connect(_restart_practice)
	ui.practice_new_seed_requested.connect(_new_practice_seed)
	ui.practice_next_requested.connect(_next_practice)
	ui.practice_catalog_requested.connect(_show_practice_catalog)
	ui.guide_requested.connect(_open_field_manual)
	_load_settings()
	chronicle.load_records()
	practice_records.load_records()
	practice_journal = practice_records.snapshot()
	practice_journal["_storage_error"] = practice_records.last_error
	for arg in OS.get_cmdline_user_args():
		if arg == "--bench":
			var args := OS.get_cmdline_user_args()
			preload("res://scripts/benchmark.gd").run.call_deferred(self,args.slice(args.find(arg)+1))
			return
		elif arg.begins_with("--qa-capture="):
			qa_capture = arg.get_slice("=",1)
		elif arg.begins_with("--qa-view="):
			qa_view = arg.get_slice("=",1)
		elif arg.begins_with("--contract="):
			qa_contract = arg.get_slice("=",1)
		elif arg.begins_with("--trial="):
			qa_trial = arg.get_slice("=",1)
		elif arg == "--mute":
			mute_requested = true
	if mute_requested:
		soundscape.set_enabled(false)
	if qa_view == "practice":
		# Startup/capture runs never write the player's notebook.
		if qa_capture.is_empty():
			qa_capture = "startup-only"
			qa_done = true
		if start_practice(qa_trial,"Veil",271126):
			print("THE_EYES_QA_READY role=practice contract=practice session_mode=practice trial_id=%s" % qa_trial)
	elif qa_view == "workshop":
		_show_practice_catalog()
	elif qa_view != "menu":
		start_match(qa_view,"Veil","standard",271126,qa_contract)
		print("THE_EYES_QA_READY role=%s contract=%s session_mode=%s" % [session_mode,contract,session_mode])
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if mode == "menu" else Input.MOUSE_MODE_CAPTURED

func _register_input() -> void:
	controls.load_records()


func _pad_look(delta: float) -> void:
	if profiling or echo_open:
		return
	var turn := controls.look()*delta
	if turn.is_zero_approx():
		return
	if mode=="eye":
		_look_as_eye(turn)
	elif not player.eliminated and not player.controls_locked:
		player.turn(turn)


func _look_as_eye(turn: Vector2) -> void:
	eye_yaw -= turn.x
	eye_pitch = clampf(eye_pitch-turn.y*(-1 if ui.settings.invert_y else 1),-1.4,0.35)
	_update_eye_rotation()


func _build_navigation() -> void:
	navigation = AStarGrid2D.new()
	navigation.region = Rect2i(-25,-22,51,45)
	navigation.cell_size = Vector2.ONE
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	navigation.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	navigation.update()
	_block_rect(Vector2.ZERO,Vector2(6.1,6.1))
	for x in [-9,9]:
		for z in [-6.5,6.5]:
			_block_rect(Vector2(x,z),Vector2(8.6,2.0))
	for p: Vector3 in EyesArena.Ward.LOW:
		_block_rect(Vector2(p.x,p.z),Vector2(3.4,2.2))
	for key in EyesArena.STATIONS:
		var p: Vector3 = EyesArena.STATIONS[key]
		_block_rect(Vector2(p.x,p.z),Vector2(2.0,2.0))

func _block_rect(center: Vector2, size_value: Vector2) -> void:
	for x in range(int(floor(center.x-size_value.x/2)),int(ceil(center.x+size_value.x/2))+1):
		for z in range(int(floor(center.y-size_value.y/2)),int(ceil(center.y+size_value.y/2))+1):
			if navigation.is_in_boundsv(Vector2i(x,z)):
				navigation.set_point_solid(Vector2i(x,z))

func _open_register(section := "campaign") -> void:
	ui.register_view.open(chronicle.snapshot(),chronicle.last_error,section)
	if ui.review.saved.is_empty():
		ui.review.saved = match_file.review()
	ui.review.archive.visible = not ui.review.saved.is_empty()
	if not match_file.last_error.is_empty():
		ui.register_view.message("Last report   /   "+match_file.last_error,true)

func _choose_finish(index: int) -> void:
	var saved := chronicle.equip(index,qa_capture.is_empty() and not profiling)
	var view := ui.register_view
	view.progress = chronicle.snapshot()
	view.refresh_account(chronicle.last_error)
	view._read_archive()
	if not saved:
		view.message("Could not save this finish. "+chronicle.last_error,true)

func _begin_draft(data: Dictionary, person: int) -> void:
	var error := start_observance(data,EyesSurvivor.ARCHETYPES.keys()[person%4],person>=4)
	if not error.is_empty():
		ui.register_view.message(error,true)

func _continue_run() -> void:
	if lesson != null and lesson.passed:
		if lesson.lesson < 4:
			start_observance(Lobby.preset("training",session_rules.seed,lesson.lesson+1),"Veil",false)
		else:
			_return_to_menu()
			_open_register("training")
		return
	if report.is_empty() or not report.won or director == null or director.phase!="ended":
		return
	if report.kind == "campaign" and report.stage<4:
		_return_to_menu()
		_open_register()
	elif report.kind=="endless" and report.stage<Lobby.MAX_STAGE:
		var next := Lobby.preset("endless",session_rules.seed,report.stage+1)
		start_observance(next,player.archetype,player.display_name!=player.params.name)

func _start_from_menu(requested_mode: String, role: String, difficulty: String, match_seed: int, selected_contract: String) -> void:
	start_match(requested_mode,role,difficulty,match_seed,selected_contract,"",ui.alternate_selected())

func start_observance(data: Dictionary, archetype: String, alternate: bool) -> String:
	var error := Lobby.problem(data)
	if not error.is_empty():
		return error
	if not chronicle.can_enter(data):
		return "Complete the previous act first."
	if not EyesSurvivor.ARCHETYPES.has(archetype):
		return "Choose a survivor."
	start_match(Lobby.session(data),archetype,data.difficulty,Lobby.match_seed(data),data.contract,"",alternate,data)
	return ""

func start_match(requested_mode: String, archetype: String, difficulty: String, match_seed: int, selected_contract: String = "first", practice_trial: String = "", alternate := false, rules := {}) -> void:
	if not rules.is_empty() and (not Lobby.problem(rules).is_empty() or not practice_trial.is_empty() or Lobby.session(rules) != requested_mode or Lobby.match_seed(rules) != match_seed or rules.contract != selected_contract):
		return
	var entry := PracticeState.entry(practice_trial) if not practice_trial.is_empty() else {}
	if not practice_trial.is_empty() and (entry.is_empty() or archetype not in PracticeRecords.ARCHETYPES or not TrialSet.valid_practice_seed(match_seed)):
		return
	get_tree().paused = false
	_cleanup_match()
	session_rules = rules.duplicate(true)
	ledger = MatchLedger.new()
	report = {}
	if session_rules.get("kind") != "endless" or session_rules.stage == 1:
		run_score = 0
	practice_entry = entry
	# Sample the comfort setting once, before a timed attempt can begin.
	practice_pace = controls.options.pace if not entry.is_empty() and not profiling else 1.0
	ui.practice_pace = practice_pace
	session_mode = "practice" if not practice_trial.is_empty() else (requested_mode if requested_mode in ["survivor","eye","squad"] else "survivor")
	mode = "survivor" if session_mode in ["squad","practice"] else session_mode
	seed_value = match_seed
	elapsed = 0.0
	recital = Reel.new()
	echo_showing = false
	summon_kind = 0
	metrics = {"wounds":0,"traps_triggered":0,"shadows_called":0,"times_seen":0,"distance":0.0,"punishments_survived":0}
	event_log.clear()
	whispers.reset(self)
	for key in EyesArena.STATIONS:
		arena.set_seal(key,false)
	arena.open_exit(false)
	arena.show_echo(-1)
	for i in range(trap_points.size()):
		traps.append({"state":"idle","left":0.0,"hit":[]})
		arena.set_trap(i,"idle")
	director = TrialDirector.new()
	director.event_raised.connect(_on_event)
	if session_mode == "practice":
		director.configure_practice(practice_trial,match_seed)
	elif not session_rules.is_empty():
		director.configure_lobby(session_rules)
	else:
		director.configure(mode,difficulty,match_seed,5 if session_mode == "squad" else (4 if mode == "eye" else 1),selected_contract)
	contract = director.trial_set.contract
	arena.configure_trials(director.trial_set.slot_trials,EyesTrialApparatus.TRIAL_NAMES)
	apparatus.configure(arena,director.trial_set)
	trial_world = EyesTrialWorld.new()
	trial_world.configure(self,director.trial_set,apparatus)
	punishment = false
	punishment_used = session_rules.get("recovery","") == "final"
	echo_open = false
	escape_hold = 0.0
	operating_wheel = false
	eye_switch_left = 5.0
	ai_decision_left = 2.5
	noise_memory = 0.0
	sight_memory = 0.0
	mote_notice_left = 0.0
	marked_until.clear()
	if director.annex != null:
		hall = InspectionHall.new()
		add_child(hall)
		hall.configure(self)
		soundscape.set_hall(true)
		arena.hide()
		apparatus.hide()
	if mode == "survivor":
		player.reset_body(hall.to_global(TrialSet.Annex.SPAWN) if hall != null else EyesArena.SPAWN,archetype,false,alternate)
		gloves = HandRig.new()
		player.camera.add_child(gloves)
		gloves.fit(player)
		gloves.detail(ui.settings.quality)
		gloves.expression.set_shader_parameter("finish",chronicle.snapshot().finish)
		actors.append(player)
		if not player.footstep.is_connected(_player_step):
			player.footstep.connect(_player_step)
	else:
		player.active = false
		player.visible = false
	if mode == "eye" or session_mode == "squad":
		var roles := EyesSurvivor.ARCHETYPES.keys()
		var count := director.alive_count - actors.size()
		for role: String in EyesSurvivor.ARCHETYPES:
			if session_mode == "eye" or role != player.archetype:
				roles.append(role)
		for i in count:
			var bot = EyesSurvivor.new()
			add_child(bot)
			var partner: bool = i >= 4 or session_mode == "squad" and roles[i] == player.archetype and not alternate
			var role_name: String = roles[i]
			if direct.replica!=null:
				var guest: int = direct.replica.cast_ids[actors.size()]
				role_name = roles[guest%4]
				partner = guest>=4
			var x: float = [-3,-1,1,3,-5,5,-7][i]
			bot.reset_body(Vector3(x,0.1,19 if session_mode == "squad" else 20),role_name,true,partner)
			bot.footstep.connect(_ally_step.bind(bot))
			actors.append(bot)
			bots.append({"actor":bot,"task":"","target":Vector3.ZERO,"path":PackedVector2Array(),"path_index":0,"repath":0.0,"think":0.0,"action_time":0.0,"hiding":0.0,"mote":-1})
		if mode == "eye":
			eye_camera.current = true
	if session_mode == "squad":
		squad_world = EyesSquadWorld.new()
		squad_world.configure(self)
		player.can_crawl = not session_rules.is_empty()
		squad_world.state.rescue_allowed = session_rules.get("recovery","rescue") == "rescue"
		spectator_index = 0
	if contract == "inspection" or TrialSet.Realm.NAMES.has(contract):
		inspection = InspectionMatch.new()
		inspection.configure(self)
	if director.extended and mode=="survivor":
		strategy = Strategy.new()
		strategy.memory.visit(0)
	soundscape.set_room(hall if hall != null else arena,contract)
	_set_socket(0,true)
	for eye in arena.eyes:
		eye.visible = session_mode != "practice"
	picture.begin(self)
	hazards = Hazards.new()
	add_child(hazards)
	hazards.configure(self)
	if not director.training and not director.is_practice():
		powers = Powers.new()
		add_child(powers)
		powers.configure(self)
	_apply_settings(ui.settings,false)
	ui.show_game(mode == "eye")
	ui.set_squad_enabled(session_mode == "squad")
	ui.set_trial_names(director.trial_set.slot_trials,contract)
	if mode=="survivor" and not director.is_practice():
		guidance = Guidance.new()
		guidance.configure(self)
		kit = FieldKit.new()
		add_child(kit)
		kit.configure(self)
		perceptions = Perceptions.new()
		add_child(perceptions)
		perceptions.configure(self)
	if director.training:
		lesson = Lesson.new()
		lesson.configure(self,session_rules.stage)
	elif session_mode == "practice":
		ui.show_practice_game(EyesPracticeGuide.snapshot(self,practice_journal))
		if hall != null:
			ui.toast("",0)
		else:
			ui.toast("One trial, at your own pace. F1 opens the field manual.",6.0)
	elif inspection != null:
		ui.toast(inspection.briefing(),6.0)
	else:
		ui.toast("Eight seconds of grace. Learn the chamber." if session_rules.is_empty() else "25 seconds of grace. Learn the chamber.",6.0)
	if not director.training and not profiling:
		track = Track.new()
		track.begin(self)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if profiling else Input.MOUSE_MODE_CAPTURED

func start_practice(trial_id: String, archetype: String, match_seed: int) -> bool:
	if trial_id not in PracticeState.TRIAL_IDS or archetype not in PracticeRecords.ARCHETYPES or not TrialSet.valid_practice_seed(match_seed):
		return false
	last_practice_trial = trial_id
	last_practice_archetype = archetype
	last_practice_seed = match_seed
	start_match("survivor",archetype,"standard",match_seed,"first",trial_id)
	if practice_pace<1.0:
		ui.toast("Assisted drill. Your notebook stays unchanged.",4.0)
		return true
	if practice_records.begin_attempt(trial_id,archetype,match_seed):
		_save_practice_journal()
	else:
		practice_journal = practice_records.snapshot()
		practice_journal["_storage_error"] = practice_records.last_error
		ui.toast("This drill will not be recorded. " + practice_records.last_error,8.0)
	return true

func _save_practice_journal() -> void:
	if qa_capture.is_empty() and not practice_records.save_records():
		ui.toast("Notebook could not be saved. " + practice_records.last_error,8.0)
	practice_journal = practice_records.snapshot()
	practice_journal["_storage_error"] = practice_records.last_error

func _restart_practice() -> void:
	start_practice(last_practice_trial,last_practice_archetype,last_practice_seed)

func _new_practice_seed() -> void:
	# A fresh valid seed, guaranteed to differ from the previous drill.
	var offset: int = randi_range(1,999998)
	start_practice(last_practice_trial,last_practice_archetype,1+((last_practice_seed-1+offset)%999999))

func _next_practice() -> void:
	var index: int = PracticeState.TRIAL_IDS.find(last_practice_trial)
	start_practice(PracticeState.TRIAL_IDS[(index+1)%PracticeState.TRIAL_IDS.size()],last_practice_archetype,last_practice_seed)

func _show_practice_catalog() -> void:
	_return_to_menu()
	ui.show_practice_catalog(PracticeState.catalogue(),practice_journal,last_practice_archetype,last_practice_seed)
	if not practice_records.last_error.is_empty():
		ui.toast("Notebook unavailable: " + practice_records.last_error,8.0)

func _open_field_manual() -> void:
	if mode != "menu" and director != null and director.phase != "ended":
		_pause()
	ui.open_field_manual()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _release_gameplay_input() -> void:
	if kit != null:
		kit.cancel()
	controls.clear()

func _cleanup_match() -> void:
	ui.study.reset()
	track = null
	strategy = null
	if hazards!=null:
		hazards.hide()
		hazards.queue_free()
		hazards = null
	if perceptions!=null:
		perceptions.hide()
		perceptions.queue_free()
		perceptions = null
	if powers!=null:
		powers.shutdown()
		powers = null
	if kit != null:
		kit.shutdown()
		kit = null
	lesson = null
	guidance = null
	session_rules = {}
	if gloves != null:
		gloves.hide()
		gloves.queue_free()
		gloves = null
	picture.reset()
	_release_gameplay_input()
	soundscape.set_hall(false)
	soundscape.clear_effects()
	arena.clear_bursts()
	for i in range(traps.size()):
		arena.set_trap(i,"idle")
	player_seen = false
	pressure_second = 0
	socket_warning_left = 0.0
	active_hint = ""
	if inspection != null:
		inspection.shutdown()
		inspection = null
	if hall != null:
		hall.hide()
		hall.queue_free()
		hall = null
		arena.show()
		apparatus.show()
	practice_records.abandon_attempt()
	if director != null:
		director.trial_set.set_live(false)
		if director.practice != null:
			director.practice.active = false
		director.phase = "ended"
		if director.event_raised.is_connected(_on_event):
			director.event_raised.disconnect(_on_event)
	if trial_world != null:
		trial_world.cancel_all()
	if squad_world != null:
		squad_world.shutdown()
		squad_world = null
	for a in actors:
		if is_instance_valid(a) and a != player:
			a.queue_free()
	actors.clear()
	bots.clear()
	traps.clear()
	for s in shadows:
		if is_instance_valid(s.node):
			s.node.queue_free()
	shadows.clear()
	hunter_serial = 0
	recovery_room = null
	if is_instance_valid(punishment_room):
		punishment_room.queue_free()
		punishment_room = null
	player.active = false
	player.visible = false
	player.downed = false
	player.team_id = 0

func _return_to_menu() -> void:
	direct.stop()
	get_tree().paused = false
	mode = "menu"
	session_mode = "menu"
	_cleanup_match()
	apparatus.retire()
	arena.configure_trials({"silent":"silent","echoes":"echoes","relay":"relay"},EyesTrialApparatus.TRIAL_NAMES)
	arena.eyes[0].show()
	arena.set_socket(0)
	ui.show_menu()
	arena.weather.advance(0,0.,false,true)
	menu_camera.current = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _resume() -> void:
	if ui.help_panel.visible:
		return
	_release_gameplay_input()
	ui.pause_panel.hide()
	direct.toggle_menu(false)
	get_tree().paused = false
	if echo_open:
		ui.echo_panel.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if mode == "menu" or echo_open else Input.MOUSE_MODE_CAPTURED

func _pause() -> void:
	picture.shutter.cut()
	_release_gameplay_input()
	# Preserve the sequence but keep the always-processing Echo buttons behind
	# a real modal boundary until the player explicitly resumes.
	ui.echo_panel.hide()
	if trial_world != null:
		trial_world.cancel_all()
	if direct.active:
		direct.toggle_menu(true)
	else:
		if squad_world != null:
			squad_world.state.set_live(false)
			squad_world.player_rescuing = false
		get_tree().paused = true
	ui.pause_panel.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _quick_choice(action: String) -> void:
	if action=="field_manual":
		_open_field_manual()
		return
	_resume()
	if action.is_empty() or director==null or director.phase=="ended":
		return
	if action.begins_with("signal_"):
		var index := int(action.trim_prefix("signal_"))
		if direct.replica!=null:
			direct.replica.ping(index)
		elif kit!=null and index>=0 and index<kit.PINGS.size():
			kit.ping_index = index
			kit.mark_world()
		return
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	if action=="practice_guide":
		ui._unhandled_input(event)
	else:
		_unhandled_input(event)


func _unhandled_input(event: InputEvent) -> void:
	if mode == "menu" or director == null or director.phase == "ended":
		return
	if direct.overlay or not controls.dispatch(event):
		return
	if event.is_action_pressed("pause"):
		if echo_open:
			_close_echo()
		else:
			_pause()
		get_viewport().set_input_as_handled()
		return
	if direct.waiting():
		return
	if event.is_action_pressed("shortcuts") and not echo_open and not punishment:
		_pause()
		ui.pause_panel.hide()
		ui.shortcuts.open(self)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("study") and ui.study.toggle(self):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map") and not echo_open:
		ui.minimap.visible = not ui.minimap.visible
		get_viewport().set_input_as_handled()
		return
	if direct.replica!=null:
		direct.replica.input(event)
		return
	if mode == "eye":
		if socket_warning_left>0.0 and (event.is_action_pressed("eye_plate") or event.is_action_pressed("eye_focus") or event.is_action_pressed("ability") or event.is_action_pressed("mechanism")):
			ui.toast("Wait for the lids to open.",1.25)
			return
		if powers!=null and event.is_action_pressed("mechanism"):
			hazards.cycle(_aimed_trap())
			return
		if powers!=null and (event.is_action_pressed("witness") or event.is_action_pressed("blackout")):
			powers.input("witness" if event.is_action_pressed("witness") else "blackout")
			return
		var trigger := event.is_action_pressed("eye_plate")
		var mark := event.is_action_pressed("eye_focus")
		if lesson != null:
			if trigger or mark:
				lesson.command(MOUSE_BUTTON_LEFT if trigger else MOUSE_BUTTON_RIGHT)
				return
			if event.is_action_pressed("ability") or event.is_action_pressed("reverse"):
				ui.toast("Summoning is disabled in this exercise.",2.0)
				return
		if event is InputEventMouseMotion:
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				_look_as_eye(event.relative*0.0022*ui.settings.sensitivity)
			return
		var point := controls.choice(event)
		if point>=0:
			_set_socket(point)
		elif event.is_action_pressed("reverse") and not get_tree().paused:
			summon_kind = (summon_kind+1)%Hunter.KINDS.size()
			ui.toast("Next summon   /   "+Hunter.KINDS[summon_kind],1.7)
		elif event.is_action_pressed("view_next"):
			_set_socket((director.eye_socket+1)%4)
		elif event.is_action_pressed("view_prev"):
			_set_socket((director.eye_socket+3)%4)
		elif trigger:
			_eye_trap_input()
		elif mark:
			_eye_mark_input()
		if event.is_action_pressed("ability"):
			_eye_summon_input()
	elif mode == "survivor":
		if not echo_open and not player.downed and not player.eliminated and not event is InputEventMouseMotion:
			controls.latch(event,player.global_position)
		if kit != null and kit.input(event):
			return
		if guidance != null and not echo_open and guidance.offer_left>0.0 and (event.is_action_pressed("accept_offer") or event.is_action_pressed("reject_offer")):
			guidance.answer(event.is_action_pressed("accept_offer"))
			return
		if squad_world != null:
			if player.eliminated:
				_spectator_input(event)
				return
			if player.downed:
				return
			for order_name: String in ["work","follow","hold"]:
				if event.is_action_pressed("squad_"+order_name):
					squad_world.set_order(order_name)
		if punishment:
			if event.is_action_pressed("interact"):
				_punishment_input()
			return
		if echo_open:
			var symbol := controls.choice(event)
			if symbol>=0:
				_echo_input(symbol)
			elif event.is_action_pressed("reverse"):
				_replay_echo()
			elif event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
				_close_echo()
			return
		if hall != null:
			if hall.passage!=null:
				if event.is_action_pressed("drop") and hall.passage.drop(player):
					return
				var wing = hall.passage.room_at(player)
				if wing!=null and event.is_action_pressed("reverse"):
					wing.interact(player,true)
					return
			if event.is_action_pressed("interact"):
				_interact_player()
			elif event.is_action_pressed("reverse"):
				hall.alternate(player)
			elif event.is_action_pressed("ability"):
				if squad_world != null:
					squad_world.try_ability(player)
				elif player.use_ability():
					soundscape.play("recover")
			return
		if event.is_action_pressed("drop"):
			var held := player.carrying
			if held>=0 or trial_world.has_cargo(player):
				soundscape.play("drop")
			trial_world.release(player)
			if held>=0:
				ui.toast(("Whisper %02d placed on the floor." if motes_state[held]==whispers.AVAILABLE else "Whisper %02d returning to its cradle.")%(held+1),2.5)
			else:
				ui.toast("Hands free.",2.0)
		elif event.is_action_pressed("reverse"):
			trial_world.interact(player,-1)
		elif event.is_action_pressed("reset_trial"):
			trial_world.interact(player,1,true)
		if event.is_action_pressed("interact"):
			_interact_player()
		if event.is_action_pressed("ability") and (squad_world.try_ability(player) if squad_world != null else player.use_ability()):
			if squad_world == null or player.archetype != "Keeper":
				ui.toast({"Veil":"Quiet Step — your presence fades.","Tinker":"Overclock — the mechanism answers.","Runner":"Second Wind — keep moving.","Keeper":"Mend — thirty vitality restored."}[player.archetype],3)
				soundscape.play("recover" if player.archetype == "Keeper" else "pickup",0.8)

func _physics_process(delta: float) -> void:
	if mode == "menu" or director == null or director.phase == "ended" or get_tree().paused:
		return
	if direct.waiting():
		return
	if not direct.overlay:
		_pad_look(delta)
	if direct.replica!=null:
		direct.replica.tick(delta)
		return
	soundscape.captions.tick(delta)
	soundscape.set_exertion(1.0-player.stamina/player.params.stamina if mode == "survivor" and player.active and not player.downed and not player.eliminated else 0.0)
	if mode == "survivor" and not director.is_practice():
		soundscape.observe_player(delta,player,player_seen,director.phase == "hunt" and director.time_left > 12.0 and not punishment and not echo_open)
	elapsed += delta
	if direct.active:
		direct.link.referee.prepare(elapsed)
	picture.step(self,delta)
	if ui.study.enabled:
		ui.study.step(self,delta)
	if gloves != null:
		var source := trial_world.cargo_source(player)
		gloves.examining = director.trial_set.cards.inspecting.has(player.get_instance_id())
		gloves.show_cargo(source)
		var reviving: bool = squad_world != null and squad_world.player_rescuing
		gloves.step(player,delta,source != null,reviving,punishment or echo_open)
	# Slow the mechanisms, including lantern decay and the Echo demonstration.
	# Real-time input, character motion, audio and camera keep their own clocks.
	delta *= practice_pace
	if track!=null:
		track.sample(self)
	var prior_energy: float = director.energy
	director.step(delta)
	arena.workshop.levers.read(director,arena.reduced_motion)
	if mode=="eye" and director.is_live() and prior_energy<TrialDirector.MAX_ENERGY and director.energy>=TrialDirector.MAX_ENERGY:
		soundscape.play("capacitor",1.0,-14.0)
	if lesson != null:
		lesson.step(delta)
		return
	if director.phase == "ended":
		return
	if squad_world != null:
		squad_world.state.set_live(director.phase in ["hunt","escape"])
	if hall != null and director.is_practice():
		hall.advance(delta)
		return
	noise_memory = maxf(0.0,noise_memory-delta)
	sight_memory = maxf(0.0,sight_memory-delta)
	mote_notice_left = maxf(0.0,mote_notice_left-delta)
	whispers.step(self,delta)
	if powers!=null:
		powers.step(delta)
	if kit != null:
		kit.step(delta)
		if direct.active:
			direct.link.referee.step_kits(delta)
	if guidance != null:
		guidance.step(delta)
	if perceptions!=null:
		perceptions.step(delta)
	if not director.is_practice():
		var remaining := ceili(director.escape_left if director.phase == "escape" else director.time_left)
		if remaining <= 10 and remaining != pressure_second:
			soundscape.play("heartbeat",1.0,-17)
		pressure_second = remaining
		if mode == "survivor" and not direct.human_eye():
			_update_eye_ai(delta)
		_update_gaze(delta)
		_update_traps(delta)
		_update_shadows(delta)
	if director.phase == "ended":
		return
	if squad_world != null:
		squad_world.step(delta)
		if director.phase == "ended":
			return
	if inspection != null:
		inspection.step(delta)
		if mode == "survivor" and not punishment:
			metrics.distance += Vector2(player.velocity.x,player.velocity.z).length()*delta
		arena.eyes[director.eye_socket].look_at(socket_points[director.eye_socket]+eye_forward*15.0)
		return
	if squad_world != null:
		var combined_rate: float = _update_player_objectives(delta,false)+_update_bots(delta,false)
		if direct.active and director.phase!="ended":
			combined_rate += direct.link.referee.work(elapsed,delta)
		if director.phase=="ended":
			return
		director.charge_relay(delta*minf(1.8,combined_rate) if combined_rate > 0 else delta,combined_rate > 0)
		_update_spectator()
	elif punishment:
		_update_punishment(delta)
	elif mode == "survivor":
		_update_player_objectives(delta)
	else:
		_update_bots(delta)
	trial_world.step(delta)
	if echo_open:
		_update_echo(delta)
	if mode == "survivor":
		metrics.distance += Vector2(player.velocity.x,player.velocity.z).length()*delta
	arena.eyes[director.eye_socket].look_at(socket_points[director.eye_socket]+eye_forward*15.0)

func _frame_title() -> void:
	# Leave the live iris above the Workshop, clear of the contract picker.
	var offset := 0.46*sin(menu_elapsed*0.16)
	menu_camera.position = EyesArena.SOCKETS[0]+Vector3(-1.5+offset,-2.14,9.45)
	menu_camera.look_at(EyesArena.SOCKETS[0]+Vector3(-3.45,-3.50,0))
	arena.eyes[0].look_at(menu_camera.position)


func _process(delta: float) -> void:
	if mode == "menu":
		if not arena.reduced_motion:
			menu_elapsed += delta
		_frame_title()
	elif director != null:
		var view := get_viewport().get_camera_3d()
		picture.shutter.sample(view,delta,ui.pause_panel.visible or echo_open or punishment or director.phase=="ended")
		if view!=null:
			picture.update_view(view,player,delta)
			if hall!=null and hall.passage!=null:
				hall.passage.update_visibility(view.global_position,view,delta)
		if direct.replica!=null:
			direct.replica.hud()
		else:
			_update_hud()
	if not qa_capture.is_empty() and not qa_done:
		qa_age += delta
		if qa_age > 2.5:
			qa_done = true
			_capture.call_deferred()

func _capture() -> void:
	await RenderingServer.frame_post_draw
	var image = get_viewport().get_texture().get_image()
	var result = image.save_png(qa_capture)
	print("QA_CAPTURE ",qa_capture," result=",result)
	soundscape.stop_all()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(0 if result == OK else 1)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_shutdown.call_deferred()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and not profiling and is_inside_tree() and not get_tree().paused and is_instance_valid(ui) and mode != "menu" and director != null and director.phase != "ended":
		_pause()

func _shutdown() -> void:
	direct.stop()
	get_tree().paused = false
	soundscape.stop_all()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(1 if profiling else 0)

func _set_socket(index: int, initial := false, opening := 0.0) -> bool:
	if not initial and not director.switch_socket(index):
		if mode == "eye":
			ui.toast("Blink needs 8 energy and a ready cooldown.",2.0)
		return false
	tracking.clear()
	director.eye_socket = index
	var target = (hall.global_position if inspection != null else Vector3.ZERO)+Vector3.UP-socket_points[index]
	eye_yaw = atan2(-target.x,-target.z)
	eye_pitch = atan2(target.y,Vector2(target.x,target.z).length())
	_update_eye_rotation()
	iris_at = -INF
	iris_heavy = false
	if initial:
		socket_warning_left = opening
	arena.set_socket(index,socket_warning_left)
	for i in 4:
		eye_camera.set_cull_mask_value(EyesArena.Ocular.YOKE_LAYER+i,i!=index)
	if not initial:
		soundscape.play("blink",1,-15)
		if mode=="survivor":
			soundscape.play_at("gimbal",eye_origin(),1.0,-11.0)
		ui.toast("The Eye opens at the %s socket." % ["north","east","south","west"][index],2.5)
	return true

func _update_eye_rotation() -> void:
	eye_camera.rotation = Vector3(eye_pitch,eye_yaw,0)
	eye_forward = -eye_camera.transform.basis.z
	eye_camera.position = socket_points[director.eye_socket]+eye_forward*2.8
	arena.eyes[director.eye_socket].look_at(socket_points[director.eye_socket]+eye_forward*15.0)

func eye_origin() -> Vector3:
	return socket_points[director.eye_socket]+eye_forward*2.65

func has_sight(origin: Vector3, target: Vector3) -> bool:
	if director!=null and director.trial_set.slot_trials.echoes=="ritual":
		var centre := EyesTrialApparatus.RITUAL_CENTER
		if TrialSet.Vigil.tablet_blocks(origin,target,centre) or director.trial_set.vigil.crosses(origin,target,centre):
			return false
	var query = PhysicsRayQueryParameters3D.create(origin,target,1)
	var hit = get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty()

func eye_sees(point: Vector3, check_cone: bool = true) -> bool:
	if socket_warning_left>0.0:
		return false
	var direction = point-eye_origin()
	if direction.length() > 62.0 or direction.length() < 0.1:
		return false
	if check_cone and eye_forward.dot(direction.normalized()) < cos(deg_to_rad(43.0)):
		return false
	return has_sight(eye_origin(),point)

func _update_eye_ai(delta: float) -> void:
	if punishment or director.phase == "preparation":
		return
	var observed: EyesSurvivor = player
	if squad_world != null:
		observed = _perceived_squad_target()
	var visible_player = observed != null and not observed.eliminated and not observed.downed and eye_sees(observed.target_point())
	if strategy!=null:
		strategy.step(self,delta,observed if visible_player else null)
		return
	var anticipate := director.difficulty != "story"
	if anticipate and visible_player:
		tracking.see(observed.get_instance_id(),observed.global_position,delta)
	else:
		tracking.clear()
	if visible_player:
		last_seen = observed.target_point()
		sight_memory = 3.0
	var look_target = Vector3(sin(elapsed*0.27)*18,1.0,cos(elapsed*0.21)*17)
	if inspection != null:
		look_target = hall.to_global(Vector3(sin(elapsed*0.27)*8,1.0,cos(elapsed*0.21)*12))
	if sight_memory > 0:
		look_target = last_seen + tracking.lead(0.15 if director.difficulty == "standard" else 0.3)
	elif noise_memory > 0:
		look_target = last_noise
	var desired = (look_target-socket_points[director.eye_socket]).normalized()
	var tracking_speed: float = 0.65 if director.difficulty == "story" else 1.15
	eye_forward = eye_forward.slerp(desired,minf(1.0,delta*tracking_speed)).normalized()
	eye_camera.position = socket_points[director.eye_socket]+eye_forward*2.8
	eye_camera.look_at(eye_camera.position+eye_forward)
	eye_switch_left -= delta
	if eye_switch_left <= 0:
		eye_switch_left = 10.0 if director.difficulty == "story" else 6.0
		var next_socket: int = (director.eye_socket+1)%4
		if noise_memory > 0 or sight_memory > 0:
			var remembered = last_seen if sight_memory > 0 else last_noise
			var best_distance: float = INF
			for i in range(4):
				if i == director.eye_socket:
					continue
				if has_sight(socket_points[i],remembered) and socket_points[i].distance_to(remembered) < best_distance:
					best_distance = socket_points[i].distance_to(remembered)
					next_socket = i
		_set_socket(next_socket)
	ai_decision_left -= delta
	if ai_decision_left > 0 or not visible_player:
		return
	ai_decision_left = 3.0 if director.difficulty == "story" else 1.45
	# Reacquisition still costs the scheduled reaction. Do not retry at
	# physics frequency or target a contact lost during a socket transfer.
	if not eye_sees(observed.target_point()):
		return
	var ahead := tracking.plate(trap_points,traps)
	if ahead >= 0 and _activate_trap(ahead):
		return
	for i in range(trap_points.size()):
		if observed.global_position.distance_to(trap_points[i]) < 3.3 and traps[i].state == "idle":
			if _activate_trap(i):
				return
	var mark_threshold: float = 60.0 if director.difficulty == "story" else 30.0
	if observed.gaze > mark_threshold and not marked_until.has(observed.get_instance_id()):
		if _mark(observed):
			return
	if powers!=null and powers.consider(observed):
		return
	if elapsed > 28 and shadows.size() < 2 and director.can_use("summon"):
		# Silence is a viable counter during a compulsory freeze or bow.
		# Never stack two attackers on the Story stage.
		if hall != null and hall.rules.trial_id == "marionette":
			if director.difficulty == "story" and not shadows.is_empty():
				return
			summon_kind = Hunter.KINDS.find("Listener")
		elif hall != null and hall.rules.trial_id in ["masks","threads"]:
			summon_kind = Hunter.KINDS.find("Seamstress")
		else:
			summon_kind = int(metrics.shadows_called)%Hunter.KINDS.size()
		var spawn_point = observed.global_position+Vector3(sin(elapsed)*4.5,0,cos(elapsed)*4.5)
		if tracking.confidence >= 0.75:
			var intercept: Vector3 = observed.global_position+tracking.motion.normalized()*5.4
			if _summon(intercept):
				return
		_summon(spawn_point)

func _perceived_squad_target() -> EyesSurvivor:
	var selected: EyesSurvivor = null
	var score: float = -INF
	for actor in actors:
		if not squad_world.eligible(actor) or not eye_sees(actor.target_point()):
			continue
		var candidate = actor.gaze-eye_origin().distance_to(actor.target_point())*0.15
		if strategy!=null:
			if actor.respawn_shield>0 or not _away_from_start(actor):
				continue
			if strategy.memory.resting(actor.get_instance_id()):
				candidate -= 150.0
			if actor.carrying>=0 or trial_world.has_cargo(actor) or _at_unsealed_desk(actor):
				candidate += 9.0
			if strategy.memory.subject==actor.get_instance_id():
				candidate += 6.0
		if candidate > score:
			score = candidate
			selected = actor
	return selected

func _away_from_start(actor: EyesSurvivor) -> bool:
	var start: Vector3 = hall.to_global(TrialSet.Annex.SPAWN) if hall!=null else EyesArena.SPAWN
	return start.distance_squared_to(actor.global_position)>16.0

func _contest_near(actor: EyesSurvivor) -> void:
	if director.phase!="hunt":
		return
	if hall!=null:
		if inspection==null or inspection.travelling or inspection.operator!=actor:
			return
		var point := hall.to_local(actor.global_position)
		for desk in hall.points:
			if point.distance_squared_to(desk.position)<12.25:
				ledger.contested_trials[hall.rules.trial_id] = true
				return
		return
	for key in EyesArena.STATIONS:
		if not director.seals.get(key,true) and actor.global_position.distance_squared_to(EyesArena.STATIONS[key])<8.5:
			ledger.contested_trials[director.trial_for_slot(key)] = true


func _at_unsealed_desk(actor: EyesSurvivor) -> bool:
	if hall!=null:
		return inspection!=null and not inspection.travelling and inspection.operator==actor and director.phase=="hunt"
	for key in EyesArena.STATIONS:
		if not director.seals.get(key,true) and actor.global_position.distance_squared_to(EyesArena.STATIONS[key])<8.5:
			return true
	return false

func _update_gaze(delta: float) -> void:
	if director.phase == "preparation" or socket_warning_left > 0:
		if mode=="eye" and director.is_live():
			ledger.watch(director.eye_socket,delta,false)
			if track!=null:
				track.pressure = false
		player_seen = false
		return
	var held_sight := false
	var was_seen := player_seen
	player_seen = false
	for a in actors:
		if a.eliminated or a.downed or (a == player and punishment):
			continue
		var seen = eye_sees(a.target_point()) and a.respawn_shield <= 0
		if a == player:
			player_seen = seen
		var gain = {"story":8.0,"standard":20.0,"ruthless":27.0}[director.difficulty]
		# Tighter angles and less cover in the hall lengthen acquisition.
		if inspection != null:
			gain *= 0.6
			# A hollow face slows recognition. It does not erase sight
			# evidence, a previous mark, existing exposure or attack damage.
			if inspection.operator==a and hall.rules.wearing(1):
				gain *= hall.rules.HOLLOW_GAIN
		if a.crouching:
			gain *= 0.6
		if a.archetype == "Veil" and a.ability_left > 0:
			gain *= 0.25
		var id = a.get_instance_id()
		if marked_until.has(id):
			if elapsed > marked_until[id]:
				marked_until.erase(id)
			else:
				gain *= 1.25 if director.difficulty == "story" else 1.7
		if seen:
			if mode=="eye" and _away_from_start(a):
				held_sight = true
				_contest_near(a)
			if director.extended and _away_from_start(a):
				director.notice(id,delta,a.carrying>=0 or trial_world.has_cargo(a) or _at_unsealed_desk(a))
			if a.gaze <= 0.1:
				metrics.times_seen += 1
			if a==player and a.gaze<67 and a.gaze+gain*delta>=67:
				soundscape.play_at("iris",eye_origin(),0.89,-13.0)
			a.gaze = minf(100.0,a.gaze+gain*delta)
		else:
			a.gaze = maxf(0.0,a.gaze-27.0*delta)
		if a.gaze >= 100.0:
			a.gaze = 35.0
			_hurt(a,{"story":22.0,"standard":30.0,"ruthless":40.0}[director.difficulty],"The gaze found you. Break line of sight.")
	if mode=="eye":
		ledger.watch(director.eye_socket,delta,held_sight)
		if track!=null:
			track.pressure = held_sight
	if player_seen != was_seen and not punishment and not player.downed and not player.eliminated:
		soundscape.play("sight" if player_seen else "hidden",1.0,-17)

func _player_step(loudness: float) -> void:
	if mode != "survivor" or punishment or player.downed or player.eliminated:
		return
	if not player.is_on_floor():
		return
	_report_step(player,loudness)
	soundscape.footfall(player,loudness,elapsed)
	if loudness > 0.35:
		last_noise = player.target_point()+Vector3(sin(elapsed)*1.2,0,cos(elapsed)*1.2)
		noise_memory = 4.0
	if player.carrying >= 0 and loudness > 0.7:
		# Noise gives the AI a temporary location clue, never damage through walls.
		last_noise = player.target_point()+Vector3(sin(elapsed),0,cos(elapsed))
		noise_memory = 6.0
		if mote_notice_left <= 0 and not director.extended:
			mote_notice_left = 5.0
			ui.toast("The whisper mote rings when you sprint.",1.8)

func _report_step(actor: EyesSurvivor, loudness: float) -> void:
	if actor.crouching or (actor.archetype == "Veil" and actor.ability_left > 0):
		return
	whispers.footstep(self,actor,loudness)
	_report_noise(actor.target_point(),loudness)

func _report_noise(point: Vector3, loudness: float) -> void:
	for shadow in shadows:
		shadow.node.hear(point,loudness)
	if trial_world!=null and trial_world.third.keeper.lesson!=null:
		trial_world.third.keeper.lesson.hear(point,loudness)

func _ally_step(loudness: float, actor: EyesSurvivor) -> void:
	if not actor.is_on_floor() or actor.downed or actor.eliminated:
		return
	_report_step(actor,loudness)
	if squad_world == null or not squad_world.eligible(actor):
		return
	soundscape.footfall(actor,loudness,elapsed)
	if loudness <= 0.35:
		return
	last_noise = actor.target_point()+Vector3(sin(elapsed)*1.2,0,cos(elapsed)*1.2)
	noise_memory = 6.0 if actor.carrying >= 0 and loudness > 0.7 else 4.0

func _activate_trap(index: int) -> bool:
	if index < 0 or index >= traps.size() or traps[index].state != "idle":
		return false
	if get_tree().paused or hazards==null or hazards.isolated(index):
		return false
	if hazards.types[index]=="rewind" and not director.can_rewind():
		return false
	if not director.try_use("trap",eye_sees(trap_points[index]+Vector3.UP*0.18)):
		return false
	traps[index] = {"state":"warning","left":EyesArena.TRAP_WARNING,"hit":[]}
	arena.set_trap(index,"warning")
	hazards.arm(index)
	metrics.traps_triggered += 1
	soundscape.play_at("tension",trap_points[index],1.0,-13)
	return true

func _in_trap(actor: EyesSurvivor, index: int) -> bool:
	var offset := actor.global_position - trap_points[index]
	return Vector2(offset.x,offset.z).length() < EyesArena.TRAP_RADIUS and actor.global_position.y < 1.25

func _trap_alert(actor: EyesSurvivor) -> Dictionary:
	if mode == "eye" or director.is_practice() or actor.eliminated or actor.downed or punishment:
		return {}
	for i in range(traps.size()):
		if traps[i].state not in ["warning","active"]:
			continue
		var clutch: bool = traps[i].get("kind","")=="rewind" and actor.global_position.distance_to(EyesArena.STATIONS.relay)<3.3
		if clutch or _in_trap(actor,i):
			var alert := hazards.tell(i)
			if actor.guarding:
				alert.guard = true
			return alert
	return {}

func _update_traps(delta: float) -> void:
	for i in range(traps.size()):
		var t: Dictionary = traps[i]
		if t.state == "idle":
			continue
		t.left -= delta
		if t.state == "warning":
			if t.left > TrialDirector.EPSILON:
				arena.update_trap_warning(i,t.left)
				hazards.animate(i)
				continue
			t.state = "active"
			t.left = Hazards.ACTIVE
			arena.set_trap(i,"active")
			hazards.fire(i)
		elif t.state == "active":
			hazards.resolve(i,delta)
			if t.left <= TrialDirector.EPSILON:
				if mode=="eye" and t.hit.is_empty() and t.get("kind","")!="rewind":
					ledger.evaded += 1
				t.state = "cooling"
				t.left = Hazards.COOL
				hazards.clear(i)
				arena.set_trap(i,"idle")
				soundscape.play_at("retract",trap_points[i],1.0,-16)
		elif t.state == "cooling" and t.left <= TrialDirector.EPSILON:
			t.state = "idle"

func _aimed_trap(require_clear := true) -> int:
	var result = -1
	var best: float = 0.975
	for i in range(trap_points.size()):
		var p = trap_points[i]+Vector3.UP*0.2
		var alignment = eye_forward.dot((p-eye_origin()).normalized())
		if alignment > best and (not require_clear or eye_sees(p)):
			best = alignment
			result = i
	return result

func _aimed_actor() -> EyesSurvivor:
	var result: EyesSurvivor = null
	var best: float = 0.975
	for a in actors:
		if a.eliminated or a.downed:
			continue
		var alignment = eye_forward.dot((a.target_point()-eye_origin()).normalized())
		if alignment > best and eye_sees(a.target_point()):
			best = alignment
			result = a
	return result

func _eye_trap_input() -> void:
	var index = _aimed_trap()
	if index < 0:
		# Plates are public map objects. Never run this diagnostic on an
		# occluded survivor, even after the clock has stopped.
		if _aimed_trap(false)>=0:
			ledger.no_angle += 1
		else:
			ledger.no_subject += 1
		ui.toast("Aim at a visible brass floor trap.",2.0)
	elif hazards.isolated(index):
		ui.toast("Clock sealed. The two southern plates are isolated.",2.)
	elif hazards.types[index]=="rewind" and not director.can_rewind():
		ui.toast("The Relay needs unbanked, unbraced work.",2.2)
	elif not _activate_trap(index):
		ui.toast("Trap unavailable: wait for its cooldown or energy.",2.0)

func _eye_mark_input() -> void:
	var target = _aimed_actor()
	if target == null:
		ledger.no_subject += 1
		ui.toast("Focus a visible survivor to mark them.",2)
	elif not _mark(target):
		ui.toast("Mark needs 20 energy and a ready cooldown.",2)

func _mark(actor: EyesSurvivor) -> bool:
	if actor not in actors or actor.eliminated or actor.downed or not director.try_use("mark",eye_sees(actor.target_point())):
		return false
	if mode == "eye":
		ledger.record_pressure(actor.get_instance_id(),director.eye_socket)
	marked_until[actor.get_instance_id()] = elapsed+6.0
	soundscape.play("mark",1.0,-14)
	if actor == player:
		ui.toast("MARKED — the gaze grows faster. Find cover.",4)
	return true

func _aimed_floor() -> Dictionary:
	var query = PhysicsRayQueryParameters3D.create(eye_camera.global_position,eye_camera.global_position+eye_forward*62.0,1)
	var hit = get_world_3d().direct_space_state.intersect_ray(query)
	return hit if not hit.is_empty() and hit.normal.y >= 0.8 else {}

func _eye_summon_input() -> void:
	var hit := _aimed_floor()
	if hit.is_empty():
		ledger.no_subject += 1
		ui.toast("Aim at an open floor area to call a shadow.",2.5)
		return
	if not _summon(hit.position):
		ui.toast("Need 45 energy, open ground and 3 m from survivors.",2.5)

func _summon_status(point: Vector3, preview: bool) -> String:
	if shadows.size() >= 2:
		return "limit"
	var ground := 0.0
	if hall != null and hall.passage != null:
		ground = hall.passage.floor_height(point)
	if absf(point.y-ground) > 0.3 or (inspection == null and (absf(point.x) > 24 or absf(point.z) > 21)):
		return "range"
	var exit_at: Vector3 = inspection.exit_point if inspection!=null else EyesArena.EXIT_POSITION
	if (exit_at-point).slide(Vector3.UP).length()<2.4:
		return "blocked"
	var cell = Vector2i(roundi(point.x),roundi(point.z))
	if not navigation.is_in_boundsv(cell) or navigation.is_point_solid(cell):
		return "blocked"
	if hall != null and hall.occupies_floor(point):
		return "blocked"
	# A preview must not turn a wall into a proximity detector. The actual
	# command still checks every survivor, including those behind cover.
	for a in actors:
		if not a.eliminated and a.global_position.distance_to(point) < 3.0:
			if not preview or eye_sees(a.target_point()):
				return "blocked"
	return "ready" if eye_sees(point+Vector3.UP*0.25) else "blocked"

func _summon(point: Vector3) -> bool:
	if _summon_status(point,false) != "ready" or not director.try_use("summon"):
		return false
	_place_hunter(point,Hunter.KINDS[summon_kind])
	metrics.shadows_called += 1
	return true

func _place_hunter(point: Vector3, kind: String, by_bell := false) -> void:
	hunter_serial += 1
	var hunter := Hunter.new()
	add_child(hunter)
	hunter.called_by_bell = by_bell
	hunter.setup(self,point,kind)
	shadows.append({"cast":hunter_serial,"node":hunter,"anchor":hunter.anchor,"arrival":hunter.arrival,"warmup":hunter.warmup})
	soundscape.play_at("shadow",point,1.0,-12)

func _update_shadows(delta: float) -> void:
	for i in range(shadows.size()-1,-1,-1):
		var shadow := shadows[i]
		var hunter: Hunter = shadow.node
		if not hunter.advance(delta):
			hunter.queue_free()
			shadows.remove_at(i)
		else:
			shadow.warmup = hunter.warmup

func _hunter_alert(actor: EyesSurvivor) -> Dictionary:
	if mode == "eye" or director.is_practice() or actor.eliminated or actor.downed or punishment:
		return {}
	var best := {}
	for shadow in shadows:
		var hunter: Hunter = shadow.node
		var cue := hunter.caption(actor)
		if not cue.is_empty() and cue.priority > int(best.get("priority",-1)):
			best = cue
	return best

func _hurt(actor: EyesSurvivor, amount: float, reason: String, prediction := false, source_socket := -1) -> void:
	if actor not in actors or director.training or director.phase not in ["hunt","escape"] or not actor.damage(amount):
		return
	if trial_world != null:
		trial_world.cancel_actor(actor)
	if squad_world != null:
		squad_world.interrupt_actor(actor)
	if mode == "eye":
		ledger.record_pressure(actor.get_instance_id(),source_socket if source_socket>=0 else director.eye_socket,prediction)
	if strategy!=null and eye_sees(actor.target_point()):
		strategy.memory.setback(actor.get_instance_id(),director.difficulty=="story")
	metrics.wounds += 1
	if track!=null:
		if actor==player:
			track.mark(elapsed,"wound")
		elif mode=="eye" and eye_sees(actor.target_point()):
			track.mark(elapsed,"impact")
	if actor == player or mode == "eye" and eye_sees(actor.target_point()):
		soundscape.play("hurt")
	elif squad_world != null:
		soundscape.play_at("hurt",actor.global_position,1.0,-16)
	if actor == player:
		ui.toast(reason,3)
	if actor.health <= 0:
		if squad_world != null:
			squad_world.state.fall(actor.get_instance_id())
			return
		trial_world.release(actor)
		if actor == player and not punishment_used:
			_start_punishment()
		else:
			actor.eliminated = true
			actor.active = false
			actor.visible = false
			director.register_elimination()
			if mode == "eye":
				ui.toast("%s has fallen. %d remain." % [actor.display_name,director.alive_count],3)

func _mote_position(index: int) -> Vector3:
	return arena.motes[index].get_parent().global_position

func _pickup(actor: EyesSurvivor, index: int) -> bool:
	if director==null or not director.is_live() or director.trial_for_slot("silent")!="silent" or director.seals.silent:
		return false
	return whispers.take(self,actor,index)

func _deliver(actor: EyesSurvivor) -> bool:
	return director!=null and director.is_live() and whispers.deliver(self,actor)

func _drop_mote(actor: EyesSurvivor) -> void:
	whispers.drop(self,actor)

func _interact_player() -> void:
	if get_tree().paused or director == null or not director.is_live() or player.eliminated or player.downed or player.guarding:
		return
	if gloves != null:
		gloves.action_left = 0.46
	if squad_world != null and squad_world.nearby_downed(player) != null:
		return
	for shadow in shadows:
		if shadow.node.cut(player):
			ui.toast("Filament cut.",1.8)
			return
	if hall != null:
		if hall.passage!=null:
			var room = hall.passage.room_at(player)
			if room!=null:
				room.interact(player)
				return
		if inspection != null and inspection.travelling:
			hall.passage.break_boards(player)
			return
		hall.interact()
		return
	if director.phase == "preparation":
		ui.toast("The trials awaken when the grace ends.",2)
		return
	if trial_world.interact(player):
		return
	for i in range(3):
		if _pickup(player,i):
			ui.toast("Whisper collected. Deliver it to Silent Countdown.",3)
			return
	if _deliver(player):
		return
	var lever := Relay.lever_at(self,player)
	if lever>=0:
		controls.latched.erase("interact")
		if not director.pull(lever):
			ui.toast(Relay.prompt(director,lever),1.6)
		return
	if director.trial_for_slot("echoes") == "echoes" and player.global_position.distance_to(EyesArena.STATIONS.echoes) < 3.0 and not director.seals.echoes:
		if direct.owns_echo():
			ui.toast("Someone is already listening at the Echoes.",2)
			return
		controls.clear()
		echo_open = true
		ui.echo_panel.show()
		player.controls_locked = true
		player.velocity = Vector3.ZERO
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_replay_echo()

func _update_player_objectives(delta: float, integrate_relay: bool = true) -> float:
	var rate := _player_work(delta)
	if integrate_relay:
		director.charge_relay(delta*rate if rate>0. else delta,rate>0.)
	return rate


func _player_work(delta: float) -> float:
	operating_wheel = false
	active_hint = ""
	if not player.held("interact"):
		player.release_wheel = false
	if player.eliminated or player.downed or player.guarding or direct.overlay:
		escape_hold = 0.0
		return 0.0
	if director.phase == "preparation":
		active_hint = "PREPARATION  /  Find cover and plan your route."
		return 0.0
	if squad_world != null and squad_world.nearby_downed(player) != null:
		var subject = squad_world.nearby_downed(player)
		var row = squad_world.state.member(subject.get_instance_id())
		active_hint = "[ HOLD E ]  Rescue %s  /  %.1f of 6s" % [subject.display_name,float(row.revive_progress)]
		escape_hold = 0.0
		return 0.0
	if not echo_open:
		if director.trial_for_slot("silent") == "silent" and trial_world._within(player,EyesArena.STATIONS.silent,3.0):
			active_hint = "[ E ]  Deliver whisper mote" if player.carrying >= 0 else "SILENT COUNTDOWN  /  %d of 3 whispers delivered" % director.motes_delivered
		if director.trial_for_slot("echoes") == "echoes" and player.global_position.distance_to(EyesArena.STATIONS.echoes) < 3.0:
			active_hint = "ECHOES  /  Seal broken" if director.seals.echoes else "[ E ]  Observe and repeat the four symbols"
		if director.trial_for_slot("relay") == "relay" and player.global_position.distance_to(EyesArena.STATIONS.relay) < 3.0:
			var lever := Relay.lever_at(self,player)
			if lever>=0:
				active_hint = Relay.prompt(director,lever)
			elif director.seals.relay:
				active_hint = "RELAY  /  Seal broken"
			elif player.release_wheel:
				active_hint = "Wheel released. Let go of E before trying again."
			elif trial_world._within(player,EyesArena.STATIONS.relay,3.0):
				active_hint = Relay.wheel(director)
				operating_wheel = player.held("interact") and player.wheel_break<=0.
		if player.global_position.distance_to(EyesArena.EXIT_POSITION) < 3.2:
			if director.phase == "escape":
				active_hint = "[ HOLD E ]  Leave the observance"
				if player.held("interact"):
					escape_hold += delta
					if escape_hold >= TrialDirector.EXIT_HOLD:
						ledger.crossed = true
						director.register_escape()
				else:
					escape_hold = 0.0
			else:
				active_hint = "TRAINING / Complete your selected trial; no escape is required." if director.is_practice() else "THE UNSEEN DOOR  /  Three seals keep it closed."
		else:
			escape_hold = 0.0
		# Use the same priority and ID as the first successful E action.
		if director.trial_for_slot("silent")=="silent" and not director.seals.silent and player.carrying<0 and not trial_world.has_cargo(player):
			for i in 3:
				if whispers.reachable(self,player,i):
					active_hint = "[ E ]  Pick up whisper %02d"%(i+1)
					operating_wheel = false
					break
	var extended_hint = trial_world.hint(player)
	if not extended_hint.is_empty() and not echo_open:
		active_hint = extended_hint
	var rate: float = 1.4 if player.archetype == "Tinker" else 1.0
	if player.archetype == "Tinker" and player.ability_left > 0:
		rate *= 1.6
	return rate if operating_wheel else 0.0

func _replay_echo() -> void:
	if direct.replica!=null and director.phase!="ended":
		direct.replica.echo("repeat")
		return
	if get_tree().paused or director == null or director.phase == "ended":
		return
	if not echo_open or director.seals.echoes:
		return
	recital.begin(elapsed)
	echo_showing = true
	echo_play_time = -Reel.LEAD
	echo_last_step = -1
	arena.show_echo(-1)
	ui.show_echo_step(-1,Reel.prompt(-1,director.echo_index),false)


func _update_echo(delta: float) -> void:
	if not echo_showing:
		return
	echo_play_time += delta
	var view := recital.sample(director.echo_sequence,echo_play_time)
	var lit_changed: bool = view.x!=ui.echo_active
	if view.y==echo_last_step and not lit_changed:
		return
	_present_echo(view.x,view.y,director.echo_index)


func _present_echo(symbol: int, index: int, progress: int) -> void:
	echo_showing = index!=Reel.READY
	echo_last_step = index
	var fake := index==Reel.FALSE_BEAT
	ui.show_echo_step(symbol,Reel.prompt(index,progress),not echo_showing,fake)
	# A forgery leaves the real key motionless. Only the operator hears it.
	arena.show_echo(-1 if fake else symbol)
	if symbol>=0:
		if fake:
			soundscape.play("counterfeit",1.,-11)
		else:
			soundscape.play("echo",1.0+symbol*.16,-12)
			soundscape.machine("treadle",symbol)


func _echo_input(symbol: int) -> void:
	if direct.replica!=null and director.phase!="ended":
		direct.replica.echo("echo",symbol)
		return
	if get_tree().paused or not echo_open or echo_showing or director.phase == "ended" or player.eliminated or player.downed or symbol not in range(4):
		return
	var correct = director.input_echo(symbol)
	arena.show_echo(symbol,0.31)
	soundscape.machine("treadle",symbol)
	if director.seals.echoes:
		_close_echo()
	elif correct:
		ui.show_echo_step(symbol,"Correct  %d / 4" % director.echo_index,true)
		soundscape.play("echo",1.0+symbol*0.16,-12)
	else:
		ui.show_echo_step(-1,"Wrong symbol. Start again, or press R to replay.",true)
		if not director.is_practice():
			player.gaze = minf(90.0,player.gaze+18.0)
		soundscape.play("fail",1,-14)

func _close_echo() -> void:
	if direct.replica!=null and director.phase!="ended":
		direct.replica.echo("leave")
		return
	controls.clear()
	recital.stop()
	echo_open = false
	echo_showing = false
	ui.echo_panel.hide()
	arena.show_echo(-1)
	player.controls_locked = false
	player.active = mode == "survivor" and director.phase != "ended" and not player.eliminated
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if director.phase == "ended" or get_tree().paused or mode == "menu" else Input.MOUSE_MODE_CAPTURED

func _nearest_cell(at: Vector3) -> Vector2i:
	var center := Vector2i(roundi(at.x),roundi(at.z)).clamp(navigation.region.position,navigation.region.end-Vector2i.ONE)
	if not navigation.is_point_solid(center):
		return center
	for radius in range(1,8):
		for x in range(-radius,radius+1):
			for y in range(-radius,radius+1):
				var c = center+Vector2i(x,y)
				if navigation.is_in_boundsv(c) and not navigation.is_point_solid(c):
					return c
	return navigation.region.get_center() if inspection != null else Vector2i(0,20)

func _path(from: Vector3, to: Vector3) -> PackedVector2Array:
	return navigation.get_point_path(_nearest_cell(from),_nearest_cell(to))

func _path_direction(at: Vector3, data: Dictionary) -> Vector3:
	var path: PackedVector2Array = data.path
	var key: String = "index" if data.has("index") else "path_index"
	while data[key] < path.size():
		var p: Vector2 = path[data[key]]
		var direction = Vector3(p.x,at.y,p.y)-at
		if direction.length() < 0.5:
			data[key] += 1
		else:
			return direction.normalized()
	# Grid cells route around walls; the last metre still targets the real device.
	# Fractional apparatus coordinates must not stall at a rounded cell centre.
	if data.has("path_index") and data.has("target") and data.target is Vector3:
		var finish = Vector3(data.target.x,at.y,data.target.z)-at
		if finish.length() > 0.12 and has_sight(at+Vector3.UP,Vector3(data.target.x,at.y+1.0,data.target.z)):
			return finish.normalized()
	return Vector3.ZERO

func _choose_bot_goal(data: Dictionary, number: int) -> void:
	var a: EyesSurvivor = data.actor
	if director.phase == "escape":
		data.task = "escape"
		data.target = EyesArena.EXIT_POSITION+Vector3(0,0,1)
		return
	if a.carrying >= 0:
		data.task = "deliver"
		data.target = EyesArena.STATIONS.silent+Vector3(0,0,2.3)
		return
	if trial_world.cargo_goal(data):
		return
	var preferred: String = ["silent","echoes","relay","silent","relay","echoes","silent"][number]
	var priorities: Array[String] = [preferred]
	for slot: String in ["silent","relay","echoes"]:
		if not priorities.has(slot):
			priorities.append(slot)
	for slot: String in priorities:
		if director.seals[slot]:
			continue
		if director.trial_for_slot(slot) != slot:
			if trial_world.assign_slot(data,slot):
				return
			continue
		if slot == "silent":
			var nearest: float = INF
			var chosen = -1
			for i in range(3):
				if motes_state[i] != 0:
					continue
				var reserved = false
				for other in bots:
					if other != data and other.mote == i and other.task == "pickup" and not other.actor.eliminated and not other.actor.downed:
						reserved = true
				if reserved:
					continue
				var distance = a.global_position.distance_to(_mote_position(i))
				if distance < nearest:
					nearest = distance
					chosen = i
			if chosen >= 0:
				data.task = "pickup"
				data.mote = chosen
				data.target = whispers.approach[chosen]
				return
		else:
			data.mote = -1
			if slot=="relay" and Relay.support(self,data):
				return
			data.task = slot
			data.target = EyesArena.STATIONS[slot]+Vector3(0,0,2.4)
			return
	data.task = "trial_wait"
	data.mote = -1
	data.target = Vector3(-4+number*2,0,20)

func _safe_point(a: EyesSurvivor) -> Vector3:
	var candidates: Array[Vector3] = [Vector3(-4.2,0,0),Vector3(4.2,0,0),Vector3(0,0,-4.2),Vector3(0,0,4.2),Vector3(-9,0,-8.5),Vector3(-9,0,8.5),Vector3(9,0,-8.5),Vector3(9,0,8.5)]
	var best = a.global_position
	var distance: float = INF
	for p in candidates:
		if not has_sight(eye_origin(),p+Vector3.UP) and p.distance_to(a.global_position) < distance:
			best = p
			distance = p.distance_to(a.global_position)
	return best

func _update_bots(delta: float, integrate_relay: bool = true) -> float:
	var relay_rate: float = 0.0
	for i in range(bots.size()):
		var data: Dictionary = bots[i]
		var a: EyesSurvivor = data.actor
		if a.eliminated or a.downed or a.remote:
			continue
		if director.phase == "preparation":
			a.move_target = a.global_position
			continue
		if squad_world != null and squad_world.avoid_threat(data):
			continue
		if squad_world != null and squad_world.drive_bot(data,i,delta):
			continue
		if powers!=null and powers.distracted(a,delta):
			continue
		data.think -= delta
		data.repath -= delta
		data.hiding = maxf(0.0,data.hiding-delta)
		if a.gaze > 58 and data.hiding <= 0:
			data.hiding = 3.0
			data.target = _safe_point(a)
			data.task = "hide"
			data.repath = 0.0
		if data.think <= 0 and data.hiding <= 0:
			data.think = 1.5
			var previous: Vector3 = data.target
			_choose_bot_goal(data,i)
			if previous.distance_to(data.target) > 0.2:
				data.repath = 0.0
				data.action_time = 0.0
		if data.repath <= 0:
			data.repath = 1.0
			data.path = _path(a.global_position,data.target)
			data.path_index = 0
		var dir = _path_direction(a.global_position,data)
		a.move_target = a.global_position+dir*2.0
		a.bot_sprint = data.task == "escape" or data.task == "hide"
		a.bot_crouch = a.carrying >= 0 or trial_world.has_cargo(a) or (a.gaze > 25 and data.task != "hide")
		# Avoid a warned trap by taking a perpendicular step into open navigation.
		for t in range(traps.size()):
			if traps[t].state == "warning" and a.global_position.distance_to(trap_points[t]) < 2.6:
				var away = (a.global_position-trap_points[t]).normalized()
				var escape_to = a.global_position+away*2.8
				a.move_target = escape_to
				a.bot_sprint = true
		if a.global_position.distance_to(data.target) < 0.55:
			a.move_target = a.global_position
			data.action_time += delta
			if data.task == "pickup":
				if _pickup(a,data.mote):
					data.think = 0
			elif data.task == "deliver":
				if _deliver(a):
					data.think = 0
			elif data.task == "echoes" and not director.seals.echoes:
				recital.listen(self,a.get_instance_id())
			elif data.task=="lever":
				if Relay.lever_at(self,a)==data.lever:
					director.pull(data.lever)
				data.think = 0.
			elif data.task == "relay" and not director.seals.relay and a.wheel_break<=0. and trial_world._within(a,EyesArena.STATIONS.relay,3.):
				relay_rate += 1.4 if a.archetype == "Tinker" else 1.0
			elif data.task == "escape" and data.action_time >= TrialDirector.EXIT_HOLD:
				director.register_escape()
			else:
				trial_world.bot_arrived(data,delta)
		if squad_world != null:
			squad_world.auto_ability(a)
		elif a.archetype == "Keeper" and a.health < 60:
			a.use_ability()
		elif a.gaze > 50:
			a.use_ability()
	if integrate_relay:
		director.charge_relay(delta*minf(1.8,relay_rate) if relay_rate > 0 else delta,relay_rate > 0)
	return relay_rate

func _start_punishment() -> void:
	if track!=null:
		track.mark(elapsed,"lost")
	if strategy!=null:
		strategy.clear_contact(self)
	tracking.clear()
	marked_until.erase(player.get_instance_id())
	if kit!=null:
		kit.cancel()
		kit.beam.hide()
	player.clear_effects()
	_close_echo()
	punishment = true
	punishment_used = true
	punishment_left = 25.0
	punishment_hits = 0
	punishment_beat = 0.0
	player.health = 1
	player.gaze = 0
	player.respawn_shield = 30
	player.global_position = REPRIEVE+Vector3.BACK*3.0
	player.velocity = Vector3.ZERO
	player.rotation.y = 0
	player.pitch = 0
	player.head.rotation.x = 0
	punishment_room = Node3D.new()
	punishment_room.position = REPRIEVE
	add_child(punishment_room)
	recovery_room = Reprieve.new()
	recovery_room.begin(self)

func _update_punishment(delta: float) -> void:
	if punishment_hits >= 3:
		_return_from_reprieve()
		return
	punishment_left -= delta
	punishment_beat += delta
	recovery_room.update()
	if punishment_left <= 0:
		player.eliminated = true
		player.active = false
		punishment = false
		director.register_elimination()

func _punishment_input() -> void:
	if get_tree().paused or not punishment or punishment_hits>=3 or punishment_left<=0.0:
		return
	if recovery_room.confirm():
		punishment_hits += 1
		punishment_beat = 0
		soundscape.play("echo",1.0+punishment_hits*0.1,-10)
		if punishment_hits >= 3:
			_return_from_reprieve()
	else:
		punishment_left = maxf(0,punishment_left-2.0)
		soundscape.play("scrape",0.7,-13)
		ui.toast("Missed. Two seconds lost.",1.4)

func _return_from_reprieve() -> void:
	var spawn: Vector3 = hall.to_global(TrialSet.Annex.SPAWN) if inspection != null else EyesArena.SPAWN
	var anchor := recovery_room.return_anchor(spawn)
	if not anchor.is_finite():
		active_hint = "Recovery complete. Waiting for clear ground."
		return
	punishment = false
	player.health = 50
	player.respawn_shield = 5.0
	player.invulnerability = 2.0
	player.clear_effects()
	player.rescued_left = 1.2
	player.global_position = anchor
	player.velocity = Vector3.ZERO
	player.rotation.y = 0
	player.pitch = 0
	player.head.rotation.x = 0
	ledger.recovery = true
	metrics.punishments_survived += 1
	if track!=null:
		track.mark(elapsed,"return")
	soundscape.play("recover")
	ui.toast("A second chance. Your next fall is final.",4)
	punishment_room.queue_free()
	punishment_room = null
	recovery_room = null

func _on_squad_event(kind: String, payload: Dictionary) -> void:
	if track!=null:
		track.observe(self,kind,payload)
	var details = payload.duplicate(true)
	var actor: EyesSurvivor = squad_world.roster.get(int(payload.get("actor_id",0)))
	if actor != null:
		details.actor_name = actor.display_name
	event_log.append({"time":snappedf(elapsed,0.01),"kind":kind,"data":details})
	match kind:
		"squad_order":
			ui.toast("TEAM / %s. Rescue and open-exit evacuation take priority." % str(payload.order).to_upper(),4)
		"squad_downed":
			ui.toast("%s is down. Reach them and hold E for six seconds." % actor.display_name,5)
			soundscape.play("warning",0.8,-13)
		"squad_revived":
			if payload.helper_id == player.get_instance_id():
				ledger.rescued[payload.actor_id] = true
			if actor == player:
				ledger.recovery = true
			ui.toast("%s is back — five seconds of protection. Their next fall is final." % actor.display_name,5)
			soundscape.play("recover",0.9,-12)
			arena.spray(actor.global_position+Vector3.UP*0.9,Color("89d8c5"))
		"squad_eliminated":
			ui.toast("%s is out. The remaining survivors can still win." % actor.display_name,4)
			if actor == player:
				if echo_open:
					_close_echo()
				_switch_spectator(0)
		"squad_heal":
			if actor == player and payload.target_id != player.get_instance_id() and payload.amount > 0.0:
				ledger.helped = true
			var recipient: EyesSurvivor = squad_world.roster.get(int(payload.target_id))
			soundscape.play("recover")
			ui.toast("MEND / %s restores %d vitality to %s." % [actor.display_name,int(payload.amount),recipient.display_name],3)

func _spectator_actor() -> EyesSurvivor:
	if squad_world == null or not player.eliminated or bots.is_empty():
		return null
	for offset in range(bots.size()):
		var index: int = (spectator_index+offset)%bots.size()
		var actor: EyesSurvivor = bots[index].actor
		if not actor.eliminated:
			spectator_index = index
			return actor
	return null

func _switch_spectator(index: int) -> void:
	if squad_world == null or not player.eliminated:
		return
	spectator_index = posmod(index,bots.size())
	_update_spectator()

func _spectator_input(event: InputEvent) -> void:
	var index := controls.choice(event,bots.size())
	if index>=0:
		_switch_spectator(index)
	elif event.is_action_pressed("view_next"):
		_switch_spectator(spectator_index+1)
	elif event.is_action_pressed("view_prev"):
		_switch_spectator(spectator_index-1)


func _update_spectator() -> void:
	var actor = _spectator_actor()
	if actor == null:
		return
	for entry in bots:
		entry.actor.body_mesh.visible = entry.actor != actor
	spectator_camera.global_position = actor.head.global_position-actor.global_basis.z*0.24
	spectator_camera.global_rotation = Vector3(actor.head.rotation.x,actor.global_rotation.y,0)
	spectator_camera.current = true
	active_hint = "SPECTATING %s  /  [ 1–%d / WHEEL ] Switch allies" % [actor.display_name,bots.size()]

func iris_signal() -> Array:
	var duration := EyesArena.Ocular.CHARGE if iris_heavy else EyesArena.Ocular.EFFORT
	return [iris_at,iris_heavy] if elapsed-iris_at<duration else []


func show_effort(stamp: float, heavy: bool, audible := true) -> void:
	iris_at = stamp
	iris_heavy = heavy
	arena.pulse_iris(director.eye_socket,heavy,elapsed-stamp)
	if heavy and audible and mode=="survivor":
		soundscape.play_at("iris",eye_origin(),0.74,-11.0)


func _relay_sound(index: int) -> void:
	var from := Relay.centre(index)+Vector3.UP*1.72
	soundscape.play_at("clutch" if index==0 else "clamp",from,1.0 if index==0 else .86,-12)
	if index==1:
		soundscape.play_at("blind",EyesArena.STATIONS.relay+Vector3(0,3.71,2.),1.,-11)


func _on_event(kind: String, payload: Dictionary) -> void:
	if track!=null:
		track.observe(self,kind,payload)
	ledger.observe(kind)
	if kind=="power" and payload.power!="blink":
		show_effort(elapsed,payload.cost>=TrialDirector.HEAVY_COMMAND)
	event_log.append({"time":snappedf(elapsed,0.01),"kind":kind,"data":payload.duplicate(true)})
	if kind == "phase":
		if squad_world != null:
			squad_world.state.set_live(payload.phase in ["hunt","escape"])
		if director.training:
			return
		if payload.phase == "hunt":
			ui.toast("The observance begins. Stay out of its gaze.",4)
		elif payload.phase == "escape":
			arena.open_exit(true)
			ui.toast("RAGE  /  +20 energy, faster recovery. The north door is open." if director.rage else "THREE SEALS BROKEN — the north door is open.",6)
			soundscape.play("exit",1.0,-7)
			if inspection==null:
				soundscape.machine("tumbler")
			if inspection != null:
				inspection.open_exit()
			arena.spray((inspection.exit_point if inspection != null else EyesArena.EXIT_POSITION)+Vector3.UP*2.0,Color("89d8c5"),1.45)
			for data in bots:
				data.think = 0
				data.hiding = 0
	elif kind == "seal":
		if payload.seal=="relay":
			arena.workshop.levers.reset()
		if kit!=null:
			kit.bank()
			if direct.active and direct.link.host:
				direct.link.referee.bank()
		ledger.seal(director.trial_for_slot(payload.seal),director.annex == null or director.annex.errors == 0)
		arena.set_seal(payload.seal,true)
		var title: String = ui.trial_name(director.trial_for_slot(payload.seal))
		if payload.seal=="relay" and director.trial_for_slot("relay")=="clock" and hazards!=null and not director.is_practice():
			hazards.disconnect_clock()
			ui.toast("Clock sealed. Both southern pressure plates are isolated.",4)
		else:
			ui.toast("%s — seal broken." % title,4)
		soundscape.play("seal",1,-10)
		arena.spray((inspection.exit_point if inspection != null else EyesArena.STATIONS[payload.seal])+Vector3.UP*2.0,Color("89d8c5"),0.65)
	elif kind == "delivery":
		ui.toast("Whisper delivered  /  %d of 3" % payload.delivered,3)
		arena.workshop.deposit(arena,payload.delivered)
		soundscape.play("deposit",1.0,-12)
		soundscape.machine("float",payload.delivered)
	elif kind=="lever":
		_relay_sound(payload.index)
	elif kind == "relay_checkpoint":
		soundscape.play("checkpoint",1.0,-12)
		soundscape.machine("pawl")
		arena.spray(EyesArena.STATIONS.relay+Vector3.UP*2,Color("dfbd79"))
	elif kind.begins_with("vault_"):
		_property_feedback(kind,payload)
	elif kind=="ember_taken" or kind.begins_with("ritual_"):
		_vigil_feedback(kind,payload)
	elif kind.begins_with("clock_") and kind!="clock_error":
		_clock_feedback(kind,payload)
	elif kind=="clock_error":
		soundscape.play("fail",1.0,-17)
		ui.toast("The constellation is not aligned. Reverse with R, or reset at the centre with X.",4)
		for actor in actors:
			if actor.get_instance_id() == int(payload.get("actor_id",0)):
				last_noise = actor.global_position
				noise_memory = 6.0
	elif kind in ["light_pickup","light_deposit","light_depleted","light_released","light_shiver","strings_cut","strings_error","strings_mark","strings_warn","strings_shake","strings_timeout","chime_strike","chime_error","chime_warn","chime_stop","chime_timeout","damper"]:
		_third_trial_feedback(kind,payload)
	elif kind == "result":
		_end_match(payload)
	elif kind == "practice_completed":
		_end_practice(payload)

func _property_feedback(kind: String, payload: Dictionary) -> void:
	var desk := EyesTrialApparatus.VAULT_DESK+Vector3.UP*2.28
	var cradle: int = payload.get("cradle",-1)
	var pan := EyesTrialApparatus.CRADLE_POSITIONS[cradle]+Vector3.UP*.82 if cradle>=0 else desk
	match kind:
		"vault_read":
			soundscape.play_at("filecase",desk,.94,-11)
			if payload.split:
				ui.toast("Cradles 1–2, then 3–4. Replay for all four.",3.)
		"vault_note":
			soundscape.play_at("slip",desk,1.04,-9)
		"vault_pickup":
			soundscape.play_at("potsherd",trial_world.shelf(payload.relic)+Vector3.UP,.76,-10)
		"vault_deposit":
			soundscape.play_at("vice",pan,.97+.024*cradle,-9)
			ui.toast("Cradle %d secured    /    %d of 4"%[cradle+1,payload.deposited],2.65)
		"vault_error":
			soundscape.play_at("return_spring",pan,.92,-6)
			last_noise = pan
			noise_memory = 6.
			ui.toast("Cradle %d refused the item. You still have it."%(cradle+1),3.1)
		"vault_timeout":
			soundscape.play_at("filecase",desk,.64,-9)
			ui.toast("Checkouts expired. %d cradles remain secure."%payload.deposited,3.8)
		"vault_warn","vault_shift":
			for id in [payload.relic,payload.partner]:
				soundscape.play_at("exchange",trial_world.shelf(id)+Vector3.UP,.83 if kind=="vault_warn" else 1.18,-10)
			if kind=="vault_warn":
				ui.toast("Two shelf positions will change in 2.4s. Check their stamps.",2.36)


func _vigil_feedback(kind: String, payload: Dictionary) -> void:
	var centre := EyesTrialApparatus.RITUAL_CENTER
	var id := int(payload.get("vessel",-1))
	var source := EyesTrialApparatus.VESSEL_POSITIONS[id] if id>=0 else EyesTrialApparatus.EMBER_POSITION
	source.y = 1.47
	match kind:
		"ember_taken","ritual_mark","ritual_read":
			soundscape.play_at("potsherd",centre+Vector3.UP*1.86 if kind=="ritual_read" else source,1.03,-12)
		"ritual_vessel":
			soundscape.play_at("flint",source,.92+.04*id,-10)
			if payload.bank==payload.progress:
				soundscape.play_at("potsherd",source,.87,-14)
				ui.toast("Ritual   /   %d permanently banked"%payload.bank,2.)
		"ritual_ready":
			var lane := "West" if director.is_practice() else "West and east"
			ui.toast(lane+"    /    Footsteps approaching. Stay inside for 8s.",3.)
		"ritual_error","ritual_timeout","ritual_snuff":
			soundscape.play_at("snuff",source,.91,-9)
			var why: String = {"ritual_error":"Wrong vessel","ritual_timeout":"Vigil expired","ritual_snuff":"Wick extinguished"}[kind]
			ui.toast("%s    /    %d banked. Take the ember again."%[why,payload.bank],3.7)
			if kind=="ritual_error":
				last_noise = source
				noise_memory = 6.
		"ritual_guard":
			soundscape.play_at("flint",source,1.14,-11)
			ui.toast("Lamp shielded the wick.",2.2)
		"ritual_warn":
			ui.toast("Extinguishing vessel %d in 2.4s."%(id+1),2.3)
		"ritual_veil":
			var at := centre+Vector3.BACK.rotated(Vector3.UP,payload.angle)*TrialSet.Vigil.DISTANCE
			soundscape.play_at("drape",at+Vector3.UP*3.1,.93,-10)
			ui.toast("The veil will turn. It blocks sight from both sides.",2.35)
		"ritual_mourning":
			soundscape.play_at("snuff",centre+Vector3.UP*2.,.68,-10)


func _clock_feedback(kind: String, payload: Dictionary) -> void:
	var lever: int = payload.get("lever",0)
	var wheel := EyesTrialApparatus.CLOCK_CENTER+Vector3.UP*2.08
	var handle := EyesTrialApparatus.CLOCK_LEVERS[lever]+Vector3.UP*1.14
	var letter: String = TrialSet.GearTrain.LETTER[lever]
	match kind:
		"clock_turn":
			apparatus.regulator.pull(lever,payload.direction)
			soundscape.play_at("winder",handle,1.+lever*.073,-13.)
			soundscape.play_at("meshing",wheel,1.,-15.)
			if payload.assist:
				ui.toast("Two operators   /   +12 s on the clock.",2.)
		"clock_example":
			soundscape.play_at("treadle",wheel,1.,-18.)
		"clock_latch","clock_release":
			soundscape.play_at("dog",handle,1. if payload.get("held",false) else .83,-12.)
			if payload.get("bank",false):
				ui.toast("Hand %s pinned. The reset will return here."%letter,2.4)
		"clock_warn":
			soundscape.play_at("tension",handle,.72,-11.)
			ui.toast("Lever %s reverses in 2.4 s. The target stays fixed."%letter,2.4)
		"clock_shift":
			soundscape.play_at("backset",handle,1. if payload.active else .81,-13.)
			ui.toast("Lever %s reversed for 10 s."%letter if payload.active else "Lever %s restored."%letter,2.2)
		"clock_timeout","clock_reset":
			soundscape.play_at("backset",wheel,.93,-10.)
			var origin := "banked position" if payload.bank else "starting position"
			ui.toast(("Time expired. " if kind=="clock_timeout" else "")+"Restored the "+origin+".",2.4)


func _third_trial_feedback(kind: String, payload: Dictionary) -> void:
	# Bells report their actual world location, never a hidden actor's position.
	# The duration is perceived sound memory; it does not bypass Eye line of sight.
	if float(payload.get("noise",0.0)) > 0 and trial_world != null:
		last_noise = trial_world.third.event_position(payload)
		noise_memory = maxf(noise_memory,float(payload.noise))
	match kind:
		"light_pickup":
			soundscape.play_at("uncouple",EyesThirdApparatus.CELL_POSITIONS[payload.cell]+Vector3.UP*1.25,1.,-11)
		"light_shiver":
			for actor: EyesSurvivor in actors:
				if actor.get_instance_id()!=payload.actor_id or actor.eliminated or actor.downed:
					continue
				var point := actor.target_point()
				last_noise = Vector3(snappedf(point.x,6.),1.2,snappedf(point.z,6.))
				noise_memory = maxf(noise_memory,3.5)
				_report_noise(last_noise,.49)
				soundscape.play_at("shiver",last_noise,1.,-14)
				break
		"light_deposit":
			var burner: Vector3 = EyesThirdApparatus.LAMP_POSITIONS[payload.lamp]+Vector3.UP*2.52
			soundscape.play_at("kindle",burner,1.,-9)
			arena.spray(burner,Color("f6cca3"),.33)
			ui.toast("REFUGE %d LIT / Permanent light and a place to recharge." % [int(payload.get("lamp",0))+1],3.5)
		"light_depleted":
			if int(payload.get("actor_id",0)) == player.get_instance_id():
				ui.toast("LANTERN EMPTY / Return to the starting refuge or a lit lamp. You can still move.",4)
		"strings_mark":
			var at := EyesThirdApparatus.ROPE_POSITIONS[payload.rope]+Vector3.UP*2.15
			soundscape.play_at("chalk",at,.84,-12)
			if mode=="survivor":
				ui.toast("Rope %d marked."%(payload.rope+1) if payload.marked else "Mark removed.",1.8)
		"strings_warn":
			soundscape.play_at("tension",EyesThirdApparatus.STRINGS_DESK+Vector3.UP*3.1,.81,-12)
		"strings_timeout","strings_shake":
			soundscape.play_at("jolt",EyesThirdApparatus.STRINGS_DESK+Vector3.UP*3.1,1.,-10)
		"strings_cut":
			apparatus.third.rigging.strike(payload.rope)
			var blade := EyesThirdApparatus.ROPE_POSITIONS[payload.rope]+Vector3.UP*1.13
			soundscape.play_at("shears",blade,1.,-10)
			var box: MeshInstance3D = apparatus.third.rigging.boxes[payload.stage-1]
			soundscape.play_at("carriage",box.global_position,1.,-9)
			arena.spray(blade,Color("d4ae7c"),.16,true)
			if payload.stage<3:
				ui.toast("Two operators   /   +20 s on the cage clock." if payload.extension else "Stage %d of 3 locked. Read the next clue."%payload.stage,3.5)
		"strings_error":
			apparatus.third.rigging.strike(payload.rope)
			soundscape.play_at("jolt",EyesThirdApparatus.ROPE_POSITIONS[payload.rope]+Vector3.UP,0.86,-9)
			ui.toast("SAFETY CATCH / Three seconds. Earlier stages remain locked; read both clues.",4)
		"chime_strike","chime_error","chime_warn","chime_stop","chime_timeout","damper":
			trial_world.third.keeper.feedback(kind,payload)

func _end_practice(payload: Dictionary) -> void:
	if track!=null:
		ui.review.attach(track.finish(self,"practice_completed"),false)
	soundscape.set_room(null)
	soundscape.set_exertion(0.0)
	for actor in actors:
		actor.active = false
		actor.velocity = Vector3.ZERO
	if echo_open:
		_close_echo()
	_release_gameplay_input()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if practice_pace<1.0:
		ui.show_practice_result(EyesPracticeGuide.snapshot(self,practice_journal))
		return
	if practice_records.complete_attempt(float(payload.elapsed)):
		_save_practice_journal()
	else:
		practice_journal = practice_records.snapshot()
		practice_journal["_storage_error"] = practice_records.last_error
	ui.show_practice_result(EyesPracticeGuide.snapshot(self,practice_journal))

func _end_match(payload: Dictionary) -> void:
	soundscape.set_room(null)
	soundscape.set_exertion(0.0)
	if squad_world != null:
		squad_world.state.set_live(false)
	for a in actors:
		a.active = false
		# Physics states freeze on a result; no additional wounds or terminal events.
	if echo_open:
		_close_echo()
	player.active = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var reasons = {"first_escape":"A survivor reached the Unseen Door. The entire team wins.","all_eliminated":"Every survivor has fallen. The chamber belongs to the Eye.","hunt_timeout":"The hunt clock expired before the three seals were broken.","escape_timeout":"The open door closed before any survivor could escape."}
	var won = (payload.winner == "eye") == (mode == "eye")
	if direct.active:
		direct.finish(won,reasons.get(payload.reason,"The observance has ended."))
		return
	var identity := EyesSurvivor.ARCHETYPES.keys().find(player.archetype)+(4 if player.display_name!=player.params.name else 0)
	report = ledger.settle(session_rules,won,mode=="eye",identity,ledger.crossed)
	if not report.is_empty():
		report.seed = session_rules.get("seed",seed_value)
		report.gaze_seconds = roundi(guidance.under_gaze) if guidance != null else 0
		if report.eye:
			report.vision = ledger.review()
		if strategy!=null:
			report.tactics = {"decisions":strategy.decisions,"learned_turns":strategy.turns,"noise_searches":strategy.diversions,
				"reasons":strategy.reasons.duplicate()}
		var stored := chronicle.enter_result(report,qa_capture.is_empty() and not profiling)
		report.storage_error = "" if stored else chronicle.last_error
		if report.kind == "endless":
			if won:
				run_score += report.total
			report.bank = run_score

	soundscape.play("victory" if won else "defeat")
	ui.show_result(won,reasons.get(payload.reason,"The observance has ended."),"TIME  %02d:%02d    SEALS  %d/3    WOUNDS  %d\nSEED  %d    DIFFICULTY  %s" % [int(elapsed)/60,int(elapsed)%60,director.seals.values().count(true),metrics.wounds,seed_value,director.difficulty.to_upper()])
	if track!=null:
		ui.review.attach(track.finish(self,payload.reason),true)
	if qa_capture.is_empty() and not profiling and not report.is_empty():
		var document := {"schema_version":3,"game_version":ProjectSettings.get_setting("application/config/version"),
			"mode":session_mode,"session_mode":session_mode,"contract":contract,"trials":director.trial_set.slot_trials,
			"seed":seed_value,"difficulty":director.difficulty,"result":payload,"elapsed":elapsed,"metrics":metrics,
			"squad_summary":squad_world.summary() if squad_world!=null else {},"events":event_log,
			"rules":session_rules,"ledger":report.duplicate(true)}
		if track!=null:
			document.review = track.data
		if not match_file.store(document):
			report.storage_error = (report.storage_error+" "+match_file.last_error).strip_edges()
	ui.show_ledger(report)

func _update_hud() -> void:
	arena.workshop.pressure(director.relay_progress)
	var eye_mode = mode == "eye"
	var hud_actor: EyesSurvivor = _spectator_actor() if squad_world != null and player.eliminated else player
	if hud_actor == null:
		hud_actor = player
	if squad_world != null:
		ui.update_squad(squad_world.hud_data())
		if direct.active and not player.downed and not player.eliminated:
			ui.squad_status_label.text = "PRIVATE ROOM    /    "+("HOST" if direct.link.host else "SURVIVOR %02d"%(direct.link.seat.slot+1))
		if direct.replica!=null:
			ui.squad_keys_label.text = "ORDERS    /    HOST ONLY"
	var display_time: float = director.escape_left if director.phase == "escape" else director.time_left
	if director.phase == "preparation":
		display_time = director.grace_left
	var phase_text = {"preparation":"PREPARATION  /  THE EYE CANNOT STRIKE YET","hunt":"THE OBSERVANCE  /  THREE SEALS REQUIRED","escape":"THE FINAL PASSAGE  /  REACH THE NORTH DOOR","ended":"OBSERVANCE COMPLETE"}.get(director.phase,"")
	var bot_positions: Array[Vector3] = []
	if eye_mode:
		for a in actors:
			if not a.eliminated and (direct.replica!=null or eye_sees(a.target_point())):
				bot_positions.append(a.global_position)
	elif squad_world != null:
		for ally in actors:
			if ally != player and not ally.eliminated:
				bot_positions.append(ally.global_position)
	var objective = ("One active trial / %s\nF1 opens the manual. ESC lets you retry or choose another." if director.is_practice() else "Three active trials / %s\nUse TAB to read the chamber.") % {"first":"FIRST OBSERVANCE","second":"SECOND OBSERVANCE","mix":"SEEDED MIX","third":"THIRD OBSERVANCE","practice":"TRIAL WORKSHOP"}.get(contract,"THE OBSERVANCE")
	if player.carrying >= 0:
		objective = "CARRYING A WHISPER\nCrouch to keep it quiet. Deliver northwest."
	var carried_relic: int = director.trial_set.carried_relic(player.get_instance_id())
	if carried_relic >= 0:
		objective = "CARRYING %s\nFind its numbered cradle. G returns it safely." % EyesTrialApparatus.RELIC_NAMES[carried_relic]
	elif director.trial_set.ember_owner == player.get_instance_id():
		objective = "CARRYING THE SHARED EMBER\nFollow the engraved vessel order in the northeast."
	var cell: int = director.trial_set.third.carried_cell(player.get_instance_id())
	if cell >= 0:
		objective = "CELL %d / LANTERN %d%%\nHold E at refuge %d. Lit refuges recharge; G returns cargo." % [cell+1,ceili(director.trial_set.third.charge_for(player.get_instance_id())),cell+1]
	var score_view := false
	if not eye_mode:
		var reading: Dictionary = direct.replica.last.get("devices",{}) if direct.replica!=null else trial_world.readout(player)
		if reading.has("board"):
			objective = reading.board
			score_view = reading.score
	if not eye_mode and hud_actor.archetype == "Tinker" and player.ability_left > 0 and director.trial_for_slot("relay") == "clock" and not director.seals.relay:
		objective += "\nOVERCLOCK / " + trial_world.clock_hint()
	if director.phase == "escape":
		objective = "THE UNSEEN DOOR IS OPEN\nTAB shows the route north. Hold E at the door."
	# The map uses the same walkable grid as the allies. Replan only on a
	# change of cell and only for a survivor looking at the escape map.
	if hall != null and hall.passage != null and not eye_mode and ui.minimap.visible and not punishment and (inspection.travelling or director.phase == "escape"):
		var goal: Vector3 = hall.passage.station.global_position if inspection.travelling else inspection.exit_point
		var route_origin := _nearest_cell(hud_actor.global_position)
		var route_target := _nearest_cell(goal)
		var origin := Vector2(hall.position.x,hall.position.z)
		if ui.map_route.is_empty() or ui.map_route[0] != Vector2(route_origin)-origin or ui.map_route[-1] != Vector2(route_target)-origin:
			ui.map_route = navigation.get_point_path(route_origin,route_target)
			for i in ui.map_route.size():
				ui.map_route[i] -= origin
	elif inspection == null and not eye_mode and director.phase == "escape" and ui.minimap.visible and not punishment:
		var origin_cell := _nearest_cell(hud_actor.global_position)
		if ui.map_route.is_empty() or ui.map_route[0] != Vector2(origin_cell):
			ui.map_route = navigation.get_point_path(origin_cell,_nearest_cell(EyesArena.EXIT_POSITION))
	elif not ui.map_route.is_empty():
		ui.map_route = PackedVector2Array()
	if eye_mode:
		objective = "%d SURVIVORS REMAIN\nVisible survivors appear on your map." % director.alive_count
	if squad_world != null and player.eliminated:
		objective = "SPECTATING %s\nYour allies can still win for the entire team." % hud_actor.display_name
	var ability = ""
	var eye_commands := {}
	if eye_mode:
		ability = "IN SIGHT  /  %d OF %d SURVIVORS" % [bot_positions.size(),director.alive_count]
	else:
		ability = "Q  %s  /  %s" % [{"Veil":"QUIET STEP","Tinker":"OVERCLOCK","Runner":"SECOND WIND","Keeper":"MEND"}[hud_actor.archetype],"READY" if player.ability_cooldown <= 0 else "%ds" % ceili(player.ability_cooldown)]
	var hint = active_hint
	if squad_world != null and player.downed:
		var row = squad_world.state.member(player.get_instance_id())
		hint = "DOWNED / %.0fs remaining / Rescue %.1f of 6s" % [float(row.bleed_left),float(row.revive_progress)]
		ability = "WAIT FOR AN ALLY / 1 RESCUE ONLY"
		if player.can_crawl:
			ability = "STAY STILL / BEING RESCUED" if player.under_care else "CRAWL / STOP FOR RESCUE"
			if not player.can_stand(player.global_position):
				ability = "CRAWL OUT / NEED HEADROOM"
	elif squad_world != null and player.eliminated:
		ability = "WATCHING AN ALLY / 1–4 or wheel"
	if eye_mode and direct.replica!=null:
		eye_commands = direct.replica.last.eye.commands
		hint = direct.replica.command_hint()
	elif eye_mode:
		var target = _aimed_actor()
		var trap = _aimed_trap()
		var floor_hit := _aimed_floor()
		eye_commands = {
			"phase":director.phase, "cooldowns":director.cooldowns, "species":Hunter.KINDS[summon_kind],
			"recovery":maxf(socket_warning_left,director.command_left),
			"witness":powers.preview("witness",floor_hit.position) if powers!=null and not floor_hit.is_empty() else "floor",
			"blackout":powers.preview("blackout",floor_hit.position) if powers!=null and not floor_hit.is_empty() else "floor",
			"kind":hazards.types[trap] if trap>=0 else "",
			"rewind":director.can_rewind(),
			"trap":("safe" if hazards.isolated(trap) else traps[trap].state) if trap >= 0 else "none", "mark":target != null,
			"summon":_summon_status(floor_hit.position,true) if not floor_hit.is_empty() else "floor",
		}
		hint = "Look for movement. Switch sockets with 1–4."
		if target != null:
			hint = "[ RMB ]  Mark %s" % target.display_name
		elif trap >= 0:
			hint = "[ LMB ]  Trigger floor trap" if eye_commands.trap == "idle" else "Floor trap  /  %s" % str(eye_commands.trap).to_upper()
			if lesson==null:
				hint = "%s   /   %s\nG   Change mechanism    ·    LMB   Trigger" % [Hazards.NAMES[eye_commands.kind].to_upper(),eye_commands.trap.to_upper()]
				if eye_commands.kind=="rewind" and not eye_commands.rewind:
					hint = "REWIND    /    No vulnerable work\nG   Change mechanism"
				if eye_commands.trap=="safe":
					hint = "CLOCK SEALED   /   Plate isolated"
		if socket_warning_left>0.0:
			hint = "Lids closed   /   %.1f s to regain sight" % (ceilf(socket_warning_left*10.0)/10.0)
		if director.phase == "preparation":
			hint = "PREPARATION  /  Survivors have %d seconds of grace." % ceili(director.grace_left)
	var gaze_text = "UNSEEN"
	if eye_mode:
		gaze_text = ("RAGE  +1/s    TERROR %d%%" if director.rage else "TERROR  /  %d%%") % int(director.terror)
	elif punishment:
		gaze_text = recovery_room.NAMES[recovery_room.kind] if recovery_room!=null else "SECOND SIGHT"
	elif hud_actor.downed:
		gaze_text = "DOWNED  /  WAIT FOR HELP"
	elif not director.is_practice() and director.phase != "preparation" and hud_actor.respawn_shield > 0:
		gaze_text = "PROTECTED  /  %d s" % ceili(hud_actor.respawn_shield)
	elif socket_warning_left > 0:
		gaze_text = "EYE REOPENING  /  %.1f s" % (ceilf(socket_warning_left*10.0)/10.0)
	elif hud_actor.gaze > 0 or player_seen:
		var exposed := player_seen if hud_actor == player else eye_sees(hud_actor.target_point())
		gaze_text = ("BREAK THE GAZE  /  %d%%" if exposed else "IN COVER  /  %d%%") % int(hud_actor.gaze)
	var facing := eye_camera.rotation_degrees.y if eye_mode else hud_actor.rotation_degrees.y
	var angle := fposmod(facing+45,360)
	var direction = ["NORTH  /  THE UNSEEN DOOR","WEST  /  "+str(EyesTrialApparatus.TRIAL_NAMES.get(director.trial_for_slot("silent"),"INACTIVE BAY")),"SOUTH  /  "+str(EyesTrialApparatus.TRIAL_NAMES.get(director.trial_for_slot("relay"),"INACTIVE BAY")),"EAST  /  "+str(EyesTrialApparatus.TRIAL_NAMES.get(director.trial_for_slot("echoes"),"INACTIVE BAY"))][int(angle/90)%4]
	if hall != null:
		direction = ["NORTH","WEST","SOUTH","EAST"][int(angle/90)%4] + "  /  " + str(TrialSet.Realm.NAMES.get(contract,"Inspection Hall")).to_upper()
		if hall.passage != null and inspection.travelling:
			phase_text = "RETURN PASSAGE  /  "+inspection.hall.passage.wing.to_upper()
		if inspection != null:
			for i in bot_positions.size():
				bot_positions[i] = hall.to_local(bot_positions[i])
			if not eye_mode and not punishment and not player.downed and not player.eliminated:
				hint = inspection.prompt()
				objective = inspection.objective()
		else:
			hint = hall.prompt()
			objective = director.annex.hint()
	var aside := ""
	var record_view := {}
	if hall!=null and hall.passage!=null and not eye_mode and not punishment and not player.downed and not player.eliminated:
		var room = hall.passage.room_at(player)
		if room!=null:
			if ui.minimap.visible:
				record_view = room.map_view(player)
			objective = room.objective()
			direction = "OPTIONAL RECORD    /    "+room.plan.title.to_upper()
			if room.reading>0.0:
				aside = room.plan.text()
			if room.held>=0:
				ability = "CARRYING SUPPORT 0%d   /   G   DROP"%(room.held+1)
	if punishment and recovery_room!=null:
		direction = ""
		phase_text = "ONE REPRIEVE    /    MATCH TIME CONTINUES"
		ability = "50 HP ON RETURN"
		objective = recovery_room.INSTRUCTIONS[recovery_room.kind]
	if lesson != null:
		objective = "EXERCISE %02d    /    NO SCORE\n%s" % [lesson.lesson,lesson.Registry.LESSONS[lesson.lesson-1][0]]
		hint = lesson.prompt()
		phase_text = "TRAINING    /    "+("TEST THE PLATE" if lesson.lesson==4 else "TEST THE MARK")
		eye_commands.lesson = lesson.lesson
	if director.mourning>0.:
		direction = "EYE REGEN   -50%%    /    %.1fs"%snappedf(ceilf(director.mourning*10.)/10.,.1)
	var anomaly := powers.view(hud_actor,eye_mode) if powers!=null else {}
	if not anomaly.is_empty() and not eye_mode and not punishment:
		hazards.feedback(hud_actor,anomaly)
	var meter := []
	if not eye_mode and not punishment and not player.eliminated and not director.seals.silent:
		meter = direct.replica.last.own.meter if direct.replica!=null else whispers.clock.view(player.carrying)
	var lantern := {}
	var relays := []
	if not eye_mode and not punishment and not player.eliminated and director.trial_for_slot("silent")=="light":
		lantern = trial_world.third.meter(player)
		if ui.minimap.visible:
			var third: ThirdTrials = director.trial_set.third
			for i in 3:
				relays.append([third.cell_available(i),third.light_lit[i],cell==i])
	var loose := []
	if ui.minimap.visible and not eye_mode and hall==null and not punishment and not director.seals.silent and director.trial_for_slot("silent")=="silent":
		for i in 3:
			if motes_state[i]==whispers.AVAILABLE:
				loose.append([i,_mote_position(i),arena.mote_heights[i]<0.4])
	var attack: Dictionary = direct.replica.hunter_alert() if direct.replica!=null else _hunter_alert(hud_actor)
	# Rescue is first, a reachable pin is next, then the local device.
	# Suppress the stale E instruction until the cut has actually succeeded.
	if not eye_mode and not player.eliminated and not echo_open and attack.get("cut",false):
		hint = "[ E ]  Cut the filament first"
	ui.update_hud({
		"loose":loose,"lantern":lantern,"refuges":relays,
		"meter":meter,"cargo":player.carrying,"banked":director.motes_delivered,
		"recovery":punishment, "stamps":punishment_hits,
		"anomaly":anomaly,
		"caption":soundscape.captions.read(get_viewport().get_camera_3d()),
		"kit":direct.replica.kit_text() if direct.replica!=null else kit.hud() if kit!=null else "",
		"training":lesson!=null,"guidance":aside if not aside.is_empty() else (guidance.text() if guidance != null else ""),
		"record_view":record_view,"map_width":hall.passage.width if hall != null and hall.passage != null else 11,
		"hunter_alert":attack,
		"worn":hud_actor.worn_face if not eye_mode and not punishment and hud_actor!=null else -1,
		"annex":hall != null, "stations":hall.map_points() if hall!=null and ui.minimap.visible else (hall.points if hall!=null else []),
		"cover":hall.cover if hall != null else [], "plates":InspectionMatch.PLATES if inspection != null else [],
		"hazards":traps if inspection != null else [],
		"time":display_time, "phase":phase_text, "eye_commands":eye_commands, "trap_alert":direct.replica.trap_alert() if direct.replica!=null else _trap_alert(hud_actor),
		"health_text":"ENERGY  %d / 100" % int(director.energy) if eye_mode else "%s  /  VITALITY  %d" % [hud_actor.archetype.to_upper(),int(hud_actor.health)],
		"health":director.energy if eye_mode else hud_actor.health,
		"winded":not eye_mode and not hud_actor.downed and hud_actor.winded,
		"reserve":hud_actor.stamina,"capacity":hud_actor.params.stamina,
		"stamina":100 if eye_mode else hud_actor.stamina/hud_actor.params.stamina*100,
		"gaze":director.terror if eye_mode else hud_actor.gaze, "gaze_text":gaze_text,
		"ability":ability, "objective":objective, "score":score_view, "hint":hint, "socket":director.eye_socket, "compass":direction,
		"socket_warning":socket_warning_left,"charged":iris_heavy and elapsed-iris_at<EyesArena.Ocular.CHARGE,
		"seals":director.seals, "progress":{"silent":director.progress_for_slot("silent"),"echoes":director.progress_for_slot("echoes"),"relay":director.progress_for_slot("relay")},
		"position":hall.to_local(socket_points[director.eye_socket] if eye_mode else hud_actor.global_position) if hall != null else hud_actor.global_position,"bots":bot_positions,
	})
	ui.work_dial.step(self)
	# Keep the left lever visible while turning. A live cargo meter still
	# takes priority over the auxiliary sign.
	ui.objective_detail_panel.visible = ui.whisper_meter.visible or not ui.work_dial.visible or ui.work_dial.title!="WHEEL"
	ui.cards.step(self)
	var mark_left := float(marked_until.get(hud_actor.get_instance_id(),0.0)) - elapsed
	ui.flash_label.text = "DOWNED" if player.downed else ("MARKED  /  %d s" % ceili(mark_left) if mark_left > 0 and not eye_mode else "")
	if director.is_practice():
		ui.update_practice(EyesPracticeGuide.snapshot(self,practice_journal))

func _apply_settings(values: Dictionary, save: bool = true) -> void:
	picture.apply(self,values)
	if gloves!=null:
		gloves.detail(values.quality)
	soundscape.captions.enabled = values.captions
	if not values.captions:
		soundscape.captions.clear()
	soundscape.configure_mix(values.mix,values.effects,values.ambience)
	soundscape.set_enabled(values.audio and not mute_requested)
	arena.reduced_motion = values.reduced_motion
	if arena.reduced_motion:
		arena.clear_bursts()
		arena.set_socket(director.eye_socket if mode != "menu" and director != null else 0)
	player.mouse_sensitivity = 0.0022*values.sensitivity
	player.invert_y = values.invert_y
	player.motion_reduced = values.reduced_motion
	for entry in bots:
		entry.actor.motion_reduced = values.reduced_motion
	player.camera.fov = values.fov
	spectator_camera.fov = values.fov
	if save and not profiling:
		var config = ConfigFile.new()
		for key in values:
			config.set_value("accessibility",key,values[key])
		if config.save(settings_path) != OK:
			ui.toast("Could not save settings. Changes apply for this session.",4.0)

func _load_settings() -> void:
	var config = ConfigFile.new()
	if config.load(settings_path) == OK:
		for key in ui.settings:
			var value = config.get_value("accessibility",key,ui.settings[key])
			if typeof(value) == typeof(ui.settings[key]) and (typeof(value) != TYPE_FLOAT or is_finite(value)):
				ui.settings[key] = value
		ui.settings.sensitivity = clampf(ui.settings.sensitivity,0.3,2.5)
		ui.settings.fov = clampf(ui.settings.fov,65,100)
		for key in ["effects","ambience"]:
			ui.settings[key] = clampf(ui.settings[key],0,100)
		ui.settings.scale_3d = clampf(ui.settings.scale_3d,60,100)
		ui.settings.quality = clampi(ui.settings.quality,0,EyesInterface.SCALE_DEFAULTS.size()-1)
		ui.settings.cap = clampi(ui.settings.cap,0,EyesInterface.CAPS.size()-1)
		ui.settings.mix = clampi(ui.settings.mix,0,EyesSoundscape.NIGHT)
	ui.sync_settings_controls()
	_apply_settings(ui.settings,false)
