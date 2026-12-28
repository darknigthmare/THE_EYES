extends RefCounted
## One short-lived object per match. Only accepted commands and committed
## world events enter this ledger. A prediction scores once per distinct
## survivor, and changing sockets alone is worth nothing.

var deal := "none"
var rescued := {}
var contested := {}
var predicted := {}
var sockets := {}
var seals: Array[String] = []
var mastered: Array[String] = []
var faults := {}
var crossed := false
var drops := 0
var helped := false
var recovery := false
var distracted := false
var settled := false

# Review-only counters. They never add merit and contain no locations or IDs.
var dwell := PackedFloat64Array([0.0,0.0,0.0,0.0])
var under_pressure := 0.0
var contested_trials := {}
var no_angle := 0
var no_subject := 0
var evaded := 0
var disarmed := 0


func watch(socket: int, delta: float, visible: bool) -> void:
	if settled or socket<0 or socket>=4 or delta<=0.0:
		return
	dwell[socket] += delta
	if visible:
		under_pressure += delta


func review() -> Dictionary:
	return {"dwell":Array(dwell).map(func(t): return roundi(t)),
		"pressure":roundi(under_pressure),"contested":contested_trials.size(),
		"no_angle":no_angle,"no_subject":no_subject,"evaded":evaded,"disarmed":disarmed}


func record_pressure(actor_id: int, socket: int, prediction := false) -> void:
	if settled:
		return
	contested[actor_id] = true
	sockets[socket] = true
	if prediction:
		predicted[actor_id] = true


func observe(kind: String) -> void:
	const FAILURES := {"echo_error":"echoes","vault_error":"vault","ritual_error":"ritual",
		"clock_error":"clock","clock_reset":"clock","clock_timeout":"clock","light_depleted":"light",
		"strings_error":"strings","chime_error":"chimes"}
	if FAILURES.has(kind):
		faults[FAILURES[kind]] = true


func seal(id: String, clean: bool) -> void:
	if settled or id in seals:
		return
	seals.append(id)
	if clean and not faults.has(id) and (id != "silent" or drops == 0):
		mastered.append(id)


func settle(rules: Dictionary, won: bool, eye: bool, identity: int, escaped: bool) -> Dictionary:
	if settled or rules.get("kind") in ["training","practice"]:
		return {}
	settled = true
	var rows := {}
	if eye:
		rows["Contested survivors"] = 4*mini(5,contested.size())
		rows["Additional sockets"] = 3*maxi(0,sockets.size()-1)
		rows["Trap predictions"] = 5*mini(3,predicted.size())
	else:
		rows["Shared seals"] = 6*seals.size()
		rows["Clean trials"] = 3*mastered.size()
		rows["Rescues"] = 7*mini(3,rescued.size())
		rows["Care"] = 4*int(helped)
		rows["Recovery"] = 4*int(recovery)
		rows["Diversion"] = 5*int(distracted)
		rows["Crossed the door"] = 4*int(escaped)
	rows["Team victory"] = 12*int(won)
	var total := 0
	var sources := {}
	for key in rows:
		if rows[key]>0:
			total += rows[key]
			sources[key] = rows[key]
	return {"sources":sources,"total":total,"kind":rules.get("kind","local"),
		"stage":rules.get("stage",1),"won":won,"eye":eye,"identity":identity,
		"rescues":rescued.size(),"mastered":mastered.duplicate(),"deal":deal,"escaped":escaped}
