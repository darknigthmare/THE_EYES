extends RefCounted
## A Blackout targets a particular cradle. Taking its mask during the
## advance warning saves it. Exchanging operators never restarts the clock.
const NOTICE := 2.4
const FRACTURE := 5.
const REACH := 2.18
const BITE := 12.
const WALK_NOISE := .2
const LIMITS := ["Soft steps, except when sprinting.", "Slower recognition. You remain visible.", "Reveals a path. Offers no cover."]
var warned := -1
var split := -1
var left := 0.
var spent := false


func can_mark() -> bool:
	return not spent and left<=0.


func mark(index: int) -> bool:
	if index<0 or index>2 or not can_mark():
		return false
	warned = index
	spent = true
	left = NOTICE
	return true


func clear() -> void:
	warned = -1
	split = -1
	left = 0.


func defend(index: int) -> void:
	if index>=0 and warned==index:
		clear()


func tick(delta: float) -> int:
	if left<=0. or not is_finite(delta) or delta<=0.:
		return -1
	left -= delta
	if left<=.000001:
		if warned>=0 and left+FRACTURE>.000001:
			left += FRACTURE
			split = warned
			warned = -1
			return split
		clear()
	return -1


func pending() -> int:
	return maxi(warned,split)


func status() -> String:
	if pending()<0:
		return ""
	return ("Cracked %.1fs" if split>=0 else "Splitting in %.1fs")%(ceilf(left*10.)/10.)
