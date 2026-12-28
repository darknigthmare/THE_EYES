extends RefCounted
## A bounded, local map of what this participant could observe. It cannot
## drive the simulation, identify another actor or reconstruct a secret.
## Store centimetres and milliseconds so a JSON round trip is lossless.

const MAX_FRAMES := 8192
const MAX_EVENTS := 512
const MAX_MS := 31536000000
const MAX_AREAS := 4
const STEP := 250
const PHASES := ["Preparing","Hunting","Door open","Workshop","Complete"]
const PERCEPTION := ["Out of sight","In sight","Protected","Incapacitated","Eliminated","Second Sight","Transferring","In practice"]
const ACTIONS := {
	"clutch":"Wheel locked","blind":"Shade drawn",
	"begin":"Entered the chamber","practice":"Practice began","hunt":"Hunt began","escape":"North door opened",
	"first_escape":"A survivor escaped","hunt_timeout":"Hunt expired","escape_timeout":"Door closed",
	"all_eliminated":"Last survivor fell","practice_completed":"Practice complete",
	"delivery":"Whisper delivered","relay_checkpoint":"Relay banked","vault_deposit":"Relic secured",
	"ritual_vessel":"Vessel lit","light_deposit":"Lamp aligned","strings_cut":"Rope cut","chime_strike":"Bell struck",
	"echo_error":"Incorrect glyph","vault_error":"Cradle refused the relic","ritual_error":"Ember returned",
	"vault_read":"Catalogue opened","vault_warn":"Transfer pending","vault_shift":"Shelves changed","vault_timeout":"Loans returned",
	"ritual_warn":"Wick in danger","ritual_timeout":"Vigil expired","ritual_veil":"Veil drawn",
	"ritual_snuff":"Wick extinguished","ritual_guard":"Wick protected","ritual_mourning":"Eye regen halved",
	"clock_error":"Wrong alignment","clock_reset":"Clock reset","clock_timeout":"Clock ran out",
	"clock_latch":"Clutch adjusted","clock_warn":"Inversion armed","clock_shift":"Lever changed","light_depleted":"Cell empty",
	"light_shiver":"Carrier shivered","strings_mark":"Chalk changed","strings_timeout":"Safety timer",
	"strings_shake":"Cages jolted","strings_error":"Rope jammed","chime_error":"Phrase lost","chime_warn":"Bell rail armed","chime_stop":"Bell rail stopped","chime_timeout":"Score expired","checkpoint":"Checkpoint secured","retry":"Section reset",
	"seal_1":"First seal broken","seal_2":"Second seal broken","seal_3":"Third seal broken",
	"seen":"Gaze acquired","hidden":"Contact broken","wound":"Wounded","impact":"Visible hit",
	"down":"Fell to the ground","up":"Rescued","out":"Eliminated","rescued":"Helped an ally",
	"return":"Returned from Second Sight","lost":"Entered Second Sight","crossing":"Entered the return passage",
	"blink":"Socket transfer","trap":"Plate armed","mark":"Survivor marked","summon":"Hunter summoned",
	"blackout":"Sector darkened","witness":"False Witness cast","cleared":"Trap disarmed",
	"dressed":"Dressing secured","relic":"Record recovered",
	"offer":"Route offered to the Eye","refusal":"Offer declined"
}
const IMPORTANT := ["begin","practice","hunt","escape","first_escape","hunt_timeout","escape_timeout","all_eliminated",
	"practice_completed","seal_1","seal_2","seal_3","lost","return","down","up","out","rescued","offer","refusal","relic","crossing"]
const PUBLIC := ["delivery","relay_checkpoint","vault_deposit","ritual_vessel","light_deposit","strings_cut","chime_strike",
	"vault_read","vault_warn","vault_shift","vault_timeout",
	"ritual_warn","ritual_timeout","ritual_veil","ritual_snuff","ritual_guard","ritual_mourning",
	"echo_error","vault_error","ritual_error","clock_error","clock_reset","clock_timeout","clock_latch","clock_warn","clock_shift","light_depleted","light_shiver","strings_mark","strings_timeout","strings_shake","strings_error","chime_error","chime_warn","chime_stop","chime_timeout"]
