extends RefCounted
## Local sensory memory for one human survivor. No actor references survive
## an observation. Neither the Eye nor gameplay noise read these values.

var pressure := 0.0
var exposure := 0.0
var fatigue := 0.0
var still := 0.0
var scanning := 0.0
var injury := 0.0
var quiet := 0.0
var last := ""
var _heading := INF


func observe(delta: float, player: EyesSurvivor, seen: bool, allowed: bool) -> void:
	quiet = maxf(0.0,quiet-delta)
	if not allowed or not player.active or player.controls_locked or player.is_bot \
			or player.downed or player.eliminated or player.respawn_shield > 0.0:
		quiet = maxf(quiet,2.0)
		_heading = INF
		still = 0.0
		scanning = 0.0
		exposure = 0.0
		fatigue = 0.0
		injury = 0.0
		pressure = 0.0
		return

	# Pressure survives the end of a chase. Leave time to read the actual
	# warning and regain cover, then let the walls respond to the memory.
	var gaze := clampf(player.gaze*0.01,0.0,1.0)
	if seen or gaze > 0.20 or player.invulnerability > 0.0:
		quiet = maxf(quiet,2.1)
	exposure = maxf(exposure*exp(-delta/15.0),gaze)
	if seen:
		exposure = minf(1.0,exposure+0.29*delta)
	injury = clampf(1.0-player.health*0.01,0.0,1.0)
	var speed := Vector2(player.velocity.x,player.velocity.z).length()
	var strain := 1.0-player.stamina/float(player.params.stamina)
	if speed > float(player.params.speed)+0.4:
		strain += 0.25
	fatigue = maxf(fatigue*exp(-delta/9.0),clampf(strain,0.0,1.0))

	# Standing still and looking over one's shoulder leave different traces.
	if speed < 0.25:
		still = minf(1.0,still+delta/(4.8 if player.crouching else 7.5))
	else:
		still = maxf(0.0,still-delta*0.65)
	var yaw := player.rotation.y
	if is_finite(_heading):
		var sweep := absf(angle_difference(_heading,yaw))
		scanning = clampf(scanning*exp(-delta/4.0)+maxf(0.0,sweep-0.65*delta)/PI,0.0,1.0)
	_heading = yaw
	pressure = minf(1.0,0.64*exposure+0.39*injury+0.33*fatigue+0.23*scanning+0.16*still)


func choose(rng: RandomNumberGenerator) -> String:
	# A watcher leaves a face on the plaster, flight disturbs a cloud of
	# moths, and sheltering invites fingers. Avoid immediate repetitions.
	var weights := {
		"hollow":exposure*1.35+injury*0.83,
		"wings":fatigue+scanning*0.67,
		"scrape":still+scanning*0.26,
		"apparition":0.32
	}
	var best := -1.0
	var choice := ""
	for kind in weights:
		if kind == last:
			continue
		var score := (0.08+float(weights[kind])) * rng.randf_range(0.77,1.23)
		if score > best:
			best = score
			choice = kind
	return choice
