extends "res://tests/capture_foundry.gd"
## Fixed real geometry, including the mirrored dial and pressure-plate cutoff.


func _run() -> void:
	if not await _prepare():
		return
	game.start_match("survivor","Tinker","standard",271126,"second")
	game.player.set_physics_process(false)
	game.ui.settings.quality = 2
	game.ui.settings.scale_3d = 100
	game._apply_settings(game.ui.settings,false)
	game.ui.hud.hide()
	game.director.step(8.)
	game.ui.toast("",0.)
	game.arena.set_process(false)
	var props: EyesTrialApparatus = game.apparatus
	var center := props.CLOCK_CENTER
	var rules: TrialSet = props.state
	var id: int = game.player.get_instance_id()
	game.player.position = center+Vector3.BACK*2.166
	props.refresh(.2)
	await _view("stage",center+Vector3(1.64,1.76,8.52),center+Vector3(0,2.095,0),61)
	await _view("dial",center+Vector3(.053,1.67,3.83),center+Vector3(0,2.804,0),63)
	rules.preview_clock()
	props.refresh(.1)
	await _view("test",center+Vector3(-.03,1.56,2.149),center+Vector3(0,1.93,0),55)
	game.ui.hud.show()
	game._update_hud()
	await _view("read",center+Vector3(-.03,1.56,2.381),center+Vector3(0,2.15,0),67)
	game.ui.hud.hide()
	rules.gears.covered = true
	props.refresh(.26)
	await _view("cover",center+Vector3(.14,1.58,2.245),center+Vector3(0,1.94,0),57)
	await _view("back",center+Vector3(.45,1.58,-3.998),center+Vector3(0,3.058,0),59)
	rules.gears.covered = false
	rules.step(.28)
	var first: Vector2i = rules.clock_solution()[0]
	var at := props.CLOCK_LEVERS[first.x]
	await _view("lever",at+Vector3(-.29,1.66,1.735),at+Vector3(0,1.17,0),61)
	rules.turn_clock(first.x,first.y,id)
	props.refresh(.166)
	await _view("turn",at+Vector3(.636,1.62,1.816),at+Vector3(.02,1.223,0),58)
	rules.step(.26)
	for i in 2:
		var action := rules.clock_solution()[0]
		rules.turn_clock(action.x,action.y,id)
		rules.step(.3)
		props.refresh(.28)
	for i in 3:
		if rules.latch_clock(id,i):
			break
	rules.step(.32)
	props.refresh(.35)
	await _view("pin",center+Vector3(-.23,1.58,2.38),center+Vector3(0,1.886,0),56)
	rules.warn_clock(1)
	rules.step(2.42)
	props.refresh(.3)
	await _view("offset",center+Vector3(.205,1.57,2.29),center+Vector3(0,1.896,0),55)
	await _view("floor",center+Vector3(.12,7.53,4.981),center+Vector3(0,.29,.538),66)
	for move in rules.clock_solution():
		rules.turn_clock(move.x,move.y,id)
		rules.step(.26)
	rules.confirm_clock()
	props.refresh(.55)
	game.ui.toast("",0.)
	await _view("cleared",center+Vector3(1.233,3.717,6.928),center+Vector3(0,1.847,0),72)
	await _finish()
