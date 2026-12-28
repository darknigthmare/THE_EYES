# THE EYES verification

Use standard **Godot 4.7.2** and run from the repository root. Import a fresh
checkout before running any scene-based tests:

```bash
godot --headless --path game --editor --import
```

## Private room

Run `test_direct_authority.gd` for ownership, limits, privacy and leases
with `test_direct_tools.gd` for equipment and `test_direct_replica.gd` for both player views and effect lifetimes.
Use `test_direct_stations.gd` for the physical Second Observance, role-specific clues, shutters, guest light, stamped stock and mechanical cues. Play through the menu with `python3 tools/check_direct.py --scene --contract second`.
Use `test_direct_third.gd` for charge, held actions and role-specific reading. Use `test_direct_mix.gd` for launch and display across all 27 combinations. Run a full Third or random mixed room with `--scene --contract third` or `--scene --contract mix`.
Run `python3 tools/check_direct.py` and `python3 tools/check_direct.py --scene`
for the two real four-process sessions. Run `python3 tools/check_direct.py --full`
for eight active scenes. These require real time and the
loopback interface. [Fixture details](../../docs/technical/PRIVATE_ROOM.md)
include which movement is staged. Add `--cold` to `--scene` to check a
single 18-second stall during cold import and live timeout recovery.
`capture_direct.gd` opens no network peer.

## Gameplay, anatomy and sound

