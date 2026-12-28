class_name TrialDirector
extends RefCounted
## Rendering-independent match authority for THE EYES: The First Observance.
## Call step() once per simulation tick. World actors report verified interactions.
## This class does not perform physics, line-of-sight traces, damage, or networking.

signal event_raised(kind: String, payload: Dictionary)

const Lobby = preload("res://scripts/observance_rules.gd")
const TrialSetRules = preload("res://scripts/trial_set.gd")
const PracticeRules = preload("res://scripts/practice_state.gd")
const EXIT_HOLD := 1.5
const PREPARATION_SECONDS: float = 8.0
const MAX_ENERGY: float = 100.0
const COMMAND_RECOVERY := 0.65
const OPENING := 0.85
const HEAVY_COMMAND := 25.0
const RAGE_REFILL := 20.0
const RAGE_REGEN := 1.0
const ENERGY_PER_SECOND: float = 4.0
const RELAY_SECONDS: float = 12.0
const RELAY_DECAY_PER_SECOND: float = 1.0 / 24.0
const EPSILON: float = 0.000001
const POWER_SPECS: Dictionary = {
	"trap": {"cost": 25.0, "cooldown": 4.0, "requires_los": true},
	"mark": {"cost": 20.0, "cooldown": 6.0, "requires_los": true},
	"summon": {"cost": 45.0, "cooldown": 16.0, "requires_los": true},
	"blink": {"cost": 8.0, "cooldown": 2.0, "requires_los": false},
	"witness": {"cost": 18.0, "cooldown": 17.0, "requires_los": true},
	"blackout": {"cost": 30.0, "cooldown": 24.0, "requires_los": true},
}
const DIFFICULTY_SPECS: Dictionary = {
	"story": {"hunt": 600.0, "escape": 90.0},
	"standard": {"hunt": 480.0, "escape": 65.0},
	"ruthless": {"hunt": 360.0, "escape": 50.0},
}

var pressure_tier := 0
var training := false
var extended := false
var phase: String = "preparation"
var mode: String = "survivor"
var difficulty: String = "standard"
var winner: String = ""
var outcome_reason := ""
var time_left: float = 480.0
var grace_left: float = PREPARATION_SECONDS
var escape_left: float = 65.0
var mourning := 0.
var energy: float = MAX_ENERGY
var terror: float = 0.0
var opening_left := 0.0
var command_left := 0.0
var rage := false
var _attention := {}
var seals: Dictionary = {"silent": false, "echoes": false, "relay": false}
var cooldowns: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var echo_sequence: Array[int] = []
var echo_index: int = 0
var echo_errors: int = 0
var motes_delivered: int = 0
const REWIND_SECONDS := 2.8
const BRACE_SECONDS := 8.
const CLUTCH := 0
const SHADE := 1
const RUN := Vector2(6.0,7.5)
const RETURN := Vector2(18.,22.)
var levers := Vector2.ZERO
var brace_left := 0.0
var relay_progress: float = 0.0
var eye_socket: int = 0
var alive_count: int = 1
var escaped_count: int = 0
var trial_set: TrialSetRules = TrialSetRules.new()
var practice: PracticeRules = PracticeRules.new()
var annex: TrialSetRules.Annex
var inspection_slot := ""
var inspection_seed := 1

var _relay_checkpoint: float = 0.0
var _escape_duration: float = 65.0


func configure(p_mode: String, p_difficulty: String, p_seed: int, survivor_count: int = 1, p_contract: String = "first") -> void:
	_configure(p_mode, p_difficulty, p_seed, survivor_count, p_contract)


func configure_lobby(rules: Dictionary) -> bool:
	if not Lobby.problem(rules).is_empty():
		return false
	var role := "eye" if rules.eye == "human" else "survivor"
	_configure(role,rules.difficulty,Lobby.match_seed(rules),rules.count,rules.contract,"",rules)
	return true