const TrialList = preload("res://scripts/practice_state.gd")
const Rules = preload("res://scripts/observance_rules.gd")
var data := {}
var frames: Array = []
var events: Array = []
var areas: Array = []
var interval := STEP
var next := 0
var eye := false
var stopped := false
var checkpoint := 0
var errors := 0
var travelling := false
var pressure := false
var last_seen := false
var last_time := {}
var area := 0
var floor_id := ""


func begin(game) -> void:
	eye = game.mode=="eye"
	data = {"version":1,"contract":game.contract,"role":game.session_mode,"seed":game.seed_value,
		"pace":roundi(game.practice_pace*100),"frames":frames,"events":events,"areas":areas}
	if game.director.is_practice():
		data.trial = game.practice_entry.trial_id
	mark(game.elapsed,"practice" if game.director.is_practice() else "begin")
	sample(game,true)


func mark(seconds: float, key: String) -> void:
	if stopped or not ACTIONS.has(key):
		return
	var tick := clampi(roundi(seconds*1000),0,MAX_MS)
	if not events.is_empty():
		tick = maxi(tick,events[-1][0])
	if key not in IMPORTANT and tick-int(last_time.get(key,-10000))<700:
		return
	last_time[key] = tick
	if events.size()>=MAX_EVENTS:
		data.condensed = true
		var discard := 1
		while discard<events.size()-1 and events[discard][1] in IMPORTANT:
			discard += 1
		events.remove_at(discard)
	events.append([tick,key])


func observe(game, kind: String, payload: Dictionary) -> void:
	if stopped:
		return
	if kind=="phase" and payload.phase in ["hunt","escape"]:
		mark(game.elapsed,payload.phase)
	elif kind=="seal":
		mark(game.elapsed,"seal_%d"%payload.completed)
	elif kind=="lever":
		mark(game.elapsed,"clutch" if payload.index==0 else "blind")
	elif kind=="power" and eye:
		mark(game.elapsed,payload.power)
	elif kind in PUBLIC and not eye:
		mark(game.elapsed,kind)
	elif kind=="squad_revived" and payload.helper_id==game.player.get_instance_id():
		mark(game.elapsed,"rescued")
	elif payload.get("actor_id",0)==game.player.get_instance_id():
		mark(game.elapsed,{"squad_downed":"down","squad_revived":"up","squad_eliminated":"out"}.get(kind,""))


func _layout(game) -> void:
	var id := "observatory" if game.hall==null else str(game.hall.rules.trial_id)
	if id==floor_id or areas.size()>=MAX_AREAS:
		return
	floor_id = id
	checkpoint = 0
	errors = 0
	area = areas.size()
	var width := 27
	var depth := 24
	var walls := []
	if game.hall==null:
		walls.append([-265,-265,530,530])
		for x in [-900,900]:
			for z in [-650,650]:
				walls.append([x-360,z-40,720,80])
	else:
		depth = 15
		width = game.hall.passage.width if game.hall.passage!=null else 11
		for rect: Rect2 in game.hall.cover:
			walls.append([roundi(rect.position.x*100),roundi(rect.position.y*100),roundi(rect.size.x*100),roundi(rect.size.y*100)])
	areas.append([id,width,depth,walls])


func _state(game) -> int:
	if game.director.is_practice():
		return 7
	if eye:
		if game.socket_warning_left>0 or game.director.phase=="preparation":
			return 6 if game.socket_warning_left>0 else 2
		return int(pressure)
	if game.punishment:
		return 5
	if game.player.eliminated:
		return 4
	if game.player.downed:
		return 3
	if game.socket_warning_left>0:
		return 6
	if game.player.respawn_shield>0.0 or game.director.phase=="preparation":
		return 2
	return int(game.player_seen)


