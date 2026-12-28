# THE EYES

### Beneath the Seals · 0.8.0 Windows candidate

**It cannot follow you. It only needs to see you.**

An original asymmetrical nightmare game by **Darknigthmare**. Break three seals
and escape a hostile observatory while an enormous, immobile Eye watches real
sightlines, commands traps, and summons stalking shadows. Lead four AI allies,
choose their priorities and rescue one another under pressure. **The Trial
Workshop** has 25 solo exercises across three pages. All 25 can also appear in matches. The first nine belong
to the observatory. **The Inspection** takes three of the other sixteen and
runs them in sequence while the same Eye watches the changing room.
In the [four realm contracts](docs/qa/beneath/README.md), take the seal through a
different wing each time. The Eye can anticipate a straight sprint. Break its
sightline at the partitions and listen for the next plate.

This repository contains the playable **Godot prototype**, a detailed English
**game bible covering all 25 source trials**, and a **UE5 Blueprint-only
construction foundation**. The production target remains 5–7 survivors against
one Eye. The local five-survivor Squad has one human and four AI allies.

![A Hollow winds up in Twisted Carnival](docs/qa/beneath/danger.png)

**Beneath the Seals** adds a playable loft and cellar to each of the four
realms. Take the quiet ramp or smash through the boards. Four fading boot prints
trace your first steps out of a puddle.
A lifted hand or a breath behind you can give away a stalking hunter.
[Watch the 20-second in-engine sequence](docs/qa/beneath/sequence.mp4)
or [listen to the headphone mix](docs/qa/beneath/headphones.wav).
The [gallery and measured checks](docs/qa/beneath/README.md) cover
the eight survivor identities, the five summons and the new settings.

## Start here

