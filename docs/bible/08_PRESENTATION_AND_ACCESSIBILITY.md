# 08 — Presentation and accessibility

This chapter is the production presentation specification. Current prototype features are identified explicitly; the accessibility table is an acceptance target, not a report that every listed option has shipped.

## Controls in the working Godot build

Open **Settings → Controls & Access** at the title or during a pause.
Choose a physical key, mouse button or controller input. A conflict offers
a swap when both assignments can coexist across the affected roles.
Escape and Start always provide a way out. Each device has its own bindings.
The last active device determines the prompts. The left stick moves,
the right stick aims. Press the right stick or M for a paused list of actions
available to the current role, including signals, orders and private offers.
The floor plan and Echo prompts follow the same bindings.

**Comfort** supports toggles for sprint, crouch, guard, stationary holds
and dressing. Moving away releases a stationary hold. The simplified preset
also enlarges instructions, steadies the camera and sets the next Workshop
drill to 70% speed. The speed slider affects puzzle time only. Attempts
below 100% neither start nor finish notebook records. A pace change during
an exercise takes effect on the next attempt. Match timers are independent.
A quiet ribbon preserves urgent cues. Signal muting preserves visible marks.

Input preferences live in the local `user://controls.json`. Closing the
panel saves edits. A missing primary can recover its previous generation.
Damaged or newer files stay protected. The [test guide](../../game/tests/README.md#controls-and-access)
describes the synthetic controller checks and the remaining hardware review.

## In the Godot 0.8.0 candidate

The pause screen includes three mixes and two level controls. Speakers
use spatial panning. Headphones estimate near and far ear timing from a
spherical head, with at most six simultaneous filtered voices. Overflow
retains positional panning. Night compresses the combined mix. Wall
occlusion and room reverb remain upstream of the final output.

The centered canvas preserves the reticle as the surrounding view expands.
Scene scale, shadow resources, sample count and mesh detail respond to the
quality menu. Text is drawn after the scene is scaled. The same HUD counter
and outer circle remain visible with reactive lights off. Reduced motion
prevents brownouts, moving inner attack ripples, footprints and decorative sprays.

A survivor who steps in a pool leaves up to four damp sole marks on
solid ground. A single batch holds at most twenty prints. The marks
fade over six seconds and clear when the room changes. They are local
to survivor views. They do not generate noise or enter the Eye's
tracking system. Muting effects preserves these visual contacts.
See [rendering checks and limitations](../qa/beneath/README.md).

## Art direction

THE EYES uses monumental scale and disciplined contrast. The Eye is the warmest living object in a room of cold manufactured surfaces. Survivor-authored marks use pale cyan or chalk. Mechanisms use tarnished brass and iron. Immediate hazards use a restrained red-orange signal with shape and motion support. The palette is a hierarchy of information, not a requirement that every room be nearly black.

Materials need readable roughness and wear at human contact points. A crank is polished where hands would grip it. A service door has scratches near its real hinges. The Eye's wet surface contrasts with dry stone and matte cloth. The first polished environment should establish this material grammar before producing hundreds of decorative variations.

The prototype uses procedural geometry, materials, eye construction, and generated nonverbal audio. These do not substitute for a finished production character, sculpted creature, authored cinematic, or final soundtrack. Screenshots should distinguish actual gameplay from future visual targets.

## Camera and motion

The production survivor camera should prioritize spatial judgment and offer adjustable field of view within a range verified for that build. Independent controls for head bob, impact shake, motion blur, chromatic effects, and camera roll are production requirements. Disabling these effects must not remove the only warning of an incoming attack. The current prototype provides field of view from 65 to 100 degrees, sensitivity, inverted vertical look, one reduced-motion/vignette option, and an audio toggle; it does not provide all independent production sliders or input remapping.

The Eye camera is fixed to a socket with constrained aim. A transfer uses a brief closure and reappearance rather than a long free-flight camera move. An optional tactical view shows socket topology and public objectives, but no hidden survivor information. Selection highlighting must not reveal actors through cover unless a declared ability permits it.

## Interface hierarchy

The survivor HUD presents remaining match time, three seal states, health, stamina, current carried object, exposure, and a contextual action. It should not show every future mechanic at once. The most urgent element is the local action or warning; persistent status stays quiet until relevant. A trial timer is explicitly labeled separately from the match timer.

The survivor work dial reads the wheel, lamp alignment, rope cutting,
ritual occupancy, bandaging, both ends of a rescue, two steady holds in
the hall and the door. Wheel notches mark retained thirds. The dial
disappears on cancellation. In reduced motion the pointer is omitted and
the reading advances in five-point steps. A winded survivor sees a notch
and remaining threshold on the stamina strip. Ordinary advice cards yield
to active work. A user-pinned card stays open.

The Eye HUD presents current socket, energy, command costs, cooldowns, valid target state, and known observations. A target icon distinguishes visible, blocked, out of range, and cooling down. The same input must not trigger a different expensive command because a hidden selection changed one frame earlier. Commands should be previewable and cancelable before a committed windup where appropriate.

Production menus should separate Play, How to Play, Trial Archive, Settings, and Credits. The v0.3 menu provides **Play Solo as a Survivor**, **Lead a Local Squad · You + 4 AI**, **Take the Eye's Seat**, **Field Manual**, and **Settings**, with archetype, difficulty, and seed selection. The v0.2 prototype adds First, Second, and Seeded Mix contract selection. The trial catalogue remains documentation, not an in-game archive or standalone practice selector. Production online modes appear only once the session flow exists.

The Squad implementation adds a right-hand five-person roster with task, state, health or bleedout, and normalized rescue progress. It hides when Tab opens the map. B/F/V select Work/Follow/Hold; a downed ally receives a hold-E rescue prompt; an eliminated human receives 1–4/wheel spectator instructions. Team-result wording distinguishes a squad escape from the human personally surviving. Integrated world checks and actual native-renderer captures verify these states. Transient messages use a dark backplate; spectator HUD identifies the observed ally without advertising ability use. See [the v0.3 verification report](../qa/V0_3_VERIFICATION.md) for the staged visual fixtures, nine passed native Windows headless startup cases, and the remaining graphical Windows qualification.

## Current Godot field reference

The title screen separates local play, the Register, the Workshop, a trusted
private room, Settings, Credits and the Field Manual. The latter has five
sections. The Trial Index covers all 25 drills, opens at the current apparatus
when known, and explains the goal, action, risk, counter, steps, checkpoints
and controls. The threats page uses the same ten mechanisms and six tools as
play. Controls lists both saved binding sets, including toggle preferences.
The Credits page includes the running engine's license.

In matches, approach an unfinished bay or a source of supplies to see its
short card. The Inspection selects its card by the active trial after each
transfer. Use **H** or Quick Actions to dismiss or recall the card. Opening
the map, responding to danger, reading authored dialogue and considering a
private offer take priority. Quiet HUD leaves cards on demand. The Workshop
retains its step-by-step guide instead. These screens use the selected device
and remapped inputs.

Use **Left / Right** or the shoulder buttons for sections, **Up / Down** or
the D-pad to scroll, and **comma / period** or **X / Y** to browse the index.
Selecting a trial here only changes the reading page. Closing this book
returns to the control that opened it. While playing locally, closing it
returns to Pause. Time continues in a private room.

The manual and live cards are covered by
[the field manual fixture](../../game/tests/test_field_manual.gd). The
[rendered fixture](../../game/tests/capture_manual.gd) checks composition at
the chosen display size. Human comprehension and controller ergonomics
still require playtests.

## Trial instruction format

Every trial begins with a short card containing the goal, primary verb, failure consequence, and one counterplay hint. For example: “Bring three whisper motes to the basin. Carry one at a time. Loud movement draws attention. Delivered motes stay safe.” The detailed archive then explains the full rule. This supports both immediate play and deeper study.

World signs mirror the important information. A player who closes the instruction card can still identify the basin, glyph sequence, or crank. Progress is represented physically as well as in the HUD. The final seal makes the exit visibly change, with a distinct audio cue and a route marker that points to a real connected path.

## Sound and music

Audio layers are functional. The ambient bed establishes material and scale. Socket movement announces attention changes. Trap warnings identify mechanism and direction. Character breaths reflect exertion. The Eye's vocal layer remains sparse enough that it does not mask a nearby hazard. Music responds to state but is never the sole timing source for a mandatory action.

The prototype uses procedurally generated nonverbal cues. A production sound list includes eye blink, iris strain, socket arrival, energy charge, trap warning/active/recovery, footsteps by surface, quiet movement, pickup/drop/deposit, seal bank, exit opening, minion perception, attack windup, hurt, recovery, victory, and defeat. Each cue needs a priority and concurrency limit.

Mix priorities place lethal warnings and essential interactions above ambience and dialogue. Repeated events are rate-limited. A swarm of sound events must not cut off the warning that makes a trap fair. Dynamic range presets support headphones, speakers, and a reduced-range environment. Independent volume controls cover music, ambience, effects, dialogue, and voice communication.

## Accessibility requirements

| Area | Requirement | Verification |
|---|---|---|
| Vision | Shapes, names and positions supplement color | Complete every trial in grayscale review |
| Hearing | Captions and visual timing for meaningful audio | Complete sound-themed trials with audio muted |
| Motion | Adjustable shake, bob, roll and disruptive effects | Finish traversal with reduced-motion preset |
| Motor input | Remapping, hold/toggle options, scalable timing in practice | Test keyboard, controller and simplified input profile |
| Cognition | Plain instructions, replayable cues, stable terminology | New player can explain objective after one instruction |
| Text | Scalable text, readable contrast, speaker labels | Review at minimum supported resolution and maximum scale |
| Photosensitivity | Avoid rapid full-screen flashes; provide restrained effects | Inspect worst-case overlapping effects |

Competitive settings require careful separation. A preference that removes camera shake should not change gameplay difficulty. A practice assist that widens a timing window changes scoring rules and is labeled accordingly. Custom lobbies can select shared assists openly. Accessibility must not be treated as a secret advantage or a reason to withhold basic information.

## Communication and social interface

Pings use a small vocabulary: danger, need help, objective, follow, wait, item, and ready. They report what the player can perceive. A ping through a solid wall does not reveal a hidden minion unless the player has valid information. Repeated pings are rate-limited and can be muted. Contextual text allows useful cooperation without voice chat.

Player identity appears clearly during a rescue or item exchange. The Eye sees only the information its role is meant to know. Spectators do not receive unrestricted tactical knowledge that would undermine hidden-state play. Production moderation, blocking, reporting, and privacy controls belong to the online milestone; the local prototype does not claim a service backend.

## Results and learning

Results explain the outcome first: who escaped, whether the deadline expired, or which survivors were eliminated. The prototype displays the result reason, elapsed time, seal count, wounds, seed, and difficulty. Production results should add contributions, rescues, recoveries, time under gaze, and useful Eye pressure metrics. Avoid a single score that encourages farming a downed player or refusing to help because rescues are inefficient.

## After a run

**Review Match** opens a sampled map of a finished local match. **Last Match**
in the Register reopens the most recent readable local review. Use the
event list, slider, arrow keys or a controller to seek. Play at 1×, 4× or 12×.
Seal marks, a moving cursor, the selected event and numeric values accompany
the two traces. A dashed ray appears only while the survivor was exposed.
The map follows the three active trial layouts across an Inspection. A
stationary Eye receives a record of its own aim, energy, terror, accepted
commands and pressure, without an opponent path. Review cannot issue a game
command, add a reward or change the result.

**Review Drill** uses the same controls. It records wall time during play,
excluding pauses, so the pace setting is displayed separately. Leaving the
exercise discards the track. Private rooms and Eye lessons do not write
a map or change the last completed local review.

The map samples the current participant at up to four frames per second.
An event can fall between samples. Very long runs retain fewer samples and
older minor events can be dropped. A diagram of static cover cannot reconstruct
all moving mechanisms. The track does not supply a video, a simulation replay
or a resumable save. See [the file contract](../technical/NETWORK_AND_SAVE_CONTRACTS.md#local-review-track).
