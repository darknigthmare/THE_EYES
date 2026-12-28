extends Node
## A private transport for this one scene subtree. No discovery, external
## relay, automatic port forwarding, account names or object decoding.
# Leave room for ENet and Godot RPC headers under the default MTU.
const PAYLOAD := 1232
const Room = preload("res://scripts/direct/room.gd")
const Referee = preload("res://scripts/direct/referee.gd")
const Views = preload("res://scripts/direct/projection.gd")
signal changed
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


func listen(local: String, count: int, endpoint := Room.PORT) -> String:
	if wire!=null or not local in endpoints() or count not in [5,6,7] or endpoint<1024 or endpoint>65535:
		return "Choose one available private IPv4 address and 5–7 survivors."
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip(local)
	var result := peer.create_server(endpoint,Room.MAX_PEERS,4)
	if result!=OK:
		return "Could not start the private room. "+error_string(result)
	port = endpoint
	address = local
	room = Room.new(count)
	invitation = room.invitation
	role = "host"
	host = true
	seat = {"slot":0,"count":room.count,"match":room.match_id}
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
	roster = {}
	sent.clear()
	last_frame = 0
	sent_bytes = 0
	high_water = 0
	snapshots = 0
	_refresh = 0.0
	_resuming = false
	if not keep_ticket:
		seat = {}
		invitation = ""
		address = ""
		role = ""


func _waiting(id: int) -> void:
	# A cold seven-character scene import may briefly stall the main
	# thread on a software renderer. Allow it to finish before giving up.
	var peer := wire.get_peer(id)
	if peer!=null:
		peer.set_timeout(64,15000,30000)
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
		_begin.rpc_id(id,views.roster())
		_persist.rpc_id(id,encode(views.for_peer(id)))
	_publish()


func _departed(id: int) -> void:
	print("DIRECT peer disconnected")
	if not host or room==null:
		return
	var slot := room.leave(id,_clock())
	if playing and referee!=null:
		referee.disconnect_seat(slot)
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
	if not host or room==null or not room.begin():
		return false
	referee = Referee.new()
	referee.configure(game,room)
	views = Views.new()
	views.configure(referee)
	playing = true
	for id in room.owners:
		_begin.rpc_id(id,views.roster())
		_persist.rpc_id(id,encode(views.for_peer(id)))
	_publish()
	return true


func send_motion(stick: Vector2, aim: Vector2, buttons: int, socket: int) -> void:
	if playing and not host:
		_move.rpc_id(1,seat.epoch,_next("move"),stick,aim,buttons,socket)


func send_action(action: String, arg := 0, attempt := 0) -> int:
	if not playing or host:
		return 0
	var seq := _next("socket" if action=="socket" else "act")
	_act.rpc_id(1,seat.epoch,seq,action,arg,attempt)
	return seq


func send_heartbeat(id: int) -> void:
	if playing and not host:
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
	_refresh -= delta
	if _refresh>0.0 and not terminal:
		return
	_refresh = maxf(0.0,_refresh+1.0/Views.FPS)
	for id in room.owners:
		if not room.online(room.slot_of(id)):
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
	if host or playing or not data.has_all(["epoch","slot","ticket","count","match"]):
		return
	seat = data
	status = "You have a seat. Ready up to begin."
	changed.emit()


@rpc("authority","call_remote","reliable")
func _list(data: Dictionary) -> void:
	if host or not data.has_all(["entries","count","locked","can_begin"]):
		return
	roster = data
	changed.emit()


@rpc("any_peer","call_remote","reliable")
func _ready_request(epoch: int, seq: int, value: bool) -> void:
	if host and not playing and room.set_ready(api.get_remote_sender_id(),epoch,seq,value,_clock()):
		_publish()


@rpc("authority","call_remote","reliable")
func _begin(identities: PackedByteArray) -> void:
	if host or playing or identities.size()!=seat.get("count",0) or identities.size() not in [5,6,7]:
		return
	for id in identities:
		if id>=8:
			return
	playing = true
	_resuming = false
	begin_view.emit(identities)


@rpc("any_peer","call_remote","unreliable_ordered",1)
func _move(epoch: int, seq: int, stick: Vector2, aim: Vector2, buttons: int, socket: int) -> void:
	if host and playing:
		referee.navigate(api.get_remote_sender_id(),epoch,seq,stick,aim,buttons,socket,referee.game.elapsed)


@rpc("any_peer","call_remote","unreliable_ordered",2)
func _beat(epoch: int, seq: int, lease: int) -> void:
	if host and playing:
		referee.heartbeat(api.get_remote_sender_id(),epoch,seq,lease,referee.game.elapsed)


@rpc("any_peer","call_remote","reliable")
func _act(epoch: int, seq: int, action: String, arg: int, attempt: int) -> void:
	if not host or not playing or action.length()>12:
		return
	var sender := api.get_remote_sender_id()
	var result := referee.command(sender,epoch,seq,action,arg,attempt,referee.game.elapsed)
	if action in Room.ACTIONS and result!=Referee.LOST:
		_result.rpc_id(sender,action,result,seq)


@rpc("authority","call_remote","reliable")
func _result(action: String, result: String, seq: int) -> void:
	if playing and not host:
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
	last_frame = frame.rev
	if frame.phase=="ended":
		playing = false
	frame_received.emit(frame)