**Current source** · Open `game/project.godot` with Godot 4.7.2 and press
**F5**. Choose **Twisted Carnival** under *Choose your observance*, then Solo,
Squad or Eye. Try **Story / Keeper / seed 1** for a first run. See the [realm routes](docs/qa/beneath/README.md), the
[contract, controls and captures](docs/qa/inspection-contract/README.md)
or the [individual exercise guide](docs/qa/inspection/README.md).
The [Windows verification workflow](https://github.com/darknigthmare/THE_EYES/actions/workflows/verify-windows.yml)
builds the 0.8.0 candidate from this branch. Download the matching
**THE_EYES-Windows-x64** artifact from a successful run. Extract the inner ZIP
before launching **THE_EYES.exe**. GitHub may require sign-in.
The downloadable package below remains the earlier nine-drill version.

**[Windows x64 package — THE EYES 0.5.0](https://github.com/darknigthmare/THE_EYES/releases/download/v0.5.0/THE_EYES_v0.5.0_Windows_x64.zip)**
· [Release, checksums and startup report](https://github.com/darknigthmare/THE_EYES/releases/tag/v0.5.0)

Extract the entire ZIP and run **THE_EYES.exe**. Godot is not required for the
package. This exact archive passed **21 native Windows headless startup cases**:
twelve mode × contract combinations and all nine individual Workshop drills.
[WINDOWS_SMOKE.json](docs/qa/v0.5/WINDOWS_SMOKE.json) and the
[release provenance](docs/qa/v0.5/WINDOWS_RELEASE.json) identify the executable,
source revision and checksums. Graphical Windows playthrough and hardware
performance remain separate checks. The package is an unsigned development build.

| I want to… | Open |
| --- | --- |
| Play | [English guide](docs/PLAY.md) · [Guide français](docs/DEMARRAGE_FR.md) |
| See what changed | [0.8.0 candidate](docs/releases/V0_8_0.md) · [0.5.0 release notes](docs/releases/V0_5_0.md) |
| Understand the squad | [Squad and rescue](docs/bible/13_SQUAD_AND_RESCUE.md) |
| Learn the match trials | [Trial Workshop](docs/bible/15_TRIAL_WORKSHOP.md) · [The Third Observance](docs/bible/14_THIRD_OBSERVANCE.md) |
| Read the complete design | [Bible index](docs/bible/README.md) · [25-trial catalogue](docs/bible/06_TRIAL_CATALOGUE.md) |
| Inspect the game | [Godot project](game/project.godot) · [Scene controller](game/scripts/main.gd) |
| Build the Unreal version | [UE5 foundation](unreal/README.md) · [Squad Blueprint recipe](docs/technical/SQUAD_IMPLEMENTATION.md) |
| Review evidence | [v0.5 verification](docs/qa/V0_5_VERIFICATION.md) · [Test guide](game/tests/README.md) |
| Restore sources and history | [Complete project backup ZIP](https://github.com/darknigthmare/THE_EYES/releases/download/v0.5.0/THE_EYES_v0.5.0_COMPLETE_BACKUP.zip) · [Backup SHA-256](https://github.com/darknigthmare/THE_EYES/releases/download/v0.5.0/THE_EYES_v0.5.0_COMPLETE_BACKUP.zip.sha256) |
| Compare with the brief | [Original supplied concept](docs/source/ORIGINAL_CONCEPT.txt) |

## Three local match modes and a workshop

| Menu entry | Your encounter | Recovery |
| --- | --- | --- |
| **Play Solo as a Survivor** | One human survivor against the AI Eye | First fall offers Second Sight |
| **Lead a Local Squad · You + 4 AI** | One human survivor and four AI allies against the AI Eye | One physical ally-assisted revival per member |
| **Take the Eye's Seat** | Human Eye against four AI survivors | Existing Eye-mode rules |
| **Open the Register** | Classic, campaign, endless, custom and Eye lessons | Local archive and cosmetic progress |
| **Private Room** | All four observatory contracts, one host and guests on a trusted LAN | AI fills open seats and takes over during a 60-second return window |
| **Trial Workshop** | One selected trial, one human survivor, no Eye or countdown | Same trial checkpoints; quick retry and separate notebook |

Begin with **Trial Workshop** to learn an individual objective, or choose
**Story / Keeper / First Observance** for a complete introductory match. The three
match modes support all nine contracts. The workshop selects a
trial directly. [Private Room](docs/technical/PRIVATE_ROOM.md) uses a separate
invitation screen. Use it only on a trusted LAN. Traffic is unencrypted.
Each human participant needs a separate game instance.

### Practise, understand and retry

Choose a drill, a survivor archetype and a seed. Page one uses the observatory
and its usual cargo, sight, reach, hold and checkpoint rules. Pages two and three
use a separate hall with moving and stationary devices, a local map and a live
objective. Timed sections allow retries. There is no global deadline or Eye AI.

The contextual guide explains the next action without revealing unseen puzzle
answers. **H** folds or restores it during Workshop gameplay, with a small
reminder to reopen it. Progress, objective/cargo and controls remain visible,
and practice continues. Each new attempt opens the guide again; H has no effect
in ordinary matches. **F1** opens the field manual during play and pauses the scene. Closing
it leaves the pause screen visible until you choose Resume. Losing application
focus also pauses; regaining focus never resumes automatically.

On completion, retry the same seed, try another seed, move to the next drill or
return to the catalogue. A bounded local notebook stores attempts, completions
and the best time **per trial and per archetype**, so Tinker’s machinery bonus
is not compared with another character. It is separate from competitive match
results and contains no mid-trial save. The stable `THE_EYES` user-data directory
holds the notebook and settings.

![Actual individual practice HUD](docs/qa/v0.5/practice.png)

### Lead, help, and survive

**B — Work** sends allies toward the active trials. **F — Follow** brings them
with you. Switching to **V — Hold** records each bot's own position. Immediate
self-preservation, a viable rescue, and open-exit evacuation can override these
ordinary orders. A bot evading a nearby visible shadow moves through real
geometry and resumes its legitimate task afterward.

A member's first lethal fall starts **35 seconds of bleedout**. Reach them,
stand still within **1.8 m** with clear sight, and **hold E for six continuous
seconds** before the timer expires. Moving, losing sight/range, releasing E, or
being hit interrupts the attempt and resets its progress. A rescue restores
**35 HP and five seconds of protection**. The next lethal fall eliminates that
member. If nobody remains active to help, the squad falls.

Keeper's Q ability heals the **most injured eligible active member, including
self**, for up to 30 HP. Allies must be within 4 m and clear sight; equal health
favors the Keeper. Its cooldown is 35 seconds. Healing does not revive a downed
member. If you are eliminated, **1–4 / mouse wheel** watches surviving allies.
The first valid escape still wins for the whole team.

![Actual Squad HUD and physical allies](docs/qa/v0.4/squad.png)

## Nine contracts, three seals

**Twisted Carnival**, **Labyrinth of Shadows**, **Dollhouse** and **Void of
Despair** draw three different trials from their own pools. After each of the
first two, the operator follows the north plate, loft or cellar landing,
south plate and return vestibule in that order. After the north plate, the
operator may press **E** at the boards and walk through the breach to bypass
the landing. The Eye remembers the noise for seven seconds. **Tab** shows
the next leg to survivors. The third seal opens the north door.

**The Inspection** uses a single hall, a single operator and three different
trials. In Squad, **B** delegates the trial and **F** takes back control. A
handover keeps completed checkpoints. Hold **E** at the north door for 1.5 s
after the third seal. The four observatory contracts use three bays.

| Contract | Northwest | Northeast | South |
| --- | --- | --- | --- |
| **First Observance** | Silent Countdown | Trial of the Echoes | Clockwork Relay |
| **Second Observance** | The Memory Vault | The Ritual Circle | The Clock Room |
| **Third Observance** | Light in the Darkness | Strings of Despair | Chimes of Doom |
| **Seeded Mix** | Countdown, Vault or Light | Echoes, Ritual or Strings | Relay, Clock or Chimes |

Seeded Mix has **27 possible sets**. Version 0.4 expands its selection from two
to three choices per bay, so a seed from 0.3 may choose a different Mix layout. The seed repeats trial selection and puzzle
setup within the same game version; it does not guarantee identical AI or
physics timing. Each competitive round activates exactly three trials; Workshop activates one.

| Trial | Physical objective |
| --- | --- |
| Silent Countdown | Carry three distinct whisper motes to the northwest desk; sprinting with cargo makes noise. |
| Trial of the Echoes | Observe four symbols and repeat their seeded order; the Eye remains active in competitive matches. |
| Clockwork Relay | Hold the south wheel; banked thirds survive a retreat. Squad contributions combine once per frame, capped at 1.8× base. |
| The Memory Vault | Read four named targets, retrieve their real shapes from six shelves, and fill the exact indexed cradles. |
| The Ritual Circle | Carry the shared ember between five ordered vessels, then stay inside the ring for eight seconds; movement within it is allowed. |
| The Clock Room | Walk between coupled reversible levers, match three hands, and press the central seal. Generated starts require four optimal turns. |
| Light in the Darkness | Carry three uniquely owned cells to their matching lamps. Hold E still for two seconds; charge recovers at the base and lit refuges. |
| Strings of Despair | Read side and shape-family clues; hold E to cut one of four tagged ropes. Three cage stages bank; a wrong cut triggers a recoverable safety catch. |
| Chimes of Doom | Walk between four bells and ring two four-note phrases. E strikes; R moves the one shared damper. The first phrase stays banked after mistakes. |

Three completed seals open the north door and start a fresh escape countdown.
Hold E there for 1.5 seconds. Seals and accepted checkpoints remain permanent.

## Controls

Labels use physical QWERTY positions: movement is **ZQSD** on AZERTY and the
Q-labelled ability is **A**. Top-row 1–4 positions work without Shift.

| Input | Survivor action |
| --- | --- |
| WASD / ZQSD or arrows; mouse | Move; look |
| Shift; Ctrl/C; Space | Sprint; crouch; jump |
| E / hold E | Interact, charge, rescue, or escape as prompted |
| Q / AZERTY A; G | Archetype ability; release carried objective |
| B / F / V in Squad | Work / Follow / Hold |
| 1–4; R in Echoes | Repeat symbols; replay the observed sequence |
| E / R at Clock levers; X at centre | Forward / reverse; reset |
| E / R at a bell | Strike / toggle the one shared damper |
| 1–4 / wheel after Squad elimination | Watch another surviving ally |
| Tab; Escape | Map; pause/settings |
| F1 | Field manual; pauses active gameplay |
| H during Workshop gameplay | Fold/restore the guide; practice continues |

The Eye uses mouse aim, **1–4 / wheel** to change sockets, **left click** for a
visible trap, **right click** to mark, **R** to select a creature and **Q / AZERTY A** to summon. Geometry,
energy, cooldowns, and warnings constrain its actions.

### Read the chamber

The Eye's four command indicators show cost, cooldown and aim. The map only
marks survivors in sight. A transfer briefly closes the Eye. Survivors see a
countdown while standing inside an armed floor trap. The ring changes from
amber to red when the spikes rise. **Tab** shows a walkable route to the north
door once all three seals break.

**Reduce motion & vignette** keeps the warning ring static, suppresses
particle sprays and skips the eyelid transition. Timers and hazard captions
remain visible with sound off.

### Survive a summon

Hollow loses contact behind solid cover. Crouch to silence your steps near
Listener. Stare at Reflection's mask to dispel it. Duck under Seamstress's
wire or press **E** at a pin. Stay still or crouch if Usher guards the lane.
The HUD names the threat and the counter. Only the inner warning moves.
The outer circle marks the actual reach.

### Match picture and sound to your machine

The pause menu has speakers, an analytic binaural headphone mix and a
compressed night mix. [Listen to the three stereo recordings](docs/qa/beneath/README.md#listen-to-the-same-ten-cues).
Set the atmosphere and effects levels independently.
Pick Low, Balanced, High or Ultra, then fine-tune the 3D resolution, frame
cap and reactive lighting. The 2D text stays at display resolution.
All four presets share the same ACES tone curve and a subdued colour grade.
High and Ultra soften the moon shadows, add a restrained glow to lamps
and simulate short bursts of sparks and wooden splinters on the GPU.
Lower profiles keep the same cues with a smaller CPU burst.
The interface is drawn separately so warnings retain their original colours.

Run **BENCHMARK_1080P.cmd** from an extracted Windows candidate to sample
the Eye and Workshop views. The report goes to `%APPDATA%\THE_EYES\profile.json`.
**COMPARE_REALMS_1080P.cmd** compares Low and High in the four realms and
shows a table of median timings. Both launchers leave game records intact.

## Run from source

Use standard **Godot 4.7.2**; .NET is unnecessary. Import `game/project.godot`,
wait for resources, then press **F5**.

```bash
godot --editor --path game --import
godot --path game
```

No API key, account, server, external asset pack, or plugin is required.
Procedural geometry, original synthesized sounds, and licensed fonts are included.

OpenGL Compatibility remains the default. To try volumetric fog and the Eye's subsurface scattering
on a device that supports Forward+, run `godot --path game --rendering-method forward_plus`.
See the [observatory rendering and sound notes](docs/qa/observatory/README.md)
for the renderer differences and the visual checks.

## Implemented and planned

| Area | Local prototype | Production direction |
| --- | --- | --- |
| World | An observatory, inspection hall and four realms with eight graded routes and breakable shortcuts | Four complete nightmare realms |
| Sessions | Solo, local Squad and human Eye across nine contracts, 25 solo drills, a four-act campaign and a trusted LAN test for nine observatory trials | Online matchmaking, additional multiplayer maps and platform services |
| Content | 25 trials, four archetypes, eight identities and five summons | Full multiplayer rules, final rigs, animation and narrative assets |
| Cooperation | Orders, physical rescue, Keeper support, roster and ally spectating | Expanded cooperative kits and online coordination |
| Persistence | Settings, schema-3 last-match ledger, separate schema-1 practice notebook with 25 × 4 records, local Chronicle and bindings | Cross-device profiles and durable resumption |
| Unreal | Project foundation, 26 CSV tables and Blueprint recipes | Playable maps and compiled Blueprint assets |

Online services, production character assets and compiled Unreal gameplay
remain future work. See the [Blueprint handoff](docs/technical/UE5_CURRENT_HANDOFF.md)
for the current tables and editor tasks.

## Development and verification

Current checks and reproduction commands are in the [test guide](game/tests/README.md).
The [0.8.0 verification notes](docs/qa/beneath/README.md) distinguish
ordinary gameplay runs, staged screenshots and software rendering profiles.
The figures below apply to the historical Windows release.

The [v0.5 verification report](docs/qa/V0_5_VERIFICATION.md) records **17 passed
suites, 257 cases and 6,079 assertions**, with zero failures. Twelve suites check
domain rules, persistence, interface state and physical admission. Five route
suites complete **seven pressured sessions and nine individual practice drills**
through ordinary inputs. The native Windows package passes all 21 startup cases.

The [eight native presentation fixtures](docs/qa/v0.5/VISUAL_REVIEW.md) were
inspected for layout, keyboard focus, guide visibility and notebook error states.
The complete project backup contains the source ZIP, full Git bundle, English
bible, official Windows files, checksums and a French restoration guide.

The competitive routes retain their active Story Eye. Their informed drivers
use ordinary movement and interaction; they do not inject actor positions,
health, clock changes or completed progress. These establish scoped completion,
not novice usability, all-difficulty balance or hardware frame rates. All 27
Mix mappings completed through physical bot routes.

The [v0.5 verification report](docs/qa/V0_5_VERIFICATION.md) distinguishes CI
gameplay evidence, staged native screenshots and exact-build Windows startup
evidence. Earlier release evidence remains in its versioned reports.

Run the suites listed in [the test guide](game/tests/README.md). For example:

```bash
godot --headless --editor --path game --import
godot --headless --path game --script res://tests/test_squad_state.gd
godot --headless --path game --fixed-fps 60 --audio-driver Dummy --script res://tests/test_squad_route.gd
```

`tools/build_windows.py` exports with the matching template, validates the
executable/archive, and records checksums and provenance. The release workflow
requires all seventeen suites and the exact archive's twenty-one native Windows
startup cases before publication. See the report for completed gates and limitations.

## Credits

**Darknigthmare** directs the project. Original fiction, costumes, procedural
surfaces and synthesized sound effects accompany head geometry adapted from
CC0 MakeHuman data. Source, engine and font credits appear in
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
