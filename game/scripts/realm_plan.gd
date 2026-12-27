extends RefCounted
## One height per (x,z) keeps sight, collisions and the shared navigation
## grid in agreement on the galleries. The original Inspection is unchanged.
const NAMES := {
	"carnival":"Twisted Carnival", "archive":"Labyrinth of Shadows",
	"dollhouse":"Dollhouse", "void":"Void of Despair"
}
const POOLS := {
	"carnival":["carousel","glass","mirrors","marionette"],
	"archive":["labyrinth","chains","gauntlet"],
	"dollhouse":["threads","masks","babel","chains"],
	"void":["illusions","abyss","spiral","time","bone","whispers"]
}
const WINGS := {
	"carnival":["Bell Arcade","Mirror Gallery"],
	"archive":["Records","Audit"],
	"dollhouse":["Nursery","Sewing Room"],
	"void":["Recovery Shelf","Broken Span"]
}
const DESCRIPTIONS := {
	"carnival":"Pass the hanging canvas, turn through the arcade and return beneath the stage lights.",
	"archive":"Read the index. Take the two routes through staggered stacks beyond the reading room.",
	"dollhouse":"Work beneath the dolls. Carry each seal past the giant spools in the side rooms.",
	"void":"Cross the outer causeways under the eclipse. Stay between the brass edges of the span."
}
const WIDTH := {"carnival":17,"archive":19,"dollhouse":18,"void":16}
const TINT := {"carnival":"ffa678","archive":"adc8d5","dollhouse":"ffd5ad","void":"90bcd5"}
const HEIGHT := 2.8
const RUN := 7.0
const LANDING := 2.25
const EXTENSION := 6
const GATE_WIDTH := 2.7
const CONTACTS := 4
const APERTURE := 8.5
const FLOORS := {
	"carnival":["Fly Loft","Pump House"],
	"archive":["Index Bridge","Flooded Vault"],
	"dollhouse":["Puppet Loft","Dye Cellar"],
	"void":["Bone Walk","Burial Trench"]
}
const ENTRY := Vector3(0,0,12.5)


static func draw(id: String, seed_value: int, stream: RandomNumberGenerator) -> Array:
	var pool: Array = POOLS[id].duplicate()
	var first: String = pool.pop_at(posmod(seed_value-1,pool.size()))
	var selection := [first]
	# Always include a listening exercise between the more precise Void crossings.
	if id == "void" and pool.has("whispers"):
		pool.erase("whispers")
		selection.append("whispers")
	while selection.size() < 3:
		selection.append(pool.pop_at(stream.randi_range(0,pool.size()-1)))
	return selection


static func signs(id: String, seed_value: int) -> Array[int]:
	var left_first := (seed_value + NAMES.keys().find(id)) % 2 == 1
	var sides: Array[int] = [-1,1]
	if not left_first:
		sides.reverse()
	return sides


static func landing(id: String, side: int) -> Vector3:
	return Vector3(side*(WIDTH[id]+3.4),-side*HEIGHT,0)


static func route(id: String, side: int) -> Array[Vector3]:
	var lane := side * (12.0 + float(WIDTH[id])) * 0.5
	return [Vector3(lane,0,-APERTURE),landing(id,side),Vector3(lane,0,APERTURE),ENTRY]


static func barricade(id: String, side: int) -> Rect2:
	var lane := side * (12.0 + float(WIDTH[id])) * 0.5
	return Rect2(lane-GATE_WIDTH*0.5,-0.16,GATE_WIDTH,0.32)


static func walls(id: String) -> Array[Rect2]:
	var regions: Array[Rect2] = []
	var end := float(WIDTH[id])
	for signum: float in [-1,1]:
		var inner := 11.5*signum
		for z in [-13.25,13.25]:
			regions.append(Rect2(inner-0.5,z-2.25,1.0,4.5))
		regions.append(Rect2(inner-0.5,-6,1.0,12.0))
		# The ramp starts behind the ends of the retaining wall. Leave a
		# generous turn at each end for a walking escort and a carried seal.
		regions.append(Rect2(signum*(end+0.4)-0.4,-7.5,0.8,15.0))
		var pier := (end-12.0-GATE_WIDTH)*0.5
		for x in [12.0+0.5*pier,end-0.5*pier]:
			var depth := 1.8 if id == "archive" else 1.15
			regions.append(Rect2(signum*x-0.5*pier,-depth*0.5,pier,depth))
	return regions
