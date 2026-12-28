extends RefCounted
## Compact public mechanics. Charge, copied clues and the current score
## are projected for one seat. The next cage and phrase stay on the host.
const Props = preload("res://scripts/third_apparatus.gd")
const NAMES := ["light","strings","chimes"]
const SOURCES := ["","lamp","refuge","shared"]
const MASKS := {
	"light":[[0,18001],[0,1],[0,3],[0,7],[0,100000],
		[-2,6],[0,100000],[0,2000],[-2,6],[0,100000],[0,2000],[-2,6],[0,100000],[0,2000]],
	"strings":[[0,3],[0,3],[0,3],[0,3],[0,3],[0,110001],[0,1],[-1,3],[0,6001],
		[0,2401],[0,751],[0,3001],[-1,3],[0,1],[0,2000],[0,2000],[0,2000],[0,2000]],
	"chimes":[[0,2],[0,3],[-1,3],[0,451],[0,501],[0,120001],[0,4001],[-1,3],
		[0,2401],[0,1351],[0,2501],[0,7001],[-1,3],[0,781],[0,1],[-1,3],[-1,3],[-1,3],[-1,3]],
}


static func _ms(seconds: float) -> int:
	return ceili(maxf(0.,seconds)*1000.)


static func _light(game, t: ThirdTrials, actor: EyesSurvivor, bodies: Array) -> PackedInt32Array:
	var id := actor.get_instance_id() if actor!=null else 0
	var lit := 0
	var cells := PackedInt32Array([_ms(t.exposure.get(id,0.)),int(t.shivered.has(id)),SOURCES.find(t.warmth.get(id,"")),0,_ms(t.charge_for(id))])
	for i in 3:
		# -1 means an available cell and -2 means no visible cell. Absent
		# objects and owners behind walls are indistinguishable to the Eye.
		var seat := -2
		var amount := 0
		var progress := 0
		if t.light_lit[i]:
			lit |= 1<<i
		elif t.cell_available(i):
			if actor!=null or game.eye_sees(Props.CELL_POSITIONS[i]+Vector3.UP*1.35):
				seat = -1
		else:
			var owner: int = t.light_cells.find_key(i)
			for pose in bodies:
				if game.actors[pose[0]].get_instance_id()==owner:
					seat = pose[0]
					amount = _ms(t.charge_for(owner))
					progress = _ms(t.light_holds.get(owner,{}).get("progress",0.))
					break
		cells.append_array(PackedInt32Array([seat,amount,progress]))
	cells[3] = lit
	return cells


static func _near(game, actor: EyesSurvivor, centre: Vector3) -> bool:
	var point := centre+Vector3.UP*2.35
	if actor==null:
		return game.eye_sees(point)
	# The start line is six metres behind the score. Do not copy
	# readable keys to the starting roster before it approaches.
	return game.trial_world._valid(actor) and actor.global_position.distance_squared_to(centre)<3.25*3.25 and game.has_sight(actor.target_point(),point)


static func _strings(game, t: ThirdTrials, actor: EyesSurvivor) -> PackedInt32Array:
	var copied: bool = actor!=null and game.trial_world.third.examined.get(actor.get_instance_id(),-1)==t.strings_stage
	var from: Vector3 = game.eye_origin() if actor==null else actor.global_position
	var open := t.clue_cover<=0. or from.z<Props.STRINGS_DESK.z-.32
	var offered := copied or (open and _near(game,actor,Props.STRINGS_DESK))
	var hint := t.strings_half+2*int(t.strings_curved) if offered and t.strings_stage<3 else -1
	var row := PackedInt32Array(t.strings_layout)
	row.append_array(PackedInt32Array([t.strings_stage,_ms(t.descent_left),int(t.bonus_used),t.chalk if actor!=null else -1,
		_ms(t.clue_cover),_ms(t.shake_warning),_ms(t.swing),_ms(t.strings_cooldown),hint,int(copied),0,0,0,0]))
	for work: Dictionary in t.strings_holds.values():
		var i: int = work.index
		if actor!=null or game.eye_sees(Props.ROPE_POSITIONS[i]+Vector3.UP):
			row[14+i] = maxi(row[14+i],_ms(work.progress))
	return row


static func _chimes(game, t: ThirdTrials, actor: EyesSurvivor) -> PackedInt32Array:
	var copied: bool = actor!=null and game.trial_world.third.keeper.readers.get(actor.get_instance_id(),-1)==t.chimes_phrase
	var offered := copied or _near(game,actor,Props.CHIMES_DESK)
	var b := t.bells
	var row := PackedInt32Array([t.chimes_phrase,t.chimes_index,t.damper,_ms(t.chimes_cooldown),_ms(t.damper_cooldown),
		_ms(b.remaining),_ms(b.rest),b.mark,_ms(b.warning),_ms(b.moving),_ms(b.travel),_ms(b.muted),
		b.preview,_ms(b.preview_left),int(copied)])
	for i in 4:
		row.append(t.chimes_sequences[t.chimes_phrase][i] if offered and t.chimes_phrase<2 else -1)
	return row


static func pack(info: Dictionary, game, actor: EyesSurvivor, bodies: Array) -> void:
	var t: ThirdTrials = game.director.trial_set.third
	if info.bays[0]==2:
		info.light = _light(game,t,actor,bodies)
	if info.bays[1]==2:
		info.strings = _strings(game,t,actor)
	if info.bays[2]==2:
		info.chimes = _chimes(game,t,actor)


# The caller has already checked signed ranges and exact record sizes.
static func valid(info: Dictionary, slot: int, count: int, visible: Dictionary) -> bool:
	if info.has("light"):
		var l: PackedInt32Array = info.light
		if slot<0 and (l[0] or l[1] or l[2] or l[4]):
			return false
		var used := 0
		for i in 3:
			var seat := l[5+3*i]
			var lit := bool(l[3]&(1<<i))
			if lit and seat!=-2 or not lit and slot>=0 and seat==-2:
				return false
			if seat<0:
				if l[6+3*i] or l[7+3*i]:
					return false
			elif seat>=count or not visible.has(seat) or used&(1<<seat):
				return false
			else:
				if seat==slot and l[4]!=l[6+3*i]:
					return false
				if info.has("ritual") and info.ritual[8]==seat:
					return false
				used |= 1<<seat
	if info.has("strings"):
		var r: PackedInt32Array = info.strings
		if slot<0 and (r[7]!=-1 or r[13]) or (r[13] and r[12]<0):
			return false
		var faces := r.slice(0,4)
		faces.sort()
		if faces!=PackedInt32Array([0,1,2,3]) or (r[0]<2)==(r[1]<2):
			return false
	if info.has("chimes"):
		var p: PackedInt32Array = info.chimes
		if slot<0 and p[14] or (p[7]<0 and (p[8] or p[9] or p[10])):
			return false
		var score := p.slice(15)
		if score.has(-1):
			if p[14] or score.count(-1)!=4:
				return false
		else:
			score.sort()
			if p[0]>=2 or score!=PackedInt32Array([0,1,2,3]):
				return false
	return true
