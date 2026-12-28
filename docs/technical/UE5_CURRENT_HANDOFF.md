# THE EYES · Current UE5 handoff

The [Blueprint shell](../../unreal/README.md) contains Enhanced Input and Niagara configuration and the source tables. This document describes the editor work and its acceptance checks. No target engine minor version, imported assets, compiled graphs, play-in-editor results or packaging evidence are recorded here. Keep the existing Blueprint gameplay constraint.

## Import and identity

1. Open a copy of the project in the target UE5 editor and record its full version. Keep the project content-only. Create `/Game/TheEyes/Data/Structs` and `/Game/TheEyes/Data/Tables`.
2. Use [the current field list](../../unreal/Data/SCHEMAS.md). For each table create its Blueprint Structure. Match member types exactly, omit the CSV key `Name` and save the structure. Import as a DataTable, leave warnings enabled and resolve each unmatched header. Reimport a previous asset only after retaining a compatible copy.
3. In an Editor Utility Widget add `Get Data Table Row Names` → `For Each Loop` → `Get Data Table Row`. Report missing references before attempting play. Compare `CatalogueId` and `SlotId` for each pair of trial and drill rows. Require 25 unique pairs, stable T-numbers and a contiguous 1–25 display order. Join steps by `TrialId` and sort numerically on `StepNumber`. The 85 steps and 25 checkpoint texts come from the same catalogue as the Workshop.
4. Create `BP_TrialBase` children using `BlueprintAssetName`. Store each actual soft class reference in an editor-owned registry keyed by trial ID. Resolve and load the chosen classes on the server before admission. Reject missing or abstract classes. Never construct a package path from input or a network string.
5. The world called *Labyrinth of Shadows* uses runtime ID `archive`. Trial T01 uses `labyrinth`. Treat the two identifier domains independently. Each witness row is keyed by its SV number. `MenuIndex` is zero-based, with the alternate cast at indices 4–7. Use the same key for the line row. Dialogue, occupation and appearance cannot alter the role statistics.

## Building the slice

In `BP_ObservatoryLayout` expose a DataTable and a local root transform. Use the Construction Script to preview marker components, with a deterministic name from the row key. Remove prior preview components on reconstruction. Spawn gameplay actors only on server BeginPlay.

1. For the 74 `DT_ObservatoryAnchors` markers, select `world` or an active trial row. Build `Make Vector(ForwardCm, RightCm, UpCm)` → `Transform Location` using the local root. Origins follow Godot metres `(x, y, z)` → Unreal centimetres `(−100z, 100x, 100y)`. North is +X. The north door is at (2200, 0, 0), the first socket at (2100, 0, 800). The north-west altar is at (1300, −1700, 0).
2. Keep zero-based `Ordinal` within each kind. An entrance marker is floor contact. Apply the character capsule's half-height in the pawn spawn function. A socket marker is the iris pivot. Apply the camera offset in the Eye pawn. Avoid stacking unused alternative devices at a shared bay.
3. `BP_EyesGameMode` → `ResolveContract` loads `DT_Contracts`. For 0–2 choose the matching fixed variant from each `DT_TrialSlots` row. For −1 select one candidate per slot using the gameplay stream. For −2 filter `DT_TrialPools` by `ContractId`, sort by `PoolOrder` and draw three distinct trials without replacement. Validate the final three IDs and publish the resolved layout. A seed alone cannot guarantee identical random streams across engines.
4. The sixteen annex trials share one operating station at a time. On accepted completion bank one seal, disable the previous station, clear live holds and move through the return passage when required. Rebuild the next stage on the authority. Cards and meshes consume an explicit stage revision. The two optional record rooms per realm use `DT_Records`. Reading a document never changes the three-seal count.
5. `DT_MatchPresets` retains quick-play timings. Register games start with `DT_ModeDefaults` and `DT_ExtendedRules`. The Campaign uses `ActNumber`. Endless consumes the next authored contract and applies the capped tier in `observance_rules.gd`. Training has no victory clock. No training or slowed Workshop time enters competitive records.

### Effort and accepted work

Read `DT_Effort.survivor` on the server. Keep capacity on `DT_WitnessRoster`.
Apply `SprintPerSecond` only while moving at sprint speed. Reset the rest
delay on those steps. Otherwise subtract the step from the delay and recover
only for the fraction after zero. Set the exhaustion bit on empty, including
a jump that spends the last eight points. Clear the bit at `ResumeAt` or
upon a full restoration. Replicate stamina and the bit to the owner's HUD.

