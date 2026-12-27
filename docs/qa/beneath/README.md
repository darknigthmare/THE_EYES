# Beneath the Seals · 0.8.0

Open **Twisted Carnival** in **Story**, choose **Keeper** and enter seed **1**.
At the south edge of the carousel, press **E** as each moving brake opens.
The drive in the centre slows as the brakes lock. At the next trial, crouch
between poses. The suspended signs can hide a bowed head from the end sockets.
In Glass Symphony, look for the iron panel with crossed braces. Press **E**
and stay between the two shutters. Crouch at the low shield. Watch your back
through the open side.

![Recessed brake drive in Twisted Carnival](playbills.png)

[Watch eight staged camera shots](sequence.mp4) · 20 seconds, 1280 × 800,
30 fps, 9.55 MB, stereo at 48 kHz. Godot rendered the frames offline.
The Labyrinth, Dollhouse and Void lead into the Carnival drive at
7.4 s. Watch the pressure plate at 9.8 s, the breach at 11.4 s and the
Hollow at 13.8 s. The last shot follows the pupil. The
[capture script](../../../game/tests/capture_sequence.gd) sets up the first
seal and moves the camera and survivor. The marker, falling boards,
warning and strike run in the engine. A check requires one hit for 23 HP.

## Two paths through each wing

After seals one and two, the operator touches the north plate, crosses the
landing, touches the south plate and returns to the vestibule. **Tab** marks
the next contact. The west ramp rises 2.8 m. The east ramp descends 2.8 m.
Each wing also has a [boarded passage](boards.png). After the north plate,
break it with **E** and step through the [breach](breach.png) to skip the
landing. Breaking the boards gives the Eye a noise cue for seven seconds.

| Realm | West loft | East cellar | In-engine detail |
| --- | --- | --- | --- |
| Twisted Carnival | Bell Arcade | Mirror Gallery | [Ramp](ascent.png) · [Glass, empty frame and active shield](shields.png) |
| Labyrinth of Shadows | Records | Audit | [Clock and index drawers](archive.png) · [Landing](archive-loft.png) |
| Dollhouse | Nursery | Sewing Room | [Porcelain casts](dollhouse-cellar.png) · [Cabinet](cabinet.png) |
| Void of Despair | Recovery Shelf | Broken Span | [Lower span](void-cellar.png) |

![Porcelain casts above the Sewing Room](dollhouse-cellar.png)

The lit rim marks the 1.15 m capture radius. The arrow shows the next
turn along the walkable route. It disappears at the last contact and
never appears for the Eye. The sound stays at the pressed plate even
after the target moves. Follow each link for the raw dry effect.

| Relief | Mechanism |
| --- | --- |
| [Painted flywheel](carnival-plate.png) | [Ratchet slipping into place](../../../game/assets/audio/ratchet.wav) |
| [Enamel dial](archive-plate.png) | [Clock escapement](../../../game/assets/audio/escapement.wav) |
| [Button and thread](dollhouse-plate.png) | [Cracked porcelain](../../../game/assets/audio/porcelain.wav) |
| [Broken orbits](void-plate.png) | [Sliding slate](../../../game/assets/audio/slate.wav) |

## Breaking the Eye’s sightline

In the Dollhouse, pass under the [hanging bed linen](dollhouse.png).
Look for suspended drawers in the Labyrinth and [slabs of slate](void.png)
in the Void. The mesh casting the shadow also blocks the gaze. Two gaps
meet in the central aisle. An Eye watching the wrong side can switch to a
perpendicular socket, so move when you hear it change position.

In **Threads**, aim for the outside edge of each offset anchor and walk
until **SECURE** lights up. At the mask pedestals, interact as soon as
you are within 1.9 m to avoid spending too long in the open.

## Cast and counters

The [first four survivors](survivors.png) and the [alternate four](alternates.png)
use eight heads adapted from [CC0 MakeHuman geometry](../../../THIRD_PARTY_NOTICES.md).
Each has three levels of detail. Compare the jaw, eyelids and gaze
[at rest](vigil.png), [as the pupil dilates](alarm.png) and
[as the hand comes up](guard.png). The two reactions are four simulation
ticks apart. These are real-time prototype models under controlled lighting.

![Five summons during the warning, in selection order](windup.png)

**R** cycles through the five summons as the Eye. **Q** or **A** calls the
selected one. The [attack display](danger.png) stays visible with sound off.
The outer ring marks reach. The expanding inner ring is optional.

| Left to right | Survivor response |
| --- | --- |
| Hollow | Leave the ring or break sight before contact. |
| Listener | Crouch to quiet your movement. |
| Reflection | Look directly at its mask until it disperses. |
| Seamstress | Crouch under the filament or press **E** near either pin. |
| Usher | Stop moving or crouch in the guarded area. |

## Match checks

