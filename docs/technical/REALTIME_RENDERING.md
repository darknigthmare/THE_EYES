# Real-time rendering in the observatory

The reference build uses Godot 4.7.2. These are presentation systems. Keep all admission checks, cover, positions and costs in the simulation. Keep a direct texture, geometry, prompt or sound for every essential cue on the lowest profile.

## Reflective surfaces

Use `plate_view.gd` for a new mirror. `Plate.plate(parent, id, transform, size)` creates a one-sided plate with its front along local +Z, local Y up and dimensions in metres. Parent it to the moving frame. A water material can replace the default silvering. See the condenser in `workshop.gd` for an elliptical surface. For many puddles, `environmental_decay.gd` registers one marker per patch against one material and one combined mesh. Keep the affected geometry on visual layer 17. The positive patch index in the shared UV2 stream selects its reflection. Layer 18 carries the local player's articulated double. First-person parts use layer 19. The reflected camera excludes layers 2, 17 and 19 to avoid labels, feedback and floating gloves.

The picture controller selects by facing, footprint, position in the main view and distance. It prefers the previous plate to suppress changes along an edge. A single clipped frustum starts 9 mm beyond the surface. Its origin is the observer reflected in the plane. The plate's physical extent sets the off-axis projection. The shader reverses X once. Hide or remove the parent to remove the candidate. A camera is created on demand, reused across surfaces and retired after three seconds out of range or on reset.

| Profile | Long edge | Target mirror updates/s | Target water updates/s | Max mirror range |
| --- | ---: | ---: | ---: | ---: |
| 0 | Off | 0 | 0 | 0 |
| 1 | 192 px | 12 | 0 | 5.8 m |
| 2 | 352 px | 24 | 12 | 9.5 m |
| 3 | 544 px | 30 | 15 | 12.5 m |

A new surface or a position change over 20 cm forces a refresh. Water uses 57% of the listed distance. Other visible plates retain their direct surface shading and fixed clues. Screen-space reflections, volumetric fog, bloom and secondary GI are disabled on the auxiliary view. On OpenGL the auxiliary viewport needs a 512 px positional shadow atlas. A zero-size atlas produces an empty image under a shadowed local lamp on this backend. Forward+ keeps the secondary atlas off. Actual cadence depends on frame time.

Run `test_silver.gd` headless and with a native renderer. The latter compares rendered red and green markers against analytically projected intersections at four angles. A third, blue marker behind the plane must stay invisible. `capture_silver.gd` takes an absolute directory and exercises pool selection, a footfall, transfer to the basin and the return to title. Software OpenGL and Vulkan can check projection, shader compilation and lifetime. They cannot establish a frame budget on a target GPU.

## Short camera exposure

**Motion blur** in the pause menu is opt-in. Reduce motion overrides it while retaining the choice. The camera controller mounts one quad in the first-person layer only when the camera moves. The shader reprojects visible room pixels from scene depth into the previous view. Exposure is 1/120 s, capped at twice the measured frame time. Taps crossing a depth boundary lose weight. The four profiles cap the span at 3, 5, 8 and 10 scene pixels and use at most 3, 5, 7 and 9 samples. The main canvas and subsequent transparent cues stay sharp.

Same-pose frames cost no screen readback pass. The first frame after a transfer, resize, FOV change, menu, reprieve or hitch starts a fresh history. Large rotations and movements over 1.3 m in one frame count as cuts. This is a camera effect. Separately moving characters do not write per-object motion vectors. Use `test_shutter.gd` at 640×400 with a native renderer to measure near and far movement, turns, UI preservation and a dead stop. Pass an absolute output folder after `--` to keep the four frames.

## Open roof and weather

`weather.gd` samples an unscaled, deterministic orbit (720 game seconds) and a separate front (125 seconds). Supply the match seed and host-clock estimate. Pauses hold both. The sky clock never draws from the match RNG. The indoor annex uses a fixed nocturnal key. The sky disc drives Rayleigh and Mie scattering, while a second directional light handles shadows. They share directions above the low-angle handoff. The three shafts stay attached to their apertures. The sky, moon, ambient, mist, floor roughness and cloud parameters refresh at most once per 420 ms. The rain rings take the presentation clock every step.

| Quality | Slab samples per pixel | GPU drops per opening |
| --- | ---: | ---: |
| 0 | 0 | 0 |
| 1 | 5 | 124 |
| 2 | 10 | 320 |
| 3 | 16 | 584 |

