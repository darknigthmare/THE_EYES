extends "res://tests/capture_register.gd"
## Render a route produced by record_route.gd with the same build.
## The source path is local. No saved game or rehearsal is overwritten.


func _run() -> void:
	if not await _prepare():
		return
	var path := output.path_join("route.json")
	var note: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not preload("res://scripts/review_track.gd").valid(note) or note.role=="practice":
		push_error("First run record_route.gd with this destination directory.")
		failed = true
		await _finish()
		return
	var review = game.ui.review
	review.saved = note
	game._open_register()
	await _capture("register")
	review.archive.pressed.emit()
	review.seek(roundi(review.length*0.43))
	await _capture("review")
	game.ui.bindings.options.large_text = true
	review.close()
	await process_frame
	review.archive.pressed.emit()
	review.seek(review.length)
	await _capture("review-end")
	await _finish()