The [route driver](../../../game/tests/test_realm_pressure.gd) runs the live
clock and AI at 60 simulation ticks per second. It reads game state to plan
movement, presses movement, ability and interaction controls in Solo, and
delegates with **B** in Squad. A pass requires three seals, two crossings,
one escape, one result, no Second Sight and a survivor win in under four
simulated minutes.

All 17 Solo and 17 Squad runs passed. In 47 minutes and 27 seconds
of simulated play, the teams collected 102 seals and made 68 crossings.
The game recorded 48 wounds and 57 summons across both modes.

Each cell reports **elapsed game seconds / wounds / summons** for Keeper,
seed 1. Wounds count game events across the team. This is coverage of
specific routes, with no inference about human win rates. Each difficulty
runs in one process, in Carnival, Dollhouse, Void and Labyrinth order,
with Solo before Squad in each realm. The survivor is reused between rounds.
A [rematch test](../../../game/tests/test_world.gd) checks that the first
step, camera and collision capsule start fresh.

| Realm | Difficulty | Solo | Squad |
| --- | --- | --- | --- |
| Twisted Carnival | Story | 105.32 / 1 / 3 | 101.13 / 0 / 4 |
| Labyrinth of Shadows | Story | 104.52 / 1 / 2 | 72.78 / 1 / 1 |
| Dollhouse | Story | 96.87 / 2 / 3 | 81.23 / 0 / 3 |
| Void of Despair | Story | 67.48 / 0 / 2 | 57.98 / 0 / 1 |
| Twisted Carnival | Standard | 97.77 / 2 / 2 | 101.13 / 4 / 2 |
| Labyrinth of Shadows | Standard | 96.70 / 1 / 2 | 72.78 / 2 / 1 |
| Dollhouse | Standard | 84.37 / 2 / 1 | 80.37 / 1 / 1 |
| Void of Despair | Standard | 60.83 / 2 / 1 | 57.98 / 2 / 1 |
| Twisted Carnival | Ruthless | 112.18 / 3 / 3 | 103.32 / 8 / 1 |
| Labyrinth of Shadows | Ruthless | 93.85 / 0 / 2 | 76.23 / 4 / 1 |
| Dollhouse | Ruthless | 81.53 / 2 / 1 | 81.23 / 4 / 0 |
| Void of Despair | Ruthless | 58.87 / 0 / 1 | 57.98 / 3 / 1 |

The Ruthless solo driver breaks the first set of boards in Carnival or with
more than 70 HP elsewhere. On the longer path it can stop at the landing
to wait for Mend while hidden. A seed can put either wing first.

### Reverse crossings

With Story and Keeper, seed 2 sends the operator through the opposite
wing first. It adds Mirrors, Babel, Abyss and Bone to the seed 1 draws.
Void seed 4 adds Spiral. Across the 34 matches the two roles encounter
all 16 hall trials, including Chains in both the Labyrinth and Dollhouse.
The units are again elapsed seconds / wounds / summons. The extra rows
give the three runtime IDs in play order.

| Realm | Seed | Trials | Solo | Squad |
| --- | ---: | --- | --- | --- |
| Twisted Carnival | 2 | glass · mirrors · marionette | 109.93 / 1 / 1 | 97.58 / 0 / 3 |
| Labyrinth of Shadows | 2 | chains · gauntlet · labyrinth | 103.23 / 0 / 1 | 70.22 / 0 / 2 |
| Dollhouse | 2 | masks · babel · chains | 102.67 / 0 / 4 | 81.27 / 0 / 2 |
| Void of Despair | 2 | abyss · whispers · bone | 79.47 / 0 / 0 | 66.90 / 0 / 1 |
| Void of Despair | 4 | time · whispers · spiral | 72.00 / 0 / 1 | 59.08 / 2 / 2 |

```bash
godot --headless --editor --path game --import
godot --headless --path game --audio-driver Dummy --fixed-fps 60 --script res://tests/test_realm_pressure.gd
godot --headless --path game --audio-driver Dummy --fixed-fps 60 --script res://tests/test_realm_pressure.gd -- both standard
godot --headless --path game --audio-driver Dummy --fixed-fps 60 --script res://tests/test_realm_pressure.gd -- both ruthless
godot --headless --path game --audio-driver Dummy --fixed-fps 60 --script res://tests/test_realm_pressure.gd -- both story all 2
godot --headless --path game --audio-driver Dummy --fixed-fps 60 --script res://tests/test_realm_pressure.gd -- both story void 4
```

## Picture and sound

[Settings](settings.png) includes independent scene scale, reactive lamps,
frame cap and a performance readout. A pool of three spill lights follows
warnings. OpenGL uses fog and light shafts. Forward+ adds volumetric fog at
High and Ultra, and enables subsurface scattering on the Eye’s sclera,
survivor faces and selected hunter tissues. After walking through water,
up to [four boot prints](tracks.png) dry on the floor. Five local survivors
share one pool of twenty marks. The Eye cannot follow these tracks.
With reduced motion, the danger timer remains while the expanding ring,
[spray](splash.png), footprints and peripheral apparitions are suppressed.

