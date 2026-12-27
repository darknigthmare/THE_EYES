# Inspection hall and observatory

Open the source project with Godot 4.7.2. Choose **Trial Workshop** and use
**Next** for the inspection hall. The nine drills on page one also appear in
matches. The other sixteen are hall adaptations of the [trial catalogue](../../bible/06_TRIAL_CATALOGUE.md).
They share a room, with a different layout, set of mechanisms and rules for each
exercise. Each attempt starts with the selected seed and a fresh set of checkpoints.
The same local schema-1 notebook records attempts, completions and best times for
all 25 trials and four roles.

![The observatory seen from the eastern aisle](trusses.png)

## Playing the new exercises

**Tab** opens a map of the hall. **H** folds the guide while the current objective
and countdowns stay visible. Use **E** within 1.9 m of a station with a clear
sightline. **Ctrl** crouches and **Space** jumps. **Esc** pauses the simulation.
No global timer runs in the Workshop. Individual mechanisms have their own windows.

| Page | Trial | What to practise |
| --- | --- | --- |
| 2 | The Labyrinth of Shadows | Follow the open lane before it changes, then use its index lever. |
| 2 | Threads of Fate | Tow a weighted sled. Let it catch up before the tether breaks. |
| 2 | Bridge of Illusions | Probe each bank for a solid tile and stand still on it. |
| 2 | Glass Symphony | Take shelter before each wave. Duck at low cover. |
| 2 | The Tower of Babel | Clamp two supports whose combined load meets the target. |
| 2 | Mirrors of Deceit | Compare the arrow and scratch before entering a frame. |
| 2 | The Abyss Walk | Crouch against gusts and hold the far anchor. |
| 2 | Warden’s Chains | Pin the light and heavy counterweights, then use the brake. |
| 2 | The Marionette’s Dance | Read the preview, then perform three actions on cue. |
| 3 | The Spiral Stairs | Extend the rail, step on the winding floor path and reach the lock. |
| 3 | Strings of Time | Carry a charge past delay threads or cut them temporarily. |
| 3 | The Gauntlet | Cross the grid, pressure latch and sweep arm. |
| 3 | The Infernal Carousel | Engage each moving brake as it passes the south arc. |
| 3 | Masks of Fear | Match protection to the threat and return each seal to the stand. |
| 3 | The Bone Bridge | Choose a beam, support the span and lock it before it overheats. |
| 3 | Whispers of the Void | Match the bell rune to the corresponding speaker and lane. |

[Labyrinth with the guide open](labyrinth.png) · [Masks with the guide folded](masks.png)

The solo rules use a sled in place of a second human, timed lane admission for the
maze, and floor markings to represent elevated paths. [The Inspection](../inspection-contract/README.md) adds competitive matches and AI for all sixteen.
Full realms, online co-op and wider playtesting remain open.

## Art and audio

[The active Eye](anatomy.png) has a veined sclera, independently moving upper
and lower lids and an iris that responds to socket changes. The four survivor
costumes use jointed limbs. Reduced motion suppresses the extra pupil and lid
transitions. The physics capsule and gaze targets remain independent of the costume.

Concrete and oxidised metal each use 512 × 512 albedo, normal and packed
occlusion, roughness and metallic maps. Default OpenGL uses texture occlusion,
sky reflections and backlighting on the sclera. Forward+ adds screen-space
ambient occlusion, screen-space reflections and native subsurface scattering.
Steel trusses, vents, cable runs and lamps share three batched surfaces in
each room. Existing gameplay geometry remains separate from the decoration.

The two rooms have different reverb settings. A budget of five line-of-sight
probes every 125 ms routes obstructed sources through a low-pass filter.
Stamina drives breath intensity. Impact, puzzle and hazard sounds lower the
background level temporarily. Changing gates, waves, gusts, beats, bells and
cutters use simulation time and retain visible cues.

Regenerate the original textures and sounds from the repository root.

```sh
godot --headless --path game --script ../tools/bake_surfaces.gd
python3 tools/generate_audio.py
godot --headless --path game --editor --import
```

## Verification

The four images here are staged 1152 × 720 OpenGL Compatibility frames using
software Mesa and seed 271126. See the [test guide](../../../game/tests/README.md)
for commands. The rules suite exercises seeds 1, 271126 and 999999. The separate
scene fixture supplies movement samples and checks interaction admission, pause
and teardown. The input driver completes all sixteen sessions with Keeper and
seed 271126 using direction, crouch, jump and interaction actions. It reads
the station data, without assigning actor positions, elapsed time or puzzle progress.
These are informed routes. New-player difficulty and human comfort need playtesting.

## Repeatable profile

Run the following command on a target machine after import. Keep resolution,
renderer, seed and power settings constant across comparisons.

```sh
godot --path game --rendering-method gl_compatibility --resolution 1280x800 --audio-driver Dummy --fixed-fps 60 --disable-vsync --max-fps 0 --script res://tests/profile_chamber.gd -- 300
```

The profile takes three runs per camera, with up to 60 warm-up frames per run.
It reports the renderer, adapter, average and 95th-percentile frame interval
and the final frame's draw calls. The Eye view has four bots. The Workshop
view uses Strings of Despair. With `--headless`, timing covers simulation only.
The Windows workflow also checks the rendering path at 640 × 400 over short
samples. A software adapter cannot establish frame rates on a player's GPU.
