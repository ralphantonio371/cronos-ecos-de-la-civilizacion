class_name NetPacket
extends RefCounted

## Formato binario de los paquetes de red. Todo va con tamaño explícito y
## comprobación de límites: un paquete truncado o malformado se descarta en vez
## de dejar el estado a medias. La versión va en el primer byte para poder
## rechazar clientes incompatibles sin adivinar.

const MAGIC: String = "CRONOS"
const VERSION: int = 1

enum Kind {
	HELLO = 1,
	WELCOME = 2,
	LOBBY = 3,
	START = 4,
	COMMANDS = 5,
	HASH = 6,
	CHAT = 7,
	PING = 8,
	PONG = 9,
	BYE = 10,
	MATCH = 11,
	READY = 12,
	RESYNC_BEGIN = 13,
	RESYNC_CHUNK = 14,
	RESYNC_END = 15,
	AI_SLOTS = 16,
	MARK = 17,
}

## Límites defensivos: un comando legítimo ocupa decenas de bytes.
const MAX_COMMANDS_PER_PACKET: int = 512
const MAX_COMMAND_BYTES: int = 1024
const MAX_BLOB_BYTES: int = 65536
const MAX_TEXT_BYTES: int = 512
const MAX_SLOTS: int = 16
## Marcas sobre el mapa (pings). El tipo es una etiqueta corta, no texto libre.
const MAX_MARK_TYPE: int = 3
const MAX_MARK_CELL: int = 100000


static func encode_command_batch(player_id: int, tick: int, commands: Array) -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	buffer.put_8(VERSION)
	buffer.put_8(Kind.COMMANDS)
	buffer.put_32(player_id)
	buffer.put_32(tick)
	buffer.put_32(commands.size())
	for command: GameCommand in commands:
		var bytes := CommandCodec.encode(command)
		buffer.put_32(bytes.size())
		buffer.put_data(bytes)
	return buffer.data_array


static func decode_command_batch(bytes: PackedByteArray) -> Dictionary:
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = bytes
	if not _header_ok(buffer, Kind.COMMANDS):
		return {}
	var player_id := buffer.get_32()
	var tick := buffer.get_32()
	var count := buffer.get_32()
	if count < 0 or count > MAX_COMMANDS_PER_PACKET or buffer.get_available_bytes() < 0:
		return {}
	var commands: Array = []
	for _index: int in range(count):
		if buffer.get_available_bytes() < 4:
			return {}
		var size := buffer.get_32()
		if size <= 0 or size > MAX_COMMAND_BYTES or buffer.get_available_bytes() < size:
			return {}
		var raw_command: PackedByteArray = buffer.get_data(size)[1]
		var command := CommandCodec.decode(raw_command)
		if command == null:
			return {}
		if command.player_id != player_id:
			# Un cliente no puede firmar comandos a nombre de otro jugador.
			return {}
		commands.append(command)
	return {
		&"player_id": player_id,
		&"tick": tick,
		&"commands": commands,
	}


static func encode_hash(player_id: int, tick: int, hash_value: int, tick_rate: int) -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	buffer.put_8(VERSION)
	buffer.put_8(Kind.HASH)
	buffer.put_32(player_id)
	buffer.put_32(tick)
	# El CRC32 ocupa todo el rango de 32 bits sin signo, así que se envía en 64
	# bits para que no se reinterpretado como negativo al decodificar.
	buffer.put_64(hash_value)
	buffer.put_16(tick_rate)
	return buffer.data_array


static func decode_hash(bytes: PackedByteArray) -> Dictionary:
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = bytes
	if not _header_ok(buffer, Kind.HASH):
		return {}
	if buffer.get_available_bytes() < 14:
		return {}
	var player_id := buffer.get_32()
	var tick := buffer.get_32()
	var hash_value := buffer.get_64()
	var tick_rate := buffer.get_16()
	if tick_rate <= 0:
		return {}
	return {
		&"player_id": player_id,
		&"tick": tick,
		&"hash": hash_value,
		&"tick_rate": tick_rate,
	}


static func encode_text(kind: int, text: String, player_id: int = 0) -> PackedByteArray:
	## Texto corto para saludos y nombres de civilización. Comparte los mismos
	## límites que el chat para que ningún paquete pueda crecer sin control.
	var buffer := StreamPeerBuffer.new()
	buffer.put_8(VERSION)
	buffer.put_8(kind)
	buffer.put_32(player_id)
	var raw := text.to_utf8_buffer()
	if raw.size() > MAX_TEXT_BYTES:
		raw = raw.slice(0, MAX_TEXT_BYTES)
	buffer.put_32(raw.size())
	buffer.put_data(raw)
	return buffer.data_array


