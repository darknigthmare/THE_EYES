class_name PracticeState
extends RefCounted
## One selected trial, with no match timer or result. World validation stays in
## the existing trial worlds; the workshop never substitutes solved puzzles.

const TrialSetRules = preload("res://scripts/trial_set.gd")
const OBSERVATORY_IDS = ["silent", "echoes", "relay", "vault", "ritual", "clock", "light", "strings", "chimes"]
const TRIAL_IDS = OBSERVATORY_IDS + TrialSetRules.Annex.IDS
const MAX_SECONDS: float = 31536000.0

var trial_id: String = ""
var slot_id: String = ""
var seed: int = 0
var elapsed: float = 0.0
var active: bool = false
var completed: bool = false


func configure(p_trial_id: String, p_seed: int) -> bool:
	var slot: String = TrialSetRules.slot_for_trial(p_trial_id)
	if slot.is_empty() or not TrialSetRules.valid_practice_seed(p_seed):
		return false
	trial_id = p_trial_id
	slot_id = slot
	seed = p_seed
	elapsed = 0.0
	active = true
	completed = false
	return true


func step(delta: float) -> void:
	if active and is_finite(delta) and delta > 0.0:
		# This is a storage bound, never a deadline or a completion condition.
		elapsed = minf(MAX_SECONDS, elapsed + minf(delta, MAX_SECONDS))


func complete(p_trial_id: String) -> Dictionary:
	if not active or completed or p_trial_id != trial_id:
		return {}
	active = false
	completed = true
	return {"trial_id": trial_id, "slot_id": slot_id, "seed": seed, "elapsed": elapsed}


func snapshot() -> Dictionary:
	return {"trial_id": trial_id, "slot_id": slot_id, "seed": seed, "elapsed": elapsed, "active": active, "completed": completed}


static func entry(p_trial_id: String) -> Dictionary:
	for item: Dictionary in catalogue():
		if str(item.trial_id) == p_trial_id:
			return item
	return {}


