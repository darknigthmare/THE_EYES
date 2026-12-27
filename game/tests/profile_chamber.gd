extends SceneTree
## Fixed scene and seed. Reports wall times, excluding scene load and shader warm-up.
## Select --headless for simulation only. Run with --disable-vsync --max-fps 0 --fixed-fps 60.
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await preload("res://scripts/benchmark.gd").sample(game,args)
	game.queue_free()
	await process_frame
	await process_frame
	quit(0)
