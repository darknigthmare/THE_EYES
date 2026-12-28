extends "res://scripts/record_store.gd"
## Runtime bindings for physical keys, pointer buttons and gamepad controls.
## Context masks allow e.g. the lamp key to coexist with an Eye power.
const PATH := "user://controls.json"
const BODY := 1
const EYE := 2
const WATCH := 4
const ECHO := 8
const ALL := BODY|EYE|WATCH|ECHO
const KEYBOARD := "desktop"
const PAD := "pad"
const PAGES := {
	"Movement":["move_forward","move_back","move_left","move_right","sprint","crouch","jump"],
	"Field":["interact","reverse","ability","drop","lamp","shield","dress","tool","take_tool"],
	"Team":["ping","next_ping","squad_work","squad_follow","squad_hold","accept_offer","reject_offer"],
	"Eye":["eye_plate","eye_focus","mechanism","witness","blackout","view_next","view_prev"],
	"Selection":["choice_1","choice_2","choice_3","choice_4","choice_5","choice_6"],
	"Reference":["map","field_manual","practice_guide","study","reset_trial","shortcuts"]
}
# Keyboard / mouse and pad values use separate namespaces. Negative desktop
# codes represent pointer buttons. Negative pad codes represent triggers.
const ACTIONS := {
	"move_forward":["Forward",BODY,KEY_W,0],"move_back":["Back",BODY,KEY_S,0],
	"move_left":["Strafe left",BODY,KEY_A,0],"move_right":["Strafe right",BODY,KEY_D,0],
	"sprint":["Sprint",BODY,KEY_SHIFT,JOY_BUTTON_LEFT_SHOULDER+1],
	"crouch":["Crouch",BODY,KEY_CTRL,JOY_BUTTON_B+1],"jump":["Jump",BODY,KEY_SPACE,JOY_BUTTON_A+1],
	"interact":["Interact / confirm",BODY|ECHO,KEY_E,JOY_BUTTON_X+1],
	"reverse":["Reverse / replay / cycle hunter",BODY|ECHO|EYE,KEY_R,JOY_BUTTON_RIGHT_SHOULDER+1],
	"ability":["Ability / summon",BODY|EYE,KEY_Q,JOY_BUTTON_Y+1],
	"drop":["Drop cargo",BODY,KEY_G,JOY_BUTTON_DPAD_DOWN+1],
	"lamp":["Lamp",BODY,KEY_L,JOY_BUTTON_LEFT_STICK+1],
	"shield":["Guard",BODY,KEY_U,-JOY_AXIS_TRIGGER_LEFT-1],
	"dress":["Apply dressing",BODY,KEY_K,JOY_BUTTON_DPAD_LEFT+1],
	"tool":["Use / aim tool",BODY,KEY_T,-JOY_AXIS_TRIGGER_RIGHT-1],
	"take_tool":["Change tool",BODY,KEY_J,JOY_BUTTON_DPAD_UP+1],
	"ping":["Send signal",BODY,KEY_P,JOY_BUTTON_DPAD_RIGHT+1],
	"next_ping":["Choose signal",BODY,KEY_I,0],
	"squad_work":["Order work",BODY,KEY_B,0],"squad_follow":["Order follow",BODY,KEY_F,0],
	"squad_hold":["Order hold",BODY,KEY_V,0],
	"accept_offer":["Accept offer",BODY,KEY_Y,0],"reject_offer":["Decline offer",BODY,KEY_N,0],
	"eye_plate":["Trigger plate",EYE,-MOUSE_BUTTON_LEFT,-JOY_AXIS_TRIGGER_RIGHT-1],
	"eye_focus":["Mark survivor",EYE,-MOUSE_BUTTON_RIGHT,-JOY_AXIS_TRIGGER_LEFT-1],
	"mechanism":["Change mechanism",EYE,KEY_G,JOY_BUTTON_A+1],
	"witness":["False Witness",EYE,KEY_F,JOY_BUTTON_X+1],"blackout":["Blackout",EYE,KEY_T,JOY_BUTTON_B+1],
	"view_next":["Next socket / ally",EYE|WATCH,-MOUSE_BUTTON_WHEEL_UP,JOY_BUTTON_LEFT_SHOULDER+1],
	"view_prev":["Previous socket / ally",EYE|WATCH,-MOUSE_BUTTON_WHEEL_DOWN,JOY_BUTTON_LEFT_STICK+1],
	"choice_1":["North / glyph I / ally 1",EYE|ECHO|WATCH,KEY_1,JOY_BUTTON_DPAD_UP+1],
	"choice_2":["East / glyph II / ally 2",EYE|ECHO|WATCH,KEY_2,JOY_BUTTON_DPAD_RIGHT+1],
	"choice_3":["South / glyph III / ally 3",EYE|ECHO|WATCH,KEY_3,JOY_BUTTON_DPAD_DOWN+1],
	"choice_4":["West / glyph IV / ally 4",EYE|ECHO|WATCH,KEY_4,JOY_BUTTON_DPAD_LEFT+1],
	"choice_5":["Ally 5",WATCH,KEY_5,JOY_BUTTON_X+1],
	"choice_6":["Ally 6",WATCH,KEY_6,JOY_BUTTON_Y+1],
	"map":["Floor plan",BODY|EYE|WATCH,KEY_TAB,JOY_BUTTON_BACK+1],
	"field_manual":["Field manual",ALL,KEY_F1,0],
	"practice_guide":["Trial card / Workshop hints",BODY,KEY_H,0],
	"study":["Practice ranges / Eye trace",BODY|EYE,KEY_O,0],
	"reset_trial":["Reset apparatus",BODY,KEY_X,0],
	"shortcuts":["Quick actions",BODY|EYE|WATCH,KEY_M,JOY_BUTTON_RIGHT_STICK+1],
	"pause":["Pause / return",ALL,KEY_ESCAPE,JOY_BUTTON_START+1]
}
const ALTERNATES := {"move_forward":KEY_UP,"move_back":KEY_DOWN,"move_left":KEY_LEFT,"move_right":KEY_RIGHT,"crouch":KEY_C}
const AXES := {
	"move_left":[JOY_AXIS_LEFT_X,-1.0],"move_right":[JOY_AXIS_LEFT_X,1.0],
	"move_forward":[JOY_AXIS_LEFT_Y,-1.0],"move_back":[JOY_AXIS_LEFT_Y,1.0],
	"look_left":[JOY_AXIS_RIGHT_X,-1.0],"look_right":[JOY_AXIS_RIGHT_X,1.0],
	"look_up":[JOY_AXIS_RIGHT_Y,-1.0],"look_down":[JOY_AXIS_RIGHT_Y,1.0]
}
const BUTTONS := ["A","B","X","Y","BACK","HOME","START","LS","RS","LB","RB","D-UP","D-DOWN","D-LEFT","D-RIGHT","AUX","P1","P2","P3","P4","TOUCH"]
const POINTER := ["","LMB","RMB","MMB","WHEEL UP","WHEEL DOWN","WHEEL L","WHEEL R","M4","M5"]
const OPTIONS := {
	"toggle_sprint":false,"toggle_crouch":false,"toggle_shield":false,"toggle_interact":false,"toggle_dress":false,
	"deadzone":0.19,"turn":1.0,"curve":1.55,"bob":1.0,"roll":0.0,"impact":0.0,"pace":1.0,
	"large_text":false,"quiet_hud":false,"mute_signals":false
}
const LIMITS := {"deadzone":[0.05,0.43],"turn":[0.25,2.5],"curve":[1.0,2.5],"bob":[0.,1.],"roll":[0.,1.],"impact":[0.,1.],"pace":[0.5,1.0]}
const TOGGLES := ["sprint","crouch","shield","interact","dress"]
var options: Dictionary
var pad := false
var latched := {}
var hold_origin := Vector3.ZERO
var _labels := {}
var _pad_down := {}
var jump_left := 0.0
signal changed


