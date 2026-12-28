extends Node
## A private transport for this one scene subtree. No discovery, external
## relay, automatic port forwarding, account names or object decoding.
# Leave room for ENet and Godot RPC headers under the default MTU.
const PAYLOAD := 1232
const Room = preload("res://scripts/direct/room.gd")
const Referee = preload("res://scripts/direct/referee.gd")
const Views = preload("res://scripts/direct/projection.gd")
signal changed
signal view_started
signal begin_view(identities: PackedByteArray)
signal frame_received(state: Dictionary)
signal response(action: String, result: String, request_id: int)
signal closed(reason: String)

var api := SceneMultiplayer.new()
var wire: ENetMultiplayerPeer
var room: Room
var referee: Referee
var views: Views
var host := false
var playing := false
var loading := false
var awaiting := {}
var settling := {}
const LOAD_SECONDS := 45.0
var address := ""
var port := Room.PORT
var role := ""
var invitation := ""
var seat := {}
var roster := {}
var status := ""
var sent := {}
var last_frame := 0
var sent_bytes := 0
var high_water := 0
var snapshots := 0
var _reject := ""
var _attempt := 0
var _resuming := false
var return_by := 0.0
var _refresh := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	api.server_relay = false
	api.allow_object_decoding = false
	api.auth_timeout = 12.0
	api.auth_callback = _check_invite
	api.peer_authenticating.connect(_waiting)
	api.peer_authentication_failed.connect(_declined)
	api.peer_connected.connect(_connected)
	api.peer_disconnected.connect(_departed)
	api.connected_to_server.connect(_joined)
	api.connection_failed.connect(_failed)
	api.server_disconnected.connect(_server_gone)
	get_tree().set_multiplayer(api,get_path())


func _exit_tree() -> void:
	close()
	api.auth_callback = Callable()
	get_tree().set_multiplayer(null,get_path())


static func endpoints() -> PackedStringArray:
	var values := PackedStringArray(["127.0.0.1"])
	for ip in IP.get_local_addresses():
		if Room.allowed_address(ip) and ip not in values:
			values.append(ip)
	return values


func listen(local: String, count: int, endpoint := Room.PORT, selected := "first") -> String:
	if selected not in Room.CONTRACTS:
		return "Choose an observatory contract."
	if wire!=null or not local in endpoints() or count not in [5,6,7] or endpoint<1024 or endpoint>65535:
		return "Choose one available private IPv4 address and 5–7 survivors."
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip(local)
	var result := peer.create_server(endpoint,Room.MAX_PEERS,4)
	if result!=OK:
		return "Could not start the private room. "+error_string(result)
	port = endpoint
	address = local
	room = Room.new(count,selected)
	invitation = room.invitation
	role = "host"
	host = true
	seat = {"slot":0,"contract":selected,"count":room.count,"match":room.match_id}
	wire = peer
	api.multiplayer_peer = wire
	status = "Send the address and invite privately. Start when everyone is ready."
	print("DIRECT listening")
	_publish()
	return ""


func join(ip: String, code: String, desired: String, endpoint := Room.PORT, returning := false) -> String:
	if wire!=null or not Room.allowed_address(ip) or endpoint<1024 or endpoint>65535:
		return "Use the host’s private IPv4 address."
	if desired not in ["survivor","eye"]:
		return "Select a role."
	if code.length()!=16 or not code.is_valid_hex_number(false):
		return "Check the 16-character invite."
	if returning and (not seat.has("ticket") or address!=ip or port!=endpoint or role!=desired or invitation!=code):
		return "No matching return ticket."
	var peer := ENetMultiplayerPeer.new()
	var result := peer.create_client(ip,endpoint,4)
	if result!=OK:
		return "Connection failed. "+error_string(result)
	if not returning:
		return_by = 0.0
		seat = {}
	_reject = ""
	_resuming = returning
	port = endpoint
	address = ip
	invitation = code
	role = desired
	host = false
	wire = peer
	api.multiplayer_peer = wire
	status = "Rejoining your seat…" if returning else "Contacting the host…"
	changed.emit()
	return ""


func return_seconds() -> int:
	return maxi(0,ceili(return_by-_clock()))


func rejoin() -> String:
	return join(address,invitation,role,port,true)


