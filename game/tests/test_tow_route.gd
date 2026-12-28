extends "res://tests/test_inspection_routes.gd"
## Start in formation and ask a real ally to accompany every crossing.
## Never write positions, stamina, objectives, AI choices or clocks.
var together := 0
var peak := 0.


func _live() -> bool:
	return failure.is_empty() and not rules.completed and game.director.phase in ["preparation","hunt"]


func _wait(frames: int) -> void:
	for i in frames:
		if not _live():
			return
		var previous := _feet()
		await physics_frame
		distance += previous.distance_to(_feet())
		if game.elapsed>75.:
			failure = "timeout"
		elif rules.errors>0:
			failure = rules.feedback
		elif game.player.downed or game.player.eliminated:
			failure = "operator lost"
		else:
			peak = maxf(peak,rules.tow.reach)


func _run() -> void:
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	game.qa_capture = "test-only-no-file"
	game.qa_done = true
	game.start_match("squad","Keeper","story",Rules.IDS.find("threads")+1,"inspection")
	game.soundscape.set_enabled(false)
	rules = game.director.annex
	while _live() and game.director.phase=="preparation":
		await _wait(1)
	for i in 3:
		if not _live():
			break
		await _walk(rules.tow.near)
		_event("reverse",true)
		await _wait(2)
		_event("reverse",false)
		for j in 470:
			if not _live() or rules.tow.paired:
				break
			await _wait(1)
		if _live() and not rules.tow.paired:
			failure = "partner missing at TOW "+rules.feedback
		await _walk(rules.tow.far,true)
		for j in 240:
			if not _live() or rules.tow.ready():
				break
			await _wait(1)
		if _live() and (not rules.tow.paired or not rules.tow.ready()):
			failure = "partner missing at SECURE "+rules.feedback
		if _live():
			together += 1
			await _tap()
	_stop()
	var good := failure.is_empty() and rules.completed and rules.stage==3 and together==3 and distance>23. and peak>.5
	if not good:
		printerr("FAIL: paired crossing %d: %s"%[rules.stage,failure])
	print("Paired tow: %d banks, %.2f m walked, %.2f m peak gap, %.2f s, %d failures"%[together,distance,peak,game.elapsed,int(not good)])
	game._return_to_menu()
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if good else 1)