func configure_practice(trial_id: String, p_seed: int) -> bool:
	if TrialSetRules.slot_for_trial(trial_id).is_empty() or not TrialSetRules.valid_practice_seed(p_seed):
		return false
	_configure("survivor", "standard", p_seed, 1, "practice", trial_id)
	return true


func is_practice() -> bool:
	# Keep the session identity after completion so results cannot enter match flow.
	return not practice.trial_id.is_empty()


func is_live() -> bool:
	return phase == "hunt" or phase == "escape" or phase == "practice"


func _configure(p_mode: String, p_difficulty: String, p_seed: int, survivor_count: int, p_contract: String, practice_trial: String = "", lobby: Dictionary = {}) -> void:
	mode = p_mode.to_lower() if p_mode.to_lower() in ["survivor", "eye"] else "survivor"
	difficulty = p_difficulty.to_lower()
	if not DIFFICULTY_SPECS.has(difficulty):
		difficulty = "standard"
	var settings: Dictionary = DIFFICULTY_SPECS[difficulty]
	pressure_tier = Lobby.tier(lobby)
	training = lobby.get("kind") == "training"
	extended = not training and not lobby.is_empty()
	phase = "preparation"
	winner = ""
	outcome_reason = ""
	time_left = float(lobby.get("hunt",settings["hunt"]))
	grace_left = PREPARATION_SECONDS if lobby.is_empty() else (2.0 if lobby.kind == "training" else Lobby.PREP)
	_escape_duration = float(settings["escape"]) if lobby.is_empty() else Lobby.ESCAPE
	escape_left = _escape_duration
	energy = MAX_ENERGY
	mourning = 0.
	terror = 0.0
	seals = {"silent": false, "echoes": false, "relay": false}
	command_left = 0.0
	opening_left = 0.0
	rage = false
	_attention.clear()
	cooldowns = {}
	for power: String in POWER_SPECS:
		cooldowns[power] = 0.0
	echo_index = 0
	echo_errors = 0
	motes_delivered = 0
	levers = Vector2.ZERO
	brace_left = 0.0
	relay_progress = 0.0
	_relay_checkpoint = 0.0
	eye_socket = 0
	alive_count = maxi(1, survivor_count)
	escaped_count = 0
	# An old world may retain its authority briefly while returning to the menu.
	# Deactivate and disconnect it before installing the new match's authority.
	trial_set.set_live(false)
	if trial_set.event_raised.is_connected(_on_trial_event):
		trial_set.event_raised.disconnect(_on_trial_event)
	if trial_set.trial_completed.is_connected(_on_trial_completed):
		trial_set.trial_completed.disconnect(_on_trial_completed)
	trial_set = TrialSetRules.new()
	practice = PracticeRules.new()
	annex = null
	inspection_slot = ""
	if practice_trial.is_empty():
		trial_set.configure(p_seed,p_contract,lobby.get("trials",[]))
		if trial_set.contract == "inspection" or TrialSetRules.Realm.NAMES.has(trial_set.contract):
			inspection_seed = posmod(p_seed-1, TrialSetRules.PRACTICE_MAX_SEED) + 1
			_begin_inspection("silent")
	else:
		practice.configure(practice_trial, p_seed)
		trial_set.configure_practice(practice_trial, p_seed)
		if practice.slot_id == "annex":
			annex = TrialSetRules.Annex.new()
			annex.configure(practice_trial,p_seed)
		phase = "practice"
		grace_left = 0.0
		time_left = 0.0
		escape_left = 0.0
		trial_set.set_live(true)
	trial_set.event_raised.connect(_on_trial_event)
	trial_set.trial_completed.connect(_on_trial_completed)
	rng.seed = p_seed
	# A seeded permutation makes every symbol meaningful and avoids ambiguous runs.
	echo_sequence.assign([0, 1, 2, 3])
	for index: int in range(echo_sequence.size() - 1, 0, -1):
		var other: int = rng.randi_range(0, index)
		var temporary: int = echo_sequence[index]
		echo_sequence[index] = echo_sequence[other]
		echo_sequence[other] = temporary
	event_raised.emit("phase", {"phase": phase, "previous": ""})


