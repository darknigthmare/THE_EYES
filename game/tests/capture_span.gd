extends "res://tests/capture_silver.gd"
## Staged views of the engravings, hollow strike and recovery wound by hand.


func _run() -> void:
	if not await _prepare():
		return
	game.start_practice("illusions","Keeper",271126)
	var player: EyesSurvivor = game.player
	player.set_physics_process(false)
	player.active = false
	game.ui.settings.quality = 2
	game.ui.settings.scale_3d = 100
	game._apply_settings(game.ui.settings,false)
	game.ui.toast("",.0)
	var h = game.hall
	var r = h.rules
	var o: Vector3 = h.global_position
	h.advance(.02)
	game._update_hud()
	await _view("stage",player.head.global_position,o+Vector3(0,1.32,6.),82)
	game.ui.hud.hide()
	game.ui.practice_view.guide_panel.hide()
	game.gloves.hide()
	var lane: int = (r.span.target[0]+1)%3
	var at: Vector3 = o+r.Span.centre(lane)
	player.global_position = at+Vector3(.1,0.,1.24)
	r.interact(lane)
	h.advance(.258)
	await _view("strike",at+Vector3(-.43,1.26,1.45),at+Vector3(.1,.18,-.21),54)
	_active("Silver1"+str(lane+1))
	h.advance(.52)
	await _view("splitting",at+Vector3(-.47,1.23,1.92),at,52)
	h.advance(.34)
	player.global_position = at+Vector3(.1,-r.Span.DROP,.81)
	h.advance(.12)
	await _view("recovery",player.head.global_position,at+Vector3(.02,-1.23,-1.29),54)
	r.turn_winch()
	h._refresh()
	await _view("ratchet",at+Vector3(-.536,-1.075,-.12),at+Vector3(0,-1.43,-1.19),52)
	game.ui.settings.quality = 0
	game._apply_settings(game.ui.settings,false)
	var good: Vector3 = o+r.Span.centre(r.span.target[0])
	await _view("fallback",good+Vector3(.33,1.52,1.96),good,52)
	await _finish()
