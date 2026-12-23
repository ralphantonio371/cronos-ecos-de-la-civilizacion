class_name RelayEngine
extends RefCounted

## Motor de relay sobre UDP. Cada sala escucha en su propio puerto y el
## anfitrión se registra con un mensaje de control (`RelayProtocol`). Para cada
## jugador se abre un socket propio hacia el anfitrión, de modo que el servidor
## del juego ve una conexión distinta por jugador y el relay puede devolver cada
## respuesta a su dueño. Los paquetes de juego nunca se interpretan.
##
## Limitación conocida y documentada: el relay reenvía al puerto del anfitrión,
## así que este debe ser alcanzable desde el relay (misma red, dirección pública
## o puerto abierto). No sustituye al arranque de puerto en el router cuando el
## anfitrión está detrás de NAT cerrado.

const MAX_ROOMS: int = 8
const SOCKET_BUFFER: int = 65536
const SESSION_IDLE_MS: int = 120000

var core: RelayCore = RelayCore.new()
var running: bool = false
var stats: Dictionary = {}

var _rooms: Dictionary = {}
var _sessions: Dictionary = {}
var _host_keys: Dictionary = {}


func start(
	base_port: int,
	room_count: int = 1,
	max_peers: int = RelayCore.MAX_PEERS,
	bandwidth: int = RelayCore.DEFAULT_BANDWIDTH,
	seed: int = 0
) -> Dictionary:
	## Abre las salas y devuelve {&"ok", &"error", &"codes", &"ports"}. Si un
	## puerto no se puede abrir, cierra lo abierto y falla entero para no dejar
	## un relay a medias.
	stop()
	stats = {
		&"packets_forwarded": 0,
		&"packets_dropped": 0,
		&"bytes_forwarded": 0,
		&"sessions": 0,
	}
	if base_port < 1 or base_port + room_count - 1 > 65535 or room_count < 1:
		return {&"ok": false, &"error": "puerto base inválido", &"codes": PackedStringArray(), &"ports": PackedInt32Array()}
	room_count = mini(room_count, MAX_ROOMS)
	core = RelayCore.new()
	core.bandwidth_bytes_per_second = RelayCore.clamp_bandwidth(bandwidth)
	var rng := RandomNumberGenerator.new()
	if seed == 0:
		rng.seed = Time.get_ticks_usec()
	else:
		rng.seed = seed
	var codes := PackedStringArray()
	var ports := PackedInt32Array()
	for index in range(room_count):
		var port := base_port + index
		var socket := PacketPeerUDP.new()
		if socket.bind(port, "*", SOCKET_BUFFER) != OK:
			socket.close()
			for opened: String in _rooms.keys():
				((_rooms[opened] as Dictionary)[&"socket"] as PacketPeerUDP).close()
			_rooms.clear()
			return {
				&"ok": false,
				&"error": "no se pudo abrir el puerto UDP %d" % port,
				&"codes": PackedStringArray(),
				&"ports": PackedInt32Array(),
			}
		var code := RelayCore.generate_code(rng)
		while core.open_room(code, max_peers) != RelayCore.OK:
			code = RelayCore.generate_code(rng)
		_rooms[code] = {&"port": port, &"socket": socket}
		codes.append(code)
		ports.append(port)
	running = true
	return {&"ok": true, &"error": "", &"codes": codes, &"ports": ports}


func stop() -> void:
	for code: String in _rooms.keys():
		((_rooms[code] as Dictionary)[&"socket"] as PacketPeerUDP).close()
	for key: String in _sessions.keys():
		((_sessions[key] as Dictionary)[&"socket"] as PacketPeerUDP).close()
	_rooms.clear()
	_sessions.clear()
	_host_keys.clear()
	running = false


func room_port(code: String) -> int:
	if not _rooms.has(code):
		return 0
	return int((_rooms[code] as Dictionary)[&"port"])


func poll(now_ms: int) -> int:
	## Lee todos los sockets disponibles y reenvía. Devuelve cuántos paquetes de
	## juego se reenviaron en esta llamada.
	if not running:
		return 0
	var forwarded := 0
	for code: String in _rooms.keys():
		forwarded += _poll_room(code, now_ms)
	for key: String in _sessions.keys():
		forwarded += _poll_session(key, now_ms)
	return forwarded


func _poll_room(code: String, now_ms: int) -> int:
	var room: Dictionary = _rooms[code]
	var socket: PacketPeerUDP = room[&"socket"]
	var forwarded := 0
	while socket.get_available_packet_count() > 0:
		var payload := socket.get_packet()
		var address := socket.get_packet_ip()
		var port := socket.get_packet_port()
		if RelayProtocol.looks_like_control(payload):
			_handle_control(code, payload, address, port)
			continue
		forwarded += _forward_to_host(code, address, port, payload, now_ms)
	return forwarded