| Script under `game/tests/` | Evidence |
| --- | --- |
| `test_director.gd` | Match phases, timers, original seal authority and Eye command rules |
| `test_effort.gd` | Role caps, sprint and recovery over four tick rates, exhaustion, outgoing and incoming rescue, interruption, resting and accessible work dial |
| `test_indices.gd` | Four T01 plans, three crossings, 576 grid paths, sight, physical clearance, cabinet text, early warning and late occupancy |
| `test_masks.gd` | T22 mask fitting, close and distant operator changes, wall-clock independent fracture/expiry, three deposits, harmless introduction, later bites, actual Eye aim and a single charge. |
| `test_radiance.gd` | Static, receiving and excluded geometry. Forward+ measures a red surface just outside the image, its diffuse return on a white wall and darkness after GI shutdown. |
| `test_streaming.gd` | Model residency and order, abort and return, camera cuts, relief identity, approach worker cleanup and unchanged gate physics. Run on a native renderer for threaded mesh I/O. |
| `test_weather.gd` | Two deterministic clocks, rain, shafts, closed rooms, motion settings and GPU budgets. Native runs verify 64 cloud slices and linear HDR. |
| `test_shutter.gd` | Per-preset samples, high frame rates, camera changes, hitch and pause. Native runs compare two rendered combs at 3 and 12 metres against a fixed UI swatch. |
| `test_silver.gd` | Mirror and water camera. Plane clip, asymmetric projection, culling, budget and native red/green pixel readback from four observer poses. `capture_silver.gd` checks the live pool, vessel and shutdown. |
| `test_spray.gd` | Spray emitter limits, local inclined floor, wood and spark response and distance bounds. Native GL and Vulkan runs compare the image before and after emission and check that all emitters retire. |
| `test_glass_gallery.gd` | T12 covers 216 arrangements, false choices and timed doubles, operator change, 3D sight and navigation, chalk, a moving squad reader and one paid Eye imitation. |
| `test_span.gd` | 150 seeded bridge routes with occupied and free switches, protected banks, a real fall, moving winch, scout, map and a paid camera intervention. `capture_span.gd` covers the normal and minimum quality engravings. |
| `test_wave.gd` | 80 seeded acoustic layouts, physical shutter and side rays, intervention costs and aim, glass residue, bounded deflection, ally and emitter. `workshop_scene.gd` is the shared manual physics driver. |
| `test_tow.gd` | T03 load and injury across six rates, hitching, reel, partner loss and rescue, sag against a partition, six opening collision surfaces, two-way tray recovery and the paid shuttle. |
| `test_tow_route.gd` | Ordinary squad inputs call a volunteer and walk all three spans while the partner navigates independently. |
| `test_world.gd` | Arena physics, unopposed bot completion and rematches after crouching or a partial stride |
| `test_whispers.gd` | Physical sight and pickup, concurrent deposits and drops, disconnect recovery path, pause, replay and permanent banking |
| `test_silent_countdown.gd` | All four walking and sprint cadences, warning, stopping, simultaneous pressure, recall, permanent bank and readable meter |
| `test_survivor_route.gd` | Complete First Solo against active Story Eye through ordinary input |
| `test_trial_set.gd` | Deterministic selection, existing alternate rules and expanded Mix27 registry |
| `test_second_world.gd` | Existing physical alternate-trial cases; Second and all 27 distinct mixed bot routes |
| `test_second_survivor_route.gd` | Complete Second Solo against active Story Eye through ordinary input |
| `test_squad_state.gd` | Downed/bleedout/rescue authority, reservations, interruption and team wipe |
| `test_squad_world.gd` | Actual rescue movement, walls, Keeper targeting, orders, spectating and Relay integration |
| `test_squad_route.gd` | First, Second and current Mix Squad sessions against active Story Eye |
| `test_third_trials.gd` | Cell ownership/charge, continuous holds, unique rope clues, phrase banking and damping |
| `test_third_world.gd` | Real Third apparatus, range/LOS/holds, rescue priority, clue epochs, cargo cleanup and rematch |
| `test_third_survivor_route.gd` | Complete Third Solo and Squad sessions against active Story Eye |
| `test_practice_state.gd` | Single active bay, nine completions, seeded parity, retired authority and no competitive result |
| `test_practice_records.gd` | Bounded per-archetype records, validation, preserved future schema and file recovery |
| `test_practice_ui.gd` | Real workshop controls, per-role notebook, field manual, result and visible save errors |
| `test_practice_world.gd` | Physical admission, inactive bays, pause/focus/held-input cleanup, retries and normal-match return |
| `test_practice_routes.gd` | Nine individual drills completed through ordinary input and physics, with no state injection |
| `test_annex_trials.gd` | Sixteen rule sets, three seeds, recovery, timing and one-shot sound events |
| `test_inspection_hall.gd` | Simulated routes with physical reach, occlusion, pause, persistence and cleanup checks |
| `test_inspection_routes.gd` | Sixteen Keeper drills through movement, jump, crouch and interact inputs |
| `test_inspection_state.gd` | Seed coverage, transfer, powers, admission, live map and order changes |
| `test_inspection_pilot.gd` | Physical AI routes for all sixteen trials without an opposing Eye |
| `test_inspection_pressure.gd` | All sixteen competitive openings with a scripted Eye using live powers |
| `test_inspection_contract.gd` | Three full matches with one result per session and restoration of the observatory |
| `test_hauntings.gd` | Decay geometry, positional sound, occlusion, reduced motion and room lifecycle |
| `test_anatomy.gd` | Eye transitions, reduced motion, skinned costumes, garment movement and collision invariants |
| `test_realms.gd` | Seeded pools, sightlines and perpendicular angles around eight suspended covers per non-Carnival realm, movement clearance, navigation, ordered contacts, route privacy and Eye tracking |
| `test_realm_routes.gd` | Four seed-1 Story matches with AI survivors and no human Eye commands, including eight contacts and escape in each |
| `test_dread.gd` | Adaptive events, sensory memory, occlusion, alert priority and motion settings |
| `test_soundscape.gd` | Audio buses, wall occlusion, breath, ducking, profile changes and lifecycle |
| `test_binaural.gd` | Stereo impulse readback, timing, lateral attenuation, head turn and filtered voice limits |
| `test_benchmark.gd` | Two fixed reference cameras, held input and focus loss, 24 paired realm runs, independent medians and file isolation |
| `test_blueprint_tables.gd` | Compares all UE5 DataTable import sources and schemas to playable Godot rules and catalogue IDs. Requires the source checkout. |
| `test_controls.gd` | Physical keys, mouse buttons, synthetic gamepad navigation and axes, trigger hysteresis, swaps, backup recovery, input routing, toggles, signals and assisted Workshop attempts |
| `test_settings.gd` | Graphics profiles, independent trims, frame limits, captions, light recycling, config migration and 720p HUD bounds across all 25 trial titles |
| `test_hunters.gd` | Five species, sound, occlusion, cooldowns, joint lengths, admission and counterplay |
| `test_realm_pressure.gd` | Solo and Squad under three difficulties, both wing orders, all 16 hall trials and Work delegation |
| `test_presentation.gd` | Scene contracts in headless mode, plus actual instance readback in a native run |

Use the same fixed-step invocation as CI for any suite.