The cloud shader integrates extinction and forward scattering through a 19 m layer above the roof. It samples a tiled density field twice per step and toward the light for occupied cells. The plane locates the base in world space so the mirror and direct view agree. This is a local layer over the observatory. `tools/bake_weather.gd` writes the 64³ noise field and an original linear 2048 × 1024 half-float night panorama. Rebuild on a native renderer with `godot --path game --rendering-method gl_compatibility --script ../tools/bake_weather.gd`. Run an editor import afterwards. Keep mipmaps enabled on the EXR. The headless dummy renderer cannot read the 3D texture back.

New openings use `Weather.expose(position, half_extents)`, in room metres. For permanent ones add a point in `WELLS` and regenerate the UE tables. Keep wells away from solid ceilings and routes that rely on a sharp silhouette. The fixed particle seed, finite bounds and level budgets apply automatically. Reduced motion holds the cloud drift, stops streaks and removes animated rain rings. Changes in lighting, wet surfaces, subtitles and the ambience mix remain available. The six-second rain recording loops on the room bus, with listener distance, obstruction on the spatial drain, and ducking under danger cues.

Run `test_weather.gd` to verify the two clocks, room transitions, presets, extra apertures and shaft alignment. Native runs also measure HDR values and read all 64 slices. Use `capture_weather.gd` with an output folder after `--` for the eight fixed reference views. `test_soundscape.gd` checks routing, volume, interruptions, muting and reset.

## Loading an annex

Keep the story state, floor, walls, gate physics, hand map, route planner and clues resident. `hall_library.gd` maps an admitted trial ID to its assembly. Declare an ordered `CASTINGS` list of model names on the script and read `models` in `configure`. All files use `res://assets/works/<name>.res`. The exporter includes all resource files. No user string is passed to the loader.

The first batch starts before constructing the shell. Later batches load one leg ahead. The scene thread takes the results in registry order before placing any actors. Returning to the menu drains abandoned requests. In headless mode the dummy renderer can race when allocating mesh RIDs, so it creates these resources at the same admission point on the scene thread.

Record rooms start with empty decorative batches. At 16 m from the threshold, or earlier if the projected doorway opens, a worker builds two private surfaces using the immutable floor plan and room seed. Only the scene thread commits, attaches and removes meshes. A camera cut waits for the intended room. Six seconds out of range and out of sight release both batches. Reversing into the room within the grace period reuses them.

### Interchangeable stations

The title retains the original three mechanisms. The workshop, mixed contract and normal games request only the extra hardware for their selected slots. A `PARTS` array on each mechanism names its models. The shared `casting_batch.gd` queues every required file before construction, resolves the resources in deterministic order, and supports a single file shared by multiple mechanisms. `trial_apparatus.retire` returns to an empty apparatus on menu entry. The network sends catalogue indices. It never sends resource handles or accepts a model path from a client.

`test_streaming.gd` checks every listed part against the resource cache across four contracts, entry, retirement and an aborted request. Extend the station registry or the hall registry with each new mechanism. Keep shared structural meshes outside these lists.

## Indirect lighting and geometry budgets

Forward+ High uses screen-space indirect lighting, ambient occlusion, reflections and volumetric mist. Its single depth/normal prepass with SMAA avoids the empty normal resolve measured with 2× MSAA on software Vulkan. Ultra uses 4× MSAA. The Compatibility renderer retains 2× on High and 4× on Ultra. Main view mesh error targets are 2.4, 1.66, 1 and 0.75 pixels. Imported meshes with index levels inherit the active target. `tools/pack_works.gd` writes up to two coarse index buffers into each eligible casting. Skinned actors also use distance, FOV and quality bias.

Ultra with reactive lighting adds SDFGI in Forward+. Its three camera-centred cascades start at a 16 cm voxel. The nearest half extent is 10.24 m. Static geometry supplies occlusion, albedo and emissive light, including contributions from outside the screen. The sealed annex rejects indirect sky light. A moving actor, gate or tool receives light and stays out of the distance field. The reflection camera explicitly skips this pass. For a permanent surface use `Radiance.fixed(mesh)`. The arena registers heavy slabs and masonry automatically. Only mark an emitter fixed if both its geometry and emission stay still. Supply a live Light3D for changing energy. Newly attached geometry automatically follows the current room policy. Reset releases the world references and scene-tree listener.

