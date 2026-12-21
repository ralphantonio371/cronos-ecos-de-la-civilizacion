class_name GameState
extends RefCounted

## Estado completo de la simulación. Determinista: mismo estado, mismo hash.
## No contiene referencias a nodos, escenas ni presentación.

const HASH_INTERVAL_TICKS: int = 20

var tick: int = 0
var seed: int = 0
var players: Dictionary = {}
var entities: Dictionary = {}
var next_entity_id: int = 1
var last_hash: int = 0


func reset(p_seed: int) -> void:
	tick = 0
	seed = p_seed
	players.clear()
	entities.clear()
	next_entity_id = 1
	last_hash = 0


func add_player(player_id: int, display_name: String = "") -> PlayerState:
	var player := PlayerState.new(player_id, display_name)
	players[player_id] = player
	return player


func get_player(player_id: int) -> PlayerState:
	if not players.has(player_id):
		return null
	return players[player_id]


func spawn_entity(
	owner_id: int,
	type_id: StringName,
	position: FixedVec2,
	velocity: FixedVec2,
	hp: int = 100
) -> SimEntity:
	var entity := SimEntity.new()
	entity.id = next_entity_id
	next_entity_id += 1
	entity.owner_id = owner_id
	entity.type_id = type_id
	entity.position = position
	entity.velocity = velocity
	entity.hp = hp
	entity.max_hp = hp
	entities[entity.id] = entity
	return entity


func get_entity(entity_id: int) -> SimEntity:
	if not entities.has(entity_id):
		return null
	return entities[entity_id]


func despawn_entity(entity_id: int) -> void:
	entities.erase(entity_id)


func sorted_entity_ids() -> Array:
	var ids: Array = entities.keys()
	ids.sort()
	return ids


func sorted_player_ids() -> Array:
	var ids: Array = players.keys()
	ids.sort()
	return ids


func alive_entity_count() -> int:
	var count := 0
	for entity_id: int in entities.keys():
		var entity: SimEntity = entities[entity_id]
		if entity.is_alive():
			count += 1
	return count


func compute_hash() -> int:
	## Hash canónico: ordena claves y serializa en binario. CRC32.
	var buffer := StreamPeerBuffer.new()
	buffer.put_32(tick)
	buffer.put_64(seed)

	var player_ids := sorted_player_ids()
	buffer.put_32(player_ids.size())
	for player_id: int in player_ids:
		var player: PlayerState = players[player_id]
		buffer.put_32(player.id)
		buffer.put_32(player.era)
		buffer.put_8(1 if player.alive else 0)
		var resource_keys: Array = player.resources.keys()
		resource_keys.sort()
		for key: StringName in resource_keys:
			buffer.put_utf8_string(String(key))
			buffer.put_64(int(player.resources[key]))

	var entity_ids := sorted_entity_ids()
	buffer.put_32(entity_ids.size())
	for entity_id: int in entity_ids:
		var entity: SimEntity = entities[entity_id]
		buffer.put_32(entity.id)
		buffer.put_32(entity.owner_id)
		buffer.put_utf8_string(String(entity.type_id))
		buffer.put_64(entity.position.x.raw)
		buffer.put_64(entity.position.y.raw)
		buffer.put_64(entity.velocity.x.raw)
		buffer.put_64(entity.velocity.y.raw)
		buffer.put_32(entity.hp)
		buffer.put_32(entity.max_hp)
		buffer.put_8(1 if entity.alive else 0)

	return crc32(buffer.data_array)


static func crc32(data: PackedByteArray) -> int:
	## CRC32 estándar (polinomio 0xEDB88320), implementado aquí porque
	## HashingContext solo ofrece MD5, SHA1 y SHA256. Es determinista y portable.
	var crc: int = 0xFFFFFFFF
	for byte: int in data:
		crc ^= byte
		for _bit: int in range(8):
			if crc & 1:
				crc = (crc >> 1) ^ 0xEDB88320
			else:
				crc >>= 1
	return crc ^ 0xFFFFFFFF


func maybe_update_hash() -> void:
	if tick % HASH_INTERVAL_TICKS == 0:
		last_hash = compute_hash()
