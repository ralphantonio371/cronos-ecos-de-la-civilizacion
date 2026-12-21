class_name LanDiscovery
extends RefCounted

## Descubrimiento de partidas en la red local sin escribir una IP. El anfitrión
## emite un anuncio por UDP y los clientes escuchan; no hay consulta, así que un
## cliente que entra tarde descubre la partida en el siguiente anuncio. El
## anuncio es texto plano corto: no lleva estado de partida ni nada sensible.

const BEACON_MAGIC: String = "CRONOS1"
const DEFAULT_PORT: int = 47777
const DEFAULT_BROADCAST: String = "255.255.255.255"
const BEACON_INTERVAL_MS: int = 1000
const STALE_MS: int = 3500
const MAX_ROOMS: int = 16

var _socket: PacketPeerUDP
var _broadcast_address: String = DEFAULT_BROADCAST
var _port: int = DEFAULT_PORT
var _beacon_text: String = ""
var _next_beacon_ms: int = 0
var _rooms: Dictionary = {}
var _now_ms: int = 0


func host_beacon(room_name: String, port: int, players: int, max_players: int, address: String = DEFAULT_BROADCAST) -> bool:
	## El anfitrión abre un socket de envío y emite el anuncio cada segundo. Se
	## usa un puerto de escucha compartido y el puerto real del juego va dentro
	## del anuncio.
	_close()
	_socket = PacketPeerUDP.new()
	_socket.set_broadcast_enabled(true)
	var error := _socket.bind(0)
	if error != OK:
		_socket = null
		return false
	_port = DEFAULT_PORT
	_broadcast_address = address
	_beacon_text = "%s|%s|%d|%d|%d" % [BEACON_MAGIC, room_name, port, players, max_players]
	_next_beacon_ms = 0
	return true


func listen(address: String = "0.0.0.0", port: int = DEFAULT_PORT) -> bool:
	_close()
	_socket = PacketPeerUDP.new()
	var error := _socket.bind(port, address)
	if error != OK:
		_socket = null
		return false
	_port = port
	_rooms.clear()
	return true


func stop() -> void:
	_close()


func _close() -> void:
	if _socket != null:
		_socket.close()
		_socket = null


func poll(delta_ms: int = 0) -> Array:
	## Devuelve las salas activas. Un anuncio repetido actualiza la misma sala y
	## una sala que deja de anunciarse caduca sola.
	if _socket == null:
		return []
	_now_ms += maxi(delta_ms, 0)
	if not _beacon_text.is_empty() and _now_ms >= _next_beacon_ms:
		_socket.set_dest_address(_broadcast_address, _port)
		_socket.put_packet(_beacon_text.to_utf8_buffer())
		_next_beacon_ms = _now_ms + BEACON_INTERVAL_MS
	while _socket.get_available_packet_count() > 0:
		var raw := _socket.get_packet()
		_ingest(raw, _socket.get_packet_ip(), _socket.get_packet_port())
	_expire()
	var rooms: Array = _rooms.values()
	rooms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a.get(&"name", "")) < String(b.get(&"name", ""))
	)
	return rooms


func _ingest(raw: PackedByteArray, ip: String, _source_port: int) -> void:
	var text := raw.get_string_from_utf8()
	if not text.begins_with(BEACON_MAGIC + "|"):
		return
	var parts := text.split("|")
	if parts.size() != 5:
		return
	var game_port := int(parts[2])
	var players := int(parts[3])
	var max_players := int(parts[4])
	if game_port <= 0 or game_port > 65535 or max_players <= 0:
		return
	if _rooms.size() >= MAX_ROOMS and not _rooms.has(ip):
		return
	_rooms[ip] = {
		&"name": parts[1],
		&"ip": ip,
		&"port": game_port,
		&"players": clampi(players, 0, max_players),
		&"max_players": max_players,
		&"last_seen_ms": _now_ms,
	}


func _expire() -> void:
	var stale: Array = []
	for ip: String in _rooms.keys():
		if _now_ms - int((_rooms[ip] as Dictionary)[&"last_seen_ms"]) > STALE_MS:
			stale.append(ip)
	for ip: String in stale:
		_rooms.erase(ip)


func rooms() -> Array:
	return _rooms.values()


func room_count() -> int:
	return _rooms.size()
