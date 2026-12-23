class_name NetworkSession
extends Node

## Sesión de red completa sobre ENet: sala de espera, arranque consensuado y
## partida en bloqueo. El anfitrión asigna un identificador a cada cliente, es
## la autoridad de la sala y hace de relay de los lotes; todos los clientes
## simulan la misma partida y comparan hashes. La interfaz solo tiene que
## mostrar el estado y llamar a `host` o `join`.

signal lobby_changed
signal match_started
signal chat_received(player_id: int, text: String)
signal session_failed(message: String)
signal player_joined(player_id: int)
signal player_left(player_id: int)
signal mark_received(player_id: int, cell_x: int, cell_y: int, mark_type: int)

const DEFAULT_PORT: int = 27015
const MAX_PLAYERS: int = 8
const GRACE_TICKS: int = 4
const TICK_MS: int = 50

var link: NetworkLink
var lobby: LobbyState
var network_match: NetworkMatch
var discovery: LanDiscovery
var is_host: bool = false
var local_player_id: int = 0
var started: bool = false
var auto_start: bool = true
var last_error: String = ""
var reconnect_token: String = ""
## Datos de la última conexión. La interfaz los necesita para ofrecer la
## reconexión cuando la conexión cae a mitad de partida.
var last_address: String = ""
var last_port: int = 0
var local_civ: StringName = &"egipcios"
var match_config: MatchConfig
## Contraseña opcional de la sala. Vacía significa sala abierta.
var host_password: String = ""
var upnp_mapper: UpnpPortMapper = null
## Huecos de IA de la sala. Solo el anfitrión los modifica; los clientes reciben
## la lista para ver la misma sala antes de empezar.
var ai_slots: Array = []

var _peer_to_player: Dictionary = {}
var _player_to_peer: Dictionary = {}
var _next_player_id: int = 2
var _pending_civ: StringName = &""
var _pending_password_id: String = ""
var _accumulator_ms: int = 0
var _sent_ticks: Dictionary = {}
var _history: Dictionary = {}
var _tokens: Dictionary = {}
var _disconnected: Dictionary = {}
var _resyncing: bool = false
var _resync_target: int = 0
var _resync_buffer: PackedByteArray = PackedByteArray()
var _last_resync_hash: int = 0
var _hello_sent: bool = false


func host(
	port: int = DEFAULT_PORT,
	room_name: String = "Partida CRONOS",
	civ_id: StringName = &"egipcios",
	max_players: int = MAX_PLAYERS,
	password: String = "",
	try_upnp: bool = false
) -> bool:
	if GameData.civilization(civ_id) == null:
		_fail("Civilización desconocida")
		return false
	link = NetworkLink.new()
	link.name = "NetworkLink"
	add_child(link)
	if not link.host(port, max_players - 1):
		_fail("No se pudo abrir el puerto %d" % port)
		return false
	is_host = true
	local_player_id = 1
	local_civ = civ_id
	last_address = ""
	last_port = port
	host_password = password
	if try_upnp:
		upnp_mapper = UpnpPortMapper.new()
		upnp_mapper.map_port(port)
	if reconnect_token.is_empty():
		reconnect_token = "%d-%d" % [Time.get_ticks_usec(), randi()]
	lobby = LobbyState.new()
	lobby.reset(1, max_players)
	lobby.join(1, civ_id)
	lobby.set_ready(1, true)
	lobby.changed.connect(_on_lobby_changed)
	_peer_to_player[1] = 1
	_player_to_peer[1] = 1
	_connect_link()
	if not room_name.is_empty():
		discovery = LanDiscovery.new()
		discovery.host_beacon(room_name, port, 1, max_players)
	return true


func join(
	address: String,
	port: int = DEFAULT_PORT,
	civ_id: StringName = &"egipcios",
	password: String = ""
) -> bool:
	if GameData.civilization(civ_id) == null:
		_fail("Civilización desconocida")
		return false
	link = NetworkLink.new()
	link.name = "NetworkLink"
	add_child(link)
	if not link.join(address, port):
		_fail("No se pudo conectar con %s:%d" % [address, port])
		return false
	_pending_civ = civ_id
	_pending_password_id = SessionSecrets.digest(SessionSecrets.PURPOSE_PASSWORD, password)
	_hello_sent = false
	local_civ = civ_id
	last_address = address
	last_port = port
	if reconnect_token.is_empty():
		reconnect_token = "%d-%d" % [Time.get_ticks_usec(), randi()]
	lobby = LobbyState.new()
	lobby.reset(1, MAX_PLAYERS)
	_connect_link()
	return true


