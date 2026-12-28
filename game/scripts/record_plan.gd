extends RefCounted
## The positive u axis points away from the gallery. Both plans use metres
## and north remains -Z on the hand map, even in the west room.
const Realm = preload("res://scripts/realm_plan.gd")
const Accounts = preload("res://scripts/witness_accounts.gd")
const DEPTH := 18
const BARRIER := 6.0
const SPAN := 4.0
const TRACK := 7.0
const GAP := 11.0
const DESK := 16.9
const REACH := 1.94
const FIT := Vector2(10.24,0)
const NAMES := {
	"carnival":["Unclaimed Seats","The Prompt Box"],
	"archive":["Corrections","The Unmarked Desk"],
	"dollhouse":["The Night Ward","The Linen Shop"],
	"void":["The Belay","Lost Departures"]
}
const SHIFTS := {"carnival":21.0,"archive":16.5,"dollhouse":26.0,"void":23.0}
const TRIM := {"carnival":"ad714e","archive":"6b929b","dollhouse":"9c6a65","void":"75879e"}
const DIALS := {
	"carnival":["Bell","Bird","Drum","Moon"],
	"archive":["Intake","Audit","Appeal","Void"],
	"dollhouse":["Linen","Pearl","Lace","Braid"],
	"void":["Dawn","Noon","Dusk","Night"]
}
var realm := ""
var side := 1
var outer := 0
var height := 0.0
var number := 0
var title := ""
var answer := 0
var approach := 1
var shelves: Array[Vector2] = []
var screens: Array[Rect2] = []


func prepare(id: String, signum: int, code: int) -> void:
	realm = id
	side = signum
	outer = Realm.WIDTH[id]+Realm.EXTENSION
	height = -signum*Realm.HEIGHT
	number = NAMES.keys().find(id)*2+int(side>0)
	title = NAMES[id][int(side>0)]
	answer = posmod(code*3+number,4)
	approach = -1 if posmod(code+number,2)==0 else 1
	shelves.clear()
	screens.clear()
	for k in [-1,1]:
		var swap: int = k*approach
		var rack_z := float(10.0 if swap==1 else 12.0)
		shelves.append(Vector2(15.28,k*rack_z))
		# Stagger a second row. All states retain a full north/south return
		# aisle before the cut and a two-metre passage behind each screen.
		match realm:
			"carnival":
				screens.append(_rect(10.6,k*(8.2+0.9*swap),1.02,6.65))
				screens.append(_rect(3.1,k*11.7,2.1,0.82))
			"archive":
				screens.append(_rect(11.04,k*(8.8+1.35*swap),1.13,6.59))
				screens.append(_rect(3.56,k*(4.28+0.48*swap),0.94,4.2))
			"dollhouse":
				screens.append(_rect(11.09,k*(9.32+0.86*swap),2.02,4.42))
				screens.append(_rect(3.08,k*11.42,1.52,3.37))
			"void":
				screens.append(_rect(10.58,k*(8.44+1.23*swap),1.44,4.5))
				screens.append(_rect(3.58,k*4.48,1.24,2.03))


func _rect(u: float, z: float, width: float, depth: float) -> Rect2:
	return Rect2(u-width*0.5,z-depth*0.5,width,depth)


func point(p: Vector2, lift := 0.0) -> Vector3:
	return Vector3(side*(outer+p.x),height+lift,p.y)


func local(at: Vector3) -> Vector2:
	return Vector2(at.x*side-outer,at.z)


# A decoration batch spans an entire room, so ordinary AABB occlusion
# misses it. Clip the *opening* against two solid walls instead. Shrink
# blockers and expand the opening slightly, leaving grazing views visible.
# observer is in hall coordinates. The result is for render detail only.
func entrance_visible(observer: Vector3, headroom: float) -> bool:
	var x := observer.x*side
	var retaining := outer-Realm.EXTENSION+0.65
	if x>=retaining or observer.y>6.8 or observer.y< -3.2:
		return true
	var depth := float(outer)-x
	var low := height-0.025
	var high := height+headroom+0.025
	if x<11.0 and minf(low,observer.y)>0.0:
		# Inside partition, two openings 6..11 and -11..-6, height 3.5.
		var fraction := (11.05-x)/depth
		var centre := absf(observer.z*(1.0-fraction))
		if centre+2.03*fraction<5.96 or centre-2.03*fraction>11.04:
			return false
		high = minf(high,observer.y+(3.53-observer.y)/fraction)
		if low>high:
			return false
	# The retaining wall across the return loop has a 15m solid centre.
	var at_wall := (retaining-x)/depth
	if absf(observer.z*(1.0-at_wall))+2.03*at_wall>=7.46:
		return true
	var bottom := 0.04 if side<0 else -3.36
	return lerpf(observer.y,low,at_wall)<bottom or lerpf(observer.y,high,at_wall)>4.41


func footprint(rect: Rect2) -> Rect2:
	var start := outer+rect.position.x
	return Rect2(start if side>0 else -start-rect.size.x,rect.position.y,rect.size.x,rect.size.y)


func gate(direction: int) -> Rect2:
	return _rect(BARRIER,TRACK*direction,0.58,SPAN)


func walls() -> Array[Rect2]:
	var regions: Array[Rect2] = []
	for k in [-1,1]:
		regions.append(_rect(0.5,k*9.0,1.0,14.0))
		regions.append(_rect(BARRIER,k*12.5,0.58,7.0))
		regions.append(_rect(14.5,k*2.35,7.0,0.7))
		regions.append(_rect(9.0,k*15.54,18.0,0.92))
	regions.append(_rect(BARRIER,0,0.58,10.0))
	regions.append(_rect(18.36,0,0.72,32.0))
	return regions


func pit() -> Rect2:
	return _rect(GAP+2.0,0,4.0,4.0)


func counter() -> Rect2:
	return _rect(DESK,0,0.71,2.27)


func rack(index: int) -> Rect2:
	var p := shelves[index]
	return _rect(p.x,p.y,0.78,1.77)


func clue() -> String:
	return DIALS[realm][answer].to_upper()


func text() -> String:
	var story: Array = Accounts.RECORDS[number]
	return "RECORD %02d   /   %s\n%s"%[number+1,story[0],story[1]]
