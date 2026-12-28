extends Control
## Mirror accepted work. No timer, input polling or puzzle checks live here.
## The guest reads its seat's projection. A nearby ally cannot move this dial.
const Kit = preload("res://scripts/field_kit.gd")
const INK := Color("080e0ee8")
const ETCH := Color("a99e84")
const BRASS := Color("e6c591")
const PAPER := Color("f6efdb")
const CENTRE := Vector2(90,40)
const RADIUS := 30.0
const START := -PI/2
var reading: Label
var percent := -1
var title := ""
var still := false


func build(ui) -> void:
	name = "WorkDial"
	position = Vector2(720,450)-CENTRE
	size = Vector2(180,120)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.hud.add_child(self)
	reading = ui.label(self,"",Vector2(0,86),Vector2(180,26),15,PAPER,ui.mono_font)
	reading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hide()


func _indicate(action: String, amount: float) -> void:
	# Round down so that a nearly complete action never says it is done.
	var value := clampi(floori(amount*100.0),0,99)
	if still:
		value -= value%5
	if title==action and percent==value and visible:
		return
	title = action
	percent = value
	reading.text = "%s   %02d%%"%[title,percent]
	show()
	queue_redraw()


func step(game) -> void:
	var ui: EyesInterface = game.ui
	var actor: EyesSurvivor = game.player
	still = ui.settings.reduced_motion
	var covered: bool = game.echo_open or game.direct.overlay or ui.minimap.visible or ui.help_panel.visible or ui.pause_panel.visible or ui.shortcuts.layer.visible
	if covered or game.mode!="survivor" or not game.director.is_live() or game.punishment or actor.eliminated:
		hide()
		return
	var id := actor.get_instance_id()
	var remote: bool = game.direct.replica!=null
	var own: Dictionary = game.direct.replica.last.own if remote else {}
	if actor.downed and game.squad_world==null:
		hide()
		return
	if actor.downed:
		var given: float = own.rescue if remote else game.squad_world.state.members[id].revive_progress
		if given>0.0:
			_indicate("AID",given/EyesSquadState.REVIVE_SECONDS)
		else:
			hide()
		return
	if game.kit!=null and game.kit.dressing>0.0:
		_indicate("DRESS",1.0-game.kit.dressing/Kit.DRESS_SECONDS)
		return
	if not remote and game.squad_world!=null and game.squad_world.player_rescuing:
		for member: Dictionary in game.squad_world.state.members.values():
			if member.reviver==id:
				_indicate("RESCUE",member.revive_progress/EyesSquadState.REVIVE_SECONDS)
				return
	if remote and own.work=="rescue":
		_indicate("RESCUE",own.seconds/EyesSquadState.REVIVE_SECONDS)
		return
	if game.director.phase=="escape":
		var leaving: float = game.escape_hold
		if remote:
			leaving = own.seconds if own.work=="exit" else 0.0
		elif game.inspection!=null:
			leaving = game.inspection.holds.get(id,0.0)
		if leaving>0.0:
			_indicate("EXIT",leaving/TrialDirector.EXIT_HOLD)
		else:
			hide()
		return
	if game.hall!=null:
		var rules = game.hall.rules
		var operating: bool = game.inspection==null or game.inspection.operator==actor and not game.inspection.travelling
		if operating and rules._hold>0.0 and rules.trial_id in ["abyss","illusions"]:
			_indicate("BRACE" if rules.trial_id=="abyss" else "STAND",rules._hold)
		else:
			hide()
		return
	var state: TrialSet = game.director.trial_set
	if (own.work=="relay" if remote else game.operating_wheel) and not game.director.seals.relay:
		_indicate("WHEEL",game.director.relay_progress)
	elif own.get("work")=="light_align" or not remote and state.third.light_holds.has(id):
		_indicate("ALIGN",(own.seconds if remote else state.third.light_holds[id].progress)/ThirdTrials.LIGHT_HOLD_SECONDS)
	elif own.get("work")=="strings_cut" or not remote and state.third.strings_holds.has(id):
		_indicate("CUT",(own.seconds if remote else state.third.strings_holds[id].progress)/ThirdTrials.STRINGS_HOLD_SECONDS)
	elif state.ritual_hold>0.0 and not game.director.seals.echoes and EyesTrialWorld.inside_ritual(actor.global_position):
		_indicate("VIGIL",state.ritual_hold/TrialSet.RITUAL_HOLD_SECONDS)
	else:
		hide()


func _draw() -> void:
	var sweep := TAU*percent/100.
	draw_arc(CENTRE,RADIUS,0,TAU,96,INK,9.,true)
	draw_arc(CENTRE,RADIUS-3.,0,TAU,96,ETCH,1.,true)
	for i in 12:
		var normal := Vector2.UP.rotated(TAU*i/12.)
		var mark := title=="WHEEL" and i in [4,8] or i==0
		var point := CENTRE+normal*(RADIUS+(9. if mark else 3.))
		draw_line(CENTRE+normal*(RADIUS-1.),point,INK,5. if mark else 3.,true)
		draw_line(CENTRE+normal*RADIUS,point,PAPER if mark else ETCH,2. if mark else 1.,true)
	if percent>0:
		draw_arc(CENTRE,RADIUS,START,START+sweep,96,BRASS,3.8,true)
	if not still:
		var tip := CENTRE+Vector2.UP.rotated(sweep)*RADIUS
		draw_circle(tip,4.2,INK,true,-1,true)
		draw_circle(tip,2.7,PAPER,true,-1,true)
	draw_rect(Rect2(18,86,144,26),INK)
	draw_rect(Rect2(16,93,2,12),BRASS)
	draw_rect(Rect2(162,93,2,12),BRASS)
