extends RefCounted
## Quick reference for the current apparatus. Only public geometry and the
## player's own condition choose a card. No puzzle answer is stored here.

const LABELS := ["GOAL","ACTION","RISK","TIP"]
const NOTES := {
	"silent":["Bring three motes northwest.","E   Take one, then deliver.","Running draws the Eye.","Crouch with cargo."],
	"echoes":["Copy four stamped signs.","E   Watch, then enter in order.","Skip a crossed stamp.","R   Replay before guessing."],
	"relay":["Charge the southern wheel.","Hold E at the wheel.","E on left locks loose work.","E on right pulls the shade."],
	"vault":["Four cradles. One relic each.","E   Read / take / place. R   Pin.","Two loose decoys can move.","R   Inspect. G   Return an item."],
	"ritual":["Read the tablet. Kindle five.","E   Read / take / light.  R   Mark.","A dark sector can snuff one wick.","Lamp on wick. Walk in ring 8s."],
	"clock":["Match all three target hands.","E   Turn or seal at centre.","R   Reverse or test at centre.","X   Pin a match or reset at centre."],
	"light":["Power three numbered lamps.","Hold E still at a matching lamp.","Cold can give you away.","Refuges refill both lamps."],
	"strings":["Cut three ropes by their tags.","R marks. Hold E still to cut.","A wrong cut jams it for 3s.","Check both side and shape."],
	"chimes":["Play two four-note phrases.","E   Preview or strike a bell.","Errors attract a Listener.","R   Dampen the next bell."],
	"labyrinth":["Lock three crossings, then exit.","E   Use each far press.","Two knocks warn of a shift.","Check NEXT. Cross OPEN only."],
	"threads":["Tow the sled to three anchors.","E   Attach, then secure both ends.","Too much strain snaps the line.","Stop to let the sled catch up."],
	"illusions":["Secure three real spans.","E   Probe a marked support.","Hollow tiles fracture.","Stand still on a safe tile for 1s."],
	"glass":["Survive three waves, then exit.","E   Start a wave at a panel.","Glass lets the wave through.","Duck at a low iron shield."],
	"babel":["Raise three platforms.","E   Clamp a pair, then test.","A bad sum rejects the load.","Unclamp one and try again."],
	"mirrors":["Cross three true reflections.","E   Inspect, then enter.","A false passage sounds a warning.","Match the arrow and scratch."],
	"abyss":["Stabilize three beams.","Hold E still at the far end.","A gust can break your balance.","Ctrl   Brace inside the lane."],
	"chains":["Release the carriage.","E   Pin light, heavy, then brake.","The first latch expires in 8s.","Find both pins before starting."],
	"marionette":["Copy three stage phrases.","E   Preview, then copy each pose.","One miss restarts the phrase.","Follow only square brackets."],
	"spiral":["Lock three winding landings.","E   Extend, cross, then lock.","Steps retract after 10s.","Touch the middle tread first."],
	"time":["Deliver three charged vessels.","E   Collect, cut, then deliver.","Touching a thread costs 4s.","Cut it or slip through the gap."],
	"gauntlet":["Pass all three obstacles.","E   Open each door after crossing.","The pressure latch lasts 5s.","Wait for dark. Duck the sweep."],
	"carousel":["Stop three moving brakes.","E   Catch a brake marked OPEN.","A missed brake circles again.","Wait near the southern arc."],
	"masks":["Bank three phantom seals.","E   Wear, collect, then return.","A wrong face blocks collection.","Match the face to the threat."],
	"bone":["Anchor three supported spans.","E   Fit the beam, then lock it.","Heat destroys unfinished work.","Brace a short beam first."],
	"whispers":["Open three honest gates.","E   Ring, then choose a gate.","A lie sends you back to the bell.","Trust the matching engraving."]
}
const DURATION := 9.0
const STATIONS := {
	"vault":EyesTrialApparatus.RELIC_POSITIONS,
	"light":EyesThirdApparatus.CELL_POSITIONS+EyesThirdApparatus.LAMP_POSITIONS,
	"ritual":EyesTrialApparatus.VESSEL_POSITIONS,
	"strings":EyesThirdApparatus.ROPE_POSITIONS,
	"clock":EyesTrialApparatus.CLOCK_LEVERS
}

var ui
var panel: Panel
var heading: Label
var dismiss: Label
var lines: Array[Label] = []
var last := ""
var seen := {}
var remaining := 0.0
var stamp := 0.0
var pinned := false
var available := false