func close(keep_ticket := false) -> void:
	_attempt += 1
	if wire!=null:
		if host:
			for id in api.get_peers():
				_room_closed.rpc_id(id)
			if wire.host!=null:
				wire.host.flush()
		elif wire.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED:
			var server := wire.get_peer(1)
			if server!=null:
				server.peer_disconnect_now()
		wire.close()
		api.multiplayer_peer = OfflineMultiplayerPeer.new()
		wire = null
	room = null
	referee = null
	views = null
	host = false
	playing = false
	loading = false
	awaiting.clear()
	settling.clear()
	roster = {}
	sent.clear()
	last_frame = 0
	sent_bytes = 0
	high_water = 0
	snapshots = 0
	_refresh = 0.0
	_resuming = false
	if keep_ticket and seat.has("ticket"):
		if return_by<=0.0:
			return_by = _clock()+Room.RESERVE_SECONDS
		status = "Return soon. The host checks whether your seat is still reserved."
	else:
		return_by = 0.0
		seat = {}
		invitation = ""
		address = ""
		role = ""


func _waiting(id: int) -> void:
	# A cold seven-character scene import may briefly stall the main
	# thread on a software renderer. Allow it to finish before giving up.
	var peer := wire.get_peer(id)
	if peer!=null:
		peer.set_timeout(64,45000,60000)
	if not host and id==Room.HOST:
		var message := "/".join([Room.VERSION,invitation,role,seat.get("ticket","")])
		api.send_auth(id,message.to_utf8_buffer())


func _check_invite(id: int, message: PackedByteArray) -> void:
	if message.is_empty() or message.size()>180:
		return
	var value := message.get_string_from_ascii()
	if host:
		var error := room.admit(id,value,_clock())
		if error.is_empty():
			_publish()
			api.send_auth(id,"ok".to_utf8_buffer())
			api.complete_auth(id)
		else:
			api.send_auth(id,error.to_utf8_buffer())
	elif id==Room.HOST:
		if value=="ok":
			api.complete_auth(id)
		else:
			_reject = "Invitation declined. Check version, role, code or seat reservation."
			_lost(_reject)


func _clock() -> float:
	return Time.get_ticks_msec()*0.001


func _declined(id: int) -> void:
	if host:
		room.leave(id,_clock())
		_publish()
	else:
		_lost(_reject if not _reject.is_empty() else "The host did not accept the invitation.")


func _connected(id: int) -> void:
	print("DIRECT peer connected")
	if not host:
		return
	if not room.confirm(id,_clock()):
		wire.disconnect_peer(id)
		return
	_welcome.rpc_id(id,room.welcome(id))
	if playing:
		referee.connect_seat(room.slot_of(id))
		awaiting[id] = _clock()+LOAD_SECONDS
		_begin.rpc_id(id,views.roster(),Room.layout(views.game.director.trial_set))
		_persist.rpc_id(id,encode(views.for_peer(id)))
	_publish()


func _departed(id: int) -> void:
	print("DIRECT peer disconnected")
	settling.erase(id)
	if not host or room==null:
		return
	var slot := room.leave(id,_clock())
	if playing and referee!=null:
		referee.disconnect_seat(slot)
		awaiting.erase(id)
		_unlock()
	_publish()


func _joined() -> void:
	print("DIRECT connected to host")
	status = "Connected. Waiting for the roster."
	changed.emit()


func _failed() -> void:
	_lost("Connection failed. Check the address and local firewall.")


func _server_gone() -> void:
	_lost("Host disconnected. You can try your reserved seat for 60 seconds.")


func _lost(reason: String) -> void:
	# Leave the SceneMultiplayer callback before changing its peer.
	_finalize_loss.call_deferred(_attempt,reason)


func _finalize_loss(generation: int, reason: String) -> void:
	if _attempt!=generation or wire==null:
		return
	var returning := (playing or _resuming) and seat.has("ticket") and not _reject.begins_with("Closed")
	close(returning)
	status = reason
	print("DIRECT disconnected")
	closed.emit(reason)


func _publish() -> void:
	if room==null:
		return
	roster = room.roster()
	# Live presence already travels in each team projection. By the time
	# one disconnect signal arrives, other peers may have closed too.
	if room.locked:
		return
	for id in room.owners:
		if room.online(room.slot_of(id)):
			_list.rpc_id(id,roster)
	changed.emit()


