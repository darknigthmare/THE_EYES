extends RefCounted
## Records in character order. These fragments can be read between matches.
## They contain no random puzzle answers or claims about a hidden actor.

const ACTS := [
	{"name":"I   /   The empty house","before":"Every seat has been sold. Ivo can hear one person clapping in the locked booth above the stage. The last programme lists you as the entire audience.",
	"after":"Behind the glass, a ticket punch runs on a leather belt. Someone has pinned a warm coat around it. There are five tickets in the pocket."},
	{"name":"II   /   In duplicate","before":"The archivist signed your death certificate tomorrow. Mara has another copy, with her own handwriting in place of the archivist’s.",
	"after":"The carbon sheets are blank. Each time you write a name, the paper beneath takes a different one. Soren puts a hand between the pages."},
	{"name":"III   /   A room of one’s own","before":"Each miniature bed is labelled with an adult’s height. The label at the foot of yours asks who gave permission to put you there.",
	"after":"Ada turns the little brass key. The lock turns with it in the full-size door. Someone on the other side asks if they can come in."},
	{"name":"IV   /   Roll call","before":"The distance between voices is growing. The Registrar has offered to carry the names for you. Repeat them to one another before the book shuts.",
	"after":"The book shuts. You hear your name from behind a door with no handle. You try the names you remember. One by one the teeth of a key rise under your thumb."}
]

const RECORDS := [
	["The ticket stub","Seat 18 was issued twice. I tore my half across the date so we could find each other again."],
	["Prompt book","I crossed out the instruction to applaud. There is a thumbprint in fresh ink below it every morning."],
	["Correction slip","The shelves have moved. The scratches at ankle height still lead back to the central room."],
	["The empty line","I refused to sign. By morning the clerk had drawn a careful picture of my hand."],
	["Night chart","The bell beside the bed rings in my pocket. I have been afraid to put my hand in there."],
	["Paper dress","Someone stitched the door shut from the hallway. The loose end of the thread is under my pillow."],
	["The short rope","I marked the middle in chalk. On the far side the mark was wrapped around my own wrist."],
	["Departure list","We counted eight names aloud. There was a ninth breath, very close, waiting for its turn."]
]

const PEOPLE := [
	{"name":"Mara Vale","trade":"Surveyor","arrival":"I measured the doorway twice. By the time I unfolded my drawing it was on the other side of the room.",
	"talk":["The plumb line is still. It’s the floor that’s wrong.","Someone moved the drawers around the scratches.","Take the cord. Keep your end where I can see it."],
	"reveal":"A clear path on my plan was too narrow for two people carrying a third. I draw the return journey first now.",
	"offer":"I can show you the route you would take alone.",
	"end":["Your steps are on my drawing too.","I left a mark on the jamb. I hope you see it."]},
	{"name":"Nadiya Sayegh","trade":"Repairer","arrival":"I opened the motor to remove a stone. There was a human tooth inside, engraved with the serial number.",
	"talk":["Listen. The belt goes slack just before the bell.","I know that repair. I taught it to one person.","Get your fingers clear. I can feel it taking up the strain."],
	"reveal":"I showed him how to clear the jam. It was the first machine here that still worked when I let go.",
	"offer":"Set your tools down. I can put everything back the way it was.",
	"end":["We can mend it from this side together.","I closed the cover. I couldn’t make myself tighten the last screw."]},
	{"name":"June Arlen","trade":"Courier","arrival":"The last address on my route was my own. The handwriting on the parcel was mine too.",
	"talk":["That turn takes us back under the seats.","The envelope has been opened from inside.","I can make the distance. Tell me what you need carried."],
	"reveal":"I kept calling it a shortcut. Then I found the bag of the person who had tried to follow me.",
	"offer":"A straight run. For you, that is all it takes.",
	"end":["You made it. I’m going to let go of the door now.","I can still hear someone running behind me."]},
	{"name":"Ada Fen","trade":"Night nurse","arrival":"The call light came on in the bed we had removed last winter. I answered out of habit.",
	"talk":["The applause is keeping time with my pulse.","There are no initials on this chart.","I’m going to touch your wrist. Is that all right?"],
	"reveal":"I let someone else take the watch. When I woke up, the water beside the bed was still cold.",
	"offer":"Rest for a moment. Nobody has to know where you stopped.",
	"end":["Your pulse has settled. Mine is taking its time.","I answered every bell. I still missed one."]},
	{"name":"Ivo Mercer","trade":"Stagehand","arrival":"A cue came through the headset after we killed the power. The voice knew what I called my brother.",
	"talk":["Don’t look at the curtain. Look at the hands on the rope.","Dry ink, wet footprints. Someone’s had a long shift.","I can take the light. Move when it turns."],
	"reveal":"I walked on stage in my work clothes. The spotlight followed. For once the person behind me got to leave unseen.",
	"offer":"There is a door for crew. I can get you through.",
	"end":["I saw you in the wings. That’s why I held the cue.","I forgot to tell them they could stop clapping."]},
	{"name":"Tomas Venn","trade":"Horologist","arrival":"The station clock struck the little two-note error I had filed out of it as an apprentice.",
	"talk":["Count the interval after the bell.","Even the dust is dated here.","The small clock has stopped again. Leave it."],
	"reveal":"I asked June to count with me. She lost a beat when I did. Neither of us had been alone in that second.",
	"offer":"I can give you back the second you lost.",
	"end":["We disagreed about the time. We opened it together.","I think I can tell you exactly when I stopped listening."]},
	{"name":"Elias Rook","trade":"Rescue climber","arrival":"The rope went taut above me. I had already packed the other end in my bag.",
	"talk":["Check the anchor. The banner hides the bolt.","Someone looped the ledger to the wall.","Put your weight on my side. I’ve got you."],
	"reveal":"I handed the lead to Ada. I thought I would feel lighter. I felt how heavy the rope had been for her.",
	"offer":"I will hold the line for you. Take both hands off.",
	"end":["I felt you take the weight. Thank you.","I still have a loop of slack in my hand."]},
	{"name":"Soren Bell","trade":"Community organiser","arrival":"The minutes said the vote was unanimous. The recording ended with someone knocking on the meeting room door.",
	"talk":["Who paid for the empty seats?","Read it out loud. I’ll check the other copy.","Wait. Did anyone ask the person in the bed?"],
	"reveal":"We waited for the quietest voice in the room. It was the only one that knew the way back.",
	"offer":"Say yes once. I can finish the rest of the form.",
	"end":["We’re all here. Give me the names, slowly.","There’s a signature missing. I’ve left the line clear."]}
]


static func reaction(report: Dictionary) -> String:
	if report.eye:
		return "The Registrar has entered your observations in the permanent book."
	var person: Dictionary = PEOPLE[report.identity]
	var together: bool = report.won and (report.rescues > 0 or report.escaped or report.sources.has("Recovery"))
	return person.name+"   /   “"+person.end[0 if together else 1]+"”"