func sample(game, force := false) -> void:
	if stopped:
		return
	var tick := clampi(roundi(game.elapsed*1000),0,MAX_MS)
	if tick<next and not force:
		return
	if frames.size()>=MAX_FRAMES:
		# A long Workshop attempt can run for hours. Retain the whole route
		# at progressively lower temporal resolution, including its start.
		for i in MAX_FRAMES/2:
			frames[i] = frames[i*2]
		frames.resize(MAX_FRAMES/2)
		interval *= 2
		data.condensed = true
	next = tick+interval
	_layout(game)
	if game.hall!=null:
		var passing: bool = game.inspection!=null and game.inspection.travelling
		if passing and not travelling:
			mark(game.elapsed,"crossing")
		travelling = passing
		if not eye and not passing:
			var rules = game.hall.rules
			if rules.stage>checkpoint and not rules.completed:
				mark(game.elapsed,"checkpoint")
			if rules.errors>errors:
				mark(game.elapsed,"retry")
			checkpoint = rules.stage
			errors = rules.errors
	var pose := _state(game)
	if last_seen!=(pose==1):
		if not force and pose in [0,1,2,6]:
			mark(game.elapsed,"seen" if pose==1 else "hidden")
		last_seen = pose==1
	var socket: int = game.director.eye_socket
	var point: Vector3 = game.socket_points[socket] if eye else game.player.global_position
	if game.hall!=null:
		point = game.hall.to_local(point)
	if not eye and game.punishment:
		point = Vector3.ZERO
	var facing: Vector3 = game.eye_forward if eye else -game.player.global_basis.z
	var bearing := roundi(rad_to_deg(atan2(facing.x,-facing.z)))
	var gauge := clampi(roundi(game.director.terror if eye else game.player.gaze),0,100)
	var health := clampi(roundi(game.director.energy if eye else game.player.health),0,100)
	var phase: int = ["preparation","hunt","escape","practice","ended"].find(game.director.phase)
	var frame := [tick,roundi(point.x*100),roundi(point.z*100),health,gauge,socket,pose,area,bearing,maxi(0,phase)]
	if not frames.is_empty() and tick<=frames[-1][0]:
		frame[0] = frames[-1][0]
		frames[-1] = frame
	else:
		frames.append(frame)


func finish(game, reason: String) -> Dictionary:
	if not stopped:
		sample(game,true)
		mark(game.elapsed,reason)
		stopped = true
	return data


static func _integer(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and is_finite(value) and value>=low and value<=high and floorf(value)==value


static func valid(track: Variant) -> bool:
	if not track is Dictionary or not _integer(track.get("version"),1,1) or not track.get("contract") is String:
		return false
	if track.get("contract") not in Rules.CARDS and track.get("contract")!="practice":
		return false
	if track.get("role") not in ["survivor","squad","practice","eye"] or not _integer(track.get("seed"),1,999999) or not _integer(track.get("pace"),50,100):
		return false
	if track.role=="practice" and track.get("trial") not in TrialList.TRIAL_IDS:
		return false
	if not track.get("frames") is Array or track.frames.is_empty() or track.frames.size()>MAX_FRAMES or not track.get("events") is Array or track.events.is_empty() or track.events.size()>MAX_EVENTS:
		return false
	if not track.get("areas") is Array or track.areas.is_empty() or track.areas.size()>MAX_AREAS or not track.get("condensed",false) is bool:
		return false
	for layout in track.areas:
		if not layout is Array or layout.size()!=4 or (layout[0]!="observatory" and layout[0] not in TrialList.TRIAL_IDS):
			return false
		if not _integer(layout[1],1,100) or not _integer(layout[2],1,100) or not layout[3] is Array or layout[3].size()>256:
			return false
		for wall in layout[3]:
			if not wall is Array or wall.size()!=4:
				return false
			for i in 4:
				if not _integer(wall[i],-16000 if i<2 else 0,16000):
					return false
	var stamp := -1
	for frame in track.frames:
		if not frame is Array or frame.size()!=10 or not _integer(frame[0],stamp+1,MAX_MS):
			return false
		stamp = frame[0]
		if not _integer(frame[1],-16000,16000) or not _integer(frame[2],-16000,16000) or not _integer(frame[3],0,100) or not _integer(frame[4],0,100):
			return false
		if not _integer(frame[5],0,3) or not _integer(frame[6],0,7) or not _integer(frame[7],0,track.areas.size()-1) or not _integer(frame[8],-180,180) or not _integer(frame[9],0,4):
			return false
	var prior := 0
	for entry in track.events:
		if not entry is Array or entry.size()!=2 or not _integer(entry[0],prior,stamp) or not entry[1] is String or not ACTIONS.has(entry[1]):
			return false
		prior = entry[0]
	return true
