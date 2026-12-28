extends SceneTree
## Build deterministic, scalar DataTable sources from the runnable rules.
## Ordinary test runs are read-only. No Unreal Editor or C++ module required.
const Lobby = preload("res://scripts/observance_rules.gd")
const Workshop = preload("res://scripts/practice_state.gd")
const Accounts = preload("res://scripts/witness_accounts.gd")
const Plans = preload("res://scripts/record_plan.gd")
const Threat = preload("res://scripts/hazard_array.gd")
const Hunter = preload("res://scripts/hunter.gd")
const Kit = preload("res://scripts/field_kit.gd")
const Whisper = preload("res://scripts/whisper_clock.gd")
const Reel = preload("res://scripts/echo_reel.gd")
const Lever = preload("res://scripts/relay_controls.gd")
const Inputs = preload("res://scripts/controls.gd")
const Captions = preload("res://scripts/directional_caption.gd")
const EDITION := "0.9.0"
const BLUEPRINTS := {
	"silent":"Silent","echoes":"Echoes","relay":"Relay","vault":"MemoryVault",
	"ritual":"RitualCircle","clock":"ClockRoom","light":"LightInDarkness",
	"strings":"StringsOfDespair","chimes":"ChimesOfDoom",
	"labyrinth":"LabyrinthOfShadows","threads":"ThreadsOfFate","illusions":"BridgeOfIllusions",
	"glass":"GlassSymphony","babel":"TowerOfBabel","mirrors":"MirrorsOfDeceit","abyss":"AbyssWalk",
	"chains":"WardensChains","marionette":"MarionettesDance","spiral":"SpiralStairs",
	"time":"StringsOfTime","gauntlet":"Gauntlet","carousel":"InfernalCarousel",
	"masks":"MasksOfFear","bone":"BoneBridge","whispers":"WhispersOfTheVoid"
}
const ITEMS := ["mote","lamp","pebble","brace","dressing","cutter","probe","ember","support","vessel","mask","relic"]
const KEY_NAMES := {KEY_1:"One",KEY_2:"Two",KEY_3:"Three",KEY_4:"Four",KEY_5:"Five",KEY_6:"Six",
	KEY_SHIFT:"LeftShift",KEY_CTRL:"LeftControl",KEY_SPACE:"SpaceBar",KEY_ESCAPE:"Escape",KEY_TAB:"Tab",
	-MOUSE_BUTTON_LEFT:"LeftMouseButton",-MOUSE_BUTTON_RIGHT:"RightMouseButton",
	-MOUSE_BUTTON_WHEEL_UP:"MouseScrollUp",-MOUSE_BUTTON_WHEEL_DOWN:"MouseScrollDown"}
const BUTTON_NAMES := ["FaceButton_Bottom","FaceButton_Right","FaceButton_Left","FaceButton_Top",
	"Special_Left","","Special_Right","LeftThumbstick","RightThumbstick","LeftShoulder","RightShoulder",
	"DPad_Up","DPad_Down","DPad_Left","DPad_Right"]
const KINDS := {"n":"Name","s":"String","b":"Boolean","f":"Float","i":"Integer"}
var repository := ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
var catalogue: Dictionary
var failures := 0
var count := 0
var tables := {}
var schema := ""


func _initialize() -> void:
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(repository+"/data/design_catalog.json"))
	if not doc is Dictionary or not doc.has("godot_candidate"):
		printerr("FAIL: run from a source checkout with the design catalogue.")
		quit(1)
		return
	catalogue = doc
	_observances()
	_anchors()
	_first()
	_legacy()
	_people()
	_intake()
	_masks()
	_tow()
	_span()
	_wave()
	_reflections()
	_powers()
	_equipment()
	_controls()
	_sounds()
	_weather()
	_rendering()
	if failures>0:
		quit(1)
		return
	var write := OS.get_cmdline_user_args()==PackedStringArray(["--write"])
	schema = "# Current Blueprint row structures\n\nGenerated from the playable rules by [the handoff test](../../game/tests/test_blueprint_tables.gd). "
	schema += "The first column in each CSV is the row key. Omit it from the structure. Lengths use centimetres and speeds use centimetres per second. "
	schema += "Keys and asset names are identifiers. Use an editor-owned registry for the actual class references.\n"
	for id in tables:
		_render(id,write)
	_output("SCHEMAS.md",schema,write)
	print("Blueprint tables: %d generated tables, %d rows, %d failures"%[tables.size(),count,failures])
	quit(1 if failures>0 else 0)


func _verify(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+message)


func _table(id: String, structure: String, columns: String) -> void:
	tables[id] = {"structure":structure,"columns":columns.split(" "),"rows":[],"ids":{}}


func _add(id: String, row: Array) -> void:
	var table: Dictionary = tables[id]
	var key := str(row[0]).to_lower()
	var label := id+"/"+key
	_verify(not key.is_empty() and not table.ids.has(key) and key!="none",label+" needs a unique FName")
	table.ids[key] = true
	if row.size()!=table.columns.size()+1:
		_verify(false,label+" wrong column count")
		return
	for i in table.columns.size():
		var field: String = table.columns[i]
		var item: Variant = row[i+1]
		var valid := false
		match field.get_slice(":",1):
			"i": valid = item is int
			"f": valid = (item is int or item is float) and is_finite(float(item))
			"b": valid = item is bool
			"n": valid = item is String and item.is_valid_identifier()
			"s": valid = item is String and not "\n" in item and not "\r" in item
		_verify(valid,label+" invalid "+field+" = "+str(item))
	table.rows.append(row)
	count += 1


