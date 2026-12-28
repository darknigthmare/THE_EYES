extends RefCounted
## Versioned, bounded local JSON. Validate both generations before replacing
## either one. Subclasses own the schema and create their own empty document.

const SCHEMA_VERSION: int = 1
const MAX_FILE_BYTES: int = 131072

var last_error: String = ""
var read_only: bool = false
var recovered_from_backup: bool = false

var _path: String
var _records: Dictionary
var _loaded: bool = false
var _read_only_reason: String = ""


func load_records() -> bool:
	_loaded = true
	read_only = false
	recovered_from_backup = false
	last_error = ""
	_read_only_reason = ""
	if not _valid_path():
		return _block_save("The local record path must be an absolute file path.")
	var source: String = _path
	if not FileAccess.file_exists(_path):
		if DirAccess.dir_exists_absolute(_path):
			return _block_save("The local record path is a folder, not a file.")
		# Windows rename can remove its destination before the move succeeds.
		# Recover only an absent primary; never hide a corrupt or newer primary.
		source = _path + ".bak"
		if not FileAccess.file_exists(source):
			if DirAccess.dir_exists_absolute(source):
				return _block_save("The local record backup path is a folder, not a file.")
			_records = _new_document()
			return true
	var parsed: Dictionary = _read_document(source)
	if not bool(parsed.get("ok", false)):
		return false
	var document: Dictionary = parsed.document
	if not _accept_schema(document):
		return false
	_records = _normalize(document)
	recovered_from_backup = source != _path
	return true


func snapshot() -> Dictionary:
	return _records.duplicate(true)


func save_records() -> bool:
	if not _loaded and not load_records():
		return false
	if read_only:
		last_error = _read_only_reason if not _read_only_reason.is_empty() else "The existing local record is preserved; this session is in memory only."
		return false
	if not _valid_path():
		last_error = "The local record path must be an absolute file path."
		return false
	# Recheck the on-disk schema before replacement, including after a successful
	# initial load. An upgraded or damaged record must never be overwritten.
	if FileAccess.file_exists(_path):
		var parsed: Dictionary = _read_document()
		if not bool(parsed.get("ok", false)) or not _accept_schema(parsed.document):
			return false
	elif DirAccess.dir_exists_absolute(_path):
		last_error = "The local record path is a folder, not a file."
		return false
	if FileAccess.file_exists(_path + ".bak"):
		# The backup can be the sole surviving copy after a failed Windows move.
		# Preserve unsupported backup data even when a valid primary also exists.
		var backup: Dictionary = _read_document(_path + ".bak")
		if not bool(backup.get("ok", false)) or not _accept_schema(backup.document):
			return false
	elif DirAccess.dir_exists_absolute(_path + ".bak"):
		last_error = "The local record backup path is a folder, not a file."
		return false
	var parent: String = _path.get_base_dir()
	if not DirAccess.dir_exists_absolute(parent):
		var directory_error: Error = DirAccess.make_dir_recursive_absolute(parent)
		if directory_error != OK:
			last_error = "Could not create the local record folder (error %d)." % directory_error
			return false
	var bytes := JSON.stringify(_records,_indent()).to_utf8_buffer()
	if bytes.size()>_capacity():
		last_error = "The new local record is too large. The previous record was preserved."
		return false
	var temporary: String = _path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		last_error = "Could not open the temporary local record (error %d)." % FileAccess.get_open_error()
		return false
	file.store_buffer(bytes)
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(temporary)
		last_error = "Could not finish writing the local record (error %d)." % write_error
		return false
	# Keep one recoverable prior record before replacing the primary. Godot's
	# Windows rename removes an existing destination before calling MoveFileW;
	# same-directory replacement alone is therefore not atomic on that platform.
	if FileAccess.file_exists(_path) and not _prepare_backup():
		DirAccess.remove_absolute(temporary)
		return false
	var rename_error: Error = _replace_file(temporary, _path)
	if rename_error != OK:
		DirAccess.remove_absolute(temporary)
		if not FileAccess.file_exists(_path) and FileAccess.file_exists(_path + ".bak"):
			if _restore_backup():
				last_error = "Could not replace the local record (error %d); the previous record was restored." % rename_error
			else:
				last_error = "Could not replace or restore the local record (error %d); the previous record remains in its .bak file." % rename_error
		else:
			last_error = "Could not replace the local record (error %d); the existing record was preserved." % rename_error
		return false
	last_error = ""
	return true


func _valid_path() -> bool:
	return not _path.is_empty() and (_path.begins_with("user://") or _path.is_absolute_path()) and not _path.ends_with("/") and not _path.begins_with("res://")


func _prepare_backup() -> bool:
	var backup: String = _path + ".bak"
	var staged: String = backup + ".tmp"
	var copy_error: Error = DirAccess.copy_absolute(_path, staged)
	if copy_error != OK:
		if FileAccess.file_exists(staged):
			DirAccess.remove_absolute(staged)
		last_error = "Could not prepare the local record backup (error %d); the primary was preserved." % copy_error
		return false
	# Failure here may lose an older backup, but the current primary remains
	# intact. Never begin primary replacement unless this backup is installed.
	var backup_error: Error = DirAccess.rename_absolute(staged, backup)
	if backup_error != OK:
		DirAccess.remove_absolute(staged)
		last_error = "Could not install the local record backup (error %d); the primary was preserved." % backup_error
		return false
	return true


func _restore_backup() -> bool:
	var staged: String = _path + ".restore.tmp"
	var copy_error: Error = DirAccess.copy_absolute(_path + ".bak", staged)
	if copy_error != OK:
		if FileAccess.file_exists(staged):
			DirAccess.remove_absolute(staged)
		return false
	var restore_error: Error = _replace_file(staged, _path)
	if restore_error != OK:
		DirAccess.remove_absolute(staged)
		return false
	return true


func _replace_file(source: String, destination: String) -> Error:
	# A small seam lets tests simulate Windows' delete-then-failed-move behavior
	# without modifying real user files or depending on the host platform.
	return DirAccess.rename_absolute(source, destination)


func _read_document(source: String = "") -> Dictionary:
	var read_path: String = _path if source.is_empty() else source
	var file: FileAccess = FileAccess.open(read_path, FileAccess.READ)
	if file == null:
		_block_save("Could not read the existing local record (error %d); it has been preserved." % FileAccess.get_open_error())
		return {"ok": false}
	if file.get_length() > _capacity():
		file.close()
		_block_save("The local record is too large to load safely; it has been preserved.")
		return {"ok": false}
	var content: String = file.get_as_text()
	var read_error: Error = file.get_error()
	file.close()
	if read_error != OK and read_error != ERR_FILE_EOF:
		_block_save("Could not finish reading the local record (error %d); it has been preserved." % read_error)
		return {"ok": false}
	var parser: JSON = JSON.new()
	if parser.parse(content) != OK or not parser.data is Dictionary:
		_block_save("The local record is not valid JSON data; it has been preserved.")
		return {"ok": false}
	return {"ok": true, "document": parser.data}


func _accept_schema(document: Dictionary) -> bool:
	var version: Variant = document.get("schema_version", null)
	if not _number(version) or float(version) != float(SCHEMA_VERSION):
		return _block_save("This local record uses an unsupported schema; it has been preserved.")
	return true


func _block_save(message: String) -> bool:
	read_only = true
	_read_only_reason = message
	last_error = message
	return false


static func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))


func _new_document() -> Dictionary:
	return {}


func _normalize(document: Dictionary) -> Dictionary:
	return document.duplicate(true)

func _capacity() -> int:
	return MAX_FILE_BYTES


func _indent() -> String:
	return "\t"
