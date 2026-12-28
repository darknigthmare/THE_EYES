extends RefCounted
## Voluntary offers, campaign voices and help for published local sessions.
## No method can set a seal, move a teammate or read an unseen opponent.

const Accounts = preload("res://scripts/witness_accounts.gd")
const Rules = preload("res://scripts/observance_rules.gd")
const OFFER_SECONDS := 14.0
const TRACE_SECONDS := 8.0
var game
var actor: EyesSurvivor
var rules: Dictionary
var person: Dictionary
var stage := 0
var spoken := -1
var next_line := 6.0
var offer_left := 0.0
var trail := 0.0
var sample := 0.0
var quiet := 0.0
var active := false
var line := ""
var speaker := ""
var line_left := 0.0
var under_gaze := 0.0
var hints := {}


func configure(controller) -> void:
	game = controller
	actor = game.player
	rules = game.session_rules
	person = Accounts.PEOPLE[game.gloves.identity]
	stage = rules.get("stage",1)
	active = rules.get("temptation",false)
	if rules.get("assist") == "guide":
		for item in PracticeState.catalogue():
			hints[item.trial_id] = item.summary
	if rules.get("kind") == "endless":
		say("REGISTRAR","Set %d. Pressure %d of 4. Every warning still runs in full." % [stage,Rules.tier(rules)],6.0)


func say(name: String, text: String, duration := 5.2) -> void:
	speaker = name
	line = text
	line_left = duration


func answer(accept: bool) -> bool:
	if offer_left <= 0.0 or actor.downed or actor.eliminated or game.punishment or game.echo_open or game.director.phase != "hunt" or game.get_tree().paused:
		return false
	offer_left = 0.0
	game.ledger.deal = "accepted" if accept else "declined"
	if game.track!=null:
		game.track.mark(game.elapsed,"offer" if accept else "refusal")
	if accept:
		actor.stamina = actor.params.stamina
		trail = TRACE_SECONDS
		sample = 0.0
		game.soundscape.play("mark",0.86,-14)
	else:
		say("REGISTRAR","Your refusal has been entered in the book.",3.5)
	return true


func _offer(delta: float) -> void:
	if active and quiet>=1.8 and game.elapsed>=Rules.PREP+12 and (actor.stamina<actor.params.stamina*0.78 or game.elapsed>=Rules.PREP+46):
		active = false
		offer_left = OFFER_SECONDS
		game.ledger.deal = "offered"
	if offer_left>0.0:
		offer_left = maxf(0.0,offer_left-delta)
		if offer_left==0.0:
			game.ledger.deal = "expired"
	if trail>0.0:
		trail = maxf(0.0,trail-delta)
		sample -= delta
		if sample<=0.0 and trail>0.0:
			# The advertised cost is our own route, sampled once a second.
			# This steers attention, never bypasses a targeting check.
			game.last_noise = actor.target_point()
			game.noise_memory = minf(trail,1.0)
			sample = 1.0


func step(delta: float) -> void:
	if game.player_seen and not actor.eliminated and not actor.downed:
		under_gaze += delta
	if actor.eliminated or actor.downed or game.punishment or game.director.phase=="escape":
		if offer_left > 0.0:
			offer_left = 0.0
			game.ledger.deal = "expired"
		trail = 0.0
		quiet = 0.0
		line_left = 0.0
		return
	var danger: bool = game.player_seen or actor.gaze>10 or actor.invulnerability>0.0 or not game._trap_alert(actor).is_empty() or not game._hunter_alert(actor).is_empty()
	quiet = 0.0 if danger or game.echo_open else quiet+delta
	if game.director.phase=="hunt" and (active or offer_left>0.0 or trail>0.0):
		_offer(delta)
	if quiet<0.7:
		return
	line_left = maxf(0.0,line_left-delta)
	if rules.get("kind")=="campaign" and game.elapsed>=next_line and line_left<=0.0:
		var seals: int = game.director.seals.values().count(true)
		if seals>spoken and seals<3:
			spoken = seals
			next_line = game.elapsed+18.0
			say(person.name,person.talk[seals])


func text() -> String:
	if actor.downed or actor.eliminated or game.punishment or game.echo_open:
		return ""
	if trail>0.0:
		return "ROUTE REVEALED   /   %ds\nYour position is shared once a second." % ceili(trail)
	if offer_left>0.0:
		return "PRIVATE OFFER   /   %ds\n“%s”\nFull stamina. Share your route for 8s.\nY   Accept       N   Decline" % [ceili(offer_left),person.offer]
	if rules.get("assist")=="guide" and game.director.phase=="escape":
		return "GUIDED   /   Escape\nGo north. Hold the interaction at the open door for 1.5 seconds."
	if quiet<0.7:
		return ""
	if line_left>0.0:
		return speaker.to_upper()+"\n"+line
	if rules.get("assist")!="guide":
		return ""
	if game.director.phase=="preparation":
		return "GUIDED   /   Take a moment\nRead each inscription. The Eye cannot strike until the countdown ends."
	if game.hall!=null:
		if game.inspection.travelling:
			return "GUIDED   /   Return passage\nFollow the brass trim. Check the lower and upper routes at the stairs."
		return "GUIDED   /   "+game.ui.trial_name(game.director.annex.trial_id)+"\n"+hints[game.director.annex.trial_id]
	for slot in TrialSet.SLOT_VARIANTS:
		if not game.director.seals[slot]:
			var id: String = game.director.trial_for_slot(slot)
			return "GUIDED   /   "+game.ui.trial_name(id)+"\n"+hints[id]
	return ""
