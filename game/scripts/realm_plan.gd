extends RefCounted
## Compact, playable routes from the four realm families. Each has a central
## apparatus floor and two return loops. The original Inspection is unchanged.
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
const APERTURE := 8.5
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


static func route(id: String, side: int) -> Array[Vector3]:
	var lane := side * (11.5 + float(WIDTH[id])) * 0.5
	return [Vector3(lane,0,-APERTURE),Vector3(lane,0,APERTURE),ENTRY]


static func walls(id: String) -> Array[Rect2]:
	var regions: Array[Rect2] = []
	var end := float(WIDTH[id])
	for signum: float in [-1,1]:
		# x=11..12, with two five metre openings. Every footprint is used
		# for collision, path planning, occlusion and minimap display.
		var inner := 11.5*signum
		for z in [-13.25,13.25]:
			regions.append(Rect2(inner-0.5,z-2.25,1.0,4.5))
		regions.append(Rect2(inner-0.5,-6,1.0,12.0))
		match id:
			"carnival":
				regions.append(Rect2(signum*13.0-1.0,-2.4,2.0,4.8))
			"archive":
				for z in [-3.6,3.6]:
					regions.append(Rect2(signum*(13.5 if z < 0 else end-1.5)-1.5,z-0.45,3.0,0.9))
			"dollhouse":
				regions.append(Rect2(signum*(end-1.3)-1.3,-1.7,2.6,3.4))
			"void":
				for z in [-4.3,4.3]:
					regions.append(Rect2(signum*(end-0.5)-0.5,z-1.1,1.0,2.2))
	return regions