func _cell(value: Variant) -> String:
	if value is bool:
		return "True" if value else "False"
	if value is float:
		return str(snappedf(value,0.00001)).trim_suffix(".0")
	var text := str(value)
	return "\""+text.replace("\"","\"\"")+"\"" if "," in text or "\"" in text else text


func _render(id: String, write: bool) -> void:
	var table: Dictionary = tables[id]
	var columns := PackedStringArray(["Name"])
	schema += "\n## [DT_%s](DT_%s.csv)\n\nCreate **ST_%sRow** for %d rows.\n\n"%[id,id,table.structure,table.rows.size()]
	schema += "| Member | Blueprint type |\n| --- | --- |\n"
	for definition in table.columns:
		var name: String = definition.get_slice(":",0)
		columns.append(name)
		schema += "| "+name+" | "+KINDS[definition.get_slice(":",1)]+" |\n"
	var text := ",".join(columns)+"\n"
	for row in table.rows:
		text += ",".join(row.map(_cell))+"\n"
	_output("DT_"+id+".csv",text,write)


func _output(name: String, content: String, write: bool) -> void:
	var path := repository+"/unreal/Data/"+name
	if write:
		var file := FileAccess.open(path,FileAccess.WRITE)
		if file:
			file.store_string(content)
			file.close()
	_verify(FileAccess.file_exists(path) and FileAccess.get_file_as_string(path).replace("\r\n","\n")==content,
		name+" is stale. Review source rules, then run test_blueprint_tables.gd -- --write.")


func _observances() -> void:
	var by_id: Dictionary = catalogue.godot_candidate.workshop_and_match_trial_ids
	var card: Array = Workshop.catalogue()
	_verify(card.size()==25 and BLUEPRINTS.size()==25 and by_id.size()==25,"exactly 25 distinct trial IDs")
	_table("TrialRegistry","TrialRegistry","CatalogueId:n SlotId:n BlueprintAssetName:n")
	_table("PracticeDrills","PracticeDrill","CatalogueId:n SlotId:n DisplayOrder:i DisplayName:s LearningGoal:s RulesVersion:s")
	_table("TrialSteps","TrialStep","TrialId:n StepNumber:i Instruction:s")
	_table("TrialPrompts","TrialPrompt","Controls:s Checkpoints:s Goal:s Action:s Risk:s Counter:s")
	for i in card.size():
		var item: Dictionary = card[i]
		var id: String = item.trial_id
		var number: Variant = by_id.find_key(id)
		_verify(item.slot_id==Lobby.Trials.slot_for_trial(id) and number!=null,"slot and catalogue join "+id)
		_add("TrialRegistry",[id,number,item.slot_id,"BP_Trial"+BLUEPRINTS[id]])
		_add("PracticeDrills",[id,number,item.slot_id,i+1,item.title,item.summary,EDITION])
		for j in item.instructions.size():
			_add("TrialSteps",[id+"_"+str(j+1),id,j+1,item.instructions[j]])
		_add("TrialPrompts",[id,item.controls,item.checkpoints]+preload("res://scripts/trial_cards.gd").NOTES[id])
	_table("TrialSlots","TrialSlot","BayId:n FirstTrialId:n SecondTrialId:n ThirdTrialId:n")
	for slot in Lobby.Trials.SLOT_VARIANTS:
		var corner: String = {"silent":"northwest","echoes":"northeast","relay":"south"}[slot]
		_add("TrialSlots",[slot,corner]+Lobby.Trials.SLOT_VARIANTS[slot])
	_table("Contracts","Contract","DisplayName:s NorthwestVariant:i NortheastVariant:i SouthVariant:i SealCount:i RulesVersion:s")
	_table("TrialPools","TrialPool","ContractId:n TrialId:n PoolOrder:i")
	for contract in Lobby.CARDS:
		var variant: int = {"first":0,"second":1,"third":2,"mix":-1}.get(contract,-2)
		_add("Contracts",[contract,Lobby.CARDS[contract],variant,variant,variant,3,EDITION])
		if variant==-2:
			var pool := Lobby.options(contract,0)
			_verify(pool.size()>=3,"sufficient distinct annex choices for "+contract)
			for index in pool.size():
				var trial: String = pool[index]
				_verify(trial in Lobby.Trials.Annex.IDS,"valid inspection trial")
				_add("TrialPools",[contract+"_"+trial,contract,trial,index+1])
	_table("ModeDefaults","ModeDefault","DisplayName:s ContractId:n FirstStage:i SurvivorCount:i EyeController:n DifficultyId:n HuntSeconds:f RecoveryId:n AssistId:n Temptation:b")
	for id in Lobby.NAMES:
		var rule := Lobby.preset(id,1)
		_verify(Lobby.problem(rule).is_empty(),"playable preset "+id)
		_add("ModeDefaults",[id,Lobby.NAMES[id],rule.contract,rule.stage,rule.count,rule.eye,rule.difficulty,0 if id=="training" else rule.hunt,rule.recovery,rule.assist,rule.temptation])
	_table("Campaign","Campaign","ActNumber:i Title:s BeforeText:s AfterText:s")
	_table("Records","Record","RealmId:n Side:n FloorHeightCm:f RoomTitle:s ShiftSeconds:f DocumentTitle:s Account:s")
	for i in Lobby.CHAPTERS.size():
		var realm: String = Lobby.CHAPTERS[i]
		var act: Dictionary = Accounts.ACTS[i]
		_add("Campaign",[realm,i+1,act.name,act.before,act.after])
		for j in 2:
			var number := 2*i+j
			var record: Array = Accounts.RECORDS[number]
			_add("Records",["record_%02d"%(number+1),realm,"west" if j==0 else "east",
				(1 if j==0 else -1)*Lobby.Realms.HEIGHT*100,Plans.NAMES[realm][j],Plans.SHIFTS[realm],record[0],record[1]])



