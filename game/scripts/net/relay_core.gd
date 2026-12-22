class_name RelayCore
extends RefCounted

## Lógica del relay sin sockets: códigos de sala, registro del anfitrión, cupo
## de jugadores y límite de ancho de banda por jugador. Se prueba de forma
## determinista; el transporte vive en `RelayEngine`.

const CODE_LENGTH: int = 6
const ALPHABET: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const MIN_BANDWIDTH: int = 4096
const MAX_BANDWIDTH: int = 1048576
const DEFAULT_BANDWIDTH: int = 65536
const MAX_PEERS: int = 8

const OK: int = 0
const ERR_BAD_CODE: int = -1
const ERR_NO_ROOM: int = -2
const ERR_FULL: int = -3
const ERR_DUPLICATE: int = -4
const ERR_NO_HOST: int = -5
const ERR_BAD_ADDRESS: int = -6
const ERR_LIMIT: int = -7

var bandwidth_bytes_per_second: int = DEFAULT_BANDWIDTH
var rooms: Dictionary = {}
var peers: Dictionary = {}


static func parse_ipv4(address: String) -> PackedInt32Array:
	## IPv4 estricta en cuatro octetos, sin ceros a la izquierda. Se duplica la
	## comprobación de `ConnectivityTest` a propósito: el relay se ejecuta como
	## proceso independiente y no arrastra la capa de diagnóstico del cliente.
	var pieces := address.strip_edges().split(".", true, false)
	if pieces.size() != 4:
		return PackedInt32Array()
	var octets := PackedInt32Array()
	for piece: String in pieces:
		if piece.is_empty() or piece.length() > 3 or not piece.is_valid_int():
			return PackedInt32Array()
		var value := int(piece)
		if value < 0 or value > 255 or str(value) != piece:
			return PackedInt32Array()
		octets.append(value)
	return octets


static func normalize_code(raw: String) -> String:
	## Acepta lo que el jugador escriba: minúsculas, espacios o guiones. Solo
	## sobreviven los caracteres del alfabeto sin ambigüedad, hasta la longitud
	## fija.
	var cleaned := ""
	for character: String in raw.to_upper():
		if ALPHABET.contains(character):
			cleaned += character
			if cleaned.length() == CODE_LENGTH:
				break
	return cleaned


static func is_valid_code(code: String) -> bool:
	if code.length() != CODE_LENGTH:
		return false
	for character: String in code:
		if not ALPHABET.contains(character):
			return false
	return true


static func generate_code(rng: RandomNumberGenerator) -> String:
	var code := ""
	for _index in range(CODE_LENGTH):
		code += ALPHABET[rng.randi_range(0, ALPHABET.length() - 1)]
	return code


static func clamp_bandwidth(value: int) -> int:
	return clampi(value, MIN_BANDWIDTH, MAX_BANDWIDTH)


func open_room(code: String, max_peers: int = MAX_PEERS) -> int:
	var normalized := normalize_code(code)
	if not is_valid_code(normalized):
		return ERR_BAD_CODE
	if rooms.has(normalized):
		return ERR_DUPLICATE
	rooms[normalized] = {
		&"max_peers": clampi(max_peers, 2, MAX_PEERS),
		&"host_address": "",
		&"host_port": 0,
		&"members": {},
	}
	return OK


func close_room(code: String) -> void:
	var normalized := normalize_code(code)
	for key: String in peers.keys():
		if String(peers[key]) == normalized:
			peers.erase(key)
	rooms.erase(normalized)


func register_host(code: String, address: String, port: int) -> int:
	var normalized := normalize_code(code)
	if not rooms.has(normalized):
		return ERR_NO_ROOM
	if parse_ipv4(address).size() != 4 or port < 1 or port > 65535:
		return ERR_BAD_ADDRESS
	var room: Dictionary = rooms[normalized]
	room[&"host_address"] = address
	room[&"host_port"] = port
	return OK


func unregister_host(code: String) -> void:
	var normalized := normalize_code(code)
	if not rooms.has(normalized):
		return
	var room: Dictionary = rooms[normalized]
	room[&"host_address"] = ""
	room[&"host_port"] = 0


func host_of(code: String) -> Dictionary:
	var normalized := normalize_code(code)
	if not rooms.has(normalized):
		return {}
	var room: Dictionary = rooms[normalized]
	return {
		&"address": room[&"host_address"],
		&"port": room[&"host_port"],
		&"ready": not String(room[&"host_address"]).is_empty(),
	}


func join(code: String, key: String) -> int:
	## Registra un jugador por su clave dirección:puerto. Un jugador ya dentro
	## vuelve a entrar sin gastar cupo (reintentos y reconexión).
	var normalized := normalize_code(code)
	if not rooms.has(normalized):
		return ERR_NO_ROOM
	if peers.has(key):
		if String(peers[key]) == normalized:
			return OK
		leave(key)
	var room: Dictionary = rooms[normalized]
	var members: Dictionary = room[&"members"]
	if not members.has(key) and members.size() >= int(room[&"max_peers"]):
		return ERR_FULL
	members[key] = true
	peers[key] = normalized
	return OK


func leave(key: String) -> void:
	if not peers.has(key):
		return
	var code := String(peers[key])
	peers.erase(key)
	if rooms.has(code):
		var members: Dictionary = (rooms[code] as Dictionary)[&"members"]
		members.erase(key)


func room_of_peer(key: String) -> String:
	return String(peers.get(key, ""))


func peer_count(code: String) -> int:
	var normalized := normalize_code(code)
	if not rooms.has(normalized):
		return 0
	return ((rooms[normalized] as Dictionary)[&"members"] as Dictionary).size()


func room_codes() -> PackedStringArray:
	var codes := PackedStringArray(rooms.keys())
	codes.sort()
	return codes


class Bandwidth:
	extends RefCounted

	## Ventana deslizante de un segundo por jugador. Se cuenta lo enviado y lo
	## recibido; al pasarse, los paquetes se descartan en lugar de acumular
	## retraso. El cálculo usa milisegundos recibidos, así que es reproducible.

	var limit_bytes: int = RelayCore.DEFAULT_BANDWIDTH
	var window_start_ms: int = 0
	var window_bytes: int = 0
	var dropped_packets: int = 0

	func _init(p_limit: int = RelayCore.DEFAULT_BANDWIDTH) -> void:
		limit_bytes = RelayCore.clamp_bandwidth(p_limit)

	func allow(size: int, now_ms: int) -> bool:
		if size < 0:
			dropped_packets += 1
			return false
		if now_ms - window_start_ms >= 1000 or now_ms < window_start_ms:
			window_start_ms = now_ms
			window_bytes = 0
		if window_bytes + size > limit_bytes:
			dropped_packets += 1
			return false
		window_bytes += size
		return true

	func used_bytes() -> int:
		return window_bytes
