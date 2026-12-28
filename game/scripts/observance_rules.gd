extends RefCounted
## Local lobby drafts. Only validated, copied scalar data crosses into the
## director. A preset can choose a trial ID but never a resource or script.

const Trials = preload("res://scripts/trial_set.gd")
const Realms = Trials.Realm
const NAMES := {
	"classic":"Classic","campaign":"The Missing Names","endless":"Endless Observance",
	"custom":"Custom Observance","training":"The Eye's Apprenticeship"
}
const CARDS := {
	"first":"First Observance","second":"Second Observance","third":"Third Observance",
	"mix":"Seeded Mix","inspection":"The Inspection","carnival":"Twisted Carnival",
	"archive":"Labyrinth of Shadows","dollhouse":"Dollhouse","void":"Void of Despair"
}
const CHAPTERS := ["carnival","archive","dollhouse","void"]
const ENDLESS := ["mix","carnival","archive","inspection","dollhouse","void"]
const FIELDS := ["format","kind","seed","count","eye","contract","trials","difficulty",
	"hunt","recovery","assist","temptation","stage"]
const MAX_PRESET_BYTES := 2048
const PREP := 25
const ESCAPE := 90
const MAX_STAGE := 999999

var draft := {}
var confirmed := {}


static func preset(kind: String, seed_value: int, stage := 1) -> Dictionary:
	var data := {"format":1,"kind":kind,"seed":seed_value,"count":6,"eye":"ai",
		"contract":"mix","trials":[],"difficulty":"standard","hunt":720,
		"recovery":"rescue","assist":"normal","temptation":false,"stage":stage}
	match kind:
		"campaign":
			data.count = 5
			data.difficulty = "story"
			data.assist = "guide"
			if stage in range(1,5):
				data.contract = CHAPTERS[stage-1]
		"endless":
			data.count = 5
			data.contract = ENDLESS[posmod(stage-1,ENDLESS.size())]
			data.hunt = 600-45*tier(data)
		"training":
			data.count = 1
			data.contract = "first"
			data.eye = "human"
			data.recovery = "final"
			data.assist = "guide"
	return data


static func tier(data: Dictionary) -> int:
	return clampi(data.stage-1,0,4) if data.get("kind") == "endless" else 0


static func match_seed(data: Dictionary) -> int:
	# A stable, full-period stride separates successive sets. The base seed
	# remains on the regroup screen so a run can be reproduced.
	if data.kind != "endless":
		return data.seed
	return 1+posmod(int(data.seed)-1+(int(data.stage)-1)*7919,999999)


static func session(data: Dictionary) -> String:
	if data.eye == "human":
		return "eye"
	return "survivor" if data.count == 1 else "squad"


static func options(contract: String, index: int) -> Array:
	if Realms.POOLS.has(contract):
		return Realms.POOLS[contract].duplicate()
	if contract == "inspection":
		return Trials.Annex.IDS.duplicate()
	if contract == "mix" and index in range(3):
		return Trials.SLOT_VARIANTS.values()[index].duplicate()
	return []