func _intake() -> void:
	const Cycle = preload("res://scripts/index_cycle.gd")
	const Gates = preload("res://scripts/index_gates.gd")
	_table("IndexPlans","IndexPlan","Plan:i NextPlan:i LaneMask:i Sign:s ShiftSeconds:f NoticeSeconds:f TravelSeconds:f HeightCm:f ClearanceCm:f")
	for plan in Cycle.PLANS.size():
		var cycle := Cycle.new()
		cycle.start(plan)
		_verify(Cycle.PLANS[plan] in [1,2,4,3] and cycle.admits(Cycle.PRIMARY[plan]),"open lane in plan "+str(plan))
		_add("IndexPlans",["intake_"+str(plan),plan,cycle.next(),Cycle.PLANS[plan],Cycle.LEGENDS[plan],
			Cycle.PERIOD,Cycle.NOTICE,Cycle.TRAVEL,100*Gates.LIFT,100*Gates.CLEARANCE])


func _reflections() -> void:
	const G = preload("res://scripts/glass_record.gd")
	_table("MirrorGallery","MirrorFrame","Bank:i Lane:i ForwardCm:f RightCm:f ApproachCm:f WidthCm:f LiftCm:f ClearCm:f StepCm:f TravelSeconds:f ReadingSeconds:f WarningSeconds:f DecoySeconds:f KnockSeconds:f ReachSeconds:f FadeSeconds:f")
	for row in 3:
		for lane in 3:
			var at := G.frame(row,lane)
			_add("MirrorGallery",["frame_%d%d"%[row+1,lane+1],row,lane,-at.z*100.,at.x*100.,G.RECESS*100.,
				G.HALF*200.,G.LIFT*100.,G.CLEARANCE*100.,G.PASS*100.,G.TRAVEL,G.WINDOW,G.CALL,G.DECOY,G.WARNING,G.RELEASE,G.LINGER])


func _wave() -> void:
	const W = preload("res://scripts/acoustic_wave.gd")
	_table("SoundGallery","AcousticScreen","Bank:i Lane:i ForwardCm:f RightCm:f RearCm:f CheekCm:f HalfCm:f DepthCm:f HeightCm:f LatchSeconds:f WestSeconds:f EastSeconds:f NeutralSeconds:f WarningSeconds:f ShardSeconds:f RadiusCm:f WaveDamage:f ShardDamage:f WindowSeconds:f")
	for row in 3:
		for lane in 3:
			var at := W.station(row,lane)
			_add("SoundGallery",["pocket_%d%d"%[row+1,lane+1],row,lane,-at.z*100.,at.x*100.,-W.BACK*100.,W.CHEEK*100.,W.HALF*100.,W.DEPTH*100.,(W.LOW if row==1 else W.HIGH)*100.,
				W.GRACE,W.PERIOD-W.TRIM,W.PERIOD+W.TRIM,W.PERIOD,W.ALARM,W.SPLINTERS,W.REACH*100.,W.PULSE_HIT,W.CHIP_HIT,W.WINDOW])
	_table("WaveSources","WaveEmitter","ForwardCm:f RightCm:f Side:i ReachCm:f")
	for side: int in [-1,1]:
		var aim := W.horn(side)
		_add("WaveSources",["west" if side<0 else "east",-aim.z*100.,aim.x*100.,side,W.SPREAD*100.])


func _span() -> void:
	const S = preload("res://scripts/span_record.gd")
	_table("Weighbridge","SpanBed","Bank:i Lane:i ForwardCm:f RightCm:f WidthCm:f LengthCm:f DropCm:f RiseSeconds:f HoldSeconds:f WindowSeconds:f WarningSeconds:f SwitchSeconds:f AimCm:f LagSeconds:f")
	for key in 9:
		var at := S.centre(key)
		_add("Weighbridge",["bed_%d"%(key+1),floori(key/3.),key%3,-at.z*100.,at.x*100.,S.HALF.x*200.,S.HALF.y*200.,S.DROP*100.,S.RISE,S.HOLD,S.WINDOW,S.CALL,S.SWAP,S.AIM*100.,S.LAG])


