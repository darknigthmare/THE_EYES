extends SceneTree
## Fixed scene and seed. Reports wall times, excluding scene load and shader warm-up.
## Select --headless for simulation only. Run with --disable-vsync --max-fps 0 --fixed-fps 60.
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var frames := clampi(int(args[0]), 3, 3600) if not args.is_empty() else 300
	var scene := Node3D.new()
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	scene.add_child(game)
	await process_frame
	game.qa_capture = "profiling"
	game.qa_done = true
	game.ui.settings.audio = false
	game.soundscape.set_enabled(false)
	var realms := args.size() > 1 and args[1] == "realms"
	var views: Array = TrialSet.Realm.NAMES.keys() if realms else ["eye","practice"]
	for role: String in views:
		for run in range(3):
			if realms:
				game.start_match("eye","Keeper","story",1,role)
			elif role == "eye":
				game.start_match("eye","Keeper","story",271126)
			else:
				game.start_practice("strings","Keeper",271126)
			for i in range(mini(60,frames)):
				await process_frame
			var prev := Time.get_ticks_usec()
			var times := PackedFloat64Array()
			var total := 0.0
			for i in range(frames):
				await process_frame
				var now := Time.get_ticks_usec()
				var ms := (now-prev)/1000.0
				total += ms
				times.append(ms)
				prev = now
			times.sort()
			print("PROFILE ",JSON.stringify({"mode":role,"run":run+1,"frames":frames,
				"display":DisplayServer.get_name(),"adapter":RenderingServer.get_video_adapter_name(),
				"resolution":str(root.size),"renderer":RenderingServer.get_current_rendering_method(),"avg_ms":snappedf(total/frames,0.01),
				"p95_ms":snappedf(times[ceili(frames*0.95)-1],0.01),"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)}))
	game.soundscape.stop_all()
	scene.queue_free()
	await process_frame
	await process_frame
	quit(0)
