# The Inspection · 0.6.0

Choose **The Inspection** in the main menu, then **Solo**, **Squad** or **Eye**.
The [sixteen hall exercises](../inspection/README.md) now form a fifth contract.
Seeds 1–16 start with the corresponding exercise in catalogue order. Every
block of sixteen seeds repeats that opening order. Two more distinct trials
come from a separate selection stream. Seeded Mix retains its 27 combinations.

![The Eye looking down the central passage of the labyrinth](watch.png)

## Surviving three trials

Try Story difficulty, Keeper and seed 2 to begin with Threads of Fate.
Press **E** at the tow point, walk the sled to each goal and let it catch up
before securing the line. Approach within 1.9 m of a station with a clear view.
**Tab** shows walls, trap footprints, active warnings and station markers.
The Eye can only see survivor markers inside its sightlines.

The hunt begins after eight seconds. Side partitions break line of sight.
Gaze accumulates at 60% of the observatory rate to account for the narrow
lanes. All four sockets, eight traps, marking, shadow summons and power costs
stay active. The first two seals move survivors south for the next layout.
The game clears old hazards, keeps the clock, wounds, eliminations, rescue
allowances and cooldowns, and grants at least three seconds of gaze protection.
After the third seal, hold **E** uninterrupted at the north door for 1.5 s.
The first escape wins for the team.

In Squad the leader operates first. **B** delegates to an ally. **F** brings
allies back and returns control to the leader. **V** holds their position.
A replacement retries the unfinished section. Completed checkpoints stay
secured. Assigned rescuers have priority over operating a mechanism. Changing
rooms restores the appropriate navigation grid, devices and acoustic space.

[Survivor HUD](inspection.png) · [The four survivor costumes](crew.png)

## Atmosphere and characters

![A staged manifestation under a service lamp](apparition.png)

Each room has twelve leaks, condensation on pipes, fungal and organic traces,
loose plaster and wet patches. Two static surfaces carry the damage. A
reusable drop falls under gravity, triggers a ripple and plays a positional
impact. A separate sound follows a short-lived figure near a visible wall.
The first attempt occurs after 28–76 s. A successful appearance lasts 3.6 s
and holds off new attempts for 53–119 s. A foreground cue or occluded wall
can delay it further. Reduced motion suppresses these moving effects. They
have no collision, damage or influence on the puzzle seed.

Each costume uses one skinned surface with a separate skeleton. Weighted
fabric panels respond to motion through damped hinges. They can intersect
other objects. Jump, landing, injury, carrying and turning change the pose.
The character capsule and gaze targets remain independent of the costume.

## Reproducing the checks

These images are staged Godot 4.7.2 OpenGL Compatibility frames on software
Mesa, 1152 × 720. The crew was arranged for a costume comparison. The
manifestation was triggered by the fixture. The [test guide](../../../game/tests/README.md)
lists the separate gameplay checks.

```sh
godot --headless --path game --editor --import
godot --path game --rendering-method gl_compatibility --resolution 1152x720 --audio-driver Dummy --fixed-fps 60 --script res://tests/capture_dread.gd -- "$PWD/inspection-captures"
godot --headless --path game --fixed-fps 60 --audio-driver Dummy --script res://tests/test_inspection_contract.gd
godot --path game --rendering-method gl_compatibility --resolution 640x400 --audio-driver Dummy --fixed-fps 60 --disable-vsync --max-fps 0 --script res://tests/profile_chamber.gd -- 10
```

| Local Story route | Seed | First → second → third | Outcome |
| --- | --- | --- | --- |
| Solo, informed movement and input against AI | 2 | Threads → Mirrors → Babel | 3 seals, 1 escape |
| Eye seat idle, four autonomous survivors | 1 | Labyrinth → Whispers → Glass | 3 seals, 1 escape |
| Squad, delegated work against AI | 3 | Illusions → Marionette → Gauntlet | 3 seals, 1 escape |

These three routes test complete matches. A separate pilot test runs every
hall trial in isolation. The pressure test plays each of the 16 openings
until the first seal. It attempts to mark the operator, arm the southwest
plate, summon a shadow on the approach and blink east after five seconds of
hunting. The usual range, sight, energy and cooldown checks apply. A fast
finish can pre-empt the blink. Competitive balance against a human Eye
remains unmeasured.

| Draw calls by camera on llvmpipe | Previous branch revision 77fd58e | 0.6.0 |
| --- | ---: | ---: |
| Observatory, Eye and four survivors | 1,151 | 547 |
| Workshop, Strings of Despair | 611 | 613 |

Values use the final frame after ten warm-up and ten measured frames per run,
three runs per camera with seed 271126. Recheck on a physical GPU at the
target resolution before drawing conclusions about frame rates. The
[longer profile](../inspection/README.md#repeatable-profile) records the
adapter, mean and 95th-percentile frame interval.

## Windows candidate

The Windows verification workflow keeps the x64 candidate ZIP, SHA-256 and
build metadata for 14 days. The native job checks the exact archive and
executable, then tests startup for 15 combinations of role and contract and
25 individual exercises, both from source and from the export. See the run
for its status and adapter. Native ANGLE captures and profiles use the editor.
This workflow leaves the published 0.5.0 release intact.