For the work dial use accepted seconds on the server divided by the relevant
duration. For bandaging subtract the remaining fraction from one. The wheel
uses team progress only for its active operators. On interruption hide the
readout and restore the usual hint. Test a stalled input, a held sprint
through recovery, a 135-point reserve, a new downed subject and a stopped
rescue lease in the two-client PIE session.

### First Observance mechanisms

Read `DT_FirstTrialDefaults.observatory` once on authority. The four real
Echo signs use a 0.65 s lead and 0.90 s beats with 0.67 s of illumination.
A purchased False Witness in reach of the register can insert an extra
beat after sign two. Send only the current impression to the operator.
`FalseBeatIndex` is the signal for a crossed stamp and a stationary key.
Never index the four real signs with that value. Keep the sequence and
its next accepted index on authority.

For the Relay add left and right interaction anchors from `DT_RelayLevers`.
Resolve their floor reach before starting continuous work at the centre.
Replicate the two remaining reset times. Derive each active time as the
positive part of the reset timer minus the difference between reset and
active duration. The blind rolls toward negative Unreal X from
`relay_cassette_00`. Move the leading edge and the visibility blocker
together. Use a smooth step at each end of travel. The upper lamp does
not decide cover. Check the south sight ray in a two-client session,
then change sockets to verify that the operator remains exposed from
the side. Rejoin during a reversal and check the pressure pointer against
the authoritative fraction, including the last locked detent.

### Six-stop regulator

Load the unchanged drives from `DT_ClockLevers` and the nine possible
locked combinations from `DT_ClutchRatios`. Use the latter only when
the held hand was aligned and the latch is live. Multiply by the signed
direction and invert it once for the announced lever. For each integer
hand use positive wrapping through 0–5. Replicate all hands, the fixed
target, held index, bank, cycle, assistance and inversion deadlines.
The preview uses this exact transition without committing a move. A
server revision change invalidates a travelling bot's scheduled turn.

Use `DT_ClockDefaults.observatory` for the two axle heights and the
timings. Emit one latch sound at the lever. Drive the front and back faces
in local space with the same angle and read the outer inlay from above.
Clear both linked plates and their damage volumes on confirmation. Verify
the 648 configurations described in `test_gear_train.gd` against PIE.
Include timeout during a latch, a late arrival at an inverted handle,
two operators and reset during the paid warning.

### T24 and the property office

Join the six `DT_Relics` rows to their initial shelf anchors. The
authoritative permutation maps shelf addresses to immutable identities.
Store four ordered targets independently of the permutation. Resolve a
pickup in one transaction on the server. Validate the current address,
line of sight, empty hands and unique ownership. A False Witness replica
must never implement the pickup interface.

Use `DT_PropertyDefaults` for the checkout clock, inspection, split
display, practice duration and shelf commands. Replicate the display
phase with a server deadline. Team notes contain only an exposed row
that a reader actually chose. Publish the release of that note when its
pan locks. Cancel pending shelf transfers on intervening checkout.
Verify that all 360 orders in `test_property.gd` still work after swaps
and the sixth relic never strands a carrier at match exit.

### T10 and the provisional flame

Join `DT_Vessels` to the ritual anchors by row key. Replicate the fixed
permutation and the lit prefix, bank, revision, ember owner, shared tag
and hold time. Use `DT_VigilDefaults` for the two clocks, tag and copy,
screen and penalty. A copied order belongs to the reader's team. Only
the server advances the local clock or settles a warned Blackout.
Bind a warning to the current wick and revision. Recheck a real lamp cone
and sight at resolution. Cancel on a bank, wrong step, timeout, relight
or seal. Exclude downed pawns from floor occupancy and beam protection.

Rotate the screen at the authoritative phase on an eight-second circuit.
Block sight traces in both directions. Keep movement clear. Start the
west and east arrivals at the two procession anchors. They never enter
the pawn count. Check that the practice dismissal leaves occupancy intact.
Recreate the 120 clue readings, overlap and partial regeneration tick in
`test_vigil.gd` on both clients.

### Western supply circuit