func _connect_link() -> void:
	link.packet_received.connect(_on_packet)
	link.peer_connected.connect(_on_peer_connected)
	link.peer_disconnected.connect(_on_peer_disconnected)
	link.connection_failed.connect(_on_connection_failed)


func _on_lobby_changed() -> void:
	lobby_changed.emit()


func _on_connection_failed() -> void:
	_fail("La conexión falló")


func _fail(message: String) -> void:
	last_error = message
	session_failed.emit(message)


func _on_peer_connected(peer_id: int) -> void:
	if not is_host:
		# El cliente saluda una sola vez: la señal de conexión puede llegar por
		# dos caminos y un segundo saludo durante una reconexión cerraría la sala.
		if _hello_sent:
			return
		_hello_sent = true
		var token_id := SessionSecrets.digest(SessionSecrets.PURPOSE_RECONNECT, reconnect_token)
		link.send_to_peer(1, NetPacket.encode_text(
			NetPacket.Kind.HELLO,
			"%s|%s|%s" % [String(_pending_civ), token_id, _pending_password_id]
		))
		return
	if _peer_to_player.has(peer_id):
		return
	var player_id := _next_player_id
	_next_player_id += 1
	if player_id > MAX_PLAYERS:
		link.send_to_peer(peer_id, NetPacket.encode_simple(NetPacket.Kind.BYE))
		link.close()
		return
	_peer_to_player[peer_id] = player_id
	_player_to_peer[player_id] = peer_id
	link.send_to_peer(peer_id, NetPacket.encode_simple(NetPacket.Kind.WELCOME, player_id))
	player_joined.emit(player_id)


func _on_peer_disconnected(peer_id: int) -> void:
	var player_id := int(_peer_to_player.get(peer_id, 0))
	if player_id == 0:
		return
	_peer_to_player.erase(peer_id)
	_player_to_peer.erase(player_id)
	if started:
		# El hueco se reserva para que el mismo jugador pueda reconectar.
		_disconnected[player_id] = String(_tokens.get(player_id, ""))
	else:
		if lobby != null:
			lobby.leave(player_id)
			lobby_changed.emit()
		_tokens.erase(player_id)
	player_left.emit(player_id)


func _on_packet(sender: int, bytes: PackedByteArray) -> void:
	var kind := NetPacket.peek_kind(bytes)
	if kind == 0:
		return
	if started and network_match != null and _is_match_packet(kind):
		_handle_match_packet(sender, bytes, kind)
		return
	match kind:
		NetPacket.Kind.HELLO:
			if is_host:
				_handle_hello(sender, bytes)
		NetPacket.Kind.WELCOME:
			if not is_host:
				var data := NetPacket.decode_simple(bytes, NetPacket.Kind.WELCOME)
				if not data.is_empty():
					local_player_id = int(data[&"player_id"])
		NetPacket.Kind.READY:
			if is_host:
				_handle_ready(sender, bytes)
		NetPacket.Kind.LOBBY:
			if not is_host and lobby != null:
				lobby.apply_packet(bytes)
		NetPacket.Kind.AI_SLOTS:
			if not is_host:
				ai_slots = NetPacket.decode_ai_slots(bytes)
				lobby_changed.emit()
		NetPacket.Kind.MATCH:
			if not is_host:
				_start_client_match(bytes)
		NetPacket.Kind.RESYNC_BEGIN:
			if not is_host:
				var begin := NetPacket.decode_simple(bytes, NetPacket.Kind.RESYNC_BEGIN)
				if not begin.is_empty():
					_resyncing = true
					_resync_target = int(begin[&"value"])
					_resync_buffer = PackedByteArray()
		NetPacket.Kind.RESYNC_CHUNK:
			if not is_host and _resyncing:
				_resync_buffer.append_array(NetPacket.decode_blob(bytes, NetPacket.Kind.RESYNC_CHUNK))
		NetPacket.Kind.RESYNC_END:
			if not is_host and _resyncing:
				_finish_resync()
		NetPacket.Kind.BYE:
			link.close()