Compatibility uses a different, bounded approximation on High and Ultra. The two diffuse emitters sample real fixture colour, energy, hit normal and surface pigment. They add no shadow map or specular. First verify the cone and the falloff, then trace from the listener to the lit side. An opaque obstruction suppresses the return. High tests floors. Ultra can choose the side surface behind the source and keeps the previous plane near a tie. Four source candidates every 180 ms allow at most eight or sixteen rays, respectively.

Reproduce the indirect-light check with a Vulkan-capable driver and a fresh output directory.

```sh
godot --path game --rendering-method forward_plus --rendering-driver vulkan \
  --resolution 320x240 --fixed-fps 60 --audio-driver Dummy \
  --script res://tests/test_radiance.gd -- /tmp/eyes-radiance
```

The fixture places an emissive red wall outside the camera and a white receiver in front. Both direct illumination and ambient colour are zero. The test samples the centre with GI disabled, with GI enabled, through a change in antialiasing and after release. These are numerical render checks. Measure frame rate and memory on the target GPU before selecting Ultra for a shipping preset.

## Feature coverage for new rooms

There are 25 distinct entries after merging the repeated planar-reflection request. The final row describes the Godot analogue of the requested indirect-light workflow. The UE5 project remains an editor handoff.

| # | Technique | Existing path and extension point |
| ---: | --- | --- |
| 1 | Procedural instancing | `Fittings`, arena batch builders and room seeds populate MultiMesh transforms. Use a single shared source mesh per finish. |
| 2 | PBR and albedo | `EyesArena.mats`, `workshop.gd` and `casting.gdshader` share concrete, paver and metal finishes. Keep albedo in colour space. |
| 3 | Planar reflection | Register a plate or film on the shared reflection camera. Keep engraved clues on the direct surface. |
| 4 | Emissive bloom | Scene glow on High and Ultra. Use the existing emission channels and retain surface contrast on Low. |
| 5 | Volumetric light | Forward+ local fog and lights, with authored light columns for the roof shafts on lower profiles. |
| 6 | Colour grading | WorldEnvironment applies the common six-stop grade, contrast and saturation before UI. |
| 7 | Atmospheric scattering | Physical sky with Rayleigh and front-dependent Mie scattering. |
| 8 | Volumetric clouds | The shared open-roof slab integrates density from quality 1. |
| 9 | GPU particles | `particle_spray.gd` selects GPU bursts on High and Ultra. The separate precipitation budget starts on Balanced. |
| 10 | Motion blur | Opt-in depth-aware camera shutter, with cuts and reduced-motion handling. No per-object velocity requirement. |
| 11 | Procedural noise | Seeded 3D cloud density, seepage field and detail in the shared surface shaders. |
| 12 | Normal maps | Use the matching linear relief texture for the albedo set. Keep tangents on new meshes. |
| 13 | Roughness maps | ORM green plus per-element finish and weather wetness. |
| 14 | Ambient occlusion | ORM red, vertex bakes, room contact batches and Forward+ screen occlusion. |
| 15 | HDR sky | Filtered half-float night panorama above the open room. |
| 16 | Soft directional shadows | Split sun/moon shadow maps, quality-dependent blur and Forward+ angular size. |
| 17 | Subsurface scattering | Sclera, skin, lids, hands, masks and the relevant creature materials. Compatibility uses cheaper transmission cues. |
| 18 | Particle spray | `arena.spray` provides floor-aware bursts, a six-effect cap and reduced CPU fallback. |
| 19 | Fresnel rim light | View-angle terms on glaze, condensate, apparition and costume channels. |
| 20 | ACES filmic tone mapping | Shared world tonemapper. Mirrors avoid a second grade. |
| 21 | LOD | Shared index banks, skinned detail switches, label ranges and camera thresholds. |
| 22 | Weather and daylight | Server seconds and seed drive artificial orbit, fronts, puddles, openings and audio. |
| 23 | Map streaming | One-leg lookahead, contract-specific hardware and procedural record-room surfaces. Simulation geometry remains resident. |
| 24 | Deferred loading and culling | Inset occluders, frustum-tested instances, doorway projection, local view cuts and delayed unloading. |
| 25 | Dynamic indirect lighting | SDFGI, SSIL and screen or planar reflections on supported Forward+ tiers. Compatibility uses verified local diffuse returns. |
