extends RefCounted
## Physical readback and the Listener called by an error. Only a bell or a
## footfall supplies a sample. Neither the roster nor the score is a target.

const Props = preload("res://scripts/third_apparatus.gd")
const Hunter = preload("res://scripts/hunter.gd")
const Service = preload("res://scripts/bell_service.gd")
const APPROACHES := [Vector3(-10,0,16),Vector3(10,0,16),Vector3(-5,0,9),Vector3(5,0,9),
	Vector3(-10,0,20),Vector3(10,0,20)]
var game
var state: ThirdTrials
var works: Service
var seen := -1
var readers := {}
var lesson: Hunter


func setup(controller, rules: ThirdTrials) -> void:
	game = controller
	state = rules
	works = state.bells
	works.automatic = game.director.is_practice()
	works.timed = game.director.extended


func note_key(bell: int, felt: bool) -> String:
	return Service.NAMES[bell].to_lower()+("_felt" if felt else "")


func _preview() -> void:
	if works.muted<=0.:
		var bell: int = state.chimes_sequences[state.chimes_phrase][works.preview]
		game.soundscape.play_at(note_key(bell,true),Props.CHIMES_DESK+Vector3.UP*1.93,1.,-14.)
		state.event_raised.emit("chime_preview",{"bell":bell})


func read(local: bool, assist: bool, guest := 0) -> bool:
	if works.locked():
		return false
	if assist:
		if not local or not game.director.is_practice() or state.damper_cooldown>ThirdTrials.EPSILON:
			return false
		works.automatic = not works.automatic
		state.damper_cooldown = ThirdTrials.DAMPER_COMMAND_SECONDS
		game.soundscape.play_at("buckle",Props.CHIMES_DESK+Vector3.UP,1.,-15.)
		return true
	works.start()
	if local or guest>0:
		if local:
			seen = state.chimes_phrase
		else:
			readers[guest] = state.chimes_phrase
		if works.request_preview():
			_preview()
	return true


func hold_text() -> String:
	if works.rest>0.:
		return "BRAKE   /   Retry in %.1f s   /   Banks safe"%works.rest
	if works.warning>0.:
		return "BELL %d   /   Clear the rail   /   %.1f s"%[works.mark+1,works.warning]
	if works.moving>0.:
		return "BELL %d   /   Carriage moving"%[works.mark+1]
	return ""


func score(guest := 0) -> String:
	var copy: int = readers.get(guest,-1) if guest>0 else seen
	if state.chimes_phrase>=2:
		return ""
	var header := "PHRASE %d    /    %d OF 4"%[state.chimes_phrase+1,state.chimes_index]
	if works.remaining>0.:
		header += "    %d s"%ceili(works.remaining)
	if works.automatic:
		header += "    AUTO"
	if works.locked():
		return header+"\n"+hold_text()
	if works.mark>=0 and state.chimes_phrase==0:
		header += "    RAIL %d"%[works.mark+1]
	if copy!=state.chimes_phrase:
		return header+"\nRead the score at the south desk."
	var order: Array[String] = []
	var focus := works.preview if works.preview>=0 else state.chimes_index
	for i in 4:
		var number := str(int(state.chimes_sequences[copy][i])+1)
		order.append("[ %s ]"%number if focus==i else number)
	var prefix := ("SILENT" if works.muted>0. else "REPLAY") if works.preview>=0 else "SCORE"
	return header+"\n"+prefix+"    "+"   →   ".join(order)


func nearby(actor: EyesSurvivor) -> bool:
	return actor.global_position.distance_squared_to(Props.CHIMES_DESK)<=9.7*9.7


func _free() -> bool:
	var a := works.position(works.mark)
	var b := Service.end(works.mark)
	for actor: EyesSurvivor in game.actors:
		if actor.eliminated:
			continue
		var point := actor.global_position.slide(Vector3.UP)
		if point.distance_squared_to(Geometry3D.get_closest_point_to_segment(point,a,b))<=Service.CLEARANCE*Service.CLEARANCE:
			return false
	return true