Combine `DT_ThirdTrialDefaults` and `DT_RefugeDefaults.observatory`. Keep the
personal cell charge, field battery seconds and cold timer separate. On the
server, resolve life and ownership, trace to a lit refuge within 300 cm,
then apply recharge or drain once per survivor. Use the inspection light's
origin, direction, half-angle and range for shared heat. Require a clear
Visibility trace. A rendered shadow or a client's exposure value never
determines shelter. Clear the shiver latch only after warming to zero,
returning a cell or banking it. In a drill skip cold entirely.

Drive the carried material's charge from the same actor value as the
gauge. Replicate aligned lamps as persistent bits and drive the twelve
boundary indicators through one ISM component per location. Send private
warmth and timing data only to the carrier. Send a shiver as a world
sound snapped to 600 cm on the floor plane without an actor reference.
Test a wall, an oblique beam, power failure during pickup, two carriers,
an empty battery, a late arrival and both graphics extremes in PIE.

### Three transport cages

Use `DT_RiggingDefaults.observatory` for the carriage heights, separate
safety clock and Eye timings. Number the physical controls from left to
right when facing north. Build a reverse index on the rear legend. Each
pair contains one round and one angular tag. Replicate the current four
tag IDs, clue pair, family, stage, clock, active shutter and mark. Keep
the solution check on authority. A read stores the current epoch for that
operator. Reject a front read when the shutter is closed. Test both sides
with a third observer during a Blackout.

The secondary action marks or erases. Recheck role, sight, current epoch,
reach and the active control throughout the two-second primary hold.
Release every contributor on a resolution, jolt or local timeout. The
extension requires two different actor IDs, the correct marked handle and
an unused assist. Award once before the final stage. Use a Timeline for
the 0.71-second travel and a final snap on reduced motion and
late join. Clear the previous warning before publishing a new epoch.

### Southern carriages

Read `DT_BellCarriages` by ordinal. In `BP_TrialChimesOfDoom` keep the two
four-ID permutations, phrase, next strike index, shared damper ID and
two server cooldowns on the authority. A strike is validated against the
current carriage location. A correct felt strike updates Eye memory but
never the Listener. A wrong strike always uses the open sound. Check
`chimes_approach` markers against navigation and the living roster before
announcing a Listener. Count paid and environmental creatures together.
Workshop demonstrations have no victim acquisition or contact damage.

Drive a replicated carriage from `AnchorId` to `EndId`. Use the notice,
clearance, travel, beat, cycle, rest and alarm fields in `DT_ChimeDefaults`.
The warning starts on the first bank. Sweep the remaining rail every
server step, including downed players. An obstruction commits the last
safe transform. Keep the ordinal and both banks unchanged. Interpolate
only the visible truck. Restore the current stop and timestamps on rejoin.
Test an occupied far stop, mid-slide entry, silent replay and an eighth
strike while the first bank is already set. Compare the bindings, stop
positions and sound IDs with `test_belfry.gd`.

### T01 and the archive

Read `DT_IndexPlans` by the numeric plan column. Mask bits 0, 1 and 2
stand for west, middle and east. Use the same mask for both faces, both
notices and admission. Override navigation from actual leaf clearance.
Stage three rows at 700 cm intervals. Leave a cross aisle between every
pair. Use a server-side sweep underneath each panel before lowering it.
On occupancy stop and reverse, including on an operator transfer. Test
a downed player, a summon and the two-lane opening. On a committed
Blackout near the current row reduce the remaining time to NoticeSeconds
once per trial if the normal warning is still more than one travel time
away. The operation has no effect on a banked stamp.

### T22 — Masks of Fear

Use `DT_FuneralMasks` for the three shapes, scope, limitations and constants. Keep a single authoritative operator and face ID. Resolve a handover against current distance, active life and unobstructed head-to-head sight, before moving the mesh to the new head socket. A staged crack references the cradle by ordinal. Taking that face during notice cancels the crack. Store the spent bit until a new deposit, and send the expiry against server time. Distinguish the three signals `strap`, `craquelure` and `throat`. Put the vignette behind the HUD and respect reduced motion. The first stage and Workshop never cause HP loss from the apparatus.

### T03 · Threads of Fate

