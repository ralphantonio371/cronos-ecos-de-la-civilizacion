class_name MatchConfig
extends RefCounted

## Configuración de una partida multijugador. Es lo primero que comparte el
## anfitrión: semilla, tamaño del mapa y jugadores con su civilización. Todos los
## clientes construyen el mundo a partir de estos mismos datos y en el mismo
## orden, así que el estado inicial es idéntico sin enviar el mapa entero.

const MAX_PLAYERS: int = 16
const MIN_MAP_SIZE: int = 24
const MAX_MAP_SIZE: int = 256
const MAX_NAME_BYTES: int = 64
const MAX_CIV_BYTES: int = 32

var seed_value: int = 0
var map_width: int = 96
var map_height: int = 96
## Cada entrada: {id, name, civ, ai, ai_difficulty}
var players: Array = []


func add_player(
	player_id: int,
	display_name: String,
	civ_id: StringName,
	is_ai: bool = false,
	ai_difficulty: StringName = &"normal"
) -> bool:
	if player_id <= 0 or player_id > MAX_PLAYERS:
		return false
	for entry: Dictionary in players:
		if int(entry[&"id"]) == player_id:
			return false
	players.append({
		&"id": player_id,
		&"name": display_name,
		&"civ": civ_id,
		&"ai": is_ai,
		&"ai_difficulty": ai_difficulty if is_ai else &"",
	})
	return true


func is_ai(player_id: int) -> bool:
	for entry: Dictionary in players:
		if int(entry[&"id"]) == player_id:
			return bool(entry.get(&"ai", false))
	return false


func ai_difficulty_of(player_id: int) -> StringName:
	for entry: Dictionary in players:
		if int(entry[&"id"]) == player_id:
			return entry.get(&"ai_difficulty", &"") as StringName
	return &""


func ai_player_ids() -> Array:
	var ids: Array = []
	for entry: Dictionary in players:
		if bool(entry.get(&"ai", false)):
			ids.append(int(entry[&"id"]))
	ids.sort()
	return ids


func player_ids() -> Array:
	var ids: Array = []
	for entry: Dictionary in players:
		ids.append(int(entry[&"id"]))
	ids.sort()
	return ids


func civilization_of(player_id: int) -> StringName:
	for entry: Dictionary in players:
		if int(entry[&"id"]) == player_id:
			return entry[&"civ"] as StringName
	return &""


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if map_width < MIN_MAP_SIZE or map_width > MAX_MAP_SIZE:
		errors.append("Ancho de mapa fuera de rango")
	if map_height < MIN_MAP_SIZE or map_height > MAX_MAP_SIZE:
		errors.append("Alto de mapa fuera de rango")
	if players.size() < 1 or players.size() > MAX_PLAYERS:
		errors.append("Cantidad de jugadores fuera de rango")
	var seen := {}
	for entry: Dictionary in players:
		var player_id := int(entry.get(&"id", 0))
		if player_id <= 0 or player_id > MAX_PLAYERS:
			errors.append("Identificador de jugador inválido")
		elif seen.has(player_id):
			errors.append("Identificador de jugador repetido")
		seen[player_id] = true
		var civ_id := entry.get(&"civ", &"") as StringName
		if GameData.civilization(civ_id) == null:
			errors.append("Civilización inexistente para el jugador %d" % player_id)
		if String(entry.get(&"name", "")).to_utf8_buffer().size() > MAX_NAME_BYTES:
			errors.append("Nombre de jugador demasiado largo")
		if bool(entry.get(&"ai", false)):
			var difficulty := entry.get(&"ai_difficulty", &"") as StringName
			if not AIPlayer.DIFFICULTY_CONFIG.has(difficulty):
				errors.append("Dificultad de IA inválida para el jugador %d" % player_id)
	return errors


func encode() -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	buffer.put_8(NetPacket.VERSION)
	buffer.put_8(NetPacket.Kind.MATCH)
	buffer.put_32(seed_value)
	buffer.put_16(map_width)
	buffer.put_16(map_height)
	buffer.put_8(players.size())
	for entry: Dictionary in players:
		var display_name := String(entry.get(&"name", "")).to_utf8_buffer()
		var civ := String(entry.get(&"civ", "")).to_utf8_buffer()
		buffer.put_32(int(entry.get(&"id", 0)))
		buffer.put_32(display_name.size())
		buffer.put_data(display_name)
		buffer.put_32(civ.size())
		buffer.put_data(civ)
		buffer.put_8(1 if bool(entry.get(&"ai", false)) else 0)
		var difficulty_index := 0
		if bool(entry.get(&"ai", false)):
			difficulty_index = AIPlayer.DIFFICULTY_ORDER.find(entry.get(&"ai_difficulty", &"normal")) + 1
		buffer.put_8(difficulty_index)
	return buffer.data_array


static func decode(bytes: PackedByteArray) -> MatchConfig:
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = bytes
	if buffer.get_size() < 13:
		return null
	if buffer.get_8() != NetPacket.VERSION or buffer.get_8() != NetPacket.Kind.MATCH:
		return null
	var config := MatchConfig.new()
	config.seed_value = buffer.get_32()
	config.map_width = buffer.get_16()
	config.map_height = buffer.get_16()
	var count := buffer.get_8()
	if count < 1 or count > MAX_PLAYERS:
		return null
	for _index: int in range(count):
		if buffer.get_available_bytes() < 14:
			return null
		var player_id := buffer.get_32()
		var name_size := buffer.get_32()
		if name_size < 0 or name_size > MAX_NAME_BYTES or buffer.get_available_bytes() < name_size:
			return null
		var display_name := ""
		if name_size > 0:
			var raw_name: PackedByteArray = buffer.get_data(name_size)[1]
			display_name = raw_name.get_string_from_utf8()
		if buffer.get_available_bytes() < 4:
			return null
		var civ_size := buffer.get_32()
		if civ_size < 1 or civ_size > MAX_CIV_BYTES or buffer.get_available_bytes() < civ_size:
			return null
		var raw_civ: PackedByteArray = buffer.get_data(civ_size)[1]
		var civ_id := StringName(raw_civ.get_string_from_utf8())
		if buffer.get_available_bytes() < 2:
			return null
		var is_ai := buffer.get_8() == 1
		var difficulty_index := buffer.get_8()
		var difficulty: StringName = &""
		if is_ai:
			if difficulty_index < 1 or difficulty_index > AIPlayer.DIFFICULTY_ORDER.size():
				return null
			difficulty = AIPlayer.DIFFICULTY_ORDER[difficulty_index - 1]
		if not config.add_player(player_id, display_name, civ_id, is_ai, difficulty):
			return null
	return config