static func decode_text(bytes: PackedByteArray, expected_kind: int) -> Dictionary:
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = bytes
	if not _header_ok(buffer, expected_kind):
		return {}
	if buffer.get_available_bytes() < 8:
		return {}
	var player_id := buffer.get_32()
	var size := buffer.get_32()
	if size < 0 or size > MAX_TEXT_BYTES or buffer.get_available_bytes() < size:
		return {}
	var text := ""
	if size > 0:
		var raw: PackedByteArray = buffer.get_data(size)[1]
		text = raw.get_string_from_utf8()
	return {&"player_id": player_id, &"text": text}


static func encode_blob(kind: int, data: PackedByteArray) -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	buffer.put_8(VERSION)
	buffer.put_8(kind)
	buffer.put_32(data.size())
	buffer.put_data(data)
	return buffer.data_array


static func decode_blob(bytes: PackedByteArray, expected_kind: int) -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = bytes
	if not _header_ok(buffer, expected_kind):
		return PackedByteArray()
	if buffer.get_available_bytes() < 4:
		return PackedByteArray()
	var size := buffer.get_32()
	if size < 0 or size > MAX_BLOB_BYTES or buffer.get_available_bytes() < size:
		return PackedByteArray()
	if size == 0:
		return PackedByteArray()
	var raw: PackedByteArray = buffer.get_data(size)[1]
	return raw


static func encode_chat(player_id: int, text: String) -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	buffer.put_8(VERSION)
	buffer.put_8(Kind.CHAT)
	buffer.put_32(player_id)
	var raw := text.to_utf8_buffer()
	if raw.size() > MAX_TEXT_BYTES:
		raw = raw.slice(0, MAX_TEXT_BYTES)
	buffer.put_32(raw.size())
	buffer.put_data(raw)
	return buffer.data_array


static func decode_chat(bytes: PackedByteArray) -> Dictionary:
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = bytes
	if not _header_ok(buffer, Kind.CHAT):
		return {}
	if buffer.get_available_bytes() < 8:
		return {}
	var player_id := buffer.get_32()
	var size := buffer.get_32()
	if size < 1 or size > MAX_TEXT_BYTES or buffer.get_available_bytes() < size:
		return {}
	var raw: PackedByteArray = buffer.get_data(size)[1]
	var text := raw.get_string_from_utf8()
	if text.is_empty():
		return {}
	return {&"player_id": player_id, &"text": text}


static func encode_mark(player_id: int, cell_x: int, cell_y: int, mark_type: int) -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	buffer.put_8(VERSION)
	buffer.put_8(Kind.MARK)
	buffer.put_32(player_id)
	buffer.put_32(clampi(cell_x, 0, MAX_MARK_CELL))
	buffer.put_32(clampi(cell_y, 0, MAX_MARK_CELL))
	buffer.put_8(clampi(mark_type, 0, MAX_MARK_TYPE))
	return buffer.data_array


static func decode_mark(bytes: PackedByteArray) -> Dictionary:
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = bytes
	if not _header_ok(buffer, Kind.MARK):
		return {}
	if buffer.get_available_bytes() < 13:
		return {}
	var player_id := buffer.get_32()
	var cell_x := buffer.get_32()
	var cell_y := buffer.get_32()
	var mark_type := buffer.get_8()
	if player_id < 1 or player_id > MAX_SLOTS:
		return {}
	if cell_x > MAX_MARK_CELL or cell_y > MAX_MARK_CELL:
		return {}
	if mark_type < 0 or mark_type > MAX_MARK_TYPE:
		# StreamPeerBuffer.get_8 devuelve el byte como entero con signo, así que
		# un valor alto llega negativo y hay que descartarlo también.
		return {}
	return {
		&"player_id": player_id,
		&"cell_x": cell_x,
		&"cell_y": cell_y,
		&"mark_type": mark_type,
	}


static func encode_lobby(players: Array) -> PackedByteArray:
	## Cada entrada es un diccionario con player_id, civ y ready.
	var buffer := StreamPeerBuffer.new()
	buffer.put_8(VERSION)
	buffer.put_8(Kind.LOBBY)
	buffer.put_32(players.size())
	for entry: Dictionary in players:
		var civ := String(entry.get(&"civ", "")).to_utf8_buffer()
		if civ.size() > MAX_TEXT_BYTES:
			civ = civ.slice(0, MAX_TEXT_BYTES)
		buffer.put_32(int(entry.get(&"player_id", 0)))
		buffer.put_8(1 if bool(entry.get(&"ready", false)) else 0)
		buffer.put_32(civ.size())
		buffer.put_data(civ)
	return buffer.data_array


