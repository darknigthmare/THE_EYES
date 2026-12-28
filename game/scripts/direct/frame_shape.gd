extends RefCounted
## Check bounded server data before indexing client-side arrays or updating transforms.
const Clock = preload("res://scripts/whisper_clock.gd")
const Room = preload("res://scripts/direct/room.gd")
const Views = preload("res://scripts/direct/projection.gd")
const Kit = preload("res://scripts/field_kit.gd")


static func _num(value) -> bool:
	return (value is float or value is int) and is_finite(value) and absf(value)<1.0e7


static func _point(value) -> bool:
	return value is Vector3 and value.is_finite() and value.length_squared()<1.0e6


static func _angle(value) -> bool:
	return value is Vector2 and value.is_finite()


static func _index(value, count: int) -> bool:
	return value is int and value>=0 and value<count


static func _row(value, size_value: int) -> bool:
	return value is Array and value.size()==size_value


static func _world(data: Dictionary) -> bool:
	if not data.traps is Array or data.traps.size()>EyesArena.TRAP_POSITIONS.size():
		return false
	for row in data.traps:
		if not _row(row,4) or not _index(row[0],EyesArena.TRAP_POSITIONS.size()) or not _index(row[1],Views.PLATES.size()):
			return false
		if not _num(row[2]) or not _index(row[3],Views.Hazard.ORDER.size()):
			return false
	if not data.hunters is Array or data.hunters.size()>2:
		return false
	for row in data.hunters:
		if not _row(row,9) or not _index(row[0],Views.Hunter.KINDS.size()) or not _point(row[1]):
			return false
		if not _num(row[2]) or not _num(row[3]) or not row[4] is String or not _num(row[5]) or not _num(row[6]) or not row[8] is int:
			return false
		var pins = row[7]
		if not _row(pins,0) and (not _row(pins,3) or not _point(pins[0]) or not _point(pins[1]) or not pins[2] is bool or pins[0].distance_to(pins[1])<0.25):
			return false
	if not data.effects is Dictionary:
		return false
	if data.effects.has("iris"):
		var flash = data.effects.iris
		if not _row(flash,2) or not _num(flash[0]) or not flash[1] is bool:
			return false
		var duration := EyesArena.Ocular.CHARGE if flash[1] else EyesArena.Ocular.EFFORT
		if flash[0]<0 or flash[0]>data.time or data.time-flash[0]>duration+0.001 or data.opening>0.0:
			return false
	if data.effects.has("bell"):
		var bell = data.effects.bell
		if not _row(bell,2) or not _index(bell[0],1000000) or not _point(bell[1]):
			return false
		var at: Vector3 = bell[1]
		if at!=EyesArena.STATIONS.silent+Vector3.UP*1.6:
			if absf(at.x)>24.0 or absf(at.z)>24.0 or not is_equal_approx(at.y,1.2):
				return false
			if fmod(at.x,6.)!=0.0 or fmod(at.z,6.)!=0.0:
				return false
	if data.effects.has("dark"):
		var cut = data.effects.dark
		if not _row(cut,3) or not _point(cut[0]) or not _num(cut[1]) or not _num(cut[2]):
			return false
	if data.effects.has("impacts"):
		var impacts = data.effects.impacts
		if not impacts is Array or impacts.size()>7:
			return false
		for row in impacts:
			if not _row(row,2) or not _point(row[0]) or not row[1] is bool:
				return false
	if data.effects.has("witness"):
		var w = data.effects.witness
		if not _row(w,6) or not _point(w[0]) or not _num(w[1]) or not _num(w[2]) or not _num(w[3]) or not _index(w[4],8):
			return false
		if not _num(w[5]) or w[5]<0. or w[5]>1. or w[2]<0. or w[2]>w[3] or w[3]>10.01:
			return false
	return true


static func _motes(rows) -> bool:
	if not rows is Array or rows.size()>3:
		return false
	var seen := 0
	for row in rows:
		if not _row(row,2) or not _index(row[0],3) or not _point(row[1]):
			return false
		var bit := 1<<int(row[0])
		var at: Vector3 = row[1]
		var limit := preload("res://scripts/whisper_route.gd").FLOOR_LIMIT
		if (seen&bit)!=0 or at.y!=0.0 or absf(at.x)>=limit.x or absf(at.z)>=limit.y:
			return false
		seen |= bit
	return true


static func _eye(view) -> bool:
	if not view is Dictionary or not _num(view.get("energy")) or not _num(view.get("terror")) or not view.get("rage") is bool:
		return false
	if not _motes(view.get("motes")):
		return false
	var cmd = view.get("commands")
	if not cmd is Dictionary or not cmd.has_all(["phase","species","recovery","kind","rewind","trap","mark","summon","witness","blackout"]):
		return false
	if not cmd.get("cooldowns") is Dictionary or not _num(cmd.recovery) or cmd.species not in Views.Hunter.KINDS:
		return false
	for id in cmd.cooldowns:
		if not _num(cmd.cooldowns[id]):
			return false
	return (cmd.kind=="" or cmd.kind in Views.Hazard.ORDER) and cmd.trap is String and cmd.summon is String