func step(delta: float) -> void:
	if not _valid_delta(delta) or phase == "ended":
		return
	if phase == "practice":
		_relay_timers(delta)
		practice.step(delta)
		trial_set.step(delta)
		return
	var remaining_delta: float = delta
	if phase == "preparation":
		var preparation_step: float = minf(remaining_delta, grace_left)
		grace_left = maxf(0.0, grace_left - preparation_step)
		remaining_delta -= preparation_step
		if grace_left > 0.0:
			return
		_change_phase("hunt")
	if not _is_live() or remaining_delta <= 0.0:
		return
	# Do not regenerate resources beyond the instant at which a match terminates.
	var budget: float = time_left if phase == "hunt" else escape_left
	var live_delta: float = minf(remaining_delta, maxf(0.0, budget))
	var regen := ENERGY_PER_SECOND + pressure_tier*0.25 + (RAGE_REGEN if rage else 0.0)
	var weakened := minf(mourning,live_delta)
	mourning -= weakened
	energy = clampf(energy + regen*(live_delta-TrialSetRules.Vigil.SLOW*weakened),0.0,MAX_ENERGY)
	command_left = maxf(command_left-live_delta,0.0)
	opening_left = maxf(opening_left-live_delta,0.0)
	if opening_left<EPSILON:
		opening_left = 0.0
	if not extended:
		terror = clampf(terror + 0.7*live_delta,0.0,100.0)
	for id in _attention:
		_attention[id] = maxf(0.0,float(_attention[id])-live_delta)
	for power: String in cooldowns:
		cooldowns[power] = maxf(0.0, float(cooldowns[power]) - live_delta)
	if training:
		return
	_relay_timers(live_delta)
	trial_set.step(live_delta)
	if phase == "hunt":
		time_left = maxf(0.0, time_left - live_delta)
		if time_left <= 0.0:
			_finish("eye", "hunt_timeout")
	elif phase == "escape":
		escape_left = maxf(0.0, escape_left - live_delta)
		if escape_left <= 0.0:
			_finish("eye", "escape_timeout")


func notice(actor_id: int, delta: float, contested: bool) -> void:
	# Observing an entrance repeatedly earns nothing. A contact starts a
	# 14-second refractory interval which only expires out of sight.
	if not extended or not _is_live() or delta<=0 or not is_finite(delta):
		return
	if float(_attention.get(actor_id,0.0))<=EPSILON:
		terror = minf(100.0,terror+4.0)
	_attention[actor_id] = 14.0
	if contested:
		terror = minf(100.0,terror+minf(delta,0.25)*1.6)


func can_use(power: String, has_line_of_sight: bool = true) -> bool:
	if is_practice() or not _is_live() or not POWER_SPECS.has(power) or command_left>EPSILON or opening_left>0.0:
		return false
	if training and power in ["witness","blackout","summon"]:
		return false
	var spec: Dictionary = POWER_SPECS[power]
	if bool(spec["requires_los"]) and not has_line_of_sight:
		return false
	return float(cooldowns[power]) <= EPSILON and energy + EPSILON >= float(spec["cost"])


func try_use(power: String, has_line_of_sight: bool = true) -> bool:
	if not can_use(power, has_line_of_sight):
		return false
	var spec: Dictionary = POWER_SPECS[power]
	var cost: float = float(spec["cost"])
	energy = maxf(0.0, energy - cost)
	cooldowns[power] = float(spec["cooldown"])
	if power=="blink":
		opening_left = OPENING
	if extended:
		command_left = COMMAND_RECOVERY
	event_raised.emit("power", {
		"power": power, "cost": cost, "cooldown": float(spec["cooldown"]), "energy": energy,
	})
	return true


func switch_socket(index: int) -> bool:
	if index < 0 or index > 3 or index == eye_socket:
		return false
	if not try_use("blink", false):
		return false
	eye_socket = index
	return true