func build(host) -> void:
	ui = host
	panel = ui.panel(ui.hud,Vector2(36,407),Vector2(422,196),Color("0d1617f0"),Color("78694d"))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading = ui.label(panel,"",Vector2(16,12),Vector2(390,32),23,ui.PAPER,ui.title_font)
	for i in LABELS.size():
		var ink: Color = ui.ROSE if i==2 else ui.MINT if i==3 else ui.GOLD
		ui.label(panel,LABELS[i],Vector2(16,54+27*i),Vector2(62,23),13,ink,ui.mono_font)
		lines.append(ui.label(panel,"",Vector2(84,49+27*i),Vector2(322,26),16,ui.PAPER))
	dismiss = ui.label(panel,"",Vector2(16,164),Vector2(390,23),13,ui.MUTED,ui.mono_font)
	reset()


func reset() -> void:
	panel.hide()
	last = ""
	seen.clear()
	remaining = 0.0
	stamp = 0.0
	pinned = false
	available = false


func _fit(field: Label, value: String, preferred: int, width: int) -> void:
	var font: Font = field.get_theme_font("font")
	var size := preferred
	while size>12 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		size -= 1
	field.add_theme_font_size_override("font_size",size)
	field.text = value


func refresh() -> void:
	if last.is_empty():
		return
	var large: bool = ui.bindings.options.large_text
	_fit(heading,PracticeState.entry(last).title,25 if large else 23,390)
	for i in lines.size():
		_fit(lines[i],ui.bindings.prompt(NOTES[last][i]),18 if large else 16,322)
	var hint: String = ui.bindings.describe("practice_guide")+"   Close" if not ui.bindings.pad else ui.bindings.describe("shortcuts")+"   Quick actions"
	_fit(dismiss,hint+"     /     "+ui.bindings.describe("field_manual")+"   Manual",14 if large else 13,390)


func toggle() -> bool:
	if not available or last.is_empty():
		return false
	pinned = not panel.visible and not pinned
	remaining = 0.0
	if not pinned:
		panel.hide()
	return true


func _nearby(game) -> String:
	if game.inspection!=null:
		if game.inspection.travelling:
			return ""
		return game.director.annex.trial_id
	var here: Vector3 = game.player.global_position
	for slot in EyesArena.STATIONS:
		if game.director.seals[slot]:
			continue
		var id: String = game.director.trial_for_slot(slot)
		if here.distance_squared_to(EyesArena.STATIONS[slot])<=6.5*6.5:
			return id
		if id=="silent":
			for i in 3:
				if game.motes_state[i]==0 and here.distance_squared_to(game._mote_position(i))<=3.5*3.5:
					return id
		if id=="chimes":
			for bell in 4:
				if here.distance_squared_to(game.director.trial_set.third.bells.position(bell))<=3.5*3.5:
					return id
			continue
		for point: Vector3 in STATIONS.get(id,[]):
			if here.distance_squared_to(point)<=3.5*3.5:
				return id
	return ""


func step(game) -> void:
	panel.visible = _readable(game)
	if panel.visible:
		ui.guidance_panel.hide()


func _readable(game) -> bool:
	var delta := clampf(game.elapsed-stamp,0.0,0.25)
	stamp = game.elapsed
	available = false
	if game.mode!="survivor" or game.director.is_practice() or game.lesson!=null or game.director.phase not in ["hunt","preparation"] or game.punishment or game.player.downed or game.player.eliminated or game.direct.waiting():
		return false
	var current := _nearby(game)
	if current.is_empty():
		pinned = false
		remaining = 0.0
		return false
	if current!=last:
		last = current
		pinned = false
		remaining = 0.0
		refresh()
	available = true
	# Urgent advice and authored dialogue always own this part of the screen.
	# A suppressed card only counts as read when it was actually on screen.
	var advice: bool = ui.guidance_panel.visible and not ui.guidance_label.text.begins_with("GUIDED")
	if game.echo_open or game.direct.overlay or ui.minimap.visible or ui.help_panel.visible or ui.pause_panel.visible or ui.shortcuts.layer.visible or advice or ui.hunt_panel.visible or ui.trap_alert_panel.visible or game.player_seen or game.player.gaze>10 or game.player.invulnerability>0.0 or game.player.aiding:
		return false
	if current=="vault" and not pinned and game.director.trial_set.cards.shown>0.:
		return false
	if current=="clock" and not pinned and game.player.global_position.distance_squared_to(EyesTrialApparatus.CLOCK_CENTER)<2.78*2.78:
		return false
	if current=="chimes" and not pinned and game.trial_world.third.keeper.seen==game.director.trial_set.third.chimes_phrase:
		return false
	if not pinned and (ui.work_dial.visible or ui.bindings.options.quiet_hud):
		return false
	if not seen.has(current):
		seen[current] = true
		remaining = DURATION
	if not pinned and remaining<=0.0:
		return false
	remaining = maxf(0.0,remaining-delta)
	return true
