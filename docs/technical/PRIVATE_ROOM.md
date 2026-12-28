# Observatory private playtest

This is an opt-in Godot 4.7.2 listen server for a trusted local network. Run
the same build everywhere. Traffic, invitations and return tickets travel
without encryption. Anyone who can monitor that network may read them. Do
not share an invite publicly, forward a port or expose the room to the
internet. Use offline play on an untrusted network.

## Play

1. Choose a survivor on the title screen. Open **Private Room / LAN Playtest**.
2. On the host, select one private IPv4 interface. **127.0.0.1** reaches only
   other instances on that computer. Choose five to seven survivor seats,
   then choose **First Observance**, **Second Observance**, **Third Observance**
   or **Seeded Mix** and select **Create Room**. Share the address and invite
   privately. UDP port 34971 must be reachable on that interface.
3. On each guest, enter the host address and invite. Choose Survivor or The
   Eye, then **Join Room** and **Ready Up**. There is one Eye seat. A
   survivor takes over one of the squad characters. Empty seats use AI.
4. The host can begin after at least one guest joins and all guests are ready.
   The host plays the first survivor and issues squad orders. Each room
   uses Standard, 25 seconds of preparation, a 12-minute hunt, 90 seconds to
   escape and a single rescue per survivor. One escape wins for the team.
5. The host and guests can open settings, the field manual and the quick
   actions menu. Time continues. A disconnected guest leaves the body under
   AI control. Open **Private Room** again on that same running client and use
   **Return to my seat** within 60 seconds of the server noticing departure.
   Life, injuries and cooldowns keep changing. A disconnect releases carried
   glass at the survivor's feet before AI control begins. Any teammate can
   pick it up, including the bot. Relics, cells and the ember return to their stands.
   A departing reader's pin and any unfinished clutch are released. Rejoining restores the actual body and
   whatever the team has left on the floor. Closing the host ends the room. A finished private
   match leaves the local ledger, account and campaign untouched.

The local four-AI quick match, Register, practice and solo screens never
start a listener. There is no discovery service, external relay, account
authentication, public matchmaking, host migration, late join, split screen
or cross-build support. The UE5 implementation remains a Blueprint handoff.

## Authority and transport

`game/scripts/direct/` contains the complete adapter for this map.

| Component | Responsibility |
| --- | --- |
| `room.gd` | Versioned invite, one host, exclusive seats, ready state, 60-second reservation, fresh input epoch, sequence and rate limits |
| `link.gd` | One dedicated SceneMultiplayer subtree, ENet with server relay and object decoding disabled, no external addresses |
| `referee.gd` | Host-owned movement inputs, socket aim, power checks, proximity, continuous work, Echo operator and pings |
| `projection.gd` | Per-seat visibility, private cues and live threats. The server seed, AI evidence, hidden sequence and unrevealed survivor positions stay on the host |
| `frame_shape.gd` | Role, array, index and finite-value checks before applying state |
| `stations.gd`, `third_devices.gd`, `station_view.gd`, `station_sounds.gd` | Per-recipient machinery, inscriptions, localized displays and a bounded history of mechanical sounds |
| `session.gd`, `room_sheet.gd` | Title entry, launch, local overlays, rejoin and unranked results |
| `replica.gd`, `stage_view.gd` | Local mouse and pad aim, accepted transforms, HUD, gestures, hazards, effects and directional audio |

The private frame carries an owner-only exhaustion bit alongside stamina.
A guest may keep requesting sprint during recovery. The host enforces the
rest delay and the 20-point threshold. During rescue, the helper sees only
time that the squad authority has accepted. The subject sees the same
time in the rescue field. A stopped lease clears the helper's readout.

The first launch waits for each guest to build its scene and acknowledge the
first usable view. Preparation begins together. A 45-second loading limit
returns an unresponsive seat to AI. A rejoin during play leaves the other
participants' clocks running. The client shows an approximate return
countdown. Only the server can accept the ticket.
After loading, each end waits for valid live traffic at least two seconds
into play before shortening the ENet timeout. This avoids applying the
shorter timeout retroactively to the first acknowledgements after a slow
scene build. Action validation and lease expiry are active throughout.

A survivor snapshot lists up to three available whispers with unique IDs.
The Eye only gets loose glass within the current socket's sight cone and
clear of cover. Socket transit gives it an empty list. A client cannot
identify a carrier from an absent entry. Placement and reach use the same
base position and cradle or floor height on both peers. A lost capsule
waits two game seconds before it returns to its numbered cradle.
An owner's meter carries cycle time, their own strain and warning, the
shared ringing interval and any recalled index. A public strike carries
only its event number and a six-metre sector centre or the basin origin.
A repeated snapshot cannot sound the same strike twice. The room requires
a matching protocol version on all peers.

The entrance station is shared. Each invited survivor has their own lamp,
battery, bandages and utility choice. Guest tools use the same local game
objects and rules. The server validates the chosen item, its cooldown, rack
access and the release of a thrown weight. A dressing needs a three-second
stationary lease. Other survivors see the thrown weight. The Eye can hear
the public impact without receiving a hidden thrower's coordinates.

Only the host runs gameplay physics, trial rules, AI, damage, clocks and the win
condition. Guests send a bounded directional stick, aim and held buttons at
up to 18 Hz. The host stops stale movement after 0.29 s. Interaction and
Eye requests are reliable. The host checks a separate 4/s socket budget and
an 8/s general action budget. A held interaction needs the current server's
lease. A held key sends a heartbeat every 0.21 s. While held, the ordinary
movement sample also identifies that lease. Either channel can renew an
unexpired action. The host checks both streams independently for stale or
replayed packets and applies a **shared** maximum of five renewals per second
per hold. A released key sends the reliable stop and removes the identifier
from movement. Silence still expires the lease after 0.6 s. Builds must
use the same protocol string from `Room.VERSION`.
Actual work is integrated once per host physics step across all contributors.
If the host interrupts a dressing or the wheel while a guest still holds
the control, the guest sees a notice and must explicitly start again.
Two rescue requests in the same frame race for **one** reservation. Accepting
the first request grants no rescue time. The host checks both bodies, range,
cover, wounds and the current reservation again at every step. An interruption
clears progress. A new helper must complete the full six seconds.

