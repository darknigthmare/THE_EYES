extends RefCounted
## Same fixed-seed views in the editor, headless CI and the Windows package.
const LEVELS := ["low","balanced","high","ultra"]


static func sample(game, args: PackedStringArray) -> Array[Dictionary]:
	var frames := clampi(int(args[0]),3,3600) if not args.is_empty() else 300
	var root: Window = game.get_tree().root
	var process_frame: Signal = game.get_tree().process_frame
	game.qa_capture = "profiling"
	game.qa_done = true
	game.ui.settings.audio = false
	game.soundscape.set_enabled(false)
	var realms := "realms" in args
	var rows: Array[Dictionary] = []
	var quality := 2
	for key in args:
		if key in LEVELS:
			quality = LEVELS.find(key)
	game.ui.settings.quality = quality
	game.ui.settings.scale_3d = EyesInterface.SCALE_DEFAULTS[quality]
	game.ui.settings.dynamic_lights = true
	game.ui.settings.stats = false
	game.ui.settings.reduced_motion = false
	game.ui.settings.cap = 0
	game.ui.settings.fov = 79.0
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
			var row := {"mode":role,"run":run+1,"frames":frames,
				"display":DisplayServer.get_name(),"adapter":RenderingServer.get_video_adapter_name(),
				"resolution":str(root.size),"quality":LEVELS[quality],
				"scale":snappedf(root.scaling_3d_scale,0.01),"renderer":RenderingServer.get_current_rendering_method(),"avg_ms":snappedf(total/frames,0.01),
				"p95_ms":snappedf(times[ceili(frames*0.95)-1],0.01),"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)}
			rows.append(row)
			print("PROFILE ",JSON.stringify(row))
	game.soundscape.stop_all()
	return rows


static func run(game, args: PackedStringArray) -> void:
	var rows := await sample(game,args)
	var file := FileAccess.open("user://profile.json",FileAccess.WRITE)
	if file == null:
		push_error("Cannot write benchmark report")
		game.get_tree().quit(1)
		return
	file.store_string(JSON.stringify(rows,"  "))
	file.close()
	print("BENCHMARK ",ProjectSettings.globalize_path("user://profile.json"))
	game.get_tree().quit(0)
