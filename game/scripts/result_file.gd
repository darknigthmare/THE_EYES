extends "res://scripts/record_store.gd"
## Preserve the existing schema 3 ledger. A versioned map track is optional
## for earlier builds. The reader never treats this report as gameplay state.

const Track = preload("res://scripts/review_track.gd")
const PATH := "user://last_observance.json"


func _init(path := PATH) -> void:
	_path = path
	_records = {}


func _capacity() -> int:
	return 2097152


func _indent() -> String:
	return ""


func _accept_schema(document: Dictionary) -> bool:
	var version: Variant = document.get("schema_version")
	if not _number(version) or version!=3:
		return _block_save("Unsupported match report. The file was preserved.")
	if not document.get("result") is Dictionary or not document.get("events") is Array or document.get("session_mode") not in ["squad","survivor","eye"]:
		return _block_save("Damaged match report. The file was preserved.")
	if document.has("review"):
		var track: Variant = document.review
		if not Track.valid(track) or track.role!=document.session_mode or track.seed!=document.get("seed") or track.contract!=document.get("contract"):
			return _block_save("Unreadable match timeline. The file was preserved.")
	return true


func store(document: Dictionary) -> bool:
	if not _loaded and not load_records():
		return false
	if read_only:
		return false
	if not _accept_schema(document):
		return false
	_records = document
	return save_records()


func review() -> Dictionary:
	if not _loaded and not load_records():
		return {}
	return _records.get("review",{})