func _tow() -> void:
	const Line = preload("res://scripts/tow_line.gd")
	const Trays = preload("res://scripts/loom_trays.gd")
	_table("TowBanks","TowBank","Ordinal:i XCm:f YCm:f ReachCm:f SlackCm:f TautCm:f OverloadCm:f ReleaseCm:f StrainSeconds:f InjuryHp:f SledCmPerSec:f ReelCmPerSec:f ReelSeconds:f SeekSeconds:f LiftSeconds:f TrayDepthCm:f TrayPeriodSeconds:f WarningSeconds:f SweepSeconds:f")
	for i in 4:
		var at := Line.post(i)
		_add("TowBanks",["bed_"+str(i+1),i,-100*at.z,100*at.x,100*Line.CONTACT,100*Line.SLACK,
			100*Line.TAUT,100*Line.LONG,100*Line.CUT,Line.LOAD_SECONDS,Line.BITE,100*Line.SPEED,
			100*Line.HAUL_SPEED,Line.HAUL,Line.SEEK,Line.LIFT,100*Trays.DROP,Trays.PERIOD,Line.NOTICE,Line.SWEEP])


func _masks() -> void:
	const Rules = preload("res://scripts/annex_trials.gd")
	_table("FuneralMasks","FuneralMask","Ordinal:i Face:n Counter:n Limits:s WalkNoiseScale:f GazeGainScale:f RevealFootprints:b ReachCm:f CrackNoticeSeconds:f CrackedSeconds:f BiteHp:f")
	for i in 3:
		_add("FuneralMasks",[Rules.FACES[i].to_lower(),i,Rules.FACES[i],Rules.THREATS[i],Rules.Faces.LIMITS[i],
			Rules.Faces.WALK_NOISE if i==0 else 1.,Rules.HOLLOW_GAIN if i==1 else 1.,i==2,
			100*Rules.Faces.REACH,Rules.Faces.NOTICE,Rules.Faces.FRACTURE,Rules.Faces.BITE])


func _people() -> void:
	_table("Effort","Effort","SprintPerSecond:f RecoveryPerSecond:f RestSeconds:f ResumeAt:f JumpCost:f ExitSeconds:f RescueSeconds:f DressSeconds:f")
	_add("Effort",["survivor",EyesSurvivor.SPRINT_COST,EyesSurvivor.STAMINA_GAIN,EyesSurvivor.STAMINA_DELAY,
		EyesSurvivor.SPRINT_RESUME,EyesSurvivor.JUMP_COST,TrialDirector.EXIT_HOLD,EyesSquadState.REVIVE_SECONDS,Kit.DRESS_SECONDS])
	_table("WitnessRoster","Witness","MenuIndex:i DisplayName:s RoleId:n Trade:s WalkCmPerSecond:f SprintCmPerSecond:f Stamina:f FootstepScale:f Ability:s DurationSeconds:f CooldownSeconds:f")
	_table("WitnessLines","WitnessLine","Arrival:s FirstLine:s SecondLine:s ThirdLine:s Offer:s Reveal:s Success:s Loss:s")
	for source in catalogue.survivors:
		var role: String = source.archetype_id.capitalize()
		var body: Dictionary = EyesSurvivor.ARCHETYPES[role]
		var index: int = EyesSurvivor.ARCHETYPES.keys().find(role)
		if source.name!=body.name:
			index += 4
			_verify(EyesSurvivor.ALTERNATES[role]==source.name,"second witness "+role)
		var person: Dictionary = Accounts.PEOPLE[index]
		_verify(source.name==person.name,"person to role mapping")
		_add("WitnessRoster",[source.id,index,person.name,role,person.trade,
			body.speed*100,body.sprint*100,body.stamina,body.noise,EyesSurvivor.ABILITIES[role],
			EyesSurvivor.DURATIONS[role],EyesSurvivor.COOLDOWNS[role]])
		_add("WitnessLines",[source.id,person.arrival]+person.talk+[person.offer,person.reveal]+person.end)


func _powers() -> void:
	_table("EyePowers","EyePower","EnergyCost:f CooldownSeconds:f RequiresLineOfSight:b")
	for power in TrialDirector.POWER_SPECS:
		var spec: Dictionary = TrialDirector.POWER_SPECS[power]
		_add("EyePowers",[power,spec.cost,spec.cooldown,spec.requires_los])
	_table("MatchPresets","MatchPreset","PreparationSeconds:f HuntSeconds:f EscapeSeconds:f EnergyMaximum:f EnergyRegenPerSecond:f MotesRequired:i EchoLength:i RelayWorkSeconds:f")
	for key in TrialDirector.DIFFICULTY_SPECS:
		var spec: Dictionary = TrialDirector.DIFFICULTY_SPECS[key]
		_add("MatchPresets",[key,TrialDirector.PREPARATION_SECONDS,spec.hunt,spec.escape,
			TrialDirector.MAX_ENERGY,TrialDirector.ENERGY_PER_SECOND,3,4,TrialDirector.RELAY_SECONDS])
	_table("ExtendedRules","ExtendedRules","PreparationSeconds:f EscapeSeconds:f CommandRecovery:f RageRefill:f RageExtraPerSecond:f")
	_add("ExtendedRules",["observance",Lobby.PREP,Lobby.ESCAPE,TrialDirector.COMMAND_RECOVERY,TrialDirector.RAGE_REFILL,TrialDirector.RAGE_REGEN])
	_table("Hazards","Hazard","CatalogueId:n DisplayName:s Counter:s SoundId:n BaseDamage:f WarningSeconds:f ActiveSeconds:f CoolingSeconds:f")
	for i in Threat.ORDER.size():
		var id: String = Threat.ORDER[i]
		var sound: String = Threat.SOUNDS[id]
		_verify(catalogue.traps[i].id=="TR%02d"%(i+1) and sound in EyesSoundscape.CUES,"registered hazard and cue "+id)
		_add("Hazards",[id,catalogue.traps[i].id,Threat.NAMES[id],Threat.ESCAPE[id],sound,
			Threat.DAMAGE.get(id,0.0),EyesArena.TRAP_WARNING,Threat.ACTIVE,Threat.COOL])
	_table("Summons","Summon","CatalogueId:n SelectionOrder:i DisplayName:s Counter:s RadiusCm:f SpeedCmPerSecond:f")
	for i in Hunter.KINDS.size():
		var kind: String = Hunter.KINDS[i]
		_verify(catalogue.minions[i].title=="The "+kind,"minion names")
		_add("Summons",[kind,catalogue.minions[i].id,i+1,catalogue.minions[i].title,Hunter.WARNING[kind],100*Hunter.RADIUS[kind],100*Hunter.SPEED[kind]])


