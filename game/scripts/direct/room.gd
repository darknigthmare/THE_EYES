extends RefCounted
## A listen host occupies survivor seat zero. Only the server allocates
## seats, owns the reconnect tickets and decides when the roster is locked.
const Lobby = preload("res://scripts/observance_rules.gd")
const VERSION := "eyes-09|observatory-12|roster-2"
const CONTRACTS := ["first","second","third","mix"]
const BAYS := ["silent","echoes","relay"]
const HOST := 1
const EYE := -1
const ABSENT := -2
const RESERVE_SECONDS := 60.0
const MAX_PEERS := 7
const PORT := 34971
const MAX_SEQUENCE_GAP := 128
const RATES := {"ready":2,"move":20,"act":8,"beat":5,"socket":4}
const ACTIONS := ["use","reverse","reset_trial","stop","drop","ability","echo","repeat","leave","jump","signal",
	"lamp","tool","swap","dress","plate","focus","summon","witness","blackout","mechanism","cycle","socket"]
var contract := "first"
var count := 5
var locked := false
var finished := false
var invitation := ""
var match_id := ""
var seats := {}
var owners := {}
var generation := 0


static func secret(bytes: int) -> String:
	return Crypto.new().generate_random_bytes(bytes).hex_encode()


static func allowed_address(address: String) -> bool:
	# A private playtest never listens on every interface or dials a hostname.
	if not address.is_valid_ip_address() or ":" in address:
		return false
	var fields := address.split(".")
	if fields.size()!=4:
		return false
	for field in fields:
		if field!=str(int(field)) or int(field)<0 or int(field)>255:
			return false
	if int(fields[3]) in [0,255]:
		return false
	return address=="127.0.0.1" or fields[0]=="10" or (fields[0]=="192" and fields[1]=="168") or (
		fields[0]=="172" and int(fields[1])>=16 and int(fields[1])<=31)


# Three public fixture families. The match seed and puzzle streams never
# cross the join boundary, even when the host shuffles the three bays.
static func layout(trials: TrialSet) -> PackedByteArray:
	var bays := PackedByteArray()
	for key in BAYS:
		bays.append(TrialSet.SLOT_VARIANTS[key].find(trials.trial_for_slot(key)))
	return bays


static func accepts(id: String, bays: PackedByteArray) -> bool:
	if not id in CONTRACTS or bays.size()!=3:
		return false
	for variant in bays:
		if variant>2 or (id!="mix" and variant!=CONTRACTS.find(id)):
			return false
	return true


static func rules(size: int, code: int, id := "first", bays := PackedByteArray()) -> Dictionary:
	var data := Lobby.preset("custom",code)
	data.count = size
	data.contract = id
	if id=="mix" and accepts(id,bays):
		for i in 3:
			data.trials.append(TrialSet.SLOT_VARIANTS[BAYS[i]][bays[i]])
	return data


func _init(size := 5, selected := "first") -> void:
	contract = selected
	count = clampi(size,5,7)
	invitation = secret(8)
	match_id = secret(12)


func slot_of(peer: int) -> int:
	return owners.get(peer,ABSENT)


func online(slot: int) -> bool:
	return seats.has(slot) and seats[slot].peer>0 and seats[slot].confirmed


func _available(role: String) -> int:
	if role=="eye":
		return ABSENT if seats.has(EYE) else EYE
	for slot in range(1,count):
		if not seats.has(slot):
			return slot
	return ABSENT


func admit(peer: int, request: String, now: float) -> String:
	if finished or peer<=HOST or owners.has(peer) or request.length()>180:
		return "Session unavailable."
	# Fixed fields keep authentication independent of scene paths, raw
	# object deserialization and player-supplied names.
	var fields := request.split("/")
	if fields.size()!=4 or fields[0]!=VERSION:
		return "Incompatible playtest version."
	if fields[1]!=invitation or invitation.is_empty():
		return "Check the invitation code."
	var role: String = fields[2]
	if role not in ["eye","survivor"]:
		return "Unknown role."
	var ticket: String = fields[3]
	var slot := ABSENT
	if locked:
		if ticket.length()!=48:
			return "This observance has already started."
		for key in seats:
			var seat: Dictionary = seats[key]
			if seat.ticket==ticket and seat.peer==0 and seat.expires>now and role==seat.role:
				slot = key
		if slot==ABSENT:
			return "The seat is occupied or the return ticket has expired."
	else:
		slot = _available(role)
		if slot==ABSENT:
			return "This role has no open seat."
	generation += 1
	var reservation: float = seats[slot].expires if locked else 0.0
	seats[slot] = {"role":role,"peer":peer,"ticket":ticket if locked else secret(24),
		"epoch":generation,"ready":locked,"expires":reservation,"confirmed":false,"streams":{}}
	owners[peer] = slot
	return ""


func confirm(peer: int, now: float) -> bool:
	var slot := slot_of(peer)
	if slot==ABSENT or finished or seats[slot].confirmed:
		return false
	if locked and now>=seats[slot].expires:
		return false
	seats[slot].confirmed = true
	return true


func leave(peer: int, now: float) -> int:
	var slot := slot_of(peer)
	if slot==ABSENT:
		return ABSENT
	owners.erase(peer)
	if locked:
		var seat: Dictionary = seats[slot]
		if seat.confirmed:
			seat.expires = now+RESERVE_SECONDS
		seat.peer = 0
		seat.confirmed = false
		seat.streams.clear()
	else:
		seats.erase(slot)
	return slot


func can_begin() -> bool:
	if locked or finished or seats.is_empty():
		return false
	for seat in seats.values():
		if not seat.confirmed or not seat.ready:
			return false
	return true


func begin() -> bool:
	if not can_begin():
		return false
	locked = true
	return true


# Nothing here identifies an address, peer, invite or reconnect credential.
func roster() -> Dictionary:
	var entries := []
	for i in range(-1,count):
		var state := "host" if i==0 else "AI"
		if online(i):
			state = "ready" if seats[i].ready else "joined"
		entries.append(state)
	return {"count":count,"contract":contract,"entries":entries,"locked":locked,"can_begin":can_begin()}


func welcome(peer: int) -> Dictionary:
	var slot := slot_of(peer)
	if not online(slot):
		return {}
	var seat: Dictionary = seats[slot]
	return {"match":match_id,"contract":contract,"slot":slot,"ticket":seat.ticket,"epoch":seat.epoch,"count":count}


func validate(peer: int, epoch: int, stream: String, seq: int, now: float) -> bool:
	var slot := slot_of(peer)
	if finished or not online(slot) or not RATES.has(stream) or (stream=="ready")==locked:
		return false
	var seat: Dictionary = seats[slot]
	if epoch!=seat.epoch or not is_finite(now):
		return false
	var history: Dictionary = seat.streams.get(stream,{"last":0,"times":[]})
	if seq<=history.last or seq-history.last>MAX_SEQUENCE_GAP:
		return false
	# A handled, well-formed submission must never become valid again later.
	history.last = seq
	seat.streams[stream] = history
	var window: Array = history.times
	while not window.is_empty() and now-float(window[0])>=0.99999:
		window.pop_front()
	if window.size()>=int(RATES[stream]):
		return false
	window.append(now)
	return true


func set_ready(peer: int, epoch: int, seq: int, value: bool, now: float) -> bool:
	if not validate(peer,epoch,"ready",seq,now):
		return false
	seats[slot_of(peer)].ready = value
	return true
