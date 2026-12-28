class_name PracticeRecords
extends "res://scripts/record_store.gd"
## Small local notebook, independent of last_observance.json and match results.
## One in-memory attempt; only fixed per-trial / per-archetype totals persist.

const PracticeRules = preload("res://scripts/practice_state.gd")
const TrialSetRules = preload("res://scripts/trial_set.gd")
const DEFAULT_PATH: String = "user://practice_records.json"
const ARCHETYPES: Array[String] = ["Veil", "Tinker", "Runner", "Keeper"]
const MAX_COUNTER: int = 1000000
const MAX_SECONDS: float = PracticeRules.MAX_SECONDS
var _attempt: Dictionary = {}


func _init(path: String = DEFAULT_PATH) -> void:
	_path = path
	_records = _empty_records()


func load_records() -> bool:
	_attempt.clear()
	return super.load_records()


func _new_document() -> Dictionary:
	return _empty_records()


func _normalize(document: Dictionary) -> Dictionary:
	return _sanitize(document)


func begin_attempt(trial_id: String, archetype: String, seed: int) -> bool:
	# Loading first also protects an existing future-version file if a caller
	# forgets the explicit load on startup. Practice can still continue in memory.
	if not _loaded:
		load_records()
	if not PracticeRules.TRIAL_IDS.has(trial_id) or not ARCHETYPES.has(archetype) or not TrialSetRules.valid_practice_seed(seed):
		last_error = "The practice attempt has an unknown trial, survivor or seed."
		return false
	if not _attempt.is_empty():
		last_error = "Finish or abandon the current practice attempt before starting another."
		return false
	var trial: Dictionary = _records.trials[trial_id]
	var record: Dictionary = trial.by_archetype[archetype]
	if int(record.attempts) >= MAX_COUNTER:
		last_error = "The practice notebook has reached its attempt limit for this survivor and trial."
		return false
	record.attempts = int(record.attempts) + 1
	record.last_seed = seed
	record.last_seconds = 0.0
	_recount(trial)
	_attempt = {"trial_id": trial_id, "archetype": archetype, "seed": seed}
	if not read_only:
		last_error = ""
	return true


func complete_attempt(seconds: float) -> bool:
	if _attempt.is_empty():
		last_error = "There is no active practice attempt to complete."
		return false
	if not is_finite(seconds) or seconds < 0.0 or seconds > MAX_SECONDS:
		last_error = "The practice duration is outside the notebook's supported range."
		return false
	var trial: Dictionary = _records.trials[str(_attempt.trial_id)]
	var record: Dictionary = trial.by_archetype[str(_attempt.archetype)]
	record.completions = mini(int(record.attempts), int(record.completions) + 1)
	record.last_seed = int(_attempt.seed)
	record.last_seconds = seconds
	if int(record.best_seed) == 0 or seconds < float(record.best_seconds):
		record.best_seconds = seconds
		record.best_seed = int(_attempt.seed)
	_recount(trial)
	_attempt.clear()
	if not read_only:
		last_error = ""
	return true


func abandon_attempt() -> void:
	# Beginning an attempt is counted, but an abandoned attempt is never completed.
	_attempt.clear()


static func _empty_record() -> Dictionary:
	return {"attempts": 0, "completions": 0, "last_seed": 0, "last_seconds": 0.0, "best_seconds": 0.0, "best_seed": 0}


static func _empty_records() -> Dictionary:
	var trials: Dictionary = {}
	for trial_id: String in PracticeRules.TRIAL_IDS:
		var roles: Dictionary = {}
		for archetype: String in ARCHETYPES:
			roles[archetype] = _empty_record()
		trials[trial_id] = {"attempts": 0, "completions": 0, "by_archetype": roles}
	return {"schema_version": SCHEMA_VERSION, "trials": trials}


static func _sanitize(document: Dictionary) -> Dictionary:
	var cleaned: Dictionary = _empty_records()
	var source: Variant = document.get("trials", {})
	if not source is Dictionary:
		return cleaned
	for trial_id: String in PracticeRules.TRIAL_IDS:
		var source_trial: Variant = source.get(trial_id, {})
		if not source_trial is Dictionary:
			continue
		var roles: Variant = source_trial.get("by_archetype", {})
		if not roles is Dictionary:
			continue
		var trial: Dictionary = cleaned.trials[trial_id]
		for archetype: String in ARCHETYPES:
			var source_record: Variant = roles.get(archetype, {})
			if not source_record is Dictionary:
				continue
			var record: Dictionary = trial.by_archetype[archetype]
			record.attempts = _counter(source_record.get("attempts", 0))
			record.completions = mini(int(record.attempts), _counter(source_record.get("completions", 0)))
			record.last_seed = _seed(source_record.get("last_seed", 0))
			var last_seconds: Variant = source_record.get("last_seconds", 0.0)
			if int(record.last_seed) > 0 and int(record.completions) > 0 and _duration(last_seconds):
				record.last_seconds = float(last_seconds)
			var best_seed: int = _seed(source_record.get("best_seed", 0))
			var best_seconds: Variant = source_record.get("best_seconds", null)
			if int(record.completions) > 0 and best_seed > 0 and _duration(best_seconds):
				record.best_seed = best_seed
				record.best_seconds = float(best_seconds)
		_recount(trial)
	return cleaned


static func _recount(trial: Dictionary) -> void:
	trial.attempts = 0
	trial.completions = 0
	for archetype: String in ARCHETYPES:
		trial.attempts += int(trial.by_archetype[archetype].attempts)
		trial.completions += int(trial.by_archetype[archetype].completions)


static func _counter(value: Variant) -> int:
	return int(clampf(float(value), 0.0, float(MAX_COUNTER))) if _number(value) else 0


static func _seed(value: Variant) -> int:
	if not _number(value) or float(value) != floorf(float(value)) or float(value) < 1.0 or float(value) > float(TrialSetRules.PRACTICE_MAX_SEED):
		return 0
	return int(value)


static func _duration(value: Variant) -> bool:
	return _number(value) and float(value) >= 0.0 and float(value) <= MAX_SECONDS