func _equipment() -> void:
	_table("FieldItems","FieldItem","CatalogueId:n DisplayName:s SlotId:n Instructions:s")
	var notes := {
		"mote":["cargo","Carry to the north-west altar."],"lamp":["lamp","Use light to repel a siphon. Recharge at the rack."],
		"dressing":["dressing","Hold still and apply the dressing."],"ember":["cargo","Ignite vessels in the indicated order."],
		"support":["cargo","Fit the engraved supports to the bridge."],"relic":["cargo","Return the exact relic to its cradle."]
	}
	for i in ITEMS.size():
		var id: String = ITEMS[i]
		var entry: Dictionary = catalogue.items[i]
		_verify(entry.id=="IT%02d"%(i+1),"item registry "+id)
		if Kit.TOOLS.has(id):
			_add("FieldItems",[id,entry.id,Kit.TOOLS[id],"utility",Kit.DIRECTIONS[id]])
		else:
			_add("FieldItems",[id,entry.id,entry.title,notes[id][0],notes[id][1]])
	_table("Signals","Signal","SelectionOrder:i Caption:s SquadOrder:n")
	for i in Kit.PINGS.size():
		var caption: String = Kit.PINGS[i]
		var order: String = {"Objective":"work","Follow":"follow","Wait":"hold"}.get(caption,"unchanged")
		_add("Signals",[caption.to_snake_case(),i+1,caption,order])


func _controls() -> void:
	_table("Controls","Control","ActionLabel:s ContextMask:i DefaultKey:n DefaultPad:n MappingId:n Trigger:n")
	for id in Inputs.ACTIONS:
		var row: Array = Inputs.ACTIONS[id]
		var key: String = KEY_NAMES.get(row[2],OS.get_keycode_string(row[2]) if row[2]>0 else "")
		var pad := "QuickMenu"
		var button: int = row[3]
		if button>0:
			pad = "Gamepad_"+BUTTON_NAMES[button-1]
		elif button<0:
			pad = "Gamepad_LeftTrigger" if button==-JOY_AXIS_TRIGGER_LEFT-1 else "Gamepad_RightTrigger"
		elif Inputs.AXES.has(id):
			pad = "Gamepad_LeftY" if id in ["move_forward","move_back"] else "Gamepad_LeftX"
		var policy := "Continuous" if Inputs.AXES.has(id) else ("PressRelease" if id in Inputs.TOGGLES or id in ["jump","tool"] else "Press")
		_add("Controls",[id,row[0],row[1],key,pad,"Eyes_"+id,policy])


func _rendering() -> void:
	const Picture = preload("res://scripts/picture.gd")
	const Plate = preload("res://scripts/plate_view.gd")
	const Shutter = preload("res://scripts/camera_shutter.gd")
	const Radiance = preload("res://scripts/radiance.gd")
	_table("RenderProfiles","RenderProfile","Level:i DefaultScalePercent:i ShadowAtlas:i MeshErrorPx:f ActorBias:f PlanarPixels:i PlanarRate:f PlanarDistanceCm:f MotionTaps:i Glow:b ScreenGI:b DistanceGI:b FieldCellCm:f Cascades:i")
	for i in 4:
		_add("RenderProfiles",["quality_%d"%i,i,int(EyesInterface.SCALE_DEFAULTS[i]),Picture.ATLAS[i],Picture.LOD_PIXELS[i],
			Picture.DETAIL[i],Plate.RESOLUTION[i],Plate.FPS[i],Plate.FAR[i]*100.,2*Shutter.PAIRS[i]+1,
			i>=2,i>=2,i==3,Radiance.CELL*100. if i==3 else 0.,Radiance.CASCADES if i==3 else 0])


func _weather() -> void:
	const Weather = preload("res://scripts/weather.gd")
	_places("weather","skylight",Weather.SHAFTS)
	_places("weather","rain",Weather.WELLS)
	_table("Weather","Weather","Level:i OrbitSeconds:f FrontSeconds:f CloudBaseCm:f VolumeSteps:i DropsPerWell:i")
	for i in Weather.STEPS.size():
		_add("Weather",["quality_%d"%i,i,Weather.CYCLE,Weather.FRONT,Weather.CLOUD_BASE*100.,Weather.STEPS[i],Weather.DROPS[i]])