func _is_match_packet(kind: int) -> bool:
	return (
		kind == NetPacket.Kind.COMMANDS
		or kind == NetPacket.Kind.HASH
		or kind == NetPacket.Kind.CHAT
		or kind == NetPacket.Kind.MARK
	)


func _handle_hello(sender: int, bytes: PackedByteArray) -> void:
	var data := NetPacket.decode_text(bytes, NetPacket.Kind.HELLO)
	if data.is_empty():
		return
	var text := String(data[&"text"])
	var parts := text.split("|", true, 2)
	var civ_id := StringName(parts[0])
	var token_id := parts[1] if parts.size() > 1 else ""
	var supplied_password_id := parts[2] if parts.size() > 2 else ""
	var expected_password_id := SessionSecrets.digest(SessionSecrets.PURPOSE_PASSWORD, host_password)
	if not host_password.is_empty() and supplied_password_id != expected_password_id:
		link.send_to_peer(sender, NetPacket.encode_simple(NetPacket.Kind.BYE))
		print("CRONOS: contraseña incorrecta de un cliente")
		return
	if started:
		_returning_hello(sender, token_id)
		return
	var player_id := int(_peer_to_player.get(sender, 0))
	if player_id == 0:
		return
	if not token_id.is_empty():
		_tokens[player_id] = token_id
	if not lobby.join(player_id, civ_id):
		lobby.set_civilization(player_id, civ_id)
	link.send_to_peer(sender, NetPacket.encode_simple(NetPacket.Kind.WELCOME, player_id))
	link.broadcast(lobby.to_packet())
	if not ai_slots.is_empty():
		link.send_to_peer(sender, NetPacket.encode_ai_slots(ai_slots))


func _handle_ready(sender: int, bytes: PackedByteArray) -> void:
	var data := NetPacket.decode_simple(bytes, NetPacket.Kind.READY)
	if data.is_empty():
		return
	var player_id := int(_peer_to_player.get(sender, 0))
	if player_id == 0:
		return
	lobby.set_ready(player_id, int(data[&"value"]) != 0)
	link.broadcast(lobby.to_packet())
	if auto_start and not started and lobby.can_start():
		_start_host_match()


func _start_host_match() -> void:
	var config := MatchConfig.new()
	config.seed_value = 20261222
	config.map_width = 96
	config.map_height = 96
	for player_id: int in lobby.player_ids():
		if not config.add_player(player_id, "Jugador %d" % player_id, lobby.civilization_of(player_id)):
			_fail("No se pudo preparar la partida")
			return
	var next_ai_id := 1
	for slot: Dictionary in ai_slots:
		while config.player_ids().has(next_ai_id):
			next_ai_id += 1
		var difficulty := StringName(slot.get(&"difficulty", AIPlayer.DEFAULT_DIFFICULTY))
		var ai_name := "IA %s" % AIPlayer.difficulty_name(difficulty)
		if not config.add_player(next_ai_id, ai_name, slot.get(&"civ", &"egipcios") as StringName, true, difficulty):
			_fail("No se pudo preparar la partida")
			return
		next_ai_id += 1
	network_match = NetworkMatch.new()
	if not network_match.setup(config, local_player_id, true):
		_fail("No se pudo construir el mundo")
		return
	match_config = config
	started = true
	link.broadcast(config.encode())
	match_started.emit()


func _start_client_match(bytes: PackedByteArray) -> void:
	var config := MatchConfig.decode(bytes)
	if config == null or local_player_id == 0:
		_fail("Configuración de partida inválida")
		return
	network_match = NetworkMatch.new()
	if not network_match.setup(config, local_player_id):
		_fail("No se pudo construir el mundo")
		return
	match_config = config
	if _resyncing:
		return
	started = true
	match_started.emit()


