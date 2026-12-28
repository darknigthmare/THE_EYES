class_name EyesTrialApparatus
extends Node3D
## Physical, spatial presentation for the three Second Observance trials.
## Match rules live in TrialSet; this node never awards progress by itself.

const ThirdApparatus = preload("res://scripts/third_apparatus.gd")

const RELIC_NAMES: Array[String] = ["ORB", "SPIRE", "CUBE", "RING", "CROWN", "DIAMOND"]
const RELIC_POSITIONS: Array[Vector3] = [Vector3(-22,0,10),Vector3(-17,0,14),Vector3(-12,0,11),Vector3(12,0,11),Vector3(17,0,14),Vector3(22,0,10)]
const CRADLE_POSITIONS: Array[Vector3] = [Vector3(-21.2,0,-12),Vector3(-19.5,0,-9.2),Vector3(-15.5,0,-9.2),Vector3(-13.2,0,-12)]
const VAULT_DESK: Vector3 = Vector3(-17,0,-13)
const RITUAL_CENTER: Vector3 = Vector3(17,0,-13)
const EMBER_POSITION: Vector3 = Vector3(17,0,-9.3)
const VESSEL_POSITIONS: Array[Vector3] = [Vector3(13.2,0,-11),Vector3(13.5,0,-15.4),Vector3(17,0,-17.3),Vector3(20.5,0,-15.4),Vector3(20.8,0,-11)]
const CLOCK_CENTER: Vector3 = Vector3(0,0,14)
const CLOCK_LEVERS: Array[Vector3] = [Vector3(-3.5,0,16),Vector3(0,0,18.2),Vector3(3.5,0,16)]
const TRIAL_NAMES: Dictionary = {"silent":"SILENT COUNTDOWN","echoes":"TRIAL OF THE ECHOES","relay":"CLOCKWORK RELAY","vault":"THE MEMORY VAULT","ritual":"THE RITUAL CIRCLE","clock":"THE CLOCK ROOM","light":"LIGHT IN THE DARKNESS","strings":"STRINGS OF DESPAIR","chimes":"CHIMES OF DOOM"}

var arena: EyesArena
var state
var relic_nodes: Array[Node3D] = []
var cradle_objects: Array[Node3D] = []
var vessel_flames: Array[MeshInstance3D] = []
var clock_hands: Array[Node3D] = []
var clock_readout: Label3D
var vault_reference: Label3D
var ritual_reference: Label3D
var ember: Node3D
var hold_ring: MeshInstance3D
var reveal_left: float = 0.0
var age: float = 0.0
const PropertyOffice = preload("res://scripts/property_office.gd")
var office: PropertyOffice
const Candelabra = preload("res://scripts/candelabra.gd")
var candles: Candelabra
const Regulator = preload("res://scripts/regulator.gd")
var regulator: Regulator
var third: ThirdApparatus

const Batch = preload("res://scripts/casting_batch.gd")
const PARTS := {
	"vault":PropertyOffice.PARTS,"ritual":Candelabra.PARTS,"clock":Regulator.PARTS,
	"light":ThirdApparatus.PARTS,"strings":ThirdApparatus.Rigging.PARTS,"chimes":ThirdApparatus.Belfry.PARTS,
}


func retire() -> void:
	state = null
	third = null
	for child in get_children():
		remove_child(child)
		child.queue_free()
	relic_nodes.clear()
	cradle_objects.clear()
	vessel_flames.clear()
	clock_hands.clear()
	clock_readout = null
	vault_reference = null
	ritual_reference = null
	ember = null
	hold_ring = null
	reveal_left = 0.0
	office = null
	candles = null
	regulator = null


func configure(p_arena: EyesArena, p_state) -> void:
	var supply := Batch.new()
	for id in p_state.slot_trials.values():
		if PARTS.has(id):
			supply.request(PARTS[id])
	retire()
	arena = p_arena
	state = p_state
	if state.trial_for_slot("silent") == "vault":
		office = PropertyOffice.new()
		office.models = supply.collect(PropertyOffice.PARTS)
		office.build(self)
	if state.trial_for_slot("echoes") == "ritual":
		candles = Candelabra.new()
		candles.models = supply.collect(Candelabra.PARTS)
		candles.build(self)
	if state.trial_for_slot("relay") == "clock":
		regulator = Regulator.new()
		regulator.models = supply.collect(Regulator.PARTS)
		regulator.build(self)
	third = ThirdApparatus.new()
	add_child(third)
	third.configure(arena,state,supply)
	supply.retire()
	refresh(0.0)

func _root_at(point: Vector3) -> Node3D:
	var node = Node3D.new()
	node.position = point
	add_child(node)
	return node

func show_vault_reference() -> void:
	if state != null and state.trial_for_slot("silent") == "vault":
		state.cards.display()
		refresh(0.0)

func _process(delta: float) -> void:
	if state == null or get_tree().paused:
		return
	refresh(delta)

func refresh(delta: float) -> void:
	age += delta
	if third != null:
		third.refresh(delta)
	reveal_left = state.cards.shown
	if office!=null:
		office.read(self,delta)
	if candles!=null:
		candles.read(self,delta)
	if regulator!=null:
		regulator.read(self,delta)
