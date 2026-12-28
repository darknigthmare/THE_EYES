extends "res://tests/capture_foundry.gd"
## Fixed lens, real sky. All samples use the same seed and match clock.
const Weather = preload("res://scripts/weather.gd")


func _run() -> void:
	if not await _prepare():
		return
	game.start_match("survivor","Keeper","standard",12,"first")
	game.player.set_physics_process(false)
	game.player.active = false
	game.ui.settings.quality = 2
	game.ui.settings.scale_3d = 100
	game._apply_settings(game.ui.settings,false)
	game.ui.hud.hide()
	game.gloves.hide()
	var weather: Weather = game.arena.weather
	for sample in [["midnight",0.],["overcast",62.5],["morning",180.],["noon",373.5],["evening",540.]]:
		weather.advance(12,sample[1],false,true)
		print("SKY ",sample," day ",weather.daylight," rain ",weather.rain)
		for vent in weather.apertures:
			if vent.emitting:
				vent.request_particles_process(1.23)
		var observer := Vector3(3.2,1.58,11.38)
		game.player.global_position = observer-Vector3.UP*1.58
		await _view(sample[0],observer,Vector3(-1.6,15.7,-6.2),78.)
		if sample[0] in ["midnight","noon"]:
			await _view("hall_"+sample[0],Vector3(0,1.6,20),Vector3(-2,4.27,0),75.)
		if sample[0]=="overcast":
			await _view("rain",Vector3(10.47,1.33,12.85),Vector3(10.95,.49,9.24),63.)
	await _finish()