func _init(path := PATH) -> void:
	changed.connect(_forget_prompts)
	_path = path
	_records = _new_document()
	options = _records.options


func _forget_prompts() -> void:
	_prompts.clear()


func _new_document() -> Dictionary:
	return {"schema_version":SCHEMA_VERSION,"desktop":{},"pad":{},"options":OPTIONS.duplicate()}


static func _valid(code: int, column: String) -> bool:
	if column==PAD:
		return code in [-JOY_AXIS_TRIGGER_RIGHT-1,-JOY_AXIS_TRIGGER_LEFT-1] or (
			code>=1 and code<=BUTTONS.size() and code!=JOY_BUTTON_START+1 and code!=JOY_BUTTON_GUIDE+1)
	return (code<0 and -code<POINTER.size()) or (code>0 and code<KEY_UNKNOWN and code!=KEY_ESCAPE and not OS.get_keycode_string(code).is_empty())


static func _code(doc: Dictionary, action: String, column: String) -> int:
	return int(doc[column].get(action,ACTIONS[action][3 if column==PAD else 2]))


func _accept_schema(doc: Dictionary) -> bool:
	if not super._accept_schema(doc):
		return false
	if not doc.get("options") is Dictionary:
		return _block_save("Control preferences are damaged. The file is preserved.")
	for column in [KEYBOARD,PAD]:
		if not doc.get(column) is Dictionary:
			return _block_save("Missing binding set. The file is preserved.")
		for id in doc[column]:
			var code: Variant = doc[column][id]
			if (column==PAD and id in AXES) or not ACTIONS.has(id) or id=="pause" or not _number(code) or int(code)!=float(code) or not _valid(int(code),column):
				return _block_save("Unknown binding. The file is preserved.")
		if not _conflict(doc,column).is_empty():
			return _block_save("Binding conflict in saved controls. The file is preserved.")
	return true