func _handle_mark(sender: int, bytes: PackedByteArray) -> void:
	## Una marca viaja por el mismo camino autoritativo que el chat: el anfitrión
	## la valida contra el jugador del remitente y la reenvía al resto.
	var data := NetPacket.decode_mark(bytes)
	if data.is_empty():
		return
	var claimed := int(data[&"player_id"])
	if is_host:
		var sender_player := int(_peer_to_player.get(sender, 0))
		if sender_player == 0 or sender_player != claimed:
			return
	elif claimed != 1 and not _is_relayed_ai(claimed):
		return
	mark_received.emit(claimed, int(data[&"cell_x"]), int(data[&"cell_y"]), int(data[&"mark_type"]))


func _is_relayed_ai(player_id: int) -> bool:
	return match_config != null and match_config.is_ai(player_id)


func _claimed_player(bytes: PackedByteArray, kind: int) -> int:
	## Jugador que el propio paquete declara. El anfitrión lo comprueba contra el
	## remitente real; a los clientes solo les llega tráfico del anfitrión, que o
	## es suyo o es de otro jugador ya validado y reenviado tal cual.
	match kind:
		NetPacket.Kind.COMMANDS:
			var batch := NetPacket.decode_command_batch(bytes)
			if not batch.is_empty():
				return int(batch[&"player_id"])
		NetPacket.Kind.HASH:
			var hash_data := NetPacket.decode_hash(bytes)
			if not hash_data.is_empty():
				return int(hash_data[&"player_id"])
		NetPacket.Kind.CHAT:
			var chat_data := NetPacket.decode_chat(bytes)
			if not chat_data.is_empty():
				return int(chat_data[&"player_id"])
	return 0


func _handle_match_packet(sender: int, bytes: PackedByteArray, kind: int) -> void:
	var player_id := int(_peer_to_player.get(sender, sender if not is_host else 0))
	if is_host and player_id == 0:
		return
	if not is_host:
		player_id = 1
		if match_config != null:
			var claimed := _claimed_player(bytes, kind)
			if claimed > 0 and claimed != local_player_id \
					and match_config.player_ids().has(claimed):
				player_id = claimed
	if kind == NetPacket.Kind.MARK:
		_handle_mark(sender, bytes)
		if is_host and sender != 1:
			_relay(sender, bytes)
		return
	if kind == NetPacket.Kind.CHAT:
		var chat_data := NetPacket.decode_chat(bytes)
		if chat_data.is_empty():
			return
		var text := String(chat_data[&"text"])
		network_match.chat_log.append({&"player_id": int(chat_data[&"player_id"]), &"text": text})
		chat_received.emit(int(chat_data[&"player_id"]), text)
	else:
		var accepted := network_match.receive_packet(player_id, bytes)
		if is_host and accepted and kind == NetPacket.Kind.COMMANDS:
			var batch := NetPacket.decode_command_batch(bytes)
			if not batch.is_empty():
				_history_record(int(batch[&"player_id"]), int(batch[&"tick"]), bytes)
		if not accepted:
			# Un lote rechazado no se propaga: el resto de la mesa no debe
			# ejecutar nada que el anfitrión no haya dado por bueno.
			if is_host and sender != 1:
				return
	if is_host and sender != 1:
		_relay(sender, bytes)


func _relay(sender: int, bytes: PackedByteArray) -> void:
	for peer_id: int in _peer_to_player.keys():
		if peer_id == sender or peer_id == 1:
			continue
		link.send_to_peer(peer_id, bytes)


func add_ai_slot(difficulty: StringName = AIPlayer.DEFAULT_DIFFICULTY, civ_id: StringName = &"egipcios") -> bool:
	## Añade un hueco de IA. Solo el anfitrión, solo antes de empezar y sin pasar
	## del máximo de jugadores contando humanos y bots.
	if not is_host or started or lobby == null:
		return false
	if not AIPlayer.difficulty_ids().has(difficulty) or GameData.civilization(civ_id) == null:
		return false
	if lobby.player_ids().size() + ai_slots.size() >= lobby.max_players:
		return false
	ai_slots.append({&"difficulty": difficulty, &"civ": civ_id})
	_broadcast_ai_slots()
	return true


func remove_ai_slot(index: int = -1) -> bool:
	## Quita un hueco de IA por posición; sin índice quita el último.
	if not is_host or started or ai_slots.is_empty():
		return false
	var target := index if index >= 0 else ai_slots.size() - 1
	if target < 0 or target >= ai_slots.size():
		return false
	ai_slots.remove_at(target)
	_broadcast_ai_slots()
	return true