Compare [OpenGL Compatibility](squad-gl.png) with [Vulkan Forward+](squad-vk.png)
at 1152 × 720. Both captures open Dollhouse in Squad as Veil, seed 271126,
with the High preset. Look for light in the air between the ceiling lamps
and the mask marked **HOLLOW**. The squad roster and controls stay sharp.
On this canvas the control font is 16 units (12.8 display pixels), up
from 12 units (9.6 pixels). At 1920 × 1080 it remains 14.4 pixels.

| Preset | Default 3D scale | MSAA | Local shadow atlas |
| --- | ---: | ---: | ---: |
| Low | 67% | Off | 512 |
| Balanced | 83% | Off | 1024 |
| High | 100% | 2× | 2048 |
| Ultra | 100% | 4× | 4096 |

The [benchmark](../../../game/scripts/benchmark.gd) sampled a 1920 × 1080
window with Godot 4.7.2, X11, OpenGL Compatibility and Mesa 25.0.7 llvmpipe.
Each view used three runs per preset with ten warm-up and ten measured
frames each. The two reference views use seed 271126. The realm views
use the Eye camera and seed 1. The [36 samples](profile.json) include the
display, renderer, preset, scale, mean and 95th percentile. The table
compares the median end-of-run draw counts. Low scales the 3D image to
67% on each axis. Text stays at the window resolution.

| Camera | High draws | Low draws | Reduction |
| --- | ---: | ---: | ---: |
| Eye | 352 | 203 | 42.3% |
| Workshop · Strings | 286 | 150 | 47.6% |
| Twisted Carnival | 356 | 237 | 33.4% |
| Labyrinth of Shadows | 390 | 235 | 39.7% |
| Dollhouse | 338 | 221 | 34.6% |
| Void of Despair | 352 | 237 | 32.7% |

These draw counts describe six views on a software renderer. The host
has no physical GPU. Other workloads shared the CPU during the runs.
For frame times on your PC, the Windows candidate includes **BENCHMARK_1080P.cmd**
for longer High runs of 180 frames and **COMPARE_REALMS_1080P.cmd** for the
four realm comparisons. Read `%APPDATA%\THE_EYES\profile.json` for the first
and `comparison.txt` and `comparison.json` in the same folder for the second.

```bash
godot --path game --windowed --resolution 1920x1080 --disable-vsync --max-fps 0 --audio-driver Dummy --fixed-fps 60 -- --bench 10 high
godot --path game --windowed --resolution 1920x1080 --disable-vsync --max-fps 0 --audio-driver Dummy --fixed-fps 60 -- --bench 10 low
godot --path game --windowed --resolution 1920x1080 --disable-vsync --max-fps 0 --audio-driver Dummy --fixed-fps 60 -- --bench 10 compare realms
```

The 50 mono 16-bit effects total 73.52 seconds at 44.1 kHz. Regenerating
them with the [audio tool](../../../tools/generate_audio.py) produced
byte-identical WAVs. Run `python3 tools/generate_audio.py --check` for a
read-only comparison. The [stereo impulse test](../../../game/tests/test_binaural.gd)
measured a 0.658 ms delay at the far ear for a source to either side and zero
delay on the centre line. The analytical headphone mix uses up to six
spatial sources and gives warnings priority. A device listening test is
still needed to assess comfort and front/back localisation.

### Listen to the same ten cues

Start at low volume. Download the stereo WAVs and turn off any additional
headphone spatialisation. These are 9.5-second captures from Godot’s master
bus with hall reverb, identical cue levels, no ambience and no normalisation.
The first two steps alternate left and right. Listen for a drag behind
you, a wet step to the right, a break to the left, an overhead short, a
breath and attack in front, then a rattle and a cut on the right.

| Recording | Peak in dBFS | Left minus right on first step | Left minus right on second step |
| --- | ---: | ---: | ---: |
| [Speakers](speakers.wav) | −10.9 | +6.2 dB | −5.6 dB |
| [Headphones](headphones.wav) | −11.0 | +4.6 dB | −4.1 dB |
| [Night](night.wav) | −17.9 | +6.2 dB | −5.6 dB |

The levels compare channel energy over 0.20–0.87 and 0.92–1.58 seconds.
The loudest sample in Night is about 7 dB below the Speakers peak.
The [capture script](../../../game/tests/capture_listening.gd) follows the
audio thread. A second recording can differ slightly in event timing.

## How to read the evidence

The PNGs here are unedited Godot renders on Linux. The two 720p Squad
views use the starting camera. The other views use staged cameras.
The match results above come from separate input-driven simulations.
The [verification guide](../../../game/tests/README.md) lists the capture
scripts and automatic checks. The Linux workflow records SHA-256 digests
for 69 views. The Windows workflow renders 52 ANGLE views and checks the
candidate executable separately from the editor.

[Playing guide](../../PLAY.md) · [Démarrage en français](../../DEMARRAGE_FR.md) · [Previous realm review](../realms/README.md)