func step(delta: float) -> void:
	if lesson!=null and not lesson.advance(delta):
		lesson.queue_free()
		lesson = null
	if works.next_beat(delta):
		_preview()
	if works.warning<=0. and works.moving<=0.:
		return
	var result := works.advance(delta,_free())
	if result.is_empty():
		return
	var at := works.position(works.mark)+Vector3.UP*.26
	if result=="runner":
		game.soundscape.play_at("runner",at,1.,-11)
		state.event_raised.emit("chime_runner",{"bell":works.mark})
	else:
		game.soundscape.play_at("clamp",at,.71,-12.)
		state.event_raised.emit("chime_stop",{"bell":works.mark,"braked":result=="brake"})


func _entrance(point: Vector3) -> Vector3:
	var best := Vector3.INF
	var distance := 16.
	for start: Vector3 in APPROACHES:
		var gap := point.distance_to(start)
		if gap<5.8 or gap>=distance:
			continue
		var cell := Vector2i(roundi(start.x),roundi(start.z))
		if game.navigation.is_point_solid(cell) or not game.player.can_stand(start):
			continue
		var free := true
		for other: EyesSurvivor in game.actors:
			if not other.eliminated and other.global_position.distance_to(start)<4.:
				free = false
				break
		for shadow: Dictionary in game.shadows:
			if shadow.node.global_position.distance_to(start)<3.:
				free = false
		if free and game._path(start,point).size()>1:
			distance = gap
			best = start
	return best


func call_listener(point: Vector3) -> bool:
	if works.alarm_left>0. or game.shadows.size()>=2 or lesson!=null or game.director.training:
		return false
	for shadow: Dictionary in game.shadows:
		if shadow.node.kind=="Listener":
			return false
	var start := _entrance(point)
	if not start.is_finite():
		return false
	works.alarm_left = Service.ALARM
	# A demonstration follows the same noise/search path but cannot acquire a
	# victim or join the match roster. Restart frees it with its apparatus.
	if game.director.is_practice():
		lesson = Hunter.new()
		game.apparatus.third.add_child(lesson)
		lesson.demonstration = true
		lesson.setup(game,start,"Listener")
		game.soundscape.play_at("shadow",start,1.,-16.)
	else:
		game._place_hunter(start,"Listener",true)
	return true


func feedback(kind: String, payload: Dictionary) -> void:
	if kind=="chime_timeout":
		game.soundscape.play_at("clamp",Props.CHIMES_DESK+Vector3.UP,.76,-10.)
		game.ui.toast("TIME   /   Four seconds to regroup. Earlier phrases remain banked.",3.8)
		return
	var bell: int = payload.bell
	var origin := works.position(bell)+Vector3.UP*1.86
	if kind=="damper":
		game.soundscape.play_at("buckle",origin,1.,-13.)
		return
	if kind=="chime_warn":
		game.soundscape.play_at("pawl",origin,.78,-11.)
		game.ui.toast("Rail %d armed. It can move once, after the first phrase."%(bell+1),3.7)
		return
	if kind=="chime_stop":
		var text := "Brake engaged" if payload.braked else "Carriage locked"
		game.ui.toast("%s   /   Bell %d keeps its number."%[text,bell+1],2.7)
		return
	var error := kind=="chime_error"
	var felt: bool = not error and payload.damped
	game.apparatus.third.strike(bell,felt)
	game.soundscape.play_at(note_key(bell,felt),origin,1.,-15. if felt else (-7. if error else -11.))
	var arrived: bool = error and game.direct.replica==null and call_listener(works.position(bell))
	if not felt and game.direct.replica==null:
		game._report_noise(origin,1. if error else .65)
	if error:
		var warning := "Phrase restarts. Earlier banks hold."
		if arrived:
			warning = "Practice Listener   /   harmless. Crouch to lose it." if lesson!=null else "Listener in 2 s. Move away and crouch."
		game.ui.toast("WRONG BELL   /   "+warning,4.)
	elif payload.banked and state.chimes_phrase==1:
		if works.warning>0.:
			game.soundscape.play_at("tension",works.position(works.mark)+Vector3.UP,.68,-12.)
		game.ui.toast("PHRASE BANKED   /   "+(hold_text() if works.locked() else "Read the second score at the desk."),3.4)