func _broadcast_ai_slots() -> void:
	if link != null:
		link.broadcast(NetPacket.encode_ai_slots(ai_slots))
	lobby_changed.emit()


func set_ready(ready: bool) -> void:
	## Un cliente confirma que quiere empezar. El anfitrión arranca cuando todos
	## están listos, salvo que la interfaz prefiera el botón explícito.
	if lobby == null or local_player_id == 0:
		return
	if is_host:
		lobby.set_ready(1, true)
		return
	link.send_to_peer(1, NetPacket.encode_simple(NetPacket.Kind.READY, local_player_id, 1 if ready else 0))


func start_match() -> bool:
	## Solo el anfitrión puede arrancar, y solo si la sala lo permite.
	if not is_host or started or lobby == null or not lobby.can_start():
		return false
	_start_host_match()
	return started


func _returning_hello(sender: int, token_id: String) -> void:
	## Un cliente que vuelve demuestra que conserva el token con su verificador.
	## Sin uno válido no se le entrega ningún hueco: no se puede suplantar.
	var player_id := 0
	for candidate: int in _disconnected.keys():
		if token_id != "" and String(_disconnected[candidate]) == token_id:
			player_id = candidate
			break
	if player_id == 0:
		link.send_to_peer(sender, NetPacket.encode_simple(NetPacket.Kind.BYE))
		return
	_disconnected.erase(player_id)
	_peer_to_player[sender] = player_id
	_player_to_peer[player_id] = sender
	link.send_to_peer(sender, NetPacket.encode_simple(NetPacket.Kind.WELCOME, player_id))
	_send_resync(sender, player_id)


func _history_record(player_id: int, tick: int, payload: PackedByteArray) -> void:
	if not _history.has(tick):
		_history[tick] = {}
	(_history[tick] as Dictionary)[player_id] = payload


func _send_resync(peer_id: int, player_id: int) -> void:
	## Reconstrucción por repetición: el cliente recibe todos los lotes ya
	## ejecutados y los aplica sin red, así llega al mismo tick y al mismo hash.
	if network_match == null or match_config == null:
		return
	var target := network_match.session.executed_tick
	link.send_to_peer(peer_id, NetPacket.encode_simple(NetPacket.Kind.RESYNC_BEGIN, player_id, target))
	link.send_to_peer(peer_id, match_config.encode())
	var blob := _build_history_blob(target)
	var offset := 0
	while offset < blob.size():
		var end := mini(offset + 16384, blob.size())
		link.send_to_peer(peer_id, NetPacket.encode_blob(NetPacket.Kind.RESYNC_CHUNK, blob.slice(offset, end)))
		offset = end
	link.send_to_peer(peer_id, NetPacket.encode_simple(NetPacket.Kind.RESYNC_END, player_id, target))
	# Los lotes del tramo aún no ejecutado se enviaron mientras el cliente estaba
	# fuera; se reenvían para que la ventana de bloqueo vuelva a estar completa.
	var future_ticks: Array = _history.keys()
	future_ticks.sort()
	for tick: int in future_ticks:
		if tick < target:
			continue
		var by_tick: Dictionary = _history[tick]
		var ids: Array = by_tick.keys()
		ids.sort()
		for future_player: int in ids:
			link.send_to_peer(peer_id, by_tick[future_player] as PackedByteArray)


func _build_history_blob(target_tick: int) -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	for tick: int in range(target_tick):
		var by_tick: Dictionary = _history.get(tick, {})
		var ids: Array = by_tick.keys()
		ids.sort()
		buffer.put_8(ids.size())
		for player_id: int in ids:
			var payload: PackedByteArray = by_tick[player_id]
			buffer.put_8(player_id)
			buffer.put_32(payload.size())
			buffer.put_data(payload)
	return buffer.data_array


