extends RefCounted
## Presentation of the three active bays. Values are signed integers in
## fixed layouts. All countdowns are in milliseconds. -1 denotes no part.
const Third = preload("res://scripts/direct/third_devices.gd")
const Room = preload("res://scripts/direct/room.gd")
const Sounds = preload("res://scripts/direct/station_sounds.gd")
const Props = preload("res://scripts/trial_apparatus.gd")
const PARTS := ["vault","ritual","clock"]
const MASKS := {
	"vault":[[0,8001],[0,1],[0,120001],[-1,5],[-1,5],[-1,5],[0,2401],[-1,3],[0,871],
		[-1,5],[0,1],[0,63],[0,15],[-1,5],[0,5],[0,5],[0,5],[0,5],[0,5],[0,5],
		[-1,5],[-1,5],[-1,5],[-1,5],[-1,5],[-1,5],[-1,5],[-1,5]],
	"ritual":[[0,4],[0,4],[0,4],[0,4],[0,4],[0,5],[0,4],[0,8001],[-2,6],[0,120001],
		[0,10001],[-1,4],[-1,4],[0,2401],[0,8001],[-3142,3142],[0,9801],[0,1000000],
		[-1,4],[0,1651],[0,12001]],
	"clock":[[0,5],[0,5],[0,5],[0,5],[0,5],[0,5],[0,1000000],[-1,2],[0,9001],[-1,2],
		[0,2401],[-1,2],[0,10001],[0,1],[-1,5],[0,5001],[0,162001],[0,1],[0,251],
		[-1,5],[-1,5],[-1,5]],
}


static func _ms(seconds: float) -> int:
	return ceili(maxf(0.,seconds)*1000.)


static func _vault(game, s: TrialSet, actor: EyesSurvivor) -> PackedInt32Array:
	var c := s.cards
	var id := actor.get_instance_id() if actor!=null else 0
	var stock := 0
	var notes := 0
	var puppet = game.powers.witness
	var copy := -1
	if puppet!=null and puppet.forgery!=null:
		copy = Props.PropertyOffice.GOODS.find(puppet.forgery.mesh)
	for i in 6:
		if s.relic_available(i) and (actor!=null or (game.socket_warning_left<=0. and game.eye_sees(game.trial_world.shelf(i)+Vector3.UP*1.14))):
			stock |= 1<<i
	if actor!=null:
		for pin in c.held.values():
			notes |= 1<<pin
	var row := PackedInt32Array([_ms(c.shown),int(c.split),_ms(c.left),c.covered,c.requested,c.partner,
		_ms(c.warning),c.refused,_ms(c.refusal),s.carried_relic(id),int(c.inspecting.has(id)),stock,notes,copy])
	row.append_array(PackedInt32Array(c.rack))
	row.append_array(PackedInt32Array(s.vault_cradles))
	var near: bool = game.trial_world.sees_desk(actor) if actor!=null else game.socket_warning_left<=0. and game.eye_sees(Props.VAULT_DESK+Vector3.UP*2.35)
	for i in 4:
		var revealed := s.vault_cradles[i]>=0 or bool(notes&(1<<i)) or (near and c.seen(i))
		row.append(s.vault_targets[i] if revealed else -1)
	return row


static func _ritual(game, s: TrialSet, eye: bool, bodies: Array) -> PackedInt32Array:
	var v := s.vigil
	# -2 is deliberately ambiguous on the Eye view. The rack and carrier
	# can both be out of sight. A seat is only sent with a visible body.
	var carrier := -1
	if s.ember_owner!=0:
		carrier = -2
		for pose in bodies:
			if game.actors[pose[0]].get_instance_id()==s.ember_owner:
				carrier = pose[0]
				break
	elif eye and (game.socket_warning_left>0. or not game.eye_sees(Props.EMBER_POSITION+Vector3.UP*1.3)):
		carrier = -2
	var row := PackedInt32Array(s.ritual_sequence)
	row.append_array(PackedInt32Array([s.ritual_index,s.ritual_bank,_ms(s.ritual_hold),carrier,_ms(v.left),
		0 if eye else _ms(v.read_left),-1 if eye else v.marked,v.threatened,_ms(v.opening),_ms(v.turning),
		roundi(wrapf(v.start_angle,-PI,PI)*1000.),_ms(v.approach),v.passage,v.smoke,_ms(v.spent),_ms(game.director.mourning)]))
	return row


