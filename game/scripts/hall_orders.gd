extends RefCounted
## Only the apparatus can offer one of these secondary results. The regular
## Eye power pays for it and keeps authority over cooldown and visibility.
const EFFECTS := {
	"fracture":["ARM GLASS","A marked pane will burst in 2.4s. The solid shield stays intact."],
	"reflect":["FALSE WAVE","A single reflected edge will arrive before the double wave."],
	"west":["WEST HORN","West horn armed. The next wave takes 3.4s."],
	"east":["EAST HORN","East horn armed. The next wave takes 4.6s."],
}


static func target(game, power: String, at: Vector3) -> String:
	if game.hall==null or game.inspection==null or game.inspection.travelling or game.director.phase!="hunt":
		return ""
	if game.hall.works==null or game.hall.rules!=game.director.annex or game.hall.rules.completed:
		return ""
	var choice: String = game.hall.works.target(power,game.hall.to_local(at))
	return choice if EFFECTS.has(choice) else ""