```bash
godot --headless --path game --fixed-fps 60 --audio-driver Dummy --script res://tests/test_third_trials.gd
godot --headless --path game --fixed-fps 60 --audio-driver Dummy --script res://tests/test_third_world.gd
godot --headless --path game --fixed-fps 60 --audio-driver Dummy --script res://tests/test_third_survivor_route.gd
```

The Linux workflow first runs `python3 tools/generate_audio.py --check` to
rebuild the WAV bank outside the game and flag missing, changed or extra
files. It discovers the 36 test scripts above and adds
Standard and Ruthless runs of all eight realm routes, then runs the native
presentation suite separately. It rejects engine diagnostics even
when Godot returns zero and gives each process a bounded timeout.
Measured counts and outcomes are in the [v0.5 verification report](../../docs/qa/V0_5_VERIFICATION.md).
Historical counts belong to their [v0.2](../../docs/qa/V0_2_VERIFICATION.md) and
[v0.3](../../docs/qa/V0_3_VERIFICATION.md) reports and are not reused as proof for
changed source.

## Evidence boundaries

**Domain assertions** invoke deterministic rule objects without geometry. They
can prove ownership, rejection, banking and generation invariants. They cannot
prove collision, visibility, a working camera or an accessible route.

**Physical fixtures** instantiate the actual scene, deliberately position actors
and sometimes apply wounds to reproduce an edge case. They run real range,
architecture rays, controller and authority paths. These are isolated tests,
not complete pressured matches. The Third tests specifically cover a downed ally
beside a lamp/rope, so held E cannot rescue and work a trial at the same time.
They also cover clue changes during observation and release of old helper/domain
instances on rematch.

**Unopposed bot routes** start ordinary Eye-mode matches and leave the human Eye
looking outside the chamber. Bots navigate and interact normally from the
preparation phase until three seals and an actual escape. They receive no
position, health, speed, timer or objective overrides. The Mix runner discovers
all 27 distinct bay tuples rather than assuming 27 seeds are distinct. Every tuple
must complete within 450 simulated seconds. This establishes reachability and
physical task support, not adversarial balance.

**Active-Eye survivor routes** use normal input, camera steering, the real
CharacterBody controller, ordinary class powers, real hazards and the normal
match clocks. Their informed driver knows the map and reads available public
puzzle data after visiting the clue station. It never changes health, positions,
clock budgets, completed objectives or Eye perception. First/Second Solo,
First/Second/Mix Squad and Third Solo/Squad are separate sessions. A victory
through ally escape is valid Squad behavior; the ledger identifies the human's
own work. Their times are simulation observations, not expected novice duration
or hardware frame-rate measurements.

### Controls and access

Run `test_controls.gd` headlessly with the same flags as the other suites.
The test writes only to process-specific test files. It drives Godot's
input pipeline on two device IDs. A device lab should still check a physical
controller, hot plugging, deadzones and a non-QWERTY keyboard on both systems.

Use `capture_controls.gd` to review the seven settings and gameplay views
plus the swap prompt. The fixture edits a session in memory only. Use an
absolute directory for the eight PNG files.

```bash
mkdir -p captures/controls
godot --path game --resolution 1280x720 --script res://tests/capture_controls.gd -- "$PWD/captures/controls"
```

## Native presentation

Run the separate observatory checks after the resource import. Use a disposable
user-data directory for scene-based tests. Only the first command works without a display.

```bash
godot --headless --path game --audio-driver Dummy --fixed-fps 60 --script res://tests/test_presentation.gd
godot --path game --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --script res://tests/test_presentation.gd
godot --path game --rendering-method forward_plus --audio-driver Dummy --fixed-fps 60 --script res://tests/test_presentation.gd
godot --path game --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --resolution 1180x737 --script res://tests/capture_observatory.gd -- "$PWD/observatory-captures"
godot --path game --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --script res://tests/capture_inspection.gd -- "$PWD/inspection-captures"
godot --path game --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --script res://tests/capture_realms.gd -- "$PWD/realm-captures"
for scene in hunters portraits depths immersion; do
  godot --path game --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --resolution 1280x720 --script "res://tests/capture_${scene}.gd" -- "$PWD/captures/$scene"
done
godot --path game --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --disable-vsync --max-fps 0 --resolution 1280x800 --script res://tests/profile_chamber.gd -- 300 realms
```