func _next(stream: String) -> int:
	sent[stream] = int(sent.get(stream,0))+1
	return sent[stream]


func ready_up(value: bool) -> void:
	if not host and not playing and seat.has("epoch") and wire!=null:
		_ready_request.rpc_id(1,seat.epoch,_next("ready"),value)


func launch(game) -> bool:
	if not host or room==null or not Room.accepts(room.contract,Room.layout(game.director.trial_set)) or not room.begin():
		return false
	referee = Referee.new()
	referee.configure(game,room)
	views = Views.new()
	views.configure(referee)
	playing = true
	loading = true
	for id in room.owners:
		awaiting[id] = _clock()+LOAD_SECONDS
		_begin.rpc_id(id,views.roster(),Room.layout(views.game.director.trial_set))
		_persist.rpc_id(id,encode(views.for_peer(id)))
	_publish()
	return true


func send_motion(stick: Vector2, aim: Vector2, buttons: int, socket: int, held := 0) -> void:
	if playing and not loading and not host:
		_move.rpc_id(1,seat.epoch,_next("move"),stick,aim,buttons,socket,held)


func send_action(action: String, arg := 0, attempt := 0) -> int:
	if not playing or loading or host:
		return 0
	var seq := _next("socket" if action=="socket" else "act")
	_act.rpc_id(1,seat.epoch,seq,action,arg,attempt)
	return seq


func send_heartbeat(id: int) -> void:
	if playing and not loading and not host:
		_beat.rpc_id(1,seat.epoch,_next("beat"),id)


static func encode(frame: Dictionary) -> PackedByteArray:
	var raw := var_to_bytes(frame)
	if raw.size()>Views.MAX_BYTES:
		return PackedByteArray()
	return raw.compress(FileAccess.COMPRESSION_DEFLATE)


static func decode(packet: PackedByteArray) -> Dictionary:
	if packet.is_empty() or packet.size()>Views.MAX_BYTES:
		return {}
	var raw := packet.decompress_dynamic(Views.MAX_BYTES,FileAccess.COMPRESSION_DEFLATE)
	if raw.is_empty():
		return {}
	var data = bytes_to_var(raw)
	return data if data is Dictionary else {}


func publish_frames(delta: float, terminal := false) -> void:
	if not playing or not host or room.finished:
		return
	# The initial scene is built before preparation starts. Resuming a
	# seat later never pauses guests who are already playing.
	for id in awaiting.keys():
		if awaiting[id]>0.0 and _clock()>=awaiting[id]:
			awaiting[id] = 0.0
			wire.disconnect_peer(id)
	if loading:
		return
	_refresh -= delta
	if _refresh>0.0 and not terminal:
		return
	_refresh = maxf(0.0,_refresh+1.0/Views.FPS)
	for id in room.owners:
		if not room.online(room.slot_of(id)) or awaiting.has(id) and not terminal:
			continue
		var packet := encode(views.for_peer(id))
		if packet.is_empty():
			push_error("Direct snapshot exceeded its budget")
			continue
		sent_bytes += packet.size()
		high_water = maxi(high_water,packet.size())
		snapshots += 1
		# Rare large states use ENet's reliable fragmentation instead of
		# silently overflowing a datagram. Revision checks reject stale arrivals.
		if terminal or packet.size()>PAYLOAD:
			_persist.rpc_id(id,packet)
		else:
			_tick.rpc_id(id,packet)
	if terminal:
		room.finished = true
		playing = false


@rpc("authority","call_remote","reliable")
func _room_closed() -> void:
	_reject = "Closed by the host."
	_lost(_reject)


@rpc("authority","call_remote","reliable")
func _welcome(data: Dictionary) -> void:
	if host or playing or data.get("contract") not in Room.CONTRACTS or not data.has_all(["epoch","slot","ticket","count","match"]):
		return
	seat = data
	status = "You have a seat. Ready up to begin."
	changed.emit()


@rpc("authority","call_remote","reliable")
func _list(data: Dictionary) -> void:
	if host or data.get("contract")!=seat.get("contract") or not data.has_all(["entries","count","locked","can_begin"]):
		return
	roster = data
	changed.emit()