func _sounds() -> void:
	_table("SoundCues","SoundCue","SourceFile:s Voices:i DebounceMs:i DistanceCm:f Foreground:b Caption:s")
	for id in EyesSoundscape.CUES:
		var step: bool = id=="step" or id in EyesSoundscape.STEP_FINISH.values()
		var path: String = id+".wav"
		_verify(FileAccess.file_exists("res://assets/audio/"+path),"source wave "+path)
		_add("SoundCues",[id,path,2 if step else EyesSoundscape.VOICES.get(id,1),
			75 if step else EyesSoundscape.COOLDOWN_MS.get(id,0),
			1500 if step else 100*EyesSoundscape.DECAY_RANGE.get(id,65.0),id in EyesSoundscape.FOREGROUND,Captions.LABELS.get(id,"")])
	_add("SoundCues",["ambience","ambience.wav",1,0,0,false,""])



func _anchors() -> void:
	_table("ObservatoryAnchors","ObservatoryAnchor","OwnerId:n AnchorKind:n Ordinal:i ForwardCm:f RightCm:f UpCm:f")
	_places("world","entrance",[EyesArena.SPAWN])
	_places("world","exit",[EyesArena.EXIT_POSITION])
	_places("world","plate",EyesArena.TRAP_POSITIONS)
	_places("world","socket",EyesArena.SOCKETS)
	for id in EyesArena.STATIONS:
		_places(id,"station",[EyesArena.STATIONS[id]])
	_places("silent","mote",EyesArena.MOTE_POSITIONS)
	_places("relay","lever",[Lever.centre(0)+Vector3.UP*Lever.AXLE.y,Lever.centre(1)+Vector3.UP*Lever.AXLE.y])
	_places("relay","cassette",[EyesArena.STATIONS.relay+Vector3(0,Lever.HEIGHT,Lever.FEED)])
	_places("vault","desk",[EyesTrialApparatus.VAULT_DESK])
	_places("vault","relic",EyesTrialApparatus.RELIC_POSITIONS)
	_places("vault","cradle",EyesTrialApparatus.CRADLE_POSITIONS)
	_places("ritual","center",[EyesTrialApparatus.RITUAL_CENTER])
	_places("ritual","ember",[EyesTrialApparatus.EMBER_POSITION])
	var paths := EyesTrialApparatus.Candelabra.LANES
	_places("ritual","procession",[EyesTrialApparatus.RITUAL_CENTER+paths[0],EyesTrialApparatus.RITUAL_CENTER+paths[1]])
	_places("ritual","vessel",EyesTrialApparatus.VESSEL_POSITIONS)
	_places("clock","center",[EyesTrialApparatus.CLOCK_CENTER])
	_places("clock","lever",EyesTrialApparatus.CLOCK_LEVERS)
	_places("light","refuge",[EyesThirdApparatus.BASE_REFUGE])
	_places("light","cell",EyesThirdApparatus.CELL_POSITIONS)
	_places("light","lamp",EyesThirdApparatus.LAMP_POSITIONS)
	_places("strings","desk",[EyesThirdApparatus.STRINGS_DESK])
	_places("strings","rope",EyesThirdApparatus.ROPE_POSITIONS)
	_places("chimes","desk",[EyesThirdApparatus.CHIMES_DESK])
	_places("chimes","bell",EyesThirdApparatus.BELL_POSITIONS)
	var ends: Array[Vector3] = []
	for i in ThirdTrials.Bells.ORIGINS.size():
		ends.append(ThirdTrials.Bells.end(i))
	_places("chimes","stop",ends)
	_places("chimes","approach",preload("res://scripts/bell_keeper.gd").APPROACHES)


func _places(owner: String, kind: String, places: Array) -> void:
	for i in places.size():
		var p: Vector3 = places[i]
		var ue := Vector3(-p.z,p.x,p.y)*100.0
		_verify(Vector3(ue.y,ue.z,-ue.x).is_equal_approx(p*100.0),"location round trip "+owner)
		_add("ObservatoryAnchors",[owner+"_"+kind+"_%02d"%i,owner,kind,i,ue.x,ue.y,ue.z])


func _first() -> void:
	_table("FirstTrialDefaults","FirstTrialDefaults","BasinCycleSeconds:f NoiseThreshold:f NoiseGraceSeconds:f BellSeconds:f EchoLeadSeconds:f EchoStepSeconds:f EchoLitSeconds:f ForgeryReachCm:f FalseBeatIndex:i DetentCount:i RewindWorkSeconds:f BraceSeconds:f ShadeBladeCount:i ShadePitchCm:f ShadeWidthCm:f ShadeTravelSeconds:f")
	_add("FirstTrialDefaults",["observatory",Whisper.CYCLE,Whisper.TRIP,Whisper.GRACE,Whisper.RING,Reel.LEAD,Reel.BEAT,
		Reel.LIT,100*Reel.REACH,Reel.FALSE_BEAT,3,TrialDirector.REWIND_SECONDS,TrialDirector.BRACE_SECONDS,
		Lever.SLATS,100*Lever.PITCH,100*Lever.WIDTH,Lever.DEPLOY])
	_table("RelayLevers","RelayLever","HandleIndex:i AnchorId:n ActivationReachCm:f ActiveSeconds:f ResetSeconds:f SoundCueId:n")
	for i in 2:
		var key := "relay_lever_%02d"%i
		var cue := ["clutch","blind"][i] as String
		_verify(tables.ObservatoryAnchors.ids.has(key) and cue in EyesSoundscape.CUES,"links for "+key)
		_add("RelayLevers",[Lever.TITLES[i].to_lower(),i,key,100*Lever.RADIUS,TrialDirector.RUN[i],TrialDirector.RETURN[i],cue])