func _normalize(doc: Dictionary) -> Dictionary:
	var normalized := doc.duplicate(true)
	for key in OPTIONS:
		var value: Variant = doc.options.get(key,OPTIONS[key])
		if LIMITS.has(key) and _number(value):
			normalized.options[key] = clampf(value,LIMITS[key][0],LIMITS[key][1])
		elif value is bool and OPTIONS[key] is bool:
			normalized.options[key] = value
		else:
			normalized.options[key] = OPTIONS[key]
	return normalized


func load_records() -> bool:
	var ok := super.load_records()
	if not ok:
		_records = _new_document()
	options = _records.options
	install()
	return ok


static func _event_for(code: int, column: String) -> InputEvent:
	var event: InputEvent
	if column==PAD and code<0:
		event = InputEventJoypadMotion.new()
		event.axis = -code-1
		event.axis_value = 1.0
	elif column==PAD:
		event = InputEventJoypadButton.new()
		event.button_index = code-1
	elif code<0:
		event = InputEventMouseButton.new()
		event.button_index = -code
	else:
		event = InputEventKey.new()
		event.physical_keycode = code
	event.device = -1
	return event


static func _clear_action(id: String) -> void:
	if not InputMap.has_action(id):
		InputMap.add_action(id)
	InputMap.action_erase_events(id)
	InputMap.action_set_deadzone(id,0.24)


func install() -> void:
	clear()
	_labels.clear()
	# Some builds supply stick navigation yet leave accept and cancel
	# keyboard-only. Preserve OS events and fill in missing pad defaults.
	for id in ["ui_accept","ui_cancel"]:
		var button := JOY_BUTTON_A if id=="ui_accept" else JOY_BUTTON_B
		var event := _event_for(button+1,PAD)
		if not InputMap.action_has_event(id,event):
			InputMap.action_add_event(id,event)
	for id in ACTIONS:
		_clear_action(id)
		for column in [KEYBOARD,PAD]:
			var code := _code(_records,id,column)
			if code!=0:
				InputMap.action_add_event(id,_event_for(code,column))
		# Secondary keys are conveniences. A player's explicit primary
		# assignment always wins, even over an old arrow or C alias.
		if ALTERNATES.has(id) and not _records.desktop.has(id) and _owner(_records,id,KEYBOARD,ALTERNATES[id]).is_empty():
			InputMap.action_add_event(id,_event_for(ALTERNATES[id],KEYBOARD))
	for id in AXES:
		if not ACTIONS.has(id):
			_clear_action(id)
		var event := InputEventJoypadMotion.new()
		event.axis = AXES[id][0]
		event.axis_value = AXES[id][1]
		event.device = -1
		InputMap.action_add_event(id,event)
	changed.emit()


