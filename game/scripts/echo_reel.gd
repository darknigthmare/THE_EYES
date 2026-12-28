extends RefCounted
## Teaching clock shared by the host and local player. The false impression
## occupies one extra beat between signs II and III. It carries no answer.

const LEAD := .65
const BEAT := .90
const LIT := .67
const FALSE_BEAT := -2
const READY := 4
const REACH := 5.0

var counterfeit := -1
var waiting := -1
var until := 0.
var started := -1.
var listener := 0
var heard: Array[int] = [-1,-1,-1,-1]
var last_contact := -1.
var next_press := 0.
var previous := Vector2i(-1,-1)


func plant(now: float, life: float, pattern: int) -> void:
	if not is_finite(now) or not is_finite(life) or life<=0. or pattern not in range(4):
		return
	# Lock the cut before the second real sign goes dark. A late cast
	# cannot slip back into a demonstration or close an open input window.
	if started>=0. and now>=started and now<started+LEAD+BEAT+LIT and counterfeit<0:
		counterfeit = pattern
	else:
		waiting = pattern
		until = now+life


func begin(now: float) -> void:
	listener = 0
	heard.fill(-1)
	previous = Vector2i(-1,-1)
	started = now
	counterfeit = waiting if now<until else -1
	waiting = -1


func stop() -> void:
	listener = 0
	started = -1.
	counterfeit = -1


func duration() -> float:
	return LEAD + BEAT*(5 if counterfeit>=0 else 4)


# t is relative to the first real beat. The Workshop may stretch this time.
# x is the only visible glyph, y the real step number or an out-of-band tag.
func sample(sequence: Array[int], t: float) -> Vector2i:
	if t<0. or not is_finite(t) or sequence.size()!=4:
		return Vector2i(-1,-1)
	if t+LEAD+1e-8>=duration():
		return Vector2i(-1,READY)
	var index := floori((t+1e-8)/BEAT)
	var lit := t-BEAT*index<LIT
	if counterfeit>=0 and index==2:
		return Vector2i(counterfeit if lit else -1,FALSE_BEAT)
	if counterfeit>=0 and index>2:
		index -= 1
	return Vector2i(sequence[index] if lit else -1,index)


static func prompt(index: int, progress: int) -> String:
	if index==FALSE_BEAT:
		return "FALSE ECHO    /    Ignore the crossed stamp."
	if index<0:
		return "Remember four stamped signs. Ignore any crossed stamp."
	if index==READY:
		return "Repeat with 1–4. R replays. E steps away.    %d / 4"%progress
	return "REGISTRAR    /    Sign %d of 4"%(index+1)


# Only one automaton can work the keyboard. It learns the visible beats
# and retries after a missed demonstration. A human opening the panel
# immediately takes over through begin(), without losing accepted inputs.
func listen(game, id: int) -> void:
	if game.echo_open or game.direct.owns_echo() or game.director.seals.echoes:
		return
	var now: float = game.elapsed
	if listener==0 or now-last_contact>.23:
		begin(now)
		listener = id
		next_press = 0.
		game.arena.show_echo(-1)
	if id!=listener:
		return
	last_contact = now
	var trial: TrialDirector = game.director
	var cue := sample(trial.echo_sequence,now-started-LEAD)
	if cue.y==READY:
		if heard.has(-1):
			stop()
			return
		if now-started>=duration()+.75 and now>=next_press:
			var symbol := heard[trial.echo_index]
			game.arena.show_echo(symbol,.31)
			game.soundscape.machine("treadle",symbol)
			next_press = now+1.2
			if not trial.input_echo(symbol) or trial.seals.echoes:
				stop()
		return
	if cue!=previous:
		previous = cue
		if cue.x>=0 and cue.y>=0:
			heard[cue.y] = cue.x
			game.arena.show_echo(cue.x,LIT)
			game.soundscape.machine("treadle",cue.x)
		else:
			game.arena.show_echo(-1)
