extends SceneTree
## Writes only a new temporary directory. No real profile is loaded here.

const Book = preload("res://scripts/chronicle.gd")
const Ledger = preload("res://scripts/match_ledger.gd")
const Lobby = preload("res://scripts/observance_rules.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _save(path: String, data: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(data)
	file.close()


func _run() -> void:
	var dir := OS.get_user_data_dir().path_join("ledger-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("test.json")
	var book := Book.new(path)
	_check(book.load_records() and not FileAccess.file_exists(path),"fresh book is lazy")
	_check(book.can_enter(Lobby.preset("campaign",6,1)) and not book.can_enter(Lobby.preset("campaign",6,2)),"locks follow the narrative")
	_check(not book.equip(1,true) and not book.equip(40,true),"locked dyes")
	var exercise := Ledger.new()
	_check(exercise.settle({"kind":"training"},true,true,-1,false).is_empty(),"training cannot pay")
	var eye := Ledger.new()
	for i in 10:
		eye.record_pressure(4,1,true)
	var score := eye.settle({},false,true,0,false)
	_check(score.total==9 and score.sources.size()==2,"repeated pressure capped by actual targets")
	_check(eye.settle({},true,true,0,false).is_empty(),"no double payment")
	var witness := Ledger.new()
	witness.drops = 1
	witness.seal("silent",true)
	witness.observe("echo_error")
	witness.seal("echoes",true)
	witness.seal("relay",true)
	witness.seal("relay",true)
	witness.rescued[8] = true
	witness.deal = "accepted"
	var outcome := witness.settle(Lobby.preset("campaign",61),true,false,5,true)
	_check(outcome.total==44 and outcome.mastered==["relay"],"shared seals, distinct rescues, clean work, exit and victory")
	_check(book.enter_result(outcome,true),"save first chapter")
	_check(book.can_enter(Lobby.preset("campaign",6,2)),"chapter opens")
	_check(book.enter_result(outcome,true) and book.snapshot().acts==1,"replay cannot skip a chapter")
	_check(book.equip(1,true) and not book.equip(2,true),"unlocks reflect merit")
	_check(book.record_finding(7,true) and not book.record_finding(8,true),"indexed discovery")
	_check(book.record_lesson(4,true) and not book.record_lesson(0,true),"training check-off")
	var endless := Ledger.new()
	var result := endless.settle(Lobby.preset("endless",237,8),true,false,1,false)
	_check(book.enter_result(result,true),"bank an Endless set")
	var loaded := Book.new(path)
	_check(loaded.load_records() and loaded.snapshot()==book.snapshot(),"full round trip")
	var data := loaded.snapshot()
	_check(data.mastery.relay==2 and data.familiarity[5]==88 and data.deals==2 and data.rescues==2,"per-person and per-trial records")
	_check(data.lessons==8 and data.discoveries==128 and data.best_set==8 and data.finish==1,"independent records")
	data.familiarity[5] = 900
	_check(loaded.snapshot().familiarity[5]==88,"deep snapshots")
	var contents := FileAccess.get_file_as_string(path)
	DirAccess.remove_absolute(path)
	var fallback := Book.new(path)
	_check(fallback.load_records() and fallback.recovered_from_backup and fallback.snapshot().best_set==0,"missing primary recovers previous generation")
	for bad in ["{","[]",contents.replace('"schema_version": 1','"schema_version": 2'),contents.replace('"chronicle"','"workshop"'),"a".repeat(131073)]:
		_save(path,bad)
		var future := Book.new(path)
		_check(not future.load_records() and future.read_only and not future.record_finding(1,true),"preserve malformed, foreign, newer or oversized record")
		_check(FileAccess.get_file_as_string(path)==bad,"bad primary preserved")
	_save(path,contents)
	_check(loaded.load_records(),"reload")
	_save(path,"{}")
	_check(not loaded.record_lesson(1,true) and FileAccess.get_file_as_string(path)=="{}","reject a disk change after load")
	_save(path,contents)
	_save(path+".bak","{}")
	_check(not loaded.load_records() or not loaded.record_lesson(1,true),"unknown backup cannot be replaced")
	_check(FileAccess.get_file_as_string(path+".bak")=="{}","preserve sole older generation")
	for suffix in ["",".bak",".tmp",".restore.tmp",".bak.tmp"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	DirAccess.remove_absolute(dir)
	print("Chronicle: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)