`DT_TowBanks` carries four centre points in centimetres and the shared constraint values. In `BP_Trial_ThreadsOfFate` latch the operator and either a free volunteer or a sled. On the server, sample both feet and the slack curve against world solids, tax only the leading walk speed, limit charge time on hitches, and cap injury at remaining HP minus one. Replicate the two IDs, carriage transform, last bank, normalized load, tray lock mask, falling side and winch deadline. Stop a lid before any overlap. Keep deck access along the middle. Require both bodies clear before rearming. Substitute the current endpoint when the second ID leaves. Keep the paid shuttle and the solo reel consumed through handover. Use `towpin`, `twist`, `haulback` and `shuttle` for latch, overload, recovery and the actual pass.

### T12 · Mirrors of Deceit

Use `DT_MirrorGallery` for the apertures in `BP_Trial_MirrorsOfDeceit`. Replicate each row's two public pieces of evidence per lane. Hold the correct lane on the server. On a validated second interaction raise only the signed sash. Keep collision and the navigation link closed until ClearCm, and require a grounded approach from the south and an exit beyond the sill at the same opening. Do not copy an approach flag across owners. Keep the chalk tag separate from a committed lock. Mark a free assistant busy until they trace the nick or a rescue interrupts. Use `groove`, `knuckle`, `double` and `sash` at the actual aperture. Render the nearest scene capture with a global clip plane and hide it in its own reflection. A low preset retains the engraved proof, tactile read and all warnings.

### T06 — Bridge of Illusions

Import `DT_Weighbridge` as `SpanBed`. Assign each bank a target and a permutation of the three inserts. Replicate marks, tested bits, locked route, occupied beds, pending pair, switch deadline, winch state and server interval. Occupancy includes downed survivors. Refuse an exchange under any survivor or in the active bank. Keep the two collision beds stationary while the inserts trade places. The echo weight is reflection-only and trails the probe on hollow lifts. Never infer an answer from a render target. Use independent clocks for the three-second call, the mechanical slide and the 120-second bell. Sweep real occupants up with the cage before restoring the pit on handover. Cue `plumb`, `void_knock`, `buckling`, `span_fall`, `detent`, `reel` and `span_call` at the emitting mechanism.

### T09 — Glass Symphony

Import `DT_SoundGallery` and `DT_WaveSources`. Keep a server clock per active bank and replicate the horn selection, paired arrival, shutter expiry, fractured bitset and short-lived radius. Test the traveller's feet against the inside faces of the padded U with crouch required behind the 118 cm screen. Give the return wings the same height and collision state. The closure must leave the approach open. Replicate breakage once and track already clipped actors until the radius expires. The single reflected lip, the celadon shards, and their particle collision are cosmetic. Stop every emitter on the final press. Map `pressure` to the real edge, `undertow` to the false one, and `baffle`, `resonator`, `strain_glass`, `scatter_glass` and `silencer` to the corresponding station events.

## Enhanced Input

Create `IMC_Common`, `IMC_Survivor`, `IMC_Eye`, `IMC_Watch` and `IMC_Echo`. The binding table uses context bits 1 for a survivor, 2 for the Eye, 4 for spectating and 8 for Echo answers. `QuickMenu` is a route through the command list. Leave that device mapping empty.

1. On the local `BP_EyesPlayerController` invoke `RefreshInput` from BeginPlay and from `On Possessed Pawn Changed`. Start with `Is Local Controller` → `Get Enhanced Input Local Player Subsystem` → `Is Valid`. Remove the previously active game context, release held verbs and clear stale help prompts. Add common actions at priority 0 and the one active role at 10. Entering a glyph prompt replaces the role context with `IMC_Echo` at 20. Menu navigation gets priority 30. Restore only after the overlay closes.
2. Create `IA_Move` and `IA_Look` as Axis2D. In the mapping context, D supplies +X, A uses Negate, W uses Swizzle YXZ, S uses Negate and Swizzle YXZ. Bind the left stick once as a 2D axis with a radial dead zone. The four movement rows describe physical key slots. Bind mouse delta and the right stick to look, applying delta time only to the stick rate. Clamp pitch and apply the player's inversion.
3. For the remaining intents create Boolean actions. Continuous input uses Triggered. Discrete intent uses Started. For PressRelease use both Completed and Canceled to stop work or cancel aiming. Start the server lease only after a legal interaction. A local toggle changes which event ends the action. It cannot change the work speed.
4. Enable Enhanced Input User Settings. Register each mapping context with User Settings. Assign a unique player-mappable name from `MappingId`, adding the device slot for multiple mappings. Build a conflict preview from the intersection of context masks. Confirm an exchange before `Map Player Key`, then `Apply Settings` and `Save Settings`. Use `UnMap Player Key` for reset. Keep Escape and Start available during reassignment.
5. In PIE inspect `showdebug enhancedinput` in both the host and a client viewport. Verify possession, reconnect, opening/closing Echo and the noninteractive spectator transition. In a functional test inject a half-deflected move, change contexts while holding a trigger, and observe a single release and no second role command.

