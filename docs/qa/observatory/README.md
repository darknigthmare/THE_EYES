# Observatory presentation review

See the [later inspection hall review](../inspection/README.md) for the updated materials, actors, audio and exercises.

These are staged views of the playable Godot observatory. The cameras use
First Observance, Story difficulty and seed 271126. See the
[reproduction commands](../../../game/tests/README.md#native-presentation)
and the [presentation specification](../../bible/08_PRESENTATION_AND_ACCESSIBILITY.md).

## What to look for

| View | Check |
| --- | --- |
| [Eye](eye.png) | All four commands show costs and availability. The north socket faces south. The map shows objectives and only visible survivors. |
| [Trap warning](warning.png) | The plate turns amber. A caption counts down while the survivor is within the damage radius. |
| [Spikes](active.png) | The caption changes, the spikes cast shadows and a short spray marks the strike. |
| [Escape](escape.png) | Three broken seals open the door. The map follows walkable cells around the monument to the north exit. |

The capture script also records the menu, survivor spawn and a close view of
the Eye. It suspends gameplay and sets up each state explicitly. Use the
gameplay suites to check actual traversal.

## Rendering

| Feature | How the prototype uses it |
| --- | --- |
| Albedo | The existing stone, floor and brass base colours remain in the material palette. Hazard plates use separate amber and red surfaces with lower emission so their markings stay readable. |
| GPU instancing | 72 tiles, 52 pillars and trim pieces, and 96 iris rays use 21 local MultiMesh groups. Each Eye can turn independently. The physical floor and cover remain separate from the decorations. |
| Shadow mapping | The existing directional light casts shadows across a 65 m range. Decorative countdown ticks, shafts and particle shards cast no additional shadows. |
| Atmospheric scattering | The physical sky uses Rayleigh and Mie scattering. Sun scattering in the fog follows the same directional light. |
| Subsurface scattering | Forward+ enables the native scattering and transmission material on the sclera. Compatibility and Mobile use warm backlighting on that surface. The rest of the bone material stays opaque. |
| Particle spray | Trap strikes, shadow arrivals, rescues, relay checkpoints, seals and the exit share one-shot CPU emitters. At most six effects with 24 shards each can be active. |
| Light shafts | Three bounded volumes follow the moon direction. The shader samples eight points per ray and stops at opaque scene depth. These shafts are local to the observatory. |
| Filmic tone mapping | The existing Filmic operator remains active. |

## Sound and accessibility

`python3 tools/generate_audio.py` reproduces the 25 mono PCM files at 44.1 kHz.
The 16 added effects cover trap tension, strike and retraction, marking,
shadow arrival, checkpoints, deposits, drops, rope cuts, exit opening, sight,
loss of sight, injury, recovery, victory and defeat. Trap and shadow cues
originate in the world. Each cue has its own limited pool so footsteps cannot
interrupt a warning. Muting stops active sounds. Pausing suspends playback.

With reduced motion, check the static hazard outline and the remaining time
with audio disabled. The Eye should switch immediately without moving lids.
While protected or waiting for the Eye to reopen, the exposure indicator
should report that state even with residual gaze.

## Scope of verification

The attached PNGs come from Godot 4.7.2 on Linux with Mesa software OpenGL
at 1180 × 737. They demonstrate the Compatibility rendering path. Software
rendering and the Dummy audio driver leave physical GPU frame time, speaker
balance, headphone positioning and the graphical Windows build unverified.

The reference was the project at `19d8941`. In the two menu captures, all
79,784 RGB pixels sampled inside the six main buttons matched. The comparison
excluded button borders and the scene behind the menu. Lighting and HUD
changes affect the rest of the frame.

The presentation suite at `8d2a02c` passed 11 cases with 251 assertions
headless and 471 under native OpenGL. The extra 220 checks compare position,
rotation and scale for every instanced decoration. A separate headless run
selected Forward+ and checked the material configuration. The 25 generated
WAV files matched the repository files byte for byte.

During development the 17 gameplay suites passed 257 cases, 6,079 assertions
and 16 input-driven sessions. The long Second and Mix suite exceeded the
600-second local limit. Its successful rerun kept physics at 60 Hz with
`--fixed-fps 10 --disable-render-loop`. All 28 recorded route summaries
matched the baseline, including escape time, winners, seals and wounds.
The standard CI invocation retains 60 updates per second.