func deliver_mote() -> bool:
	if not _is_live() or trial_for_slot("silent") != "silent" or bool(seals["silent"]) or motes_delivered >= 3:
		return false
	motes_delivered += 1
	event_raised.emit("delivery", {"delivered": motes_delivered, "required": 3})
	if motes_delivered == 3:
		_complete_seal("silent")
	return true


func input_echo(symbol: int) -> bool:
	if not _is_live() or trial_for_slot("echoes") != "echoes" or bool(seals["echoes"]) or symbol < 0 or symbol > 3:
		return false
	if echo_sequence.is_empty():
		return false
	if symbol != echo_sequence[echo_index]:
		echo_index = 0
		echo_errors += 1
		event_raised.emit("echo_error", {"errors": echo_errors, "progress": 0})
		return false
	echo_index += 1
	event_raised.emit("echo_correct", {"progress": echo_index, "required": echo_sequence.size()})
	if echo_index == echo_sequence.size():
		_complete_seal("echoes")
	return true


func _relay_timers(delta: float) -> void:
	brace_left = maxf(0.,brace_left-delta)
	if levers!=Vector2.ZERO:
		levers = (levers-Vector2.ONE*delta).max(Vector2.ZERO)


func lever_time(index: int) -> float:
	if index not in [CLUTCH,SHADE]:
		return 0.
	return maxf(0.,levers[index]-(RETURN[index]-RUN[index]))


func pull(index: int) -> bool:
	if not is_live() or phase=="escape" or training or trial_for_slot("relay")!="relay" or seals.relay:
		return false
	if index not in [CLUTCH,SHADE] or levers[index]>EPSILON or (index==CLUTCH and brace_left>0.):
		return false
	levers[index] = RETURN[index]
	event_raised.emit("lever",{"index":index,"seconds":RUN[index]})
	return true


func retained() -> bool:
	return brace_left>0. or lever_time(CLUTCH)>0.


func fit_brace() -> bool:
	if phase!="hunt" or training or trial_for_slot("relay")!="relay" or seals.relay or retained() or relay_progress<=_relay_checkpoint+EPSILON:
		return false
	brace_left = BRACE_SECONDS
	return true


func can_rewind() -> bool:
	return phase=="hunt" and not training and trial_for_slot("relay")=="relay" and not seals.relay and not retained() and relay_progress>_relay_checkpoint+EPSILON


func rewind_relay() -> float:
	if not can_rewind():
		return 0.0
	var prior := relay_progress
	relay_progress = maxf(_relay_checkpoint,prior-REWIND_SECONDS/RELAY_SECONDS)
	var lost := (prior-relay_progress)*RELAY_SECONDS
	event_raised.emit("rewind",{"seconds":lost,"progress":relay_progress})
	return lost


func charge_relay(delta: float, actively_holding: bool) -> void:
	if not _is_live() or trial_for_slot("relay") != "relay" or not _valid_delta(delta) or bool(seals["relay"]):
		return
	if actively_holding:
		var previous_checkpoint := _relay_checkpoint
		relay_progress = minf(1.0, relay_progress + delta / RELAY_SECONDS)
		if relay_progress + EPSILON >= 2.0 / 3.0:
			_relay_checkpoint = 2.0 / 3.0
		elif relay_progress + EPSILON >= 1.0 / 3.0:
			_relay_checkpoint = 1.0 / 3.0
		# Snap roundoff at checkpoints so repeated short ticks cannot undershoot.
		relay_progress = maxf(relay_progress, _relay_checkpoint)
		if _relay_checkpoint > previous_checkpoint:
			event_raised.emit("relay_checkpoint", {"progress": _relay_checkpoint})
		if relay_progress + EPSILON >= 1.0:
			relay_progress = 1.0
			levers = Vector2.ZERO
			brace_left = 0.0
			_complete_seal("relay")
	elif not retained():
		relay_progress = maxf(_relay_checkpoint, relay_progress - delta * RELAY_DECAY_PER_SECOND)


func finish_lesson() -> void:
	if training and phase=="hunt":
		trial_set.set_live(false)
		phase = "ended"