static func catalogue() -> Array[Dictionary]:
	# Fresh values on every call keep UI edits from changing the shared catalogue.
	var entries: Array[Dictionary] = [
		{
			"trial_id": "silent", "slot_id": "silent", "title": "Silent Countdown",
			"summary": "Carry three motes to the north-west altar, one at a time.",
			"instructions": [
				"Find a cyan mote in the arena and press E within reach to pick it up.",
				"Carry it to the north-west altar and press E to deliver it.",
				"Repeat with the two remaining motes. Each delivery stays banked.",
				"Use G if you need to drop your mote. Carrying and movement follow the normal match rules.",
			],
			"checkpoints": "Each of the three deliveries is permanent for this attempt.",
			"controls": "E pick up / deliver · G drop · Ctrl crouch",
		},
		{
			"trial_id": "echoes", "slot_id": "echoes", "title": "Trial of the Echoes",
			"summary": "Observe four symbols, then repeat their order at the north-east shrine.",
			"instructions": [
				"Approach the north-east shrine and press E to open its memory panel.",
				"Watch the four symbols. Use R to replay the sequence whenever you need it.",
				"Enter the same order with keys 1–4 or the symbol buttons.",
				"A wrong symbol resets the current sequence. E or Escape closes the panel.",
			],
			"checkpoints": "Complete all four symbols in one correct sequence.",
			"controls": "E open / close · 1–4 symbols · R replay · Esc close",
		},
		{
			"trial_id": "relay", "slot_id": "relay", "title": "Clockwork Relay",
			"summary": "Hold the southern relay and learn how its charge checkpoints work.",
			"instructions": [
				"Approach the southern relay and hold E while in reach.",
				"Keep holding until its charge fills. A normal survivor needs twelve seconds of active charge.",
				"Use E on the left lever to retain work for six seconds or on the right lever for cover.",
				"Tinker's normal machinery advantage still applies. Notebook best times are kept per survivor archetype.",
			],
			"checkpoints": "Charge banks at one third and two thirds.",
			"controls": "Hold E wheel · E at a side lever · Release to stop",
		},
		{
			"trial_id": "vault", "slot_id": "silent", "title": "The Memory Vault",
			"summary": "Memorize the four relics and fill their matching north-west cradles.",
			"instructions": [
				"E shows four relics at the north-west desk. Practice gives you 12s. Live play gives 8s. R pins one visible row.",
				"Find a matching shelf in the south. Check its shape and stamp even if a sign is covered. E takes the object.",
				"Press R to lift your item for inspection. Carry it to the matching cradle and press E. Each fit is permanent.",
				"Repeat the reading to see all four together. A wrong placement keeps the item in hand. G returns it to its shelf.",
			],
			"checkpoints": "Every correctly filled cradle stays filled.",
			"controls": "E read / take / place · R pin / inspect · G return",
		},
		{
			"trial_id": "ritual", "slot_id": "echoes", "title": "The Ritual Circle",
			"summary": "Carry the ember through five vessels, then remain inside the circle.",
			"instructions": [
				"E at the north-east tablet copies five numbers for 10s. The Roman numerals give the order. The names and numbers identify the vessels.",
				"Take the ember with E. R marks a vessel. Follow BEGIN HERE and AFTER, using E to light each wick. Two and four are secure.",
				"A mistake returns the ember. In live play, bank quickly or aim a lamp at a threatened wick. Walk through the rotating veil.",
				"At five, walk inside the ring for eight unbroken seconds. E at the tablet dismisses the west procession in practice.",
			],
			"checkpoints": "Vessels bank at two and four. The final circle hold must be continuous.",
			"controls": "E read / take / light / dismiss · R mark · G return",
		},
		{
			"trial_id": "clock", "slot_id": "relay", "title": "The Clock Room",
			"summary": "Turn coupled hands to match the southern clock's visible target.",
			"instructions": [
				"Read the south clock. Hands wrap from 5 to 0. R at the desk previews six turns without applying them.",
				"At a lever, E turns forward and R turns backward. A moves A+B, B moves B+C, and C moves C+A.",
				"Match all three hands to their targets, then press E at the centre to submit.",
				"X at a matching lever pins that hand. Its partner gets both steps. X at the centre restores the bank or start.",
			],
			"checkpoints": "Pin a matching hand after at least two turns to save one position. In practice the pin stays until released.",
			"controls": "E turn or submit · R reverse or test · X pin or reset",
		},
		{
			"trial_id": "light", "slot_id": "silent", "title": "Light in the Darkness",
			"summary": "Carry numbered cells through safe light and align three matching lamps.",
			"instructions": [
				"Pick up a numbered cell with E and bring it to the matching numbered lamp along the west side of the arena.",
				"The fuel line falls while carrying. Stand within 3 m of a visible lit refuge to refill. Look for its outer ring on the map.",
				"With charge remaining, stand still in reach of the matching lamp and hold E for two continuous seconds.",
				"Movement, lost reach or empty charge interrupts alignment. Recharge and start a fresh hold; G returns the cell to its source.",
			],
			"checkpoints": "Each aligned lamp stays lit and becomes another recharge refuge.",
			"controls": "E pick up · Hold E align while still · G return cell",
		},
		{
			"trial_id": "strings", "slot_id": "echoes", "title": "Strings of Despair",
			"summary": "Read the clue and cut the matching tagged rope through three stages.",
			"instructions": [
				"Read the current clue in the north-east bay: it names the left or right pair and a shape family.",
				"Circle and Crescent are curved. Triangle and Diamond are angular. R marks a rope or clears your mark.",
				"Stand still within reach of the matching rope and hold E for two continuous seconds to cut it.",
				"Release E before each new cut. A wrong rope causes a three-second catch; correctly completed stages stay banked.",
			],
			"checkpoints": "Three stages are banked separately. The clue and tags change after each correct pull.",
			"controls": "E read · R mark · Hold E cut while still · Release between cuts",
		},
		{
			"trial_id": "chimes", "slot_id": "relay", "title": "Chimes of Doom",
			"summary": "Read and play two four-note phrases on the southern numbered bells.",
			"instructions": [
				"Press E at the south desk to hear and see four bells. Each number matches a different shape.",
				"Walk to each required bell and press E to strike it in order. Respect the short delay between strikes.",
				"R on a bell takes manual control of one damper. At the desk R restores automatic damping in practice.",
				"A mistake restarts this phrase. Crouch to lose the harmless practice Listener. It follows loud sounds.",
			],
			"checkpoints": "The first phrase stays banked while you practise the second.",
			"controls": "E preview or strike · R damper · R at desk for auto",
		},
	]
	entries.append_array(TrialSetRules.Annex.catalogue())
	return entries
