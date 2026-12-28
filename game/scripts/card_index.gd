extends RefCounted
## Memory desk. Relic identity is immutable. A decoy may trade addresses
## with the other decoy while both remain unclaimed. Timers use play time.

const WINDOW := 8.
const STUDY := 12.
const CYCLE := 120.
const AIM := 2.45
const WARNING := 2.4
const WEIGH := 3.5
const MARKS := ["MOON","LANCE","GRID","HALO","FANG","KITE"]
const NAMES := ["ORB","SPIRE","CUBE","RING","CROWN","DIAMOND"]
var rack: Array[int] = [0,1,2,3,4,5]
var lesson := false
var timed := false
var team := false
var split := false
var shown := 0.
var copies := 0
var left := 0.
var held := {}
var covered := -1
var warning := 0.
var requested := -1
var partner := -1
var inspecting := {}
var refused := -1
var refusal := 0.


func start() -> void:
	if left<=0. and timed:
		left = CYCLE


func display() -> bool:
	# Observers arriving together see one stable reference. In the first
	# team reading, only the numbered pair currently lit can be pinned.
	if shown>0.:
		return false
	start()
	copies += 1
	split = copies==1 and team and not lesson
	shown = STUDY if lesson else WINDOW
	return true


func seen(slot: int) -> bool:
	if slot<0 or slot>=4 or shown<=0.:
		return false
	return not split or ((slot<2)==(shown>WINDOW*.5))


func pin(actor: int, cradles: Array[int]) -> int:
	# One memory aid per reader. No guesses or hidden rows are inserted.
	if actor<=0 or shown<=0.:
		return -1
	var old := int(held.get(actor,-1))
	for shift in 4:
		var candidate := (old+shift+1)%4
		if cradles[candidate]<0 and seen(candidate) and (candidate==old or not held.values().has(candidate)):
			held[actor] = candidate
			return candidate
	return -1


func unpin(slot: int) -> void:
	var holder = held.find_key(slot)
	if holder!=null:
		held.erase(holder)


func describe(id: int) -> String:
	return NAMES[id]+"  /  "+MARKS[id]


func compare(actor: int, relic: int, targets: Array[int]) -> String:
	var marks := held.values()
	marks.sort()
	if marks.is_empty():
		return ""
	var notes := PackedStringArray()
	for slot in marks:
		var id := targets[slot]
		if relic==id:
			return "YOUR ITEM     /     CRADLE  %d"%(slot+1)
		notes.append("%d %s"%[slot+1,NAMES[id]])
	var prefix := "NOTE   " if held.has(actor) and marks.size()==1 else ""
	return prefix+"    ".join(notes)


func hide_labels() -> void:
	shown = 0.
	held.clear()


func stop_swap() -> void:
	warning = 0.
	requested = -1
	partner = -1


func retire() -> void:
	stop_swap()
	hide_labels()
	left = 0.
	covered = -1
	inspecting.clear()
	refused = -1
	refusal = 0.


func tick(delta: float) -> bool:
	shown = maxf(0.,shown-delta)
	refusal = maxf(0.,refusal-delta)
	if refusal<=0.:
		refused = -1
	for id in inspecting.keys():
		inspecting[id] = maxf(0.,inspecting[id]-delta)
		if inspecting[id]<=0.:
			inspecting.erase(id)
	warning = maxf(0.,warning-delta)
	if left<=0.:
		return false
	left = maxf(0.,left-delta)
	return left<=0.