static func _meter(row) -> bool:
	if _row(row,0):
		return true
	if not _row(row,5) or not row[4] is int or row[4] not in [-1,0,1,2]:
		return false
	const LIMITS := [Clock.CYCLE,1.0,Clock.GRACE,Clock.RING]
	for i in 4:
		if not _num(row[i]) or row[i]<0.0 or row[i]>LIMITS[i]+0.00001:
			return false
	return true


static func _survivor(team, own, count: int) -> bool:
	if not team is Dictionary or not own is Dictionary or team.get("order") not in ["follow","work","hold"] or not _index(team.get("humans"),128):
		return false
	if not team.get("signals") is Array or not _motes(team.get("motes")) or team.signals.size()>count:
		return false
	if not team.get("weights") is Array or team.weights.size()>count or not _num(team.get("brace")):
		return false
	for row in team.weights:
		if not _row(row,3) or not _index(row[0],count) or not _point(row[1]) or not row[2] is bool:
			return false
	if not _meter(own.get("meter")):
		return false
	var gear = own.get("gear")
	if not gear is Dictionary or not _index(gear.get("utility"),Kit.TOOLS.size()) or not _index(gear.get("supply"),3):
		return false
	if not gear.get("light") is bool or not gear.get("flying") is bool:
		return false
	for id in ["battery","dressing","ready","mask","recharge"]:
		if not _num(gear.get(id)) or gear[id]<0.0:
			return false
	for row in team.signals:
		if not _row(row,4) or not _index(row[0],count) or not _point(row[1]) or not _index(row[2],Kit.PINGS.size()) or not _num(row[3]):
			return false
	for id in ["hp","stamina","gaze","ability","power","protected","marked","bleed","rescue","seconds","signal","siphon","thread"]:
		if not _num(own.get(id)):
			return false
	if not own.get("winded") is bool or not own.get("seen") is bool or not own.get("cargo") is int or own.cargo not in [-1,0,1,2] or not own.get("lease") is int:
		return false
	if not own.get("alarm") is Dictionary or not own.get("hunter") is Dictionary or own.get("work") not in ["","exit","rescue","relay","dress","light_align","strings_cut"]:
		return false
	var cue = own.get("echo")
	if _row(cue,0):
		return true
	if not _row(cue,4) or not cue[0] is int or cue[0]<1 or not _index(cue[3],5):
		return false
	if not cue[1] is int or cue[1]<-1 or cue[1]>3 or not cue[2] is int or cue[2]<-2 or cue[2]>4:
		return false
	return cue[1]==-1 or cue[2] not in [-1,4]


static func valid(data: Dictionary, slot: int, count: int) -> bool:
	if not data.has_all(["time","deadline","phase","winner","reason","seals","progress","alive","socket","aim","opening","actors","traps","hunters","effects"]):
		return false
	var levers = data.get("levers")
	if not levers is Vector2 or not levers.is_finite() or levers!=levers.clamp(Vector2.ZERO,TrialDirector.RETURN):
		return false
	if data.phase not in Views.PHASES or data.winner not in ["","eye","survivors"] or not data.reason is String or not _index(data.seals,8):
		return false
	if not _index(data.alive,count+1) or not _num(data.time) or not _num(data.deadline) or not _index(data.socket,4) or not _num(data.opening) or data.opening<0 or data.opening>TrialDirector.OPENING+0.001 or not _angle(data.aim):
		return false
	if not data.progress is PackedFloat32Array or data.progress.size()!=3:
		return false
	for value in data.progress:
		if not is_finite(value) or value<0 or value>1:
			return false
	var eye := slot==Room.EYE
	if not data.actors is Array or data.actors.size()>count or not eye and data.actors.size()!=count:
		return false
	var seen := {}
	for entry in data.actors:
		if not _row(entry,5 if eye else 6) or not _index(entry[0],count) or seen.has(entry[0]):
			return false
		seen[entry[0]] = true
		if not _point(entry[1]) or not _point(entry[2]) or not _angle(entry[3]) or not _index(entry[4],128) or (not eye and not _point(entry[5])):
			return false
	if data.has("devices") and not Views.Stations.valid(data.devices,slot,count,seen):
		return false
	if not _world(data):
		return false
	if eye:
		if data.has("own") or data.has("team") or not _eye(data.get("eye")):
			return false
		return not data.has("devices") or data.devices.bays[0]==0 or data.eye.motes.is_empty()
	if data.has("eye") or not _survivor(data.get("team"),data.get("own"),count):
		return false
	if data.has("devices"):
		var active: PackedByteArray = data.devices.bays
		if active[0]!=0 and (data.own.cargo>=0 or not data.team.motes.is_empty() or not data.own.meter.is_empty()):
			return false
		if active[1]!=0 and not data.own.echo.is_empty():
			return false
		if active[2]!=0 and (data.own.work=="relay" or data.team.brace>0. or data.levers!=Vector2.ZERO):
			return false
	if (data.own.work=="")!=(data.own.lease==0):
		return false
	if data.own.work in Views.Referee.TOOLS_HELD:
		var action: String = "light" if data.own.work=="light_align" else "strings"
		if not data.has("devices") or not data.devices.has(action) or data.own.lease<=0 or data.own.seconds<0. or data.own.seconds>2.:
			return false
	return true