static func _clock(s: TrialSet) -> PackedInt32Array:
	var g := s.gears
	var row := PackedInt32Array(s.clock_hands)
	row.append_array(PackedInt32Array(s.clock_target))
	row.append_array(PackedInt32Array([g.version,g.pin,_ms(g.grip),g.warned,_ms(g.warning),g.reversed_lever,
		_ms(g.remaining),int(g.covered),g.example,_ms(g.preview_left),_ms(g.left),int(g.assisted),_ms(s.clock_cooldown)]))
	row.append_array(PackedInt32Array(g.saved if not g.saved.is_empty() else [-1,-1,-1]))
	return row


static func pack(game, slot: int, bodies: Array, sounds: Sounds) -> Dictionary:
	var s: TrialSet = game.director.trial_set
	var bays := Room.layout(s)
	var eye := slot==Room.EYE
	var actor: EyesSurvivor = null if eye else game.actors[slot]
	var info := {"bays":bays,"sounds":sounds.pack(game.elapsed,eye)}
	if actor!=null and game.trial_world._valid(actor):
		var hint: String = game.trial_world.hint(actor)
		if not hint.is_empty():
			info.hint = hint
		info.merge(game.trial_world.readout(actor))
	if bays[0]==1:
		info.vault = _vault(game,s,actor)
	if bays[1]==1:
		info.ritual = _ritual(game,s,eye,bodies)
	if bays[2]==1:
		info.clock = _clock(s)
	Third.pack(info,game,actor,bodies)
	return info


static func _ranges(row, limits: Array) -> bool:
	if not row is PackedInt32Array or row.size()!=limits.size():
		return false
	for i in limits.size():
		if row[i]<limits[i][0] or row[i]>limits[i][1]:
			return false
	return true


static func _unique(row: PackedInt32Array, start: int, count: int) -> bool:
	var mask := 0
	for i in range(start,start+count):
		if row[i]<0:
			continue
		var bit := 1<<row[i]
		if mask&bit:
			return false
		mask |= bit
	return true


static func _legal_vault(row: PackedInt32Array, eye: bool) -> bool:
	if not _unique(row,14,6) or not _unique(row,24,4):
		return false
	if eye and (row[9]!=-1 or row[10] or row[12]):
		return false
	if (row[4]<0)!=(row[5]<0) or (row[4]>=0 and row[4]==row[5]):
		return false
	if row[9]<0 and row[10] or row[9]>=0 and row[11]&(1<<row[9]):
		return false
	for i in 4:
		var banked := row[20+i]
		var clue := row[24+i]
		var pinned := bool(row[12]&(1<<i))
		if banked>=0:
			if clue!=banked or row[11]&(1<<banked) or pinned or row[9]==banked:
				return false
		elif pinned:
			if clue<0:
				return false
		elif clue>=0 and (row[0]<=0 or (row[1]!=0 and ((i<2)!=(row[0]>4000)))):
			return false
	return true


static func valid(info, slot: int, count: int, visible: Dictionary) -> bool:
	if not info is Dictionary or not info.get("bays") is PackedByteArray or info.bays.size()!=3:
		return false
	var eye := slot==Room.EYE
	if not Sounds.valid(info.get("sounds"),info,eye):
		return false
	for key in info:
		if key not in PARTS and key not in Third.NAMES and key not in ["bays","sounds"] and (eye or key not in ["hint","board","score"]):
			return false
	for key in ["hint","board"]:
		if info.has(key) and (not info[key] is String or info[key].length()>256):
			return false
	if info.has("board")!=info.has("score") or (info.has("score") and not info.score is bool):
		return false
	for i in 3:
		var key: String = PARTS[i]
		var third_key: String = Third.NAMES[i]
		if info.bays[i]>2 or (info.bays[i]==1)!=info.has(key) or (info.bays[i]==2)!=info.has(third_key):
			return false
		if info.has(key) and not _ranges(info[key],MASKS[key]):
			return false
		if info.has(third_key) and not _ranges(info[third_key],Third.MASKS[third_key]):
			return false
	if info.has("vault") and not _legal_vault(info.vault,eye):
		return false
	if info.has("ritual"):
		var r: PackedInt32Array = info.ritual
		if not _unique(r,0,5) or r[6]!=r[5]-r[5]%2 or r[8]>=count or (r[8]>=0 and not visible.has(r[8])):
			return false
		if eye and (r[10] or r[11]!=-1) or not eye and r[8]==-2:
			return false
		if r[8]==slot and slot>=0 and info.has("vault") and info.vault[9]>=0:
			return false
	if info.has("clock"):
		var c: PackedInt32Array = info.clock
		if (c[19]<0)!=(c[20]<0) or (c[19]<0)!=(c[21]<0):
			return false
	return Third.valid(info,slot,count,visible)
