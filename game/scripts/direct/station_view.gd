extends RefCounted
## Pure display for a validated frame. Never call TrialSet commands, advance
## puzzle clocks or grant an object on the receiving peer.
const Stations = preload("res://scripts/direct/stations.gd")
var sounds := Stations.Sounds.new()
var carrier: EyesSurvivor
var lamps := {}


func _vault(peer, s: TrialSet, row: PackedInt32Array) -> void:
	var c := s.cards
	c.shown = row[0]*.001
	c.split = bool(row[1])
	c.left = row[2]*.001
	c.covered = row[3]
	c.requested = row[4]
	c.partner = row[5]
	c.warning = row[6]*.001
	c.refused = row[7]
	c.refusal = row[8]*.001
	c.inspecting.clear()
	s.vault_carriers.clear()
	# Negative keys mark an absent object without inventing a buyer.
	for i in 6:
		c.rack[i] = row[14+i]
		if not row[11]&(1<<i):
			s.vault_carriers[-1-i] = i
	if row[9]>=0:
		var actor: int = peer.game.player.get_instance_id()
		s.vault_carriers.erase(-1-row[9])
		s.vault_carriers[actor] = row[9]
		if row[10]:
			c.inspecting[actor] = true
	c.held.clear()
	for i in 4:
		if row[12]&(1<<i):
			c.held[-1-i] = i
		s.vault_cradles[i] = row[20+i]
		s.vault_targets[i] = row[24+i]
		if s.vault_cradles[i]>=0:
			s.vault_carriers.erase(-1-s.vault_cradles[i])
	var puppet = peer.game.powers.witness
	if row[13]>=0 and puppet!=null:
		puppet.carry_copy(peer.game.apparatus.relic_nodes[row[13]])


func _ritual(peer, s: TrialSet, row: PackedInt32Array, first: bool) -> void:
	var v := s.vigil
	if first:
		for i in 5:
			s.ritual_sequence[i] = row[i]
		peer.game.apparatus.candles.relabel(s)
	s.ritual_index = row[5]
	s.ritual_bank = row[6]
	s.ritual_hold = row[7]*.001
	carrier = peer.bodies[row[8]] if row[8]>=0 else null
	s.ember_owner = carrier.get_instance_id() if carrier!=null else (-1 if row[8]==-2 else 0)
	v.left = row[9]*.001
	v.read_left = row[10]*.001
	v.marked = row[11]
	v.threatened = row[12]
	v.opening = row[13]*.001
	v.turning = row[14]*.001
	v.start_angle = row[15]*.001
	v.approach = row[16]*.001
	v.passage = row[17]
	v.smoke = row[18]
	v.spent = row[19]*.001
	peer.game.director.mourning = row[20]*.001


func _clock(peer, s: TrialSet, row: PackedInt32Array, first: bool) -> void:
	var g := s.gears
	for i in 3:
		s.clock_hands[i] = row[i]
		s.clock_target[i] = row[3+i]
	g.version = row[6]
	g.pin = row[7]
	g.grip = row[8]*.001
	g.warned = row[9]
	g.warning = row[10]*.001
	g.reversed_lever = row[11]
	g.remaining = row[12]*.001
	g.covered = bool(row[13])
	g.example = row[14]
	g.preview_left = row[15]*.001
	g.left = row[16]*.001
	g.assisted = bool(row[17])
	s.clock_cooldown = row[18]*.001
	g.saved.clear()
	if row[19]>=0:
		g.saved.assign([row[19],row[20],row[21]])
	if first:
		peer.game.apparatus.regulator.first = true
		peer.game.apparatus.regulator.last_version = -1


func read(peer, info: Dictionary, first: bool) -> void:
	var s: TrialSet = peer.game.director.trial_set
	if info.has("vault"):
		_vault(peer,s,info.vault)
	if info.has("ritual"):
		_ritual(peer,s,info.ritual,first)
	if info.has("clock"):
		_clock(peer,s,info.clock,first)
	if info.has("light"):
		_light(peer,s.third,info.light,first)
	if info.has("strings"):
		_strings(peer,s.third,info.strings,first)
	if info.has("chimes"):
		_chimes(peer,s.third,info.chimes,first)
	# A held item and a shelf can change in one message. Apply both
	# before showing the associated cue, including a mid-match resume.
	peer.game.apparatus.refresh(0.)
	sounds.receive(peer.game,info.sounds,first)


