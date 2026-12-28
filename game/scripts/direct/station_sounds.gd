extends RefCounted
## Short history of audible machinery. The index names a physical part,
## never an actor. Recent events survive a dropped update. A joining
## client sets the cursor without replaying the previous players' actions.
const KEEP := .65
const CAP := 6
const WIDTH := 5
const SOUNDS := {
	"vault_read":"vault","vault_note":"vault","vault_pickup":"vault","vault_deposit":"vault",
	"vault_error":"vault","vault_timeout":"vault","vault_warn":"vault","vault_shift":"vault",
	"ember_taken":"ritual","ritual_read":"ritual","ritual_mark":"ritual","ritual_vessel":"ritual",
	"ritual_ready":"ritual","ritual_error":"ritual","ritual_timeout":"ritual","ritual_snuff":"ritual",
	"ritual_guard":"ritual","ritual_warn":"ritual","ritual_veil":"ritual","ritual_mourning":"ritual",
	"clock_turn":"clock","clock_example":"clock","clock_latch":"clock","clock_release":"clock",
	"clock_warn":"clock","clock_shift":"clock","clock_reset":"clock","clock_timeout":"clock","clock_error":"clock",
	"light_pickup":"light","light_deposit":"light","light_shiver":"light",
	"strings_mark":"strings","strings_warn":"strings","strings_timeout":"strings","strings_shake":"strings",
	"strings_cut":"strings","strings_error":"strings",
	"chime_strike":"chimes","chime_error":"chimes","chime_warn":"chimes","chime_stop":"chimes",
	"chime_timeout":"chimes","damper":"chimes","chime_preview":"chimes","chime_runner":"chimes",
}
var serial := 0
var rows: Array[PackedInt32Array] = []
var times: Array[float] = []


func record(kind: String, data: Dictionary, now: float) -> void:
	if not SOUNDS.has(kind):
		return
	var i := 0
	var a := 0
	var b := 0
	match SOUNDS[kind]:
		"vault":
			i = data.get("cradle",0) if kind in ["vault_deposit","vault_error"] else data.get("relic",0)
			a = data.get("partner",data.get("deposited",int(data.get("split",false))))
		"ritual":
			i = data.get("vessel",-1)
			a = data.get("bank",0)
			b = data.get("progress",0)
			if kind=="ritual_veil":
				a = roundi(1000.*wrapf(data.angle,-PI,PI))
		"clock":
			i = data.get("lever",0)
			a = data.get("direction",int(data.get("active",data.get("held",false))))
			b = int(data.get("assist",data.get("bank",false)))
		"light":
			i = data.get("cell",data.get("x",0))
			a = data.get("z",0)
		"strings":
			i = data.get("rope",0)
			a = data.get("stage",0)
			b = int(data.get("marked",data.get("extension",false)))
		"chimes":
			i = data.get("bell",0)
			a = int(data.get("damped",false))
			b = int(data.get("banked",data.get("braked",false)))
	serial += 1
	rows.append(PackedInt32Array([serial,SOUNDS.keys().find(kind),i,a,b]))
	times.append(now)
	if rows.size()>CAP:
		rows.pop_front()
		times.pop_front()


func pack(now: float, eye: bool) -> PackedInt32Array:
	var heard := PackedInt32Array()
	for i in rows.size():
		if now-times[i]>KEEP:
			continue
		if eye and SOUNDS.keys()[rows[i][1]] in ["vault_note","ritual_mark","strings_mark"]:
			continue
		heard.append_array(rows[i])
	return heard


static func valid(rows_in, devices: Dictionary, eye: bool) -> bool:
	if not rows_in is PackedInt32Array or rows_in.size()%WIDTH or rows_in.size()>CAP*WIDTH:
		return false
	var last := 0
	for k in range(0,rows_in.size(),WIDTH):
		var id: int = rows_in[k+1]
		if rows_in[k]<=last or id<0 or id>=SOUNDS.size():
			return false
		last = rows_in[k]
		var kind: String = SOUNDS.keys()[id]
		var family: String = SOUNDS[kind]
		if not devices.has(family) or (eye and kind in ["vault_note","ritual_mark","strings_mark"]):
			return false
		var i: int = rows_in[k+2]
		var a: int = rows_in[k+3]
		var b: int = rows_in[k+4]
		match family:
			"vault":
				var cradled := kind in ["vault_deposit","vault_error"]
				if i<0 or i>(3 if cradled else 5) or a<0 or a>5 or b!=0:
					return false
			"ritual":
				if i< -1 or i>4 or b<0 or b>5:
					return false
				if kind=="ritual_veil":
					if a< -3142 or a>3142:
						return false
				elif a not in [0,2,4]:
					return false
			"clock":
				if i<0 or i>2 or b<0 or b>1 or a not in ([-1,1] if kind=="clock_turn" else [0,1]):
					return false
			"light":
				if kind=="light_shiver":
					if i< -5 or i>5 or a< -4 or a>4:
						return false
				elif i<0 or i>2:
					return false
			"strings":
				if i<0 or i>3 or a<0 or a>3 or b not in [0,1] or (kind=="strings_cut" and a==0):
					return false
			"chimes":
				if i<0 or i>3 or a not in [0,1] or b not in [0,1]:
					return false
	return true


func receive(game, data: PackedInt32Array, first: bool) -> void:
	for k in range(0,data.size(),WIDTH):
		if data[k]<=serial:
			continue
		serial = data[k]
		if first:
			continue
		var kind: String = SOUNDS.keys()[data[k+1]]
		var i := data[k+2]
		var a := data[k+3]
		var b := data[k+4]
		match SOUNDS[kind]:
			"vault":
				game._property_feedback(kind,{"relic":i,"cradle":i if i<4 else -1,"partner":a,"deposited":a,"split":a!=0})
			"ritual":
				game._vigil_feedback(kind,{"vessel":i,"bank":a,"angle":a*.001,"progress":b})
			"clock":
				if kind=="clock_error":
					game.soundscape.play("fail",1.,-11.)
				else:
					game._clock_feedback(kind,{"lever":i,"direction":a,"active":a!=0,"held":a!=0,"assist":b!=0,"bank":b!=0})
			"light":
				if kind=="light_shiver":
					game.soundscape.play_at("shiver",Vector3(i*6.,1.2,a*6.),1.,-14)
				else:
					game._third_trial_feedback(kind,{"cell":i,"lamp":i})
			"strings":
				game._third_trial_feedback(kind,{"rope":i,"stage":a,"extension":bool(b),"marked":bool(b)})
			"chimes":
				if kind=="chime_preview":
					var note: String = game.trial_world.third.keeper.note_key(i,true)
					game.soundscape.play_at(note,EyesThirdApparatus.CHIMES_DESK+Vector3.UP*1.93,1.,-14.)
				elif kind=="chime_runner" or kind=="chime_stop":
					var pos: Vector3 = game.director.trial_set.third.bells.position(i)+Vector3.UP*.26
					if kind=="chime_runner":
						game.soundscape.play_at("runner",pos,1.,-11.)
					else:
						game.soundscape.play_at("clamp",pos,.71,-12.)
						game._third_trial_feedback(kind,{"bell":i,"braked":bool(b)})
				else:
					game._third_trial_feedback(kind,{"bell":i,"damped":bool(a),"banked":bool(b)})
