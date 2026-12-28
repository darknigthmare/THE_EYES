extends "res://scripts/record_store.gd"
## Permanent progression is a local collection of accounts, never a source
## of player stats. Workshop, Eye lessons and competitive ledgers are separate.

const Rules = preload("res://scripts/observance_rules.gd")
const TRIALS = preload("res://scripts/practice_state.gd").TRIAL_IDS
const LIMIT := 1000000
const PATH := "user://chronicle.json"
const FINISHES := ["Patina","Ivory","Verdigris","Dusk"]
const COSTS := [0,60,180,360]


func _init(path := PATH) -> void:
	_path = path
	_records = _new_document()


func _new_document() -> Dictionary:
	return {"schema_version":SCHEMA_VERSION,"book":"chronicle","matches":0,"victories":0,
		"merit":0,"acts":0,"best_set":0,"lessons":0,"finish":0,"discoveries":0,
		"familiarity":[0,0,0,0,0,0,0,0],"mastery":{},"rescues":0,"deals":0}


func _accept_schema(document: Dictionary) -> bool:
	if not super._accept_schema(document):
		return false
	var fields := _new_document()
	if document.get("book") != "chronicle" or not document.has_all(fields.keys()) or document.size()!=fields.size():
		return _block_save("The chronicle has an unfamiliar format. It has been preserved.")
	for key in ["matches","victories","merit","acts","best_set","lessons","finish","discoveries","rescues","deals"]:
		if not _number(document[key]):
			return _block_save("An entry is unreadable. The chronicle has been preserved.")
	if not document.familiarity is Array or document.familiarity.size()!=8 or not document.mastery is Dictionary:
		return _block_save("The chronicle's index cannot be read. It has been preserved.")
	for value in document.familiarity:
		if not _number(value):
			return _block_save("A survivor entry is unreadable. The chronicle has been preserved.")
	for id in document.mastery:
		if id not in TRIALS or not _number(document.mastery[id]):
			return _block_save("Unknown trial record. The chronicle has been preserved.")
	return true


func _normalize(document: Dictionary) -> Dictionary:
	var clean := _new_document()
	for key in ["matches","victories","merit","acts","best_set","lessons","finish","discoveries","rescues","deals"]:
		clean[key] = int(clampf(document[key],0.,LIMIT))
	clean.acts = mini(4,clean.acts)
	clean.victories = mini(clean.matches,clean.victories)
	clean.lessons &= 15
	clean.discoveries &= 255
	if clean.finish >= FINISHES.size() or clean.merit < COSTS[clean.finish]:
		clean.finish = 0
	for i in 8:
		clean.familiarity[i] = int(clampf(document.familiarity[i],0.,LIMIT))
	for id in document.mastery:
		clean.mastery[id] = int(clampf(document.mastery[id],0.,LIMIT))
	return clean


func can_enter(data: Dictionary) -> bool:
	return Rules.problem(data).is_empty() and (data.kind!="campaign" or data.stage<=_records.acts+1)


func equip(index: int, persist: bool) -> bool:
	if index < 0 or index >= COSTS.size() or _records.merit < COSTS[index]:
		return false
	_records.finish = index
	return not persist or save_records()


func record_lesson(index: int, persist: bool) -> bool:
	if index < 1 or index > 4:
		return false
	_records.lessons |= 1 << (index-1)
	return not persist or save_records()


func record_finding(index: int, persist: bool) -> bool:
	if index < 0 or index >= 8:
		return false
	var bit := 1 << index
	if _records.discoveries & bit:
		return true
	_records.discoveries |= bit
	return not persist or save_records()


func enter_result(report: Dictionary, persist: bool) -> bool:
	# The settlement object produces one report for the single result event.
	# Explicit exits and unfinished runs never reach this method.
	if report.is_empty() or report.get("kind") in ["practice","training"]:
		return false
	_records.matches = mini(LIMIT,_records.matches+1)
	_records.victories = mini(LIMIT,_records.victories+int(report.won))
	_records.merit = mini(LIMIT,_records.merit+report.total)
	_records.rescues = mini(LIMIT,_records.rescues+report.rescues)
	_records.deals = mini(LIMIT,_records.deals+int(report.deal=="accepted"))
	if not report.eye:
		var identity: int = report.identity
		_records.familiarity[identity] = mini(LIMIT,_records.familiarity[identity]+report.total)
		for trial in report.mastered:
			if trial in TRIALS:
				_records.mastery[trial] = mini(LIMIT,1+int(_records.mastery.get(trial,0)))
	if report.won:
		if report.kind == "campaign" and report.stage == _records.acts+1:
			_records.acts = mini(4,_records.acts+1)
		elif report.kind == "endless":
			_records.best_set = maxi(_records.best_set,report.stage)
	return not persist or save_records()