func _legacy() -> void:
	_table("AlternateTrialDefaults","AlternateTrialDefaults","RelicPoolCount:i VaultTargetCount:i RitualVesselCount:i RitualHoldSeconds:f RitualCheckpointA:i RitualCheckpointB:i ActorAttemptCooldownSeconds:f ClockHandCount:i ClockPositions:i ClockCommandCooldownSeconds:f")
	_add("AlternateTrialDefaults",["prototype_0_2",TrialSet.RELIC_NAMES.size(),EyesTrialApparatus.CRADLE_POSITIONS.size(),
		EyesTrialApparatus.VESSEL_POSITIONS.size(),TrialSet.RITUAL_HOLD_SECONDS,2,4,TrialSet.ACTOR_COMMAND_SECONDS,
		TrialSet.CLOCK_TRANSFORMS.size(),TrialSet.CLOCK_STEPS,TrialSet.CLOCK_COMMAND_SECONDS])
	var cards := TrialSet.CardIndex.new()
	_table("PropertyDefaults","PropertyDefaults","RegisterSeconds:f DisplaySeconds:f StudySeconds:f InspectionSeconds:f CoverRadiusCm:f SwapWarningSeconds:f")
	_add("PropertyDefaults",["observatory",cards.CYCLE,cards.WINDOW,cards.STUDY,cards.WEIGH,100*cards.AIM,cards.WARNING])
	_table("Relics","Relic","RelicIndex:i DisplayName:s Stamp:s")
	for i in cards.NAMES.size():
		_verify(cards.NAMES[i]==EyesTrialApparatus.RELIC_NAMES[i] and cards.NAMES[i]==TrialSet.RELIC_NAMES[i].to_upper(),"same physical identity")
		_add("Relics",["vault_relic_%02d"%i,i,cards.NAMES[i],cards.MARKS[i]])
	var watch := TrialSet.Vigil.new()
	_table("VigilDefaults","VigilDefaults","RegisterSeconds:f CopySeconds:f TagSeconds:f HoldRadiusCm:f SnuffRadiusCm:f WarningSeconds:f TurnSeconds:f TrackRadiusCm:f ClothWidthCm:f ClothHeightCm:f ApproachDelay:f ProcessionSeconds:f SlowSeconds:f RegenReduction:f")
	_add("VigilDefaults",["observatory",watch.CYCLE,watch.READING,watch.TAG,100*EyesTrialWorld.RITUAL_RADIUS,
		100*watch.REACH,watch.NOTICE,watch.TURN,100*watch.DISTANCE,100*watch.WIDTH,100*watch.HEIGHT,
		watch.RISE,watch.PROCESSION,watch.MOURNING,watch.SLOW])
	_table("Vessels","Vessel","VesselIndex:i Engraving:s")
	for i in watch.NAMES.size():
		_add("Vessels",["ritual_vessel_%02d"%i,i,watch.NAMES[i]])
	_table("ClockLevers","ClockLever","LeverIndex:i HandADelta:i HandBDelta:i HandCDelta:i")
	for i in TrialSet.CLOCK_TRANSFORMS.size():
		var turns := TrialSet.CLOCK_TRANSFORMS[i]
		_add("ClockLevers",["lever_"+"abc"[i],i,turns.x,turns.y,turns.z])
	var shaft := TrialSet.GearTrain.new()
	var dial = preload("res://scripts/regulator.gd")
	_table("ClockDefaults","ClockDefaults","RegisterSeconds:f PreviewSeconds:f ClutchSeconds:f AssistSeconds:f OffsetRadiusCm:f WarningSeconds:f OffsetSeconds:f LeftPlate:i RightPlate:i AxleCm:f PivotCm:f ThrowSeconds:f")
	_add("ClockDefaults",["observatory",shaft.CYCLE,shaft.DISPLAY,shaft.GRIP,shaft.COOPERATE,100*shaft.RADIUS,
		shaft.NOTICE,shaft.REVERSE,shaft.SECTORS[0],shaft.SECTORS[1],100*dial.H,100*dial.BEARING,dial.MOTION])
	_table("ClutchRatios","ClutchRatio","HeldHand:i LeverIndex:i HandADelta:i HandBDelta:i HandCDelta:i")
	for held in 3:
		shaft.pin = held
		for i in 3:
			var change := shaft.teeth(i)
			_verify(change[held]==0 and change.x+change.y+change.z==2,"two teeth and a fixed hand")
			_add("ClutchRatios",["hold_"+"abc"[held]+"_turn_"+"abc"[i],held,i,change.x,change.y,change.z])
	_table("ThirdTrialDefaults","ThirdTrialDefaults","CellCount:i RefugeCount:i LampChargeMaximum:f LampDrainPerSecond:f LampRechargePerSecond:f RefugeRadiusCm:f ActionRangeCm:f AlignmentSeconds:f StringStageCount:i RopesPerStage:i StringCutSeconds:f SafetyCatchSeconds:f BellCount:i PhraseCount:i NotesPerPhrase:i BellCooldownSeconds:f DamperCooldownSeconds:f NormalNoise:f DampedNoise:f WrongNoise:f BotObservationSeconds:f")
	_add("ThirdTrialDefaults",["prototype_0_4",EyesThirdApparatus.CELL_POSITIONS.size(),EyesThirdApparatus.LAMP_POSITIONS.size(),
		ThirdTrials.LIGHT_CAPACITY,ThirdTrials.LIGHT_DRAIN_PER_SECOND,ThirdTrials.LIGHT_RECHARGE_PER_SECOND,100*EyesThirdWorld.REFUGE_RADIUS,
		100*EyesThirdWorld.INTERACTION_RADIUS,ThirdTrials.LIGHT_HOLD_SECONDS,3,EyesThirdApparatus.ROPE_POSITIONS.size(),
		ThirdTrials.STRINGS_HOLD_SECONDS,ThirdTrials.STRINGS_CATCH_SECONDS,EyesThirdApparatus.BELL_POSITIONS.size(),2,4,
		ThirdTrials.CHIMES_COMMAND_SECONDS,ThirdTrials.DAMPER_COMMAND_SECONDS,6,1,10,2])
	_table("RefugeDefaults","RefugeDefaults","WarningAtSeconds:f FrostAtSeconds:f SoundAtSeconds:f WarmRate:f SharedRadiusCm:f TeamHalfAngle:f SoloHalfAngle:f FieldLampSeconds:f FieldRefillPerSecond:f")
	_add("RefugeDefaults",["observatory",ThirdTrials.COLD_WARNING,ThirdTrials.COLD_START,ThirdTrials.COLD_SHIVER,
		ThirdTrials.WARM_RATE,100*EyesThirdWorld.SHARED_RADIUS,Kit.LIGHT_CONE,Kit.SOLO_CONE,Kit.LIGHT_TIME,Kit.REFILL_PER_SECOND])
	var rig = preload("res://scripts/rigging.gd")
	_table("RiggingDefaults","RiggingDefaults","CycleSeconds:f MarkAssistSeconds:f ShutterSeconds:f JoltWarningSeconds:f JoltLockSeconds:f CastRadiusCm:f HighCm:f LowCm:f TravelSeconds:f")
	_add("RiggingDefaults",["observatory",ThirdTrials.DESCENT_CLOCK,ThirdTrials.EXTRA_TIME,ThirdTrials.SHUTTER_TIME,
		ThirdTrials.SHAKE_NOTICE,ThirdTrials.SHAKE_TIME,100*preload("res://scripts/eye_powers.gd").RIGGING_REACH,100*rig.HIGH,100*rig.LOW,rig.FALL])
	var bells = ThirdTrials.Bells
	var frame = preload("res://scripts/belfry.gd")
	_table("ChimeDefaults","ChimeDefaults","CycleSeconds:f RestSeconds:f PreviewBeatSeconds:f AlarmRepeatSeconds:f RailRangeCm:f ClearanceCm:f RailWarningSeconds:f TravelSeconds:f")
	_add("ChimeDefaults",["observatory",bells.BUDGET,bells.REST,bells.BEAT,bells.ALARM,100*bells.REACH,
		100*bells.CLEARANCE,bells.WARNING,bells.TRAVEL])
	_table("BellCarriages","BellCarriage","Ordinal:i DisplayNumber:i AnchorId:n EndId:n OpenSound:n FeltSound:n AxleCm:f DropCm:f RadiusCm:f SwingRadPerSec:f")
	for i in bells.ORIGINS.size():
		var id: String = bells.NAMES[i].to_lower()
		_verify(id in EyesSoundscape.CUES and id+"_felt" in EyesSoundscape.CUES,"bell sounds "+id)
		_add("BellCarriages",[id,i,i+1,"chimes_bell_%02d"%i,"chimes_stop_%02d"%i,id,id+"_felt",
			100*frame.AXLE,100*frame.DROP[i],100*frame.RADIUS[i],frame.PACE[i]])
	_table("SquadDefaults","SquadDefaults","HumanSurvivors:i BotSurvivors:i BleedoutSeconds:f RescueSeconds:f RescueHealth:f ProtectionSeconds:f RescueRangeCm:f KeeperRangeCm:f KeeperHealAmount:f KeeperCooldownSeconds:f KeeperIncludesSelf:b KeeperSelfWinsEqualHealth:b RelayCombinedRateMaximum:f RecoveriesPerMember:i")
	_add("SquadDefaults",["prototype_0_3",1,4,EyesSquadState.BLEED_SECONDS,EyesSquadState.REVIVE_SECONDS,
		EyesSquadState.REVIVE_HEALTH,EyesSquadState.REVIVE_PROTECTION,100*EyesSquadWorld.RESCUE_RADIUS,100*EyesSquadWorld.HEAL_RADIUS,
		30,EyesSurvivor.COOLDOWNS.Keeper,true,true,1.8,1])