`test_presentation.gd` covers the physical floor, materials, lighting, command
previews, visibility, warning states, motion settings, exit route, audio pools
and rematches. The dummy rendering server discards MultiMesh buffers. A native
run must also read back all 220 decorative transforms, 14 droplets and four footprints on a slope. Check the renderer banner to confirm
which material path was exercised. A zero exit code alone is insufficient if
Godot reports a script, shader or resource error.

`capture_observatory.gd` stages nine cameras and game states with seed 271126.
The [observatory review](../../docs/qa/observatory/README.md) records the scope
of these comparisons. The physics controller is suspended for the captures.

`capture_workshop.gd` stages eight v0.5 views: menu, catalogue, practice HUD with
the guide open and folded, manual, completion, catalogue save error and result
save error. The folded-guide view checks that all four Strings tags are exposed;
the error views check the visible notebook warning in both entry and completion.
`capture_ui.gd` preserves the earlier capture fixtures. `capture_third.gd`
prepares the current menu, Squad, Light, Strings, Chimes and manual for actual
renderer inspection. These helpers deliberately stage camera and scene states.
Screenshots are visual evidence and are never counted as input-only completion.
Native software-renderer output does not establish a hardware performance target.

### Socket close-ups

Run `capture_oculus.gd` with the same capture arguments as the other image
fixtures, at 1152 × 720 or a larger 16∶10 resolution. Check the same shots
under OpenGL and Vulkan Forward+. Look at the side bearing in `veil`, the
tear line in `corner`, the charge in `focus`, and the two lid margins in
`blink` and `rest`. `test_foundry.gd` rotates each pivot over the usable
pitch range. Actual payment, eye closure and reopening are checked in
`test_director.gd`, `test_eye_lessons.gd` and `test_presentation.gd`.

### Two shoulder levers

Run `test_relay.gd` for the two timed handles, wound and range interrupts,
the four sight rays through the moving roof, AI support and private commands.
Use `capture_relay.gd` to inspect the two shoulders close up. Compare
`south` with `released` at the same camera and check the illuminated gauge
in `shade`. The real station is also exercised by `test_foundry.gd`.

### Trial of the Echoes

Run `test_echoes.gd` for the extra beat, paid placement, default timing,
muted captions, rematch and visible AI memory. `test_direct_authority.gd`
checks recipient isolation and rejects an answer at the old deadline.
`capture_echoes.gd` stages the genuine impression, its forgery, a keyboard
reply and a controller layout. Check that the diagonal crosses the symbol,
that the binding is readable below it and that input stays disabled during
the demonstration.

### Hands and pickups

Use `capture_gloves.gd` with a native renderer and an absolute output folder.
It stages the glass at two detail levels and two fields of view, the Crown,
ember and cell, the two weights, interaction, guard, injury and rescue.
`QA_GLOVE` records visible primitives and draws from an isolated viewport
containing a second instance of the same glove rig. This excludes the room,
equipment, interface and world shadows. Renderers may include extra passes.
For the actual mesh budgets use `test_cast.gd`. That suite also checks
the joint weights, changes detail during a carry and verifies pad contact.
`test_field_kit.gd` covers the throw, injury and reduced motion priorities.

### Beneath the Seals

Four staged fixtures add 37 images. Portraits records the two casts, a
resting pose, the first gasp and the shielding gesture. Hunters records the line-up and all five individual
forms. Depths covers eight gallery landings, four pressure plates and nine details. Immersion
compares the title, controls, hazard response and scaled frame. The Linux
workflow includes eight weather views and saves 77 PNGs with SHA-256 digests in VISUAL_PROVENANCE.json.

