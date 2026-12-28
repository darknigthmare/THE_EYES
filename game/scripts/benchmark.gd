extends RefCounted
## Same fixed-seed views in the editor, headless CI and the Windows package.
const LEVELS := ["low","balanced","high","ultra"]


static func sample(game, args: PackedStringArray) -> Array[Dictionary]:
	var frames := clampi(int(args[0]),3,3600) if not args.is_empty() else 300
	var root: Window = game.get_tree().root
	var blocked := root.gui_disable_input
	root.gui_disable_input = true
	game.profiling = true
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
	game.ui.settings.dynamic_lights = true
	game.ui.settings.stats = false
	game.ui.settings.reduced_motion = false
	game.ui.settings.cap = 0
	game.ui.settings.fov = 79.0
	for preset: int in ([0,2] if "compare" in args else [quality]):
		game.ui.settings.quality = preset
		game.ui.settings.scale_3d = EyesInterface.SCALE_DEFAULTS[preset]
		rows.append_array(await _measure(game,frames,realms,preset))
	root.gui_disable_input = blocked
	game.profiling = false
	game.soundscape.stop_all()
	return rows


static func _measure(game, frames: int, realms: bool, quality: int) -> Array[Dictionary]:
	var root: Window = game.get_tree().root
	var process_frame: Signal = game.get_tree().process_frame
	var rows: Array[Dictionary] = []
	var views: Array = TrialSet.Realm.NAMES.keys() if realms else ["eye","practice"]
	for role: String in views:
		for run in range(3):
			if realms:
				game.start_match("eye","Keeper","story",1,role)
			elif role == "eye":
				game.start_match("eye","Keeper","story",271126)
			else:
				game.start_practice("strings","Keeper",271126)
			# Input polling is independent of the window event queue.
			game.player.controls_locked = true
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
			var row := {"mode":role,"seed":1 if realms else 271126,"run":run+1,"frames":frames,
				"display":DisplayServer.get_name(),"adapter":RenderingServer.get_video_adapter_name(),
				"resolution":str(root.size),"quality":LEVELS[quality],
				"scale":snappedf(root.scaling_3d_scale,0.01),"renderer":RenderingServer.get_current_rendering_method(),"avg_ms":snappedf(total/frames,0.01),
				"p50_ms":snappedf(times[ceili(frames*0.50)-1],0.01),
				"p95_ms":snappedf(times[ceili(frames*0.95)-1],0.01),
				"p99_ms":snappedf(times[ceili(frames*0.99)-1],0.01),
				"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				"visible_objects":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
				"video_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
				"texture_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)}
			# Unsupported driver counters return zero. Preserve them as unknown
			# rather than reporting a zero graphics-memory footprint.
			for key in ["video_bytes","texture_bytes"]:
				if row[key]<=0:
					row[key] = null
			rows.append(row)
			print("PROFILE ",JSON.stringify(row))
	return rows


static func comparison(rows: Array[Dictionary]) -> String:
	# Each preset and view has exactly three runs. Report the middle
	# run value for every metric, not a pooled percentile of all frames.
	var first := rows[0]
	var lines: PackedStringArray = [
		"THE EYES     LOW / HIGH     "+first.resolution,
		"%s   %s   %s" % [first.adapter,first.renderer,first.display],
		"Median of 3 runs, %d timed frames each. Lower times are better." % first.frames,
		"View                     Level      Scale    Mean ms    P95 ms   Draws"
	]
	if first.display == "headless":
		lines.insert(2,"Simulation only. Graphics disabled.")
	var groups := {}
	for row in rows:
		var key: String = row.mode + " " + row.quality
		if not groups.has(key):
			groups[key] = {"avg_ms":[],"p95_ms":[],"draw_calls":[]}
		var measures: Dictionary = groups[key]
		for metric in measures:
			measures[metric].append(row[metric])
			measures[metric].sort()
		if measures.avg_ms.size() == 3:
			var title: String = TrialSet.Realm.NAMES.get(row.mode,row.mode.capitalize())
			lines.append("%-24s %-9s %5d%% %10.2f %9.2f %7d" % [title,row.quality.capitalize(),
				roundi(100.0*row.scale),measures.avg_ms[1],measures.p95_ms[1],measures.draw_calls[1]])
	return "\n".join(lines)+"\n"


static func _save(path: String, data: String) -> bool:
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(data)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok


static func run(game, args: PackedStringArray) -> void:
	var rows := await sample(game,args)
	var compare := "compare" in args
	var path := "user://comparison.json" if compare else "user://profile.json"
	if not _save(path,JSON.stringify(rows,"  ")):
		push_error("Cannot write "+path)
		game.get_tree().quit(1)
		return
	if compare:
		var report := comparison(rows)
		if not _save("user://comparison.txt",report):
			push_error("Cannot write comparison.txt")
			game.get_tree().quit(1)
			return
		print(report)
	print("BENCHMARK ",ProjectSettings.globalize_path(path))
	game.get_tree().quit(0)
