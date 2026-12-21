class_name LobbyState
extends RefCounted

## Sala de espera. Solo describe quién está, qué civilización eligió y si está
## listo. No arranca nada: la partida empieza cuando el anfitrión lo decide y
## todos están listos, para que nadie entre a mitad de una simulación.

signal changed

const MIN_PLAYERS: int = 2
const MAX_PLAYERS: int = 8

var host_player_id: int = 0
var max_players: int = MAX_PLAYERS
var slots: Dictionary = {}


func reset(p_host_player_id: int, p_max_players: int = MAX_PLAYERS) -> void:
	host_player_id = p_host_player_id
	max_players = clampi(p_max_players, MIN_PLAYERS, MAX_PLAYERS)
	slots.clear()
	changed.emit()


func join(player_id: int, civ_id: StringName = &"") -> bool:
	if player_id <= 0 or slots.size() >= max_players or slots.has(player_id):
		return false
	if civ_id != &"" and GameData.civilization(civ_id) == null:
		return false
	slots[player_id] = {&"civ": civ_id, &"ready": false}
	changed.emit()
	return true


func leave(player_id: int) -> bool:
	if not slots.erase(player_id):
		return false
	if player_id == host_player_id:
		# El anfitrión se va: la sala se cierra en vez de quedar sin árbitro.
		slots.clear()
	changed.emit()
	return true


func set_civilization(player_id: int, civ_id: StringName) -> bool:
	if not slots.has(player_id) or GameData.civilization(civ_id) == null:
		return false
	(slots[player_id] as Dictionary)[&"civ"] = civ_id
	changed.emit()
	return true


func set_ready(player_id: int, ready: bool) -> bool:
	if not slots.has(player_id):
		return false
	(slots[player_id] as Dictionary)[&"ready"] = ready
	changed.emit()
	return true


func civilization_of(player_id: int) -> StringName:
	if not slots.has(player_id):
		return &""
	return (slots[player_id] as Dictionary).get(&"civ", &"") as StringName


func is_ready(player_id: int) -> bool:
	if not slots.has(player_id):
		return false
	return bool((slots[player_id] as Dictionary).get(&"ready", false))


func player_ids() -> Array:
	var ids: Array = slots.keys()
	ids.sort()
	return ids


func can_start() -> bool:
	if slots.size() < MIN_PLAYERS:
		return false
	for player_id: int in slots.keys():
		var slot: Dictionary = slots[player_id]
		if slot.get(&"civ", &"") == &"" or not bool(slot.get(&"ready", false)):
			return false
	return true


func start_block_reason() -> String:
	if slots.size() < MIN_PLAYERS:
		return "Hacen falta al menos %d jugadores" % MIN_PLAYERS
	for player_id: int in player_ids():
		if civilization_of(player_id) == &"":
			return "El jugador %d no eligió civilización" % player_id
		if not is_ready(player_id):
			return "El jugador %d no está listo" % player_id
	return ""


func to_packet() -> PackedByteArray:
	var entries: Array = []
	for player_id: int in player_ids():
		entries.append({
			&"player_id": player_id,
			&"civ": String(civilization_of(player_id)),
			&"ready": is_ready(player_id),
		})
	return NetPacket.encode_lobby(entries)


func apply_packet(bytes: PackedByteArray) -> bool:
	## Sustituye la sala con la versión del anfitrión, que es la autoridad.
	var entries := NetPacket.decode_lobby(bytes)
	if entries.is_empty():
		return false
	slots.clear()
	for entry: Dictionary in entries:
		var player_id: int = int(entry[&"player_id"])
		if player_id <= 0 or slots.size() >= max_players:
			return false
		var civ_id := StringName(entry[&"civ"])
		if civ_id != &"" and GameData.civilization(civ_id) == null:
			return false
		slots[player_id] = {&"civ": civ_id, &"ready": bool(entry[&"ready"])}
	changed.emit()
	return true


func civilization_counts() -> Dictionary:
	## Cuántas veces está elegida cada civilización: permite mostrar espejos sin
	## prohibirlos, porque un espejo es una partida legítima.
	var counts := {}
	for player_id: int in slots.keys():
		var civ_id := civilization_of(player_id)
		if civ_id == &"":
			continue
		counts[civ_id] = int(counts.get(civ_id, 0)) + 1
	return counts