An Echo attempt sends only the symbol currently on display to its operator.
The step field uses −1 for the lead-in, −2 for a crossed stamp, 0 to 3
for real signs and 4 when answers are accepted. A False Witness can add
one beat. The host checks both the attempt ID and that attempt’s actual
end time before accepting a sign. Replay preserves the accepted prefix.

At launch and return the host names the three public fixtures. The drawing
seed stays on the host. A client checks every frame against that layout and
keeps its own trial simulator stopped. A player sends E, R, X or G. Only
the server picks the nearest visible handle, changes a timer, releases a
piece or checks the effect of a lamp.

In **Second Observance**, the Memory Vault sends a numbered answer only
for a visible row, an earned team pin or a locked cradle. The Eye cannot
read pins. A closed or distant row has no answer. Both sides see the
public engraving on the Vigil and the visible clock hands and target.
An unseen ember bearer supplies no seat to the Eye. The central tablet and
turning shroud block inspection light as well as sight. An ally's lamp
can protect the wick and expose the procession or the False Witness.

In **Third Observance**, the host resolves charge and warmth before the
two-second alignment. The actor must stay on the same lamp or rope. Movement,
wounds, a jolt, a different handle or an expired lease cancel the operation.
Only the host changes a catch or awards the two-person chalk bonus. A guest
may inspect the back of a shuttered desk. Readers keep separate copies until
the next stage. The belfry only sends the current visible or copied phrase.
The host owns the brake and travel distance. A guest hearing a bad strike
does not spawn a second Listener.

**Seeded Mix** resolves each bay once. The initial snapshot, the selected
hardware, contextual E or R action, return and result use the same triple.
Guests receive the three bay indices. No additional puzzle seed is needed.

The sound history holds up to six public actions for 650 ms. A receiver
advances a serial cursor. Initial snapshots and returns start in silence.
A repeated packet cannot strike the lever again.

Movement, heartbeats and 12 Hz snapshots have separate ordered unreliable
channels. Reliable launch, return and result state use the default channel.
Each state carries a monotonically increasing revision and recipient epoch.
Bounded DEFLATE payloads above 1,232 bytes use reliable fragmentation.
State decoding is limited to 8,192 bytes. These limits reduce accidental
traffic and malformed inputs. They provide no authentication against an
untrusted host or device on the network.

## Reproduce

From the checkout, with Godot 4.7.2 on PATH, run the following commands.

```bash
godot --headless --path game --editor --import
godot --headless --path game --script res://tests/test_direct_authority.gd
godot --headless --path game --script res://tests/test_direct_replica.gd
godot --headless --path game --script res://tests/test_direct_tools.gd
godot --headless --path game --script res://tests/test_direct_stations.gd
godot --headless --path game --script res://tests/test_direct_third.gd
godot --headless --path game --script res://tests/test_direct_mix.gd
python3 tools/check_direct.py
python3 tools/check_direct.py --scene
python3 tools/check_direct.py --full
python3 tools/check_direct.py --scene --contract second
python3 tools/check_direct.py --scene --contract third
python3 tools/check_direct.py --scene --contract mix
```

The Python commands choose a temporary loopback UDP port and use separate
Godot processes with isolated user data. The first two use four processes each. The first exercise delays
received views by 100 ms for the Eye and 200 ms for the survivor and discards
every twentieth periodic view. It withholds the entire dedicated heartbeat
stream while turning the wheel and relies solely on that stream at the exit.
The reliable result must still arrive. The
second exercises the actual lobby UI, a seven-seat game, input mappings,
a live host overlay, a remote signal and movement, an Eye power, AI takeover,
return, a dressing and the shared result. The host checks horizontal travel
and the client waits for the server to report 60 cm of movement before it
releases the key. Both reject an incorrect invitation.

The Second Observance exercise disconnects with a borrowed object, checks
the returned stock and health, pins a visible card, completes four deposits
and five lights, occupies the ring, dresses a wound, turns the selected
levers and holds the door. The host fixture places the actor in front of
each part. Commands, permissions and the resulting win use the live path.

The Third Observance exercise returns a borrowed cell on disconnect,
realigns three lamps, inspects the cages, cuts supports, uses dressings and
dampers, and confirms the escape. The mix command plays one random triple
and logs its indices. The headless mixed fixture loads all 27 triples and
decodes each side, without an ENet listener.

For an asymmetric cold start, add `--cold` to `--scene`. The Eye stalls
inside its scene build for 18 seconds, longer than the ordinary live
timeout. The test still requires the remote socket purchase, the other
guest’s return and restoration of the ordinary timeout on the host.

The full-room test fills the room with eight live scenes. Two guests compete for
a single whisper while two others try to revive the same downed survivor.
It checks unique seats and ownership, exclusive rescue timing, a shared
Eye victory on timeout, and the absence of transport errors during shutdown.

The escape fixtures stage characters at trial entrances. In First Observance, clients must still
pick up and deliver the three whispers, observe and submit each glyph, hold
the Relay and escape. These are repeatable integration checks. They do not
measure human play balance, LAN performance on separate machines or loss on
the actual UDP interface. Use `--logs DIRECTORY` to keep separate peer logs
or `--godot EXECUTABLE` to supply a binary path. The temporary invitation
is removed automatically.