static func problem(data: Dictionary) -> String:
	if data.size() != FIELDS.size() or not data.has_all(FIELDS):
		return "Missing or unexpected lobby fields."
	for key in ["format","seed","count","hunt","stage"]:
		if typeof(data[key]) != TYPE_INT:
			return "Whole numbers only for "+key+"."
	for key in ["kind","eye","contract","difficulty","recovery","assist"]:
		if typeof(data[key]) != TYPE_STRING:
			return "Invalid text for "+key+"."
	if data.format != 1 or not NAMES.has(data.kind):
		return "This edition cannot read that rule set."
	if not Trials.valid_practice_seed(data.seed):
		return "Choose a seed from 1 to 999999."
	if data.stage < 1 or data.stage > MAX_STAGE:
		return "Invalid chapter or set."
	if data.eye not in ["human","ai"] or data.difficulty not in ["story","standard","ruthless"]:
		return "Select a controller and difficulty."
	if data.count not in [1,4,5,6,7]:
		return "Choose a lone survivor or four to seven survivors."
	if data.eye == "human" and data.count == 1 and data.kind != "training":
		return "The seated Eye needs at least four AI survivors."
	if data.eye == "ai" and data.count == 4:
		return "An AI Eye needs one survivor or a squad of five to seven."
	if not CARDS.has(data.contract):
		return "Unknown map or trial pool."
	if data.hunt < 360 or data.hunt > 900 or data.hunt%15 != 0:
		return "Set a hunt of 360 to 900 seconds, in 15-second steps."
	if data.assist not in ["normal","guide"] or typeof(data.temptation) != TYPE_BOOL:
		return "Choose Normal or Guided play and a valid offer rule."
	if data.temptation and data.eye != "ai":
		return "Only a human survivor can consent to an offer."
	if data.recovery not in ["rescue","punishment","final"]:
		return "Choose a recovery rule."
	if data.recovery == "rescue" and session(data) != "squad":
		return "Rescue requires a squad with a human leader."
	if data.recovery == "punishment" and session(data) != "survivor":
		return "The punishment room is for a lone survivor."
	if typeof(data.trials) != TYPE_ARRAY:
		return "Invalid trial list."
	if not data.trials.is_empty():
		if data.trials.size() != 3:
			return "Pick three compatible trials or use the complete map pool."
		var seen := {}
		for i in 3:
			var id = data.trials[i]
			if typeof(id) != TYPE_STRING or id not in options(data.contract,i):
				return "Trial %d does not fit this map and bay." % (i+1)
			if seen.has(id):
				return "Each seal needs a different trial."
			seen[id] = true
		if data.contract == "void" and not seen.has("whispers"):
			return "The Void needs Whispers between its crossings."
	if data.kind == "custom":
		return "" if data.stage == 1 else "A custom match has one set."
	if data.kind == "classic":
		if data.count < 5 or data.stage != 1:
			return "Classic needs five to seven survivors."
		var classic := preset("classic",data.seed)
		classic.count = data.count
		classic.contract = data.contract
		classic.difficulty = data.difficulty
		return "" if data == classic else "Use Custom to alter Classic rules."
	if data.kind in ["training","campaign"] and data.stage > 4:
		return "This chapter is not in the register."
	return "" if data == preset(data.kind,data.seed,data.stage) else "This mode uses its published rules."


func revise(data: Dictionary) -> void:
	if draft != data:
		confirmed.clear()
		draft = data.duplicate(true)


func ready_up() -> String:
	confirmed.clear()
	var error := problem(draft)
	if error.is_empty():
		confirmed = draft.duplicate(true)
	return error


func accepted() -> Dictionary:
	if confirmed.is_empty() or confirmed != draft or not problem(draft).is_empty():
		return {}
	return confirmed.duplicate(true)


static func decode(text: String) -> Dictionary:
	if text.length() > MAX_PRESET_BYTES or text.to_utf8_buffer().size() > MAX_PRESET_BYTES:
		return {"error":"Preset exceeds 2 KiB."}
	var parser := JSON.new()
	if parser.parse(text) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return {"error":"Expected a JSON object."}
	var data: Dictionary = parser.data
	if data.get("kind") != "custom":
		return {"error":"Only Custom rules can be imported."}
	# JSON numbers arrive as floats. Refuse fractional values, exponents
	# outside the lobby's range, booleans and numeric-looking strings.
	for key in ["format","seed","count","hunt","stage"]:
		var value = data.get(key)
		if typeof(value) != TYPE_FLOAT or not is_finite(value) or absf(value)>MAX_STAGE or value!=floorf(value):
			return {"error":"Invalid number for "+key+"."}
		data[key] = int(value)
	var error := problem(data)
	return {"error":error,"data":data if error.is_empty() else {}}