func register_elimination() -> void:
	if training or is_practice() or not _is_live() or alive_count <= 0:
		return
	alive_count -= 1
	if alive_count == 0:
		_finish("eye", "all_eliminated")


func register_escape() -> void:
	if training or phase != "escape" or alive_count <= 0:
		return
	escaped_count += 1
	alive_count -= 1
	_finish("survivors", "first_escape")


func _complete_seal(seal_id: String) -> void:
	if not seals.has(seal_id) or bool(seals[seal_id]) or trial_for_slot(seal_id).is_empty():
		return
	if is_practice() and (phase != "practice" or seal_id != practice.slot_id):
		return
	seals[seal_id] = true
	trial_set.mark_slot_complete(seal_id)
	if not is_practice() and not training and trial_for_slot(seal_id)=="ritual":
		mourning = TrialSetRules.Vigil.MOURNING
		event_raised.emit("ritual_mourning",{"seconds":mourning,"slow":TrialSetRules.Vigil.SLOW})
	event_raised.emit("seal", {"seal": seal_id, "completed": seals.values().count(true), "required": 1 if is_practice() else 3})
	if is_practice():
		_finish_drill(trial_for_slot(seal_id))
		return
	if bool(seals["silent"]) and bool(seals["echoes"]) and bool(seals["relay"]):
		escape_left = _escape_duration
		_change_phase("escape")


func _begin_inspection(slot: String) -> void:
	inspection_slot = slot
	annex = TrialSetRules.Annex.new()
	annex.configure(trial_for_slot(slot),inspection_seed)


func settle_annex() -> void:
	if annex == null or not annex.completed:
		return
	if phase == "practice":
		_finish_drill(annex.trial_id)
	elif phase == "hunt" and not inspection_slot.is_empty() and trial_for_slot(inspection_slot) == annex.trial_id:
		var cleared := inspection_slot
		inspection_slot = ""
		_complete_seal(cleared)
		if phase == "hunt":
			_begin_inspection("echoes" if cleared == "silent" else "relay")


func _finish_drill(id: String) -> void:
	var completion := practice.complete(id)
	if not completion.is_empty():
		_change_phase("ended")
		event_raised.emit("practice_completed", completion)


func _change_phase(next_phase: String) -> void:
	if phase == next_phase:
		return
	var previous: String = phase
	phase = next_phase
	if phase=="escape" and not rage and extended:
		rage = true
		energy = minf(MAX_ENERGY,energy+RAGE_REFILL)
	trial_set.set_live(_is_live())
	event_raised.emit("phase", {"phase": phase, "previous": previous})


func trial_for_slot(slot: String) -> String:
	return trial_set.trial_for_slot(slot)


func progress_for_slot(slot: String) -> float:
	if (slot == "annex" or (not inspection_slot.is_empty() and slot == inspection_slot)) and annex != null:
		return annex.progress()
	if not seals.has(slot):
		return 0.0
	if bool(seals[slot]):
		return 1.0
	match trial_for_slot(slot):
		"silent":
			return float(motes_delivered) / 3.0
		"echoes":
			return float(echo_index) / 4.0
		"relay":
			return relay_progress
	return trial_set.progress_for_slot(slot)


func _on_trial_event(kind: String, payload: Dictionary) -> void:
	event_raised.emit(kind, payload)


func _on_trial_completed(slot: String, trial_id: String) -> void:
	if _is_live() and seals.has(slot) and trial_for_slot(slot) == trial_id and bool(trial_set.completed[slot]):
		_complete_seal(slot)


func _finish(result: String, reason: String) -> void:
	if phase == "ended" or is_practice() or training:
		return
	winner = result
	outcome_reason = reason
	_change_phase("ended")
	event_raised.emit("result", {"winner": winner, "reason": reason, "escaped": escaped_count, "alive": alive_count})


func _is_live() -> bool:
	return is_live()


func _valid_delta(delta: float) -> bool:
	return is_finite(delta) and delta > 0.0
