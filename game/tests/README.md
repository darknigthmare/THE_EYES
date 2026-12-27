# THE EYES verification

Use standard **Godot 4.7.2** and run from the repository root. Import a fresh
checkout before running any scene-based tests:

```bash
godot --headless --path game --editor --import
```

## Gameplay, anatomy and sound

| Script under `game/tests/` | Evidence |
| --- | --- |
| `test_director.gd` | Match phases, timers, original seal authority and Eye command rules |
| `test_world.gd` | Original physical arena and unopposed bot completion |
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
| `test_realms.gd` | Seeded pools, sightlines, navigation, ordered contacts, route privacy and Eye tracking |
| `test_realm_routes.gd` | Four seed-1 Story matches with AI survivors and no human Eye commands, including six contacts and escape in each |
| `test_dread.gd` | Adaptive events, sensory memory, occlusion, alert priority and motion settings |
| `test_soundscape.gd` | Audio buses, wall occlusion, breath, ducking and lifecycle |

Use the same fixed-step invocation as CI for any suite.

```bash
godot --headless --path game --fixed-fps 60 --audio-driver Dummy --script res://tests/test_third_trials.gd
godot --headless --path game --fixed-fps 60 --audio-driver Dummy --script res://tests/test_third_world.gd
godot --headless --path game --fixed-fps 60 --audio-driver Dummy --script res://tests/test_third_survivor_route.gd
```

The Linux verification workflow enumerates the 30 scripts above, then runs
the native presentation suite separately. It rejects engine diagnostics even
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
godot --path game --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --disable-vsync --max-fps 0 --resolution 1280x800 --script res://tests/profile_chamber.gd -- 300 realms
```

`test_presentation.gd` covers the physical floor, materials, lighting, command
previews, visibility, warning states, motion settings, exit route, audio pools
and rematches. The dummy rendering server discards MultiMesh buffers. A native
run must also read back all 220 transforms. Check the renderer banner to confirm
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

## Windows checks and profiling from source

The optional `realms` argument measures three runs per realm through the
Eye camera, with seed 1. Omit it for the original two cameras. Record the
adapter, display, resolution, renderer and sampling length together. The
[realm guide](../../docs/qa/realms/README.md) describes the six staged views.

The Windows workflow starts 52 scenarios from source and the same 52 from
the exact x64 candidate ZIP. Twenty-seven cover three roles across nine contracts.
The remaining 25 start one Workshop trial each. It checks the archive and
executable hashes, source commit and clean worktree before running the build.
It also runs sound, hauntings, dread, realms, inspection state, hall and presentation, six headless
profiles, fifteen native ANGLE captures and six short native profiles. The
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