func step(peer, delta: float) -> void:
	var props: EyesTrialApparatus = peer.game.apparatus
	for i in lamps:
		props.third.show_carry(peer.bodies[i],lamps[i])
	if props.candles!=null:
		var v: TrialSet.Vigil = props.state.vigil
		# Interpolate only the visible transforms. Recover from a missed
		# frame within one broadcast period without ticking gameplay.
		var age := minf(peer.idle,.12)
		var row: PackedInt32Array = peer.last.devices.ritual
		v.turning = maxf(0.,row[14]*.001-age)
		v.approach = maxf(0.,row[16]*.001-age)
		props.candles.procession(peer.game,carrier,delta)


func _light(peer, t: ThirdTrials, row: PackedInt32Array, first: bool) -> void:
	var local_id: int = peer.game.player.get_instance_id()
	var previous := t.charge_for(local_id)
	t.light_cells.clear()
	t.light_holds.clear()
	t.light_charge.clear()
	t.shivered.clear()
	t.exposure.clear()
	t.warmth.clear()
	for i in lamps:
		peer.game.apparatus.third.show_carry(peer.bodies[i],-1)
	lamps.clear()
	if not peer.eye:
		t.light_charge[local_id] = row[4]*.001
		t.exposure[local_id] = row[0]*.001
		t.warmth[local_id] = Stations.Third.SOURCES[row[2]]
		if row[1]:
			t.shivered[local_id] = true
		if not first and previous>0. and row[4]==0:
			peer.game._third_trial_feedback("light_depleted",{"actor_id":local_id})
	for cell in 3:
		t.light_lit[cell] = bool(row[3]&(1<<cell))
		var seat := row[5+cell*3]
		if seat==-2 and not t.light_lit[cell]:
			t.light_cells[-cell-1] = cell
		elif seat>=0:
			var id: int = peer.bodies[seat].get_instance_id()
			t.light_cells[id] = cell
			t.light_charge[id] = row[6+cell*3]*.001
			lamps[seat] = cell
			var work := row[7+cell*3]
			if work>0:
				t.light_holds[id] = {"index":cell,"progress":work*.001}


func _strings(peer, t: ThirdTrials, row: PackedInt32Array, first: bool) -> void:
	for i in 4:
		t.strings_layout[i] = row[i]
	t.strings_stage = row[4]
	t.descent_left = row[5]*.001
	t.bonus_used = bool(row[6])
	t.chalk = row[7]
	t.clue_cover = row[8]*.001
	t.shake_warning = row[9]*.001
	t.swing = row[10]*.001
	t.strings_cooldown = row[11]*.001
	t.strings_half = (row[12]&1) if row[12]>=0 else -1
	t.strings_curved = row[12]>=2
	t.strings_holds.clear()
	for i in 4:
		if row[14+i]>0:
			t.strings_holds[-1-i] = {"index":i,"progress":row[14+i]*.001}
	if first:
		for i in t.strings_stage:
			peer.game.apparatus.third.rigging.release[i] = 1.
	elif row[13] and not peer.last.devices.strings[13]:
		peer.game.ui.toast(t.strings_clue(),6.)


func _chimes(peer, t: ThirdTrials, row: PackedInt32Array, first: bool) -> void:
	t.chimes_phrase = row[0]
	t.chimes_index = row[1]
	t.damper = row[2]
	t.chimes_cooldown = row[3]*.001
	t.damper_cooldown = row[4]*.001
	var b := t.bells
	b.remaining = row[5]*.001
	b.rest = row[6]*.001
	b.mark = row[7]
	b.warning = row[8]*.001
	b.moving = row[9]*.001
	b.travel = row[10]*.001
	b.muted = row[11]*.001
	b.preview = row[12]
	b.preview_left = row[13]*.001
	peer.game.trial_world.third.keeper.seen = t.chimes_phrase if row[14] else -1
	var index := mini(1,t.chimes_phrase)
	var order := Array(row.slice(15))
	if first or t.chimes_sequences[index]!=order:
		t.chimes_sequences[index].assign(order)
		peer.game.apparatus.third.belfry.last_phrase = -1
