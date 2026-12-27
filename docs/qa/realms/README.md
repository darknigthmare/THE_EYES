# The Four Realms · Godot 0.7.0

Pick a room under **Choose your observance**, then Solo, Squad or Eye. Try
**Story / Keeper / seed 1**. The four contracts use the same inspection floor,
eight traps, four Eye sockets and a north exit. Each adds its own two wings,
obstacles, props, lighting and selection of trials.

| Contract | Seed 1 opening | Two wings | Room captures |
| --- | --- | --- | --- |
| Twisted Carnival | Carousel | Bell Arcade and Mirror Gallery | [Hanging canvas and organ pipes](carnival.png) |
| Labyrinth of Shadows | Labyrinth | Records and Audit | [Patinated clock and filing cabinets](archive.png) |
| Dollhouse | Threads | Nursery and Sewing Room | [Oversized dolls and spools](dollhouse.png) |
| Void of Despair | Bridge of Illusions | Recovery Shelf and Broken Span | [Eclipse and suspended masonry](void.png) |

![Labyrinth of Shadows](archive.png)

## Carry the seal

Each match draws three different trials from the room's pool. Void always
includes Whispers. The seed also selects the first wing. The second crossing
uses the opposite one. After each of the first two trials, the operator
must reach the lit north plate, cross to the south plate, then walk to the
vestibule. The next layout starts there. The match timer keeps running.
In Squad, **B** delegates to an ally and **F** takes control back.
After the final trial, hold **E** at the north door for 1.5 seconds.

**Tab** shows a route to the next contact for survivors. The Eye sees the
public station and visible survivors. The carrier's path stays private.
The AI Eye in Standard and Ruthless can learn a straight run and lead a
trap or a summon. Break sight or reverse to interrupt its prediction.

![Survivor route through Audit](crossing.png)

## Materials, characters and sound

- Concrete and oxidised metal each use 2048 × 2048 base colour, tangent
  normals and packed occlusion, roughness and metallic maps. Damp patches
  affect colour and reflections. OpenGL uses depth-limited shafts and a
  backlit sclera. Forward+ adds volumetric fog and subsurface scattering.
- The four roles and their alternates share the same animation system.
  Distance and field of view select one of three meshes on one skin.
  Across the four primary costumes the levels total 66,112, 27,608 and
  8,780 triangles. The [pose study](guards.png) shows shielding gestures.
  Garment panels use swept capsules against the legs and room geometry.
  Facial features are procedural and the cloth has no full self-collision.
- Exposure, injury, fatigue, stillness and sudden turns affect the next
  apparition. The [face in the wall](hollow.png), fingers and moths each
  have a new positional cue. They cause no damage. Active warnings take
  priority. Reduced motion suppresses the manifestations.
- Opaque walls have inset occluders. Idle spikes stay hidden. The moon
  uses two shadow cascades. Short visible sections of a shaft use fewer
  samples. These changes do not set a hardware frame-rate guarantee.

## How to verify

[The test guide](../../../game/tests/README.md) lists the commands.
`test_realms.gd` exercises the four rooms, trial selection, sightlines,
navigation, plate order, HUD and tracking. `test_realm_routes.gd` starts
four Story matches with seed 1. The four AI survivors must clear both
wings and three trials and escape with no commands from the human Eye.
It does not demonstrate balance against an active opponent.

`capture_realms.gd` stages the four rooms, a crossing and the impression.
The six PNGs here use Godot 4.7.2, OpenGL Compatibility and software
Mesa on Linux at 1152 × 720. The pose study uses a separate studio camera.
See the Actions run for fresh Linux and Windows captures of each revision.
The original two-camera benchmark remains available. Pass `300 realms`
to `profile_chamber.gd` to sample all four rooms with the Eye camera.

This build contains compact local matches. Multi-storey campaigns, full
character art, hardware qualification and online multiplayer remain open.