func _handle_control(code: String, payload: PackedByteArray, address: String, port: int) -> void:
	var message := RelayProtocol.parse(payload)
	if not bool(message[&"valid"]):
		stats[&"packets_dropped"] = int(stats[&"packets_dropped"]) + 1
		return
	if String(message[&"code"]) != code:
		# El código del mensaje debe coincidir con el puerto de la sala.
		stats[&"packets_dropped"] = int(stats[&"packets_dropped"]) + 1
		return
	var source_key := "%s:%d" % [address, port]
	var kind := StringName(message[&"type"])
	if kind != RelayProtocol.TYPE_REGISTER:
		# Solo el socket que registró al anfitrión puede mantenerlo o retirarlo.
		# El código de sala es público para los jugadores y no autentica control.
		if String(_host_keys.get(code, "")) != source_key:
			stats[&"packets_dropped"] = int(stats[&"packets_dropped"]) + 1
			return
	match kind:
		RelayProtocol.TYPE_REGISTER:
			# Se usa la dirección de origen del mensaje: es la que el router del
			# anfitrión tiene abierta ahora mismo. Un registro nuevo no puede
			# desplazar al anfitrión que ya está al mando de la sala.
			if _host_keys.has(code) and String(_host_keys[code]) != source_key:
				stats[&"packets_dropped"] = int(stats[&"packets_dropped"]) + 1
				return
			if core.register_host(code, address, int(message[&"port"])) == RelayCore.OK:
				_host_keys[code] = source_key
		RelayProtocol.TYPE_BYE:
			_host_keys.erase(code)
			core.unregister_host(code)
		RelayProtocol.TYPE_HEARTBEAT:
			pass


func _forward_to_host(code: String, address: String, port: int, payload: PackedByteArray, now_ms: int) -> int:
	var host: Dictionary = core.host_of(code)
	if not bool(host[&"ready"]):
		stats[&"packets_dropped"] = int(stats[&"packets_dropped"]) + 1
		return 0
	var key := "%s|%s:%d" % [code, address, port]
	var session: Dictionary
	if _sessions.has(key):
		session = _sessions[key]
	else:
		var session_socket := PacketPeerUDP.new()
		if session_socket.bind(0, "*", SOCKET_BUFFER) != OK:
			session_socket.close()
			stats[&"packets_dropped"] = int(stats[&"packets_dropped"]) + 1
			return 0
		if session_socket.set_dest_address(String(host[&"address"]), int(host[&"port"])) != OK:
			session_socket.close()
			stats[&"packets_dropped"] = int(stats[&"packets_dropped"]) + 1
			return 0
		session = {
			&"socket": session_socket,
			&"address": address,
			&"port": port,
			&"code": code,
			&"limit": RelayCore.Bandwidth.new(core.bandwidth_bytes_per_second),
			&"last_ms": now_ms,
		}
		_sessions[key] = session
		core.join(code, key)
		stats[&"sessions"] = _sessions.size()
	var limit: RelayCore.Bandwidth = session[&"limit"]
	if not limit.allow(payload.size(), now_ms):
		stats[&"packets_dropped"] = int(stats[&"packets_dropped"]) + 1
		return 0
	session[&"last_ms"] = now_ms
	var session_socket: PacketPeerUDP = session[&"socket"]
	if session_socket.put_packet(payload) != OK:
		stats[&"packets_dropped"] = int(stats[&"packets_dropped"]) + 1
		return 0
	stats[&"packets_forwarded"] = int(stats[&"packets_forwarded"]) + 1
	stats[&"bytes_forwarded"] = int(stats[&"bytes_forwarded"]) + payload.size()
	return 1


func _poll_session(key: String, now_ms: int) -> int:
	var session: Dictionary = _sessions[key]
	var session_socket: PacketPeerUDP = session[&"socket"]
	var code := String(session[&"code"])
	if not _rooms.has(code):
		return 0
	var room_socket: PacketPeerUDP = (_rooms[code] as Dictionary)[&"socket"]
	var limit: RelayCore.Bandwidth = session[&"limit"]
	var forwarded := 0
	while session_socket.get_available_packet_count() > 0:
		var payload := session_socket.get_packet()
		if not limit.allow(payload.size(), now_ms):
			stats[&"packets_dropped"] = int(stats[&"packets_dropped"]) + 1
			continue
		room_socket.set_dest_address(String(session[&"address"]), int(session[&"port"]))
		if room_socket.put_packet(payload) != OK:
			stats[&"packets_dropped"] = int(stats[&"packets_dropped"]) + 1
			continue
		session[&"last_ms"] = now_ms
		stats[&"packets_forwarded"] = int(stats[&"packets_forwarded"]) + 1
		stats[&"bytes_forwarded"] = int(stats[&"bytes_forwarded"]) + payload.size()
		forwarded += 1
	return forwarded