The two [Dollhouse Squad views](../../docs/qa/beneath/README.md#picture-and-sound)
use the normal starting camera in separate Linux processes. Start with an
imported project and a Vulkan-capable driver. The fixed clock advances the
scene to the same point during preparation. It does not measure frame rate.

```bash
shots="$(mktemp -d)"
for method in gl_compatibility forward_plus; do
  driver=opengl3
  if [ "$method" = forward_plus ]; then driver=vulkan; fi
  XDG_DATA_HOME="$shots/data-$method" godot --path game --rendering-method "$method" \
    --rendering-driver "$driver" --resolution 1152x720 --windowed --audio-driver Dummy \
    --fixed-fps 10 --disable-vsync --max-fps 0 -- --qa-view=squad --contract=dollhouse \
    --mute --qa-capture="$shots/$method.png"
done
printf 'Dollhouse captures in %s\n' "$shots"
```

[`test_realm_pressure.gd`](test_realm_pressure.gd) accepts up to four arguments
after `--`. Choose `both`, `survivor` or `squad`, then `story`, `standard` or
`ruthless`, then a realm ID or `all` and an integer seed from 1 to 999999.
The default checks all eight Story matches with seed 1. For example,
`-- survivor standard carnival 1` runs one Solo game.

Linux CI repeats the eight runs with `-- both standard` and `-- both ruthless`.
Two further runs of the script, `-- both story all 2` and `-- both story void 4`,
bring the total to **34 matches**. Even seeds reverse the wings. Together
these draws include all 16 trials and exercise Chains in both of its
realms. [The selection test](test_realms.gd) verifies this coverage.

Above Story the solo driver sprints between contacts, crouches during waits,
mends when injured and takes the outside edges of the sled anchors. On
Ruthless it breaks the first set of boards in Carnival or with more than
70 HP elsewhere. It waits on a covered landing if Mend needs time to recharge.
The glass trial requires real cover during each wave. A fall that
starts Second Sight fails this route even if a human could still recover.
See [the measurements and gallery](../../docs/qa/beneath/README.md).

### Motion and sound

[The staged sequence](../../docs/qa/beneath/sequence.mp4) records 600
game frames at 30 Hz using the Headphones mix. Use the same rate after
`--` and in `--fixed-fps`. The capture also supports 5, 15 and 60 for
debugging. Godot writes the frames offline. No speed estimate can be
inferred from playback. The script checks that the gate breaks and that
the Hollow deals exactly one Standard hit.

Run with a graphical display from the repository root. Start in an empty
output directory. The conversion keeps the first 20 seconds, drops
shutdown frames and fades the picture and sound at the edges.

```bash
mkdir -p captures
godot --path game --rendering-method gl_compatibility --resolution 1280x800 \
  --audio-driver Dummy --fixed-fps 30 --disable-vsync --max-fps 0 \
  --write-movie "$PWD/captures/sequence.avi" --script res://tests/capture_sequence.gd -- 30
ffmpeg -i captures/sequence.avi -t 20 \
  -vf "scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p,fade=t=in:st=0:d=0.16,fade=t=out:st=19.62:d=0.38" \
  -af "afade=t=in:st=0:d=0.16,afade=t=out:st=19.62:d=0.38" \
  -c:v libx264 -preset medium -crf 20 -maxrate 3500k -bufsize 7000k \
  -color_range tv -colorspace bt709 -color_trc bt709 -color_primaries bt709 \
  -c:a aac -b:a 192k -movflags +faststart -threads 3 captures/sequence.mp4
```

### Listening comparison

This fixture renders the same ten nonverbal effects through the actual
room and output buses. Give it a new absolute directory. It writes
`speakers.wav`, `headphones.wav` and `night.wav`, each 9.5 seconds of
16-bit stereo at the device mix rate. It needs approximately 30 seconds
of wall time plus scene load and encoding, even at fixed FPS. Linux CI
retains these WAVs alongside the test logs. The script rejects silent or
clipping output and verifies lateral separation on the first two steps.

```bash
godot --headless --path game --audio-driver Dummy --fixed-fps 60 --script res://tests/capture_listening.gd -- "$PWD/listening"
```

[Recordings and channel measurements](../../docs/qa/beneath/README.md#listen-to-the-same-ten-cues)
are separate from the reproducible mono source bank.

## Windows checks and profiling from source

The game and test entry point share the sampler. For example, from source

```bash
godot --path game --resolution 1920x1080 --disable-vsync --max-fps 0 --audio-driver Dummy --fixed-fps 60 -- --bench 180 high
```

This writes `user://profile.json` with six rows. Use `low`, `balanced`,
`high` (default) or `ultra` to choose a preset without saving any changes.
The exported Windows build includes `BENCHMARK_1080P.cmd` for the same test.
Headless timings measure simulation only. The optional `realms` argument
measures three runs per realm through the
Eye camera, with seed 1. Omit it for the original two cameras. Record the
adapter, display, resolution, renderer and sampling length together.

The second launcher `COMPARE_REALMS_1080P.cmd` runs the following comparison.

```bash
godot --path game --windowed --resolution 1920x1080 --disable-vsync --max-fps 0 --audio-driver Dummy --fixed-fps 60 -- --bench 180 compare realms
```

With `compare`, the sampler uses Low followed by High. It writes the raw
rows to `user://comparison.json` and the independent medians of the three
runs for each metric to `user://comparison.txt`. A reported P95 is the
middle of three per-run percentiles. The original `profile.json` is
preserved. The benchmark disables gameplay controls and leaves the mouse
free. Keep its window in the foreground at the selected size. Closing it
before completion cancels the run. The
[realm guide](../../docs/qa/realms/README.md) describes the six staged views.

The Windows workflow starts 52 scenarios from source and the same 52 from
the exact x64 candidate ZIP. Twenty-seven cover three roles across nine contracts.
The remaining 25 start one Workshop trial each. It checks the archive and
executable hashes, source commit and clean worktree before running the build.
It also runs eleven suites (presentation, soundscape, hauntings, inspection
state, inspection hall, dread, realms, hunters, settings, binaural and benchmark),
six headless reference profiles from source, six from the export,
24 headless comparison samples from the export, 52 native ANGLE
captures and six short native profiles. The
artifact includes logs, frame times and the adapter reported by Godot.
See the [inspection review](../../docs/qa/inspection/README.md) for profiling
instructions and the distinction between software and hardware.

## Windows publication gate for the historical 0.5.0 release

The release workflow imports the exact revision, passes all seventeen gameplay
suites, exports with the pinned official Windows template and transfers the
unchanged archive to a native Windows runner. The executable must pass **21
headless startup cases**: Solo Survivor, Eye and Squad under First, Second,
Third and Seeded Mix, plus each of the nine Workshop drills. Every result must identify the requested contract and
actual session mode (and selected trial for practice), return zero and contain no engine diagnostics.

`WINDOWS_SMOKE.json` schema 3 records the source commit, archive SHA-256, Godot version,
Windows platform and each case. It explicitly reports headless mode and that a
graphical hardware playtest has not been performed. The final publication job
rechecks the report and hashes before creating a new versioned prerelease.
Existing releases and tags are preserved.

### Western refuge circuit

`test_refuge.gd` runs the isolated carrier clock, recharge on both sides
of cover, a second carrier, the field cone, the visual readouts, a warned
outage, an Eye map and an untimed Workshop drill. The alarm scene checks
the actual sector and noise memory. `capture_refuge.gd` compares the
numbered dock and pilot, the hands at 100, 32 and 0 percent, an active
warning, the map, the inspection beam and a charged post. These are staged
views, separate from the two live `test_third_survivor_route.gd` sessions.

### Strings of Despair

`test_rigging.gd` covers the 90-second Register cycle, extension, expiry,
cut edge, visible mark, paired desk, ally approach, paid Witness and
Blackout commands, inactive and Workshop rules. `capture_rigging.gd`
stages both desk faces, a closed front shutter, the four silhouette tags,
a marked candidate, a partial cut and the three released cages.

### Southern foundry

`test_belfry.gd` checks both score faces and the timed demonstration, the
two real Eye commands, powered and braked rail travel, a late arrival on
the track, relocated ranges and sound sources, both types of Listener and
the alarm cap. `capture_belfry.gd` shows the stage with and without the
HUD, both scores, all identities, the suspended tongue and the rail.
The live third and practice routes also use the current carriage and
the shutter policy of the selected mode.

### Southern regulator

`test_gear_train.gd` checks all 648 reachable configurations of the normal
drives, held hands and lever reversals using an independent tooth count.
It checks response to human and bot commands, both Eye purchases, release
and expiry, the two pressure plates and all three rendered indicators per
hand. `capture_regulator.gd` provides staged views of both faces, the test,
a moving lever, clutch and offset, inlaid dial and isolated crossing.

### Northeast vigil

`test_vigil.gd` reconstructs all 120 possible orders from the inscribed
predecessors. It verifies pair locks, timeout, unsafe drops, the repeated
lighting race, both issued Eye powers, mirrored tablet, shared tag, the
real lamp cone, single-lane practice dismissal and regeneration at the
exact twelve-second boundary. `capture_vigil.gd` shows both tablet faces,
the portable ember, vessel, smoke, screen and two approaching figures.

### Northwest Property Office

`test_property.gd` checks all 360 four-place orders, intervening checkout,
repeated requests, return on expiry, release on seal, the first two
team windows and full replay, authoritative shelf aim and concealed
signs at low detail. `capture_office.gd` shows the samples on both faces,
the shutters, spare forgery, close inspection and two cradle outcomes.
