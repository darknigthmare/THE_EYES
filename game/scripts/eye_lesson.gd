extends RefCounted
## Staged witnesses for Eye practice only. The physical arena, socket cost,
## aim cone, cover traces and trap warnings are the normal match validators.

const Registry = preload("res://scripts/register_ui.gd")
var game
var witness: EyesSurvivor
var lesson := 1
var start_socket := 0
var goal_plate := 0
var heard := false
var refused := false
var passed := false
var beat := 0.0
var hint := ""


func configure(controller, index: int) -> void:
	game = controller
	lesson = index
	witness = game.actors[0]
	witness.global_position = [Vector3(0,0,4.7),Vector3(-0.7,0,4.9),Vector3(1.7,0,14.7),Vector3(-14,0,-10)][lesson-1]
	goal_plate = game.seed_value%2
	if lesson == 4:
		witness.global_position.x = game.trap_points[goal_plate].x
		game.arena.open_exit(true)
	witness.move_target = witness.global_position
	witness.bot_hold = true
	start_socket = 2 if lesson>=3 else 0
	game._set_socket(start_socket,true)
	if lesson == 3:
		game.director.energy = 9.0
		_look(witness.target_point())
	game.ui.observance_label.text = "EYE TRAINING   /   %02d" % lesson
	game.ui.toast(Registry.LESSONS[lesson-1][0],2.0)


func _look(point: Vector3) -> void:
	var direction: Vector3 = point-game.socket_points[game.director.eye_socket]
	game.eye_yaw = atan2(-direction.x,-direction.z)
	game.eye_pitch = clampf(atan2(direction.y,Vector2(direction.x,direction.z).length()),-1.4,0.35)
	game._update_eye_rotation()


func step(delta: float) -> void:
	if game.director.phase != "hunt":
		return
	if lesson == 2:
		beat -= delta
		if beat <= 0.0:
			beat = 3.2
			heard = true
			game.soundscape.footfall(witness,1.0,game.elapsed)
			if not refused:
				game.ui.toast("FOOTSTEPS   /   South of the central monument",2.0)
	if lesson == 3:
		game.arena.relay_wheel.rotation.z += delta*0.53


func prompt() -> String:
	if game.director.phase == "preparation":
		return "Staged exercise   /   Wait for the Eye to open."
	if game.socket_warning_left>0.0:
		return "The lids are closed. Wait for the new socket to open."
	if lesson < 3 and not refused:
		if game.director.eye_socket != start_socket:
			return "Return to socket 1 first. Test the cover before moving."
		return "RMB at the central monument. Can a sound reveal a target?" if lesson==2 else "RMB at the central monument. Test the blocked mark."
	if lesson < 3 and game.director.eye_socket==start_socket:
		return "Stone blocked the mark. No charge. Switch to socket 3."
	if lesson == 4:
		var side := "west" if goal_plate==0 else "east"
		return "Socket 1   /   LMB on the %s bay plate, beside the altar." % side
	if game.director.energy < 20.0:
		return "The operator is exposed. Wait for 20 energy before marking."
	return "Aim at the witness with the mouse. RMB to mark in clear sight."


func command(button: int) -> bool:
	if passed or game.director.phase!="hunt" or game.socket_warning_left>0.0:
		return false
	if lesson == 4:
		if button != MOUSE_BUTTON_LEFT or game._aimed_trap()!=goal_plate:
			game.ui.toast("Check the two approaches. Only the occupied lane counts.",2.5)
			return false
		if not game._activate_trap(goal_plate):
			game.ui.toast("A visible idle plate costs 25 energy.",2.5)
			return false
		return _pass()
	if button!=MOUSE_BUTTON_RIGHT:
		game.ui.toast("Use the right button to test a mark.",2.0)
		return false
	if lesson<3 and not refused:
		if game.director.eye_socket != start_socket or (lesson==2 and not heard):
			game.ui.toast(prompt(),2.0)
			return false
		var axis: Vector3 = (witness.target_point()-game.eye_origin()).normalized()
		if game.eye_forward.dot(axis)<0.95:
			game.ui.toast("Aim lower, at the central monument.",2.0)
			return false
		# Never pass on a miss, an empty pool or a cooldown. The body must
		# actually be behind a wall and otherwise affordable.
		if game.director.can_use("mark") and not game.has_sight(game.eye_origin(),witness.target_point()):
			var before: float = game.director.energy
			refused = not game._mark(witness) and game.director.energy==before
		game.ui.toast(prompt(),3.4)
		return false
	if game._aimed_actor()!=witness:
		game.ui.toast("No clear line of sight. Check the socket and reticle.",2.0)
		return false
	if not game._mark(witness):
		game.ui.toast("Mark needs 20 energy and a ready cooldown.",2.0)
		return false
	return _pass()


func _pass() -> bool:
	passed = true
	game.director.finish_lesson()
	witness.active = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var saved: bool = game.chronicle.record_lesson(lesson,game.qa_capture.is_empty() and not game.profiling)
	var text: String = ["A blocked attempt costs nothing. Changing sockets opens a real sight line.",
		"Sound indicates a region. Only a clear view authorizes a mark.",
		"The same energy pays for both a socket change and a mark. Reserve 20 for your target.",
		"A visible, idle plate takes 25 energy and always gives a warning."][lesson-1]
	game.ui.show_result(true,text,"LESSON %d OF 4     /     NO SCORE" % lesson)
	game.ui.result_title.text = "EXERCISE PASSED"
	game.ui.result_return.text = "MAIN MENU"
	game.ui.continue_button.text = "NEXT LESSON" if lesson<4 else "RETURN TO THE REGISTER"
	game.ui.continue_button.show()
	game.ui.continue_button.grab_focus()
	game.ui.ledger_label.text = "" if saved else "Session only   /   "+game.chronicle.last_error
	game.soundscape.play("checkpoint",1.0,-12)
	return true