@rpc("any_peer","call_remote","reliable")
func _ready_request(epoch: int, seq: int, value: bool) -> void:
	if host and not playing and room.set_ready(api.get_remote_sender_id(),epoch,seq,value,_clock()):
		_publish()


@rpc("authority","call_remote","reliable")
func _begin(identities: PackedByteArray, bays: PackedByteArray) -> void:
	if host or playing or identities.size()!=seat.get("count",0) or identities.size() not in [5,6,7]:
		return
	if not Room.accepts(seat.get("contract",""),bays):
		return
	seat.bays = bays
	for id in identities:
		if id>=8:
			return
	playing = true
	loading = true
	_resuming = false
	return_by = 0.0
	begin_view.emit(identities)


# Scene construction may have blocked the peer's ENet poll longer than
# a normal match timeout. Don't retroactively time out its pending acks
# when the last seat finishes. Observe live traffic in both directions.
func _settle(id: int) -> void:
	if not settling.has(id) or _clock()<settling[id]:
		return
	settling.erase(id)
	var peer := wire.get_peer(id)
	if peer!=null:
		peer.set_timeout(32,6000,15000)


func _unlock() -> void:
	if not loading or not awaiting.is_empty() or not playing:
		return
	loading = false
	for id in room.owners:
		if room.online(room.slot_of(id)):
			settling[id] = _clock()+2.0
			_play.rpc_id(id)
	view_started.emit()


@rpc("any_peer","call_remote","reliable")
func _loaded(epoch: int) -> void:
	var id := api.get_remote_sender_id()
	if not host or not playing or not awaiting.has(id) or room.welcome(id).get("epoch")!=epoch:
		return
	awaiting.erase(id)
	if loading:
		_unlock()
	else:
		settling[id] = _clock()+2.0
		_play.rpc_id(id)


@rpc("authority","call_remote","reliable")
func _play() -> void:
	if host or not playing or not loading:
		return
	loading = false
	settling[Room.HOST] = _clock()+2.0
	view_started.emit()


@rpc("any_peer","call_remote","unreliable_ordered",1)
func _move(epoch: int, seq: int, stick: Vector2, aim: Vector2, buttons: int, socket: int, held: int) -> void:
	if host and playing and not loading and not awaiting.has(api.get_remote_sender_id()):
		var id := api.get_remote_sender_id()
		if referee.navigate(id,epoch,seq,stick,aim,buttons,socket,referee.game.elapsed,held):
			_settle(id)


@rpc("any_peer","call_remote","unreliable_ordered",2)
func _beat(epoch: int, seq: int, lease: int) -> void:
	if host and playing and not loading and not awaiting.has(api.get_remote_sender_id()):
		referee.heartbeat(api.get_remote_sender_id(),epoch,seq,lease,referee.game.elapsed)


@rpc("any_peer","call_remote","reliable")
func _act(epoch: int, seq: int, action: String, arg: int, attempt: int) -> void:
	if not host or not playing or loading or awaiting.has(api.get_remote_sender_id()) or action.length()>12:
		return
	var sender := api.get_remote_sender_id()
	var result := referee.command(sender,epoch,seq,action,arg,attempt,referee.game.elapsed)
	if action in Room.ACTIONS and result!=Referee.LOST:
		_result.rpc_id(sender,action,result,seq)


@rpc("authority","call_remote","reliable")
func _result(action: String, result: String, seq: int) -> void:
	if playing and not loading and not host:
		response.emit(action,result,seq)


@rpc("authority","call_remote","reliable")
func _persist(packet: PackedByteArray) -> void:
	_receive(decode(packet))


@rpc("authority","call_remote","unreliable_ordered",3)
func _tick(packet: PackedByteArray) -> void:
	_receive(decode(packet))


func _receive(frame: Dictionary) -> void:
	if host or not playing or frame.get("epoch")!=seat.get("epoch") or not frame.get("rev") is int or frame.rev<=last_frame:
		return
	if frame.get("phase") not in Views.PHASES:
		return
	var first := last_frame==0
	if not loading:
		_settle(Room.HOST)
	last_frame = frame.rev
	if frame.phase=="ended":
		playing = false
	frame_received.emit(frame)
	if first and loading and playing and wire!=null:
		_loaded.rpc_id(Room.HOST,seat.epoch)
