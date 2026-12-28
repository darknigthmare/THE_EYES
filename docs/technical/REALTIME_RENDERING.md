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
