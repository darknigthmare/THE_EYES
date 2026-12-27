extends SceneTree
## A staged 20 s in-engine sequence for reviewing motion, SFX and captions.
## Play at the same fixed rate as the final numeric argument. Camera cuts and
## the first seal are staged. The plates, break, attack and warnings run live.
const SHOTS := ["archive","dollhouse","void","drive","plate","breach","hunter","iris"]
const LENGTH := [2.4,2.4,2.6,2.4,1.6,2.4,4.0,2.2]

var game
var lens: Camera3D
var fps: int
var start: Vector3
var gate
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or int(args[0]) not in [5,15,30,60] or DisplayServer.get_name() == "headless":
		push_error("Use --write-movie with a native renderer and pass -- 30 for a 30 fps recording.")
		quit(1)
		return
	fps = int(args[0])
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	root.gui_disable_input = true
	game.qa_capture = "fixture"
	game.qa_done = true
	game.set_physics_process(false)
	game.ui.settings.audio = true
	game.ui.settings.mix = EyesSoundscape.HEADPHONES
	game.ui.settings.quality = 1
	game.ui.settings.scale_3d = 100.0
	game.ui.settings.dynamic_lights = true
	game.ui.settings.reduced_motion = false
	game.ui.settings.effects = 90.0
	game.ui.settings.ambience = 68.0
	game.ui.settings.stats = false
	game.ui.settings.fov = 79.0
	lens = game.menu_camera
	for i in SHOTS.size():
		var length := roundi(LENGTH[i]*fps)
		print("SHOT ",SHOTS[i]," frames=",length)
		_begin(SHOTS[i])
		if failed:
			break
		for frame in length:
			_shot(SHOTS[i],frame,float(frame)/(length-1))
			await process_frame
		if SHOTS[i] == "breach" and gate.closed:
			push_error("No breach during shot")
			failed = true
		if SHOTS[i] == "hunter" and game.player.health != 77.0:
			push_error("Expected one standard Hollow strike")
			failed = true
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)


func _begin(shot: String) -> void:
	if shot not in ["plate","breach"]:
		var realm := "carnival" if shot in ["drive","hunter"] else ("first" if shot == "iris" else shot)
		game.start_match("survivor","Keeper","standard",1,realm)
		game.player.set_physics_process(false)
		game.director.step(8.0)
		game.ui.root.hide()
		game.ui.toast("",0)
		game.elapsed = 8.0
		lens.current = true
		lens.fov = 62.0
	match shot:
		"drive":
			lens.fov = 71
		"plate":
			game.director.annex.completed = true
			game.director.settle_annex()
			game.inspection.step(1.0/60)
			start = game.hall.passage.station.global_position
			gate = game.hall.passage.gates[game.hall.passage.side]
		"breach":
			game.player.global_position = gate.global_position+Vector3.FORWARD*1.35
		"hunter":
			start = game.hall.to_global(Vector3(-3.45,0,7.75))
			game.player.global_position = start+Vector3.BACK*5.7
			game.player.respawn_shield = 0.0
			game._set_socket(2,true)
			game.summon_kind = 0
			if not game._summon(start):
				push_error("Missing Hollow")
				failed = true
				return
			game.player.camera.current = true
			game.ui.root.show()
			game.ui.toast("",0)
		"iris":
			game.arena.set_socket(1)
			game.arena.set_socket(0)
			lens.fov = 50.0


func _shot(shot: String, frame: int, t: float) -> void:
	var delta := 1.0/fps
	game.elapsed += delta
	var u := smoothstep(0.0,1.0,t)
	var sound: EyesSoundscape = game.soundscape
	var hall = game.hall
	match shot:
		"archive":
			lens.position = hall.to_global(Vector3(-5.3,1.85,-6.8).lerp(Vector3(-5.92,2.75,-10.7),t))
			lens.look_at(hall.to_global(Vector3(-6.14,3.37,-15.08)))
			if frame == roundi(0.4*fps) or frame == roundi(1.4*fps):
				sound.play_at("escapement",hall.to_global(Vector3(-6.18,3.47,-14.92)),0.85,-6)
		"dollhouse":
			lens.position = hall.to_global(Vector3(4.91,1.63,-9.6).lerp(Vector3(6.7,2.52,-11.8),u))
			lens.look_at(hall.to_global(Vector3(6.18,3,-15.08)))
			if frame == roundi(0.4*fps):
				sound.play_at("porcelain",hall.to_global(Vector3(6.18,3,-14.3)),0.94,-4)
			if frame == roundi(1.2*fps):
				sound.play_at("scrape",lens.position+Vector3(2,0,1.6),0.8,-13)
		"void":
			lens.position = hall.to_global(Vector3(-1.75,1.52,6.45).lerp(Vector3(1.04,1.7,4.19),t))
			lens.look_at(hall.to_global(Vector3(1.75,2.2+3.0*u,-11.7)))
			if frame == roundi(0.4*fps):
				sound.play_at("slate",lens.position+Vector3(-1.48,-1.34,-0.5),0.85,-6)
		"drive":
			game.inspection.step(delta)
			lens.position = hall.to_global(Vector3(-2.31,1.13,3.24).lerp(Vector3(1.59,1.83,4.2),u))
			lens.look_at(hall.to_global(Vector3(0,0.12+u,0)))
			if frame == 0:
				sound.play_at("creak",hall.to_global(Vector3(0,0.1,0)),0.91,-8)
		"plate":
			lens.position = start+Vector3(2.24-t,2.11,-0.32+t*0.42)
			lens.look_at(start)
			game.player.global_position = start+Vector3.RIGHT*(2.45-1.74*u)
			game.inspection.step(delta)
		"breach":
			lens.position = gate.global_position+Vector3(-0.74+0.69*u,1.68,-3.3+2.01*u)
			lens.look_at(gate.global_position+Vector3.UP*1.15)
			if frame == roundi(0.6*fps):
				game._interact_player()
		"hunter":
			game.director.step(delta)
			var approach := smoothstep(0.0,0.51,t)
			game.player.global_position = start+Vector3.BACK*lerpf(4.98,1.84,approach)
			game.player.head.look_at(start+Vector3.UP*1.23)
			game._update_shadows(delta)
		"iris":
			var eye: Vector3 = EyesArena.SOCKETS[0]
			lens.position = eye+Vector3(-2.75+u*1.97,-1.47+0.9*u,8.0-2.95*u)
			lens.look_at(eye)
			game.arena.eyes[0].look_at(lens.position)
			if frame == 0:
				sound.play("blink",0.76,-13)
			if frame == roundi(1.0*fps):
				game.arena.pulse_iris(0)
				sound.play("heartbeat",0.86,-9)
	game.picture.step(game)