func _finish_resync() -> void:
	if network_match == null or _resync_target <= 0:
		_fail("No se pudo reconstruir la partida")
		return
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = _resync_buffer
	for tick: int in range(_resync_target):
		if buffer.get_available_bytes() < 1:
			_fail("Historial de reconexión incompleto")
			return
		var count := buffer.get_8()
		network_match.session.ensure_local_tick(tick)
		for _index: int in range(count):
			if buffer.get_available_bytes() < 5:
				_fail("Historial de reconexión truncado")
				return
			var player_id := buffer.get_8()
			var size := buffer.get_32()
			if size < 0 or buffer.get_available_bytes() < size:
				_fail("Lote de reconexión truncado")
				return
			var payload: PackedByteArray = buffer.get_data(size)[1]
			var batch := NetPacket.decode_command_batch(payload)
			if batch.is_empty() or int(batch[&"tick"]) != tick:
				_fail("Lote de reconexión inválido")
				return
			if player_id == local_player_id:
				if not network_match.session.import_local_batch(tick, batch[&"commands"] as Array):
					_fail("No se pudo reponer la historia local")
					return
			elif not network_match.receive_packet(player_id, payload):
				_fail("No se pudo aplicar un lote remoto")
				return
		if not network_match.ready_to_advance():
			_fail("La reconstrucción se quedó sin lotes")
			return
		network_match.advance_one_tick()
	if network_match.state.tick != _resync_target:
		_fail("La reconstrucción no llegó al tick esperado")
		return
	_last_resync_hash = network_match.state.compute_hash()
	_resyncing = false
	_resync_buffer = PackedByteArray()
	started = true
	match_started.emit()
	chat_received.emit(local_player_id, "Reconexión completada en el tick %d" % _resync_target)


func send_chat(text: String) -> void:
	if network_match == null:
		return
	var bytes := network_match.send_chat(text)
	if is_host:
		network_match.chat_log.append({&"player_id": local_player_id, &"text": text})
		chat_received.emit(local_player_id, text)
		link.broadcast(bytes)
	else:
		link.send_to_peer(1, bytes)


func send_mark(cell_x: int, cell_y: int, mark_type: int = 0) -> void:
	## Marca una celda para el equipo. No toca la simulación: es información de
	## interfaz, por eso no viaja como comando ni altera el determinismo.
	if not started or link == null:
		return
	var bytes := NetPacket.encode_mark(local_player_id, cell_x, cell_y, mark_type)
	if is_host:
		mark_received.emit(
			local_player_id,
			clampi(cell_x, 0, NetPacket.MAX_MARK_CELL),
			clampi(cell_y, 0, NetPacket.MAX_MARK_CELL),
			clampi(mark_type, 0, NetPacket.MAX_MARK_TYPE)
		)
		link.broadcast(bytes)
	else:
		link.send_to_peer(1, bytes)


func _process(delta: float) -> void:
	if discovery != null:
		discovery.poll(int(delta * 1000.0))
	if network_match == null:
		return
	_accumulator_ms += int(delta * 1000.0)
	var guard := 0
	while _accumulator_ms >= TICK_MS and guard < 4:
		_accumulator_ms -= TICK_MS
		_pump_tick()
		guard += 1


func _pump_tick() -> void:
	var base := network_match.session.executed_tick
	for tick: int in range(base, base + LockstepSession.DEFAULT_INPUT_DELAY + 1):
		if _sent_ticks.has(tick):
			continue
		network_match.prepare_tick(tick)
		var payload := network_match.outbound_batch(tick)
		if not payload.is_empty():
			if is_host:
				_history_record(local_player_id, tick, payload)
			_send_to_all(payload)
		if is_host:
			for entry: Dictionary in network_match.take_ai_batches(tick):
				var ai_id := int(entry[&"player_id"])
				var ai_payload: PackedByteArray = entry[&"payload"]
				_history_record(ai_id, tick, ai_payload)
				_send_to_all(ai_payload)
		_sent_ticks[tick] = true
	if not network_match.ready_to_advance():
		return
	network_match.advance_one_tick()
	if network_match.should_send_hash():
		_send_to_all(network_match.local_hash_packet())
	var stale: Array = []
	for tick: int in _sent_ticks.keys():
		if tick < network_match.session.executed_tick:
			stale.append(tick)
	for tick: int in stale:
		_sent_ticks.erase(tick)


func _send_to_all(bytes: PackedByteArray) -> void:
	if link == null:
		return
	if is_host:
		link.broadcast(bytes)
	else:
		link.send_to_peer(1, bytes)
