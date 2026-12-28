extends RefCounted
## A paused command list. Only show actions available to the current role.
## Sending the choice back through the session owner keeps gameplay validation.
signal chosen(action: String)

var ui
var layer: Control
var body: Control
var title: Label
var hint: Label
var buttons: Array[Button] = []
var ids: Array[String] = []
var back: Button


func build(host) -> void:
	ui = host
	layer = ui._full(ui.root,Color(0.005,0.01,0.014,0.73))
	layer.hide()
	body = ui.panel(layer,Vector2(331,100),Vector2(778,700),ui.INK,Color("5f6961"))
	title = ui.label(body,"Quick actions",Vector2(34,24),Vector2(710,59),40,ui.PAPER,ui.title_font)
	hint = ui.label(body,"",Vector2(38,97),Vector2(706,44),16,ui.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 16:
		var b: Button = ui.button(body,"",Vector2(38+359*(i%2),154+56*floori(i/2.0)),Vector2(344,47))
		b.pressed.connect(_choose.bind(i))
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		buttons.append(b)
	back = ui.button(body,"BACK TO THE TRIAL",Vector2(38,616),Vector2(703,53),true)
	back.pressed.connect(_finish.bind(""))


func _add(id: String, caption: String, allowed := true) -> void:
	var b := buttons[ids.size()]
	b.text = caption
	b.disabled = not allowed
	b.show()
	ids.append(id)


func open(game) -> void:
	ids.clear()
	for b in buttons:
		b.hide()
	var active: bool = game.mode=="survivor" and not game.player.eliminated and not game.player.downed
	var offering: bool = active and game.guidance!=null and game.guidance.offer_left>0.0
	title.text = "Quick actions"
	hint.text = "Time is paused. Choose an action to return or go back without acting."
	if game.direct.active:
		hint.text = "Private room. Time continues while this menu is open."
	if offering:
		hint.text = "PRIVATE OFFER    /    Restore stamina in exchange for sharing your route for eight seconds."
		_add("accept_offer","Accept the offer")
		_add("reject_offer","Decline the offer")
	if active and game.squad_world!=null and game.direct.replica==null:
		for order in ["work","follow","hold"]:
			_add("squad_"+order,"Order    /    "+order.capitalize())
	if game.kit!=null and not game.player.eliminated:
		var wait := ceili(game.kit.next_ping)
		for index in game.kit.PINGS.size():
			var kind: String = game.kit.PINGS[index]
			if not game.player.downed or kind=="Need help":
				_add("signal_%d"%index,"Signal    /    "+kind+("    ·    %ds"%wait if wait>0 else ""),wait<=0)
	if active and game.hall==null and game.director.trial_for_slot("relay")=="clock":
		# The single action is contextual. Live reach is rechecked on resume.
		_add("reset_trial","Pin at lever or reset at centre")
	if game.director.is_practice() or game.lesson!=null:
		_add("study",("Hide" if ui.study.enabled else "Show")+(" interaction ranges" if game.lesson==null else " aim trace"))
	if game.director.is_practice():
		_add("practice_guide","Show or hide Workshop hints",not ui.minimap.visible)
	elif active and ui.cards.available:
		_add("practice_guide","Show or hide trial card",not ui.minimap.visible)
	_add("map","Hide floor plan" if ui.minimap.visible else "Show floor plan")
	_add("field_manual","Read the field manual")
	var height: float = 256+ceilf(ids.size()/2.0)*56
	body.size.y = height
	body.position.y = (ui.DESIGN_SIZE.y-height)*0.5
	back.position.y = height-86
	layer.show()
	# Focus a safe default, particularly when an offer is waiting.
	back.grab_focus()


func _choose(index: int) -> void:
	if layer.visible and index<ids.size() and not buttons[index].disabled:
		_finish(ids[index])


func _finish(id: String) -> void:
	if not layer.visible:
		return
	layer.hide()
	chosen.emit(id)


func consume(event: InputEvent) -> bool:
	if not layer.visible:
		return false
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_finish("")
		return true
	# Mouse bindings must still be able to activate the buttons.
	if not event is InputEventMouseButton and event.is_action_pressed("shortcuts"):
		_finish("")
		return true
	return false