static func _owner(doc: Dictionary, id: String, column: String, code: int) -> String:
	for other in ACTIONS:
		if id!=other and ACTIONS[id][1]&ACTIONS[other][1] and _code(doc,other,column)==code:
			return other
	return ""


static func _conflict(doc: Dictionary, column: String) -> String:
	for id in ACTIONS:
		var code := _code(doc,id,column)
		if code!=0:
			var other := _owner(doc,id,column,code)
			if not other.is_empty():
				return other
	return ""


func propose(id: String, column: String, code: int, swap := false) -> Dictionary:
	if not ACTIONS.has(id) or id=="pause" or column not in [KEYBOARD,PAD] or not _valid(code,column):
		return {"error":"Reserved or unsupported input."}
	if column==PAD and id in AXES:
		return {"error":"Move with the left stick."}
	var old := _code(_records,id,column)
	var other := _owner(_records,id,column,code)
	var copy := _records.duplicate(true)
	if not other.is_empty():
		if old==0 or other=="pause":
			return {"error":"Already used by "+ACTIONS[other][0]+"."}
		copy[column][other] = old
	copy[column][id] = code
	if not _conflict(copy,column).is_empty():
		return {"error":"This would conflict with another action. Choose a free input."}
	if not other.is_empty() and not swap:
		return {"swap":other}
	for key in copy[column].keys():
		if int(copy[column][key])==ACTIONS[key][3 if column==PAD else 2]:
			copy[column].erase(key)
	_records[column] = copy[column]
	install()
	return {"ok":true}


func restore() -> void:
	_records = _new_document()
	options = _records.options
	install()


func clear() -> void:
	latched.clear()
	jump_left = 0.0
	_pad_down.clear()
	for id in ACTIONS.keys()+AXES.keys():
		if InputMap.has_action(id):
			Input.action_release(id)


func observe(event: InputEvent) -> void:
	var last := pad
	if (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf(event.axis_value)>maxf(0.42,options.deadzone)):
		pad = true
	elif (event is InputEventKey or event is InputEventMouseButton) and event.pressed or event is InputEventMouseMotion and event.relative.length()>3.0:
		pad = false
	if pad!=last:
		_labels.clear()
		changed.emit()


# Triggers generate many motion packets on one pull. Dispatch one press
# and one release, even if a driver reports every intermediate value.
func dispatch(event: InputEvent) -> bool:
	if not event is InputEventJoypadMotion:
		return true
	if event.axis not in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
		return false
	var index: int = event.device*16+event.axis
	var held := _pad_down.has(index)
	if not held and event.axis_value>=0.37:
		_pad_down[index] = true
		return true
	if held and event.axis_value<=0.19:
		_pad_down.erase(index)
		return true
	return false


func latch(event: InputEvent, position: Vector3) -> void:
	for id in TOGGLES:
		if options["toggle_"+id] and event.is_action_pressed(id):
			if latched.has(id):
				latched.erase(id)
			else:
				latched[id] = true
				if id=="interact":
					hold_origin = position
	if event.is_action_pressed("jump"):
		jump_left = 0.13


func expire(position: Vector3, delta: float) -> void:
	jump_left = maxf(jump_left-delta,0.0)
	if latched.has("interact") and position.distance_squared_to(hold_origin)>0.42:
		latched.erase("interact")


func active(action: String) -> bool:
	return latched.has(action) if options.get("toggle_"+action,false) else Input.is_action_pressed(action)


func look() -> Vector2:
	var raw := Input.get_vector("look_left","look_right","look_up","look_down",options.deadzone)
	if raw.is_zero_approx():
		return Vector2.ZERO
	return raw.normalized()*pow(raw.length(),options.curve)*options.turn*2.82


func move() -> Vector2:
	return Input.get_vector("move_left","move_right","move_forward","move_back",options.deadzone)


func choice(event: InputEvent, count := 4) -> int:
	for i in mini(6,count):
		if event.is_action_pressed("choice_%d"%(i+1)):
			return i
	return -1