static func decode_lobby(bytes: PackedByteArray) -> Array:
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = bytes
	if not _header_ok(buffer, Kind.LOBBY):
		return []
	if buffer.get_available_bytes() < 4:
		return []
	var count := buffer.get_32()
	if count < 1 or count > MAX_SLOTS:
		return []
	var players: Array = []
	for _index: int in range(count):
		if buffer.get_available_bytes() < 9:
			return []
		var player_id := buffer.get_32()
		var ready := buffer.get_8() != 0
		var size := buffer.get_32()
		if size < 0 or size > MAX_TEXT_BYTES or buffer.get_available_bytes() < size:
			return []
		var civ := ""
		if size > 0:
			civ = (buffer.get_data(size)[1] as PackedByteArray).get_string_from_utf8()
		players.append({&"player_id": player_id, &"civ": civ, &"ready": ready})
	return players


static func encode_ai_slots(slots: Array) -> PackedByteArray:
	## Cada entrada es un diccionario con difficulty y civ. El anfitrión difunde
	## los huecos de IA para que todos vean la misma sala antes de empezar.
	var buffer := StreamPeerBuffer.new()
	buffer.put_8(VERSION)
	buffer.put_8(Kind.AI_SLOTS)
	var count := mini(slots.size(), MAX_SLOTS)
	buffer.put_8(count)
	for index in range(count):
		var entry: Dictionary = slots[index]
		var civ := String(entry.get(&"civ", "")).to_utf8_buffer()
		var difficulty := String(entry.get(&"difficulty", "")).to_utf8_buffer()
		if civ.size() > MAX_TEXT_BYTES:
			civ = civ.slice(0, MAX_TEXT_BYTES)
		if difficulty.size() > MAX_TEXT_BYTES:
			difficulty = difficulty.slice(0, MAX_TEXT_BYTES)
		buffer.put_8(1 if not civ.is_empty() else 0)
		buffer.put_32(civ.size())
		buffer.put_data(civ)
		buffer.put_32(difficulty.size())
		buffer.put_data(difficulty)
	return buffer.data_array


static func decode_ai_slots(bytes: PackedByteArray) -> Array:
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = bytes
	if not _header_ok(buffer, Kind.AI_SLOTS):
		return []
	if buffer.get_available_bytes() < 2:
		return []
	var count := buffer.get_8()
	if count > MAX_SLOTS or buffer.get_available_bytes() < 0:
		return []
	var slots: Array = []
	for _index in range(count):
		if buffer.get_available_bytes() < 9:
			return []
		var has_civ := buffer.get_8() != 0
		var civ_size := buffer.get_32()
		if civ_size < 0 or civ_size > MAX_TEXT_BYTES or buffer.get_available_bytes() < civ_size:
			return []
		var civ := ""
		if civ_size > 0:
			civ = (buffer.get_data(civ_size)[1] as PackedByteArray).get_string_from_utf8()
		if buffer.get_available_bytes() < 4:
			return []
		var difficulty_size := buffer.get_32()
		if difficulty_size < 0 or difficulty_size > MAX_TEXT_BYTES or buffer.get_available_bytes() < difficulty_size:
			return []
		var difficulty := ""
		if difficulty_size > 0:
			difficulty = (buffer.get_data(difficulty_size)[1] as PackedByteArray).get_string_from_utf8()
		if not has_civ or civ.is_empty():
			return []
		slots.append({&"civ": civ, &"difficulty": difficulty})
	return slots


static func encode_simple(kind: int, player_id: int = 0, value: int = 0) -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	buffer.put_8(VERSION)
	buffer.put_8(kind)
	buffer.put_32(player_id)
	buffer.put_32(value)
	return buffer.data_array


static func decode_simple(bytes: PackedByteArray, expected_kind: int) -> Dictionary:
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = bytes
	if not _header_ok(buffer, expected_kind):
		return {}
	if buffer.get_available_bytes() < 8:
		return {}
	return {&"player_id": buffer.get_32(), &"value": buffer.get_32()}


static func peek_kind(bytes: PackedByteArray) -> int:
	if bytes.size() < 2 or bytes[0] != VERSION:
		return 0
	return bytes[1]


static func _header_ok(buffer: StreamPeerBuffer, expected_kind: int) -> bool:
	if buffer.get_size() < 2:
		return false
	var version := buffer.get_8()
	if version != VERSION:
		return false
	return buffer.get_8() == expected_kind
