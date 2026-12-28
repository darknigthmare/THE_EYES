extends RefCounted
## One local closed caption. It follows the listener's heading, never a body.
## Only an acoustic event can supply the point. No name, range, hidden trial
## answer or entity handle can be learned by toggling captions.
const LABELS := {
	"pressure":"Paired pressure front","resonator":"Horn tuning","undertow":"Single reflected wave","baffle":"Shutter lifted","strain_glass":"Glass under stress","scatter_glass":"Glass breaks","silencer":"Emitter shut down",
	"plumb":"Solid support","void_knock":"Hollow underplate","buckling":"Support buckling","span_fall":"Support sheared","detent":"Winch detent","reel":"Chain drive","span_call":"Span warning",
	"squall":"Rain on the canopy","gutter":"Water in the drain",
	"groove":"Nail on glass","sash":"Mirror lifting","knuckle":"Knocking behind glass","double":"A second breath",
	"towpin":"Tow catch clicking","twist":"Cord under strain","haulback":"Return winch","shuttle":"Shuttle sweeping",
	"strap":"Mask fastening","craquelure":"Porcelain splitting","throat":"Phantom exhaling",
	"intake":"Two warning strokes","portcullis":"Iron shutters moving",
	"filecase":"Display shutters lift","vice":"A cradle locks","return_spring":"A spring kicks back",
	"exchange":"Shelves shifting","slip":"A paper tab folds",
	"flint":"A wick catches", "snuff":"A flame dies", "potsherd":"Pottery knocks",
	"drape":"Rings slide over iron", "shuffle":"Shuffling feet",
	"tension":"Metal winding tight", "trap":"Needles strike", "inhale":"A sharp intake of breath",
	"rattle":"Wire rattling", "lunge":"A rushing blow", "locate":"A probing click",
	"shadow":"A low growl", "gimbal":"The socket turns", "iris":"The iris tightens",
	"press":"Steel jaws slam", "arm":"Air displaced", "cinder":"A jet ignites",
	"resonance":"A pressure wave", "siphon":"A rising whine", "thread":"Silk pulled taut",
	"reversal":"The clutch reverses", "chain":"Chain dragged tight", "switchgear":"Power cuts out",
	"hoist":"Partition moving", "bridge":"Bridge locks", "splinter":"Timber splits",
	"pebble":"A small stone skips", "probe":"Probe makes contact", "paper":"Paper turns",
	"witness":"A rustle of cloth", "stamp":"Stamp strikes paper", "capacitor":"Energy restored",
	"clamp":"A latch closes", "cut":"Wire cut",
	"pane":"Fingers against glass", "float":"Air bubbles in glass", "treadle":"A key depresses",
	"pawl":"A ratchet catches", "tumbler":"The lift opens",
	"crazing":"Glass under strain", "clapper":"The basin sounds", "counterfeit":"A stamp sucks in air",
	"clutch":"Clutch engages", "blind":"Steel slats roll",
	"kindle":"Refuge pilot ignites", "uncouple":"A lamp leaves its socket", "shiver":"Teeth chattering",
	"chalk":"Chalk scratches", "shears":"Rope parts", "carriage":"Cage descends", "jolt":"The carriage jolts",
	"crown":"Bell 1 · Crown", "spire":"Bell 2 · Spire", "halo":"Bell 3 · Halo", "vessel":"Bell 4 · Vessel",
	"crown_felt":"Bell 1 · Crown (felt)", "spire_felt":"Bell 2 · Spire (felt)",
	"halo_felt":"Bell 3 · Halo (felt)", "vessel_felt":"Bell 4 · Vessel (felt)",
	"buckle":"Damper buckle", "runner":"Bell wheels scrape",
	"winder":"A lever turns", "meshing":"Clock teeth mesh", "dog":"Clock clutch clicks", "backset":"Gears reverse"
}
const DIRECTIONS := ["AHEAD","FRONT RIGHT","RIGHT","BEHIND RIGHT","BEHIND","BEHIND LEFT","LEFT","FRONT LEFT"]
const URGENT := ["pressure","strain_glass","scatter_glass","span_call","buckling","span_fall","tension","shadow","rattle","inhale","switchgear","hoist"]
const CLOSE := ["slip","vice","potsherd","winder","dog","buckle","crown_felt","spire_felt","halo_felt","vessel_felt","chalk","shears","shiver","uncouple","pane","float","pawl","treadle","paper","clamp","stamp","cut","witness","locate","lunge"]
var enabled := true
var remaining := 0.0
var key := ""
var point := Vector3.INF


func tick(delta: float) -> void:
	remaining = maxf(0,remaining-delta)
	if remaining<=0.0 or not enabled:
		clear()


func clear() -> void:
	key = ""
	remaining = 0.0
	point = Vector3.INF


func post(event: String, origin: Vector3, camera: Camera3D) -> void:
	if not enabled or camera==null or not LABELS.has(event):
		return
	if origin.is_finite():
		var reach := 12.0 if event in CLOSE else (48.0 if event in ["gimbal","iris"] else 28.0)
		if camera.global_position.distance_squared_to(origin)>reach*reach:
			return
	if remaining>0.42 and key in URGENT and event not in URGENT:
		return
	if remaining>0.82 and event==key:
		return
	key = event
	point = origin
	remaining = 1.65 if event in URGENT else 1.27


func read(camera: Camera3D) -> String:
	if key.is_empty() or not enabled or camera==null:
		return ""
	if not point.is_finite():
		return LABELS[key]
	var flat := (point-camera.global_position).slide(Vector3.UP)
	if flat.length_squared()<0.8:
		return LABELS[key]
	var forward := -camera.global_basis.z.slide(Vector3.UP).normalized()
	var angle := atan2(flat.dot(camera.global_basis.x),flat.dot(forward))
	var heading: String = DIRECTIONS[posmod(roundi(8.0*angle/TAU),8)]
	return heading+"    /    "+LABELS[key]