func describe(action: String, column := "") -> String:
	if column.is_empty():
		column = PAD if pad else KEYBOARD
	var key := column+action
	if _labels.has(key):
		return _labels[key]
	var code := _code(_records,action,column)
	var result := ""
	if column==PAD:
		if code==0:
			result = "L STICK" if action in AXES else describe("shortcuts",PAD)+" MENU"
		elif code<0:
			result = "LT" if -code-1==JOY_AXIS_TRIGGER_LEFT else "RT"
		else:
			result = BUTTONS[code-1]
	elif code<0:
		result = POINTER[-code]
	else:
		var physical := DisplayServer.keyboard_get_label_from_physical(code) if DisplayServer.get_name()!="headless" else code
		var text := OS.get_keycode_string(physical if physical!=0 else code).to_upper()
		result = {"ESCAPE":"ESC","CONTROL":"CTRL","LEFT SHIFT":"SHIFT","RIGHT SHIFT":"SHIFT"}.get(text,text)
	_labels[key] = result
	return result


# Expand only the authored input tokens in English instructions. The result
# is assembled in one pass so swapping two actions cannot swap the labels back.
const PROMPTS := {
	"F1":"field_manual","SPACE":"jump","CTRL":"crouch","SHIFT":"sprint",
	"TAB":"map","ESC":"pause","LMB":"eye_plate","RMB":"eye_focus",
	"E":"interact","R":"reverse","G":"drop","Q":"ability","H":"practice_guide",
	"U":"shield","T":"tool","P":"ping","L":"lamp","K":"dress","J":"take_tool",
	"X":"reset_trial","Y":"accept_offer","N":"reject_offer"
}
const EYE_PROMPTS := {"G":"mechanism","F":"witness","T":"blackout"}
var _pattern := RegEx.create_from_string("(?<![\\w+])(?:1–4|Space|Ctrl|Shift|Escape|Esc|Tab|"+"|".join(PROMPTS.keys()+["F"])+")(?![\\w+])")
var _prompts := {}


func selection(count: int) -> String:
	var keys := PackedStringArray()
	var standard := true
	for i in count:
		var action := "choice_%d"%(i+1)
		keys.append(describe(action))
		standard = standard and not _records[PAD if pad else KEYBOARD].has(action)
	if standard:
		if pad:
			return "D-PAD" if count<=4 else "D-PAD / "+" / ".join(keys.slice(4))
		return "1–%d"%count
	return " / ".join(keys)


func movement() -> String:
	if pad:
		return "L STICK"
	var keys := PackedStringArray()
	for id in ["move_forward","move_left","move_back","move_right"]:
		keys.append(describe(id))
	var word := "".join(keys)
	return word if word.length()<=4 else " ".join(keys)


func prompt(value: String, eye := false) -> String:
	if value.is_empty():
		return ""
	var key := ("eye/" if eye else "body/")+value
	if _prompts.has(key):
		return _prompts[key]
	if pad:
		value = value.replace("with the mouse","with the right stick").replace("physical 1–4 keys","1–4")
		value = value.replace("1–4 or mouse wheel","1–4").replace("1–4 or wheel","1–4")
	for pair in [["interact","E"],["dress","K"],["shield","U"]]:
		if options["toggle_"+pair[0]]:
			value = value.replace("Hold "+pair[1],"Tap "+pair[1]).replace("hold "+pair[1],"tap "+pair[1])
			value = value.replace("HOLD "+pair[1],"TAP "+pair[1]).replace("Release "+pair[1],"Tap "+pair[1]+" again")
	var result := ""
	var start := 0
	for token in _pattern.search_all(value):
		var raw := token.get_string()
		var upper := raw.to_upper()
		result += value.substr(start,token.get_start()-start)
		start = token.get_end()
		if raw=="1–4":
			result += selection(4)
		elif upper in ["ESC","ESCAPE"]:
			result += describe("pause") if pad else raw
		elif upper=="F" and not eye:
			result += raw
		elif upper in ["N","Y"] and not ("Accept" in value or "Decline" in value):
			result += raw
		else:
			var id: String = EYE_PROMPTS[upper] if eye and EYE_PROMPTS.has(upper) else PROMPTS[upper]
			result += raw if not pad and not _records.desktop.has(id) and describe(id)==upper else describe(id)
	result += value.substr(start)
	# Countdowns and procedural clues should never cause unbounded retention.
	if _prompts.size()>=192:
		_prompts.clear()
	_prompts[key] = result
	return result