## Threats, sound and results

`BP_EyeCommandComponent` on the owned controller sends the selected action and aim. GameMode resolves line of sight, energy, shared recovery and target-specific checks before using `DT_EyePowers`. A rate rejection spends no energy. Witness and Blackout each have a separate telegraph and lifetime. Keep the source actor and its valid effects authoritative. Presentation can suppress camera flashes independently.

Join hazard, summon and item identities through TR, MN and IT numbers. `DT_Hazards.BaseDamage` excludes conditional state effects. A zero value still permits the documented interruption, siphon or delay. Use `DT_Summons.SelectionOrder` for the UI, the actor component for hearing and vision, and a short-lived target reservation for pursuit. Followers must lose a hidden witness after the evidence expires.

Import the original wave files from `game/assets/audio`. Check each `SourceFile` entry in `DT_SoundCues`. Route `ambience` through a looping room submix. Share a two-voice step concurrency group across surface finishes. Reserve separate voices for warning cues. Sound attenuation uses centimetres. Drive the caption from the received acoustic cue and the listener's heading. A caption cannot reveal an unseen actor's identity.

Use `BPI_TrialInteraction` for a targeted action. Bind a widget to its own `OnSnapshotChanged` dispatcher and unbind on Destruct. GameState carries public phase and deadlines. Private cues, offers and command results return through the owning controller. Use [the authority and persistence contract](NETWORK_AND_SAVE_CONTRACTS.md) for admission, leases and reconnect.

## Evidence required from UE5

| Gate | Expected evidence |
| --- | --- |
| Source tables | `test_blueprint_tables.gd` succeeds on a clean checkout. Each row, CSV header and member type matches the generated registry. |
| Asset compilation | `UnrealEditor-Cmd TheEyes.uproject -run=CompileAllBlueprints -unattended -nullrhi` and review of all project warnings and errors |
| Asset validation | `UnrealEditor-Cmd TheEyes.uproject -run=DataValidation -unattended` including checks for missing classes, markers and audio |
| Behavior | PIE and packaged listen-server sessions. Cross-check sealed trials, recovery clocks, sight filtering, final winner and the saved input profile on separate clients. |
| Presentation | Record engine version, device, graphics driver, frame time percentiles, accessibility settings and representative observer, survivor and Eye captures. |

A successful source check covers the first gate. The others require real Unreal content and editor runs.

## Weather over the observatory

Read `DT_Weather` by local quality and the `weather` rows in `DT_ObservatoryAnchors`. Use server match seconds and seed with the two periodic functions in `weather.gd`. Keep the sky clock cosmetic on each client. Match the first orbit against the five times in `capture_weather.gd`. Feed a Sky Atmosphere, one movable directional sun, exponential height fog, a cubemap made from `winter.exr` and a local Volumetric Cloud layer. Project the three shafts from the skylight rows. Configure one Niagara GPU system per rain row, with the per-quality cap, fixed bounds, world gravity and the wetness scalar on the floor material. Use a single rain loop on the ambience submix and spatial drain impacts. Check muted, night, reduced motion, paused, sealed and late join states.

## Renderer correspondence

Join `DT_RenderProfiles` to `DT_Weather` on the same quality key. The numbers describe the Godot reference image, including source shadow and mirror budgets. Use the target editor's scalability groups for the platform. For a UE5 high-end build evaluate Lumen Global Illumination and Lumen Reflections with a software distance-field path first. Validate distance-field coverage on closed masonry, use movable lights for changing output and exclude moving scenery from static proxies. Keep the planar plate for a sharp, legible mirror when a reflected clue matters.

Load trial art by soft reference asynchronously one leg ahead. Keep the server collision shell and all claim checks resident. Reclaim optional room dressing after a six-second absence. Keep the full set of playable signals on hardware with no Lumen or temporal effects. Compare against the off-camera red wall test, the interrupted load test and the eight weather views in [the rendering notes](REALTIME_RENDERING.md). Verify in PIE and in a packaged build on target hardware before reporting UE feature parity.
