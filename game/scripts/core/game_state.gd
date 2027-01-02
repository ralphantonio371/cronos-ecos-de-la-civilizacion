class_name GameState
extends RefCounted

## Estado completo de la simulación. Determinista: mismo estado, mismo hash.
## No contiene referencias a nodos, escenas ni presentación.

const HASH_INTERVAL_TICKS: int = 20

var tick: int = 0
var seed: int = 0
var players: Dictionary = {}
## Visibilidad por jugador (Fase 4). Cada entrada es un PackedByteArray de una
## posición por celda del mapa: 1 si la celda se ve, 0 si no.
var visibility: Dictionary = {}
var explored: Dictionary = {}
var entities: Dictionary = {}
## Unidades dentro de un transporte (docs/31 §8). No están en el mapa: no se mueven,
## no combaten y no son objetivo. Cada una guarda en embarked_in el id de su transporte.
var embarked: Dictionary = {}
var map: MapDef = null
var pathfinder: Pathfinder = null
var next_entity_id: int = 1
var last_hash: int = 0
## Caché de modificadores por jugador: [versión de tecnologías, ModifierSet].
## Es derivada del estado, nunca se hashea y se invalida al aprender tecnología.
var _modifier_cache: Dictionary = {}


func reset(p_seed: int) -> void:
	tick = 0
	seed = p_seed
	players.clear()
	entities.clear()
	embarked.clear()
	visibility.clear()
	explored.clear()
	map = null
	pathfinder = null
	next_entity_id = 1
	last_hash = 0
	_modifier_cache.clear()


func set_map(p_map: MapDef) -> void:
	map = p_map
	pathfinder = Pathfinder.new(p_map)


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
	## Copia defensiva: `FixedVec2` es RefCounted, así que guardar la referencia
	## que llega haría que la entidad nueva y quien la creó compartieran posición
	## o velocidad. Medido en el banco de balance: la producción entregaba la
	## posición del centro urbano tal cual y cada unidad entrenada arrastraba el
	## edificio por el mapa al caminar.
	entity.position = FixedVec2.from_raw(position.x.raw, position.y.raw)
	entity.velocity = FixedVec2.from_raw(velocity.x.raw, velocity.y.raw)
	entity.hp = hp
	entity.max_hp = hp
	entities[entity.id] = entity
	return entity


func get_entity(entity_id: int) -> SimEntity:
	if not entities.has(entity_id):
		return null
	return entities[entity_id]


func kill_entity(entity_id: int, killer_id: int = 0) -> void:
	## Muerte en combate: descuenta población, libera la huella de los edificios
	## y anota la baja al que dio el golpe final, para la veteranía.
	var entity: SimEntity = entities.get(entity_id, null)
	# Aquí no vale is_alive(): la muerte llega con la vida ya en cero o menos.
	if entity == null or not entity.alive:
		return
	entity.hp = 0
	entity.alive = false
	var killer: SimEntity = entities.get(killer_id, null)
	if killer != null and killer.id != entity_id:
		killer.kills += 1
	if entity.is_building and killer != null and killer.owner_id != entity.owner_id:
		_coastal_loot(entity, killer.owner_id)
	if not entity.is_building:
		var owner_player := get_player(entity.owner_id)
		var unit_def := GameData.unit(entity.type_id)
		if owner_player != null and unit_def != null:
			owner_player.population_used = maxi(
				0, owner_player.population_used - unit_def.population_cost
			)
	despawn_entity(entity_id)


## Distancia máxima, en celdas, desde un edificio al agua para contar como costero.
const COASTAL_LOOT_RANGE: int = 3


## Saqueo costero (docs/03): destruir un edificio enemigo junto al agua da oro al
## atacante, si su civilización lo tiene.
func _coastal_loot(building: SimEntity, killer_owner: int) -> void:
	var gold := modifiers_for(killer_owner).coastal_loot_gold()
	if gold <= 0 or map == null:
		return
	var cell := map.cell_at_raw(building.position.x.raw, building.position.y.raw)
	if cell < 0 or Domains.nearest_water_cell(map, cell, COASTAL_LOOT_RANGE) < 0:
		return
	var looter := get_player(killer_owner)
	if looter != null:
		looter.add_resource(&"gold", gold)
		looter.gold_from_loot += gold


func despawn_entity(entity_id: int) -> void:
	var entity: SimEntity = entities.get(entity_id, null)
	if entity != null and entity.is_building and map != null:
		var building_def := GameData.building(entity.type_id)
		if building_def != null:
			var cell := map.cell_at_raw(entity.position.x.raw, entity.position.y.raw)
			if cell >= 0:
				map.release_square(map.cell_x(cell), map.cell_y(cell), building_def.footprint)
		var owner_player := get_player(entity.owner_id)
		if owner_player != null and building_def != null:
			owner_player.population_capacity = maxi(
				0, owner_player.population_capacity - building_def.population_provided
			)
	entities.erase(entity_id)
	_destroy_cargo_of(entity_id)


## Sube una unidad a un transporte: sale del mapa y queda guardada en embarked.
func embark_entity(entity_id: int, transport_id: int) -> void:
	var entity: SimEntity = entities.get(entity_id, null)
	if entity == null:
		return
	entities.erase(entity_id)
	entity.embarked_in = transport_id
	embarked[entity_id] = entity


## Baja una unidad a una celda libre, en su centro. La celda la elige
## TransportRules.plan_unload, que ya comprobó que está libre y es tierra firme.
func disembark_entity(entity_id: int, cell: int) -> void:
	var entity: SimEntity = embarked.get(entity_id, null)
	if entity == null or map == null:
		return
	embarked.erase(entity_id)
	var center := map.world_center_raw(cell)
	entity.embarked_in = 0
	entity.position = FixedVec2.from_raw(center.x, center.y)
	entity.velocity = FixedVec2.new()
	entities[entity_id] = entity


## Ids de las unidades que van dentro de un transporte, en orden.
func cargo_of(transport_id: int) -> Array:
	var ids: Array = []
	for cargo_id: int in embarked.keys():
		var cargo: SimEntity = embarked[cargo_id]
		if cargo.embarked_in == transport_id:
			ids.append(cargo_id)
	ids.sort()
	return ids


func cargo_count(transport_id: int) -> int:
	return cargo_of(transport_id).size()


## Si el transporte muere, muere lo que lleva dentro: cada unidad sale de la
## población igual que en una baja normal.
func _destroy_cargo_of(transport_id: int) -> void:
	for cargo_id: int in cargo_of(transport_id):
		var cargo: SimEntity = embarked[cargo_id]
		embarked.erase(cargo_id)
		cargo.embarked_in = 0
		cargo.hp = 0
		cargo.alive = false
		var owner_player := get_player(cargo.owner_id)
		var unit_def := GameData.unit(cargo.type_id)
		if owner_player != null and unit_def != null:
			owner_player.population_used = maxi(
				0, owner_player.population_used - unit_def.population_cost
			)


## Una unidad que usa combustible solo opera mientras su dueño tenga combustible
## (FuelSystem). Las demás operan siempre.
func is_operative(entity: SimEntity) -> bool:
	if entity.fuel_upkeep <= 0:
		return true
	var player: PlayerState = players.get(entity.owner_id, null)
	return player == null or player.fuel_ok


func sorted_entity_ids() -> Array:
	var ids: Array = entities.keys()
	ids.sort()
	return ids


func ensure_visibility() -> void:
	## Crea las capas que falten sin tocar las que ya existan, para que el
	## sistema de visión pueda llamarse en cualquier momento.
	for player_id: int in sorted_player_ids():
		if not visibility.has(player_id):
			visibility[player_id] = PackedByteArray()
		if not explored.has(player_id):
			explored[player_id] = PackedByteArray()


func is_visible_to(player_id: int, cell: int) -> bool:
	var layer: PackedByteArray = visibility.get(player_id, PackedByteArray())
	if cell < 0 or cell >= layer.size():
		return false
	return layer[cell] == 1


func is_explored_by(player_id: int, cell: int) -> bool:
	var layer: PackedByteArray = explored.get(player_id, PackedByteArray())
	if cell < 0 or cell >= layer.size():
		return false
	return layer[cell] == 1


func modifiers_for(player_id: int) -> ModifierSet:
	var player: PlayerState = players.get(player_id, null)
	if player == null:
		return ModifierSet.new()
	var cached: Array = _modifier_cache.get(player_id, [])
	if not cached.is_empty() and int(cached[0]) == player.tech_version:
		return cached[1]
	var modifiers: ModifierSet = ModifierSet.build_for(player)
	_modifier_cache[player_id] = [player.tech_version, modifiers]
	return modifiers


func has_completed_building(player_id: int, building_id: StringName) -> bool:
	for entity_id: int in sorted_entity_ids():
		var entity: SimEntity = entities[entity_id]
		if entity.owner_id != player_id or not entity.is_building or not entity.is_alive():
			continue
		if entity.type_id == building_id:
			return true
	return false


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
	for cargo_id: int in embarked.keys():
		var cargo: SimEntity = embarked[cargo_id]
		if cargo.is_alive():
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
		buffer.put_utf8_string(String(player.civilization))
		buffer.put_8(1 if player.legacy_active else 0)
		buffer.put_8(1 if player.alive else 0)
		buffer.put_32(player.population_used)
		buffer.put_32(player.population_capacity)
		buffer.put_32(player.advance_target)
		buffer.put_32(player.advance_remaining)
		var paid_keys: Array = player.advance_paid.keys()
		paid_keys.sort()
		for key: StringName in paid_keys:
			buffer.put_utf8_string(String(key))
			buffer.put_64(int(player.advance_paid[key]))
		buffer.put_32(player.techs.size())
		for tech_id: StringName in player.techs:
			buffer.put_utf8_string(String(tech_id))
		buffer.put_utf8_string(String(player.researching_id))
		buffer.put_32(player.research_remaining)
		buffer.put_32(player.production.size())
		for entry: Array in player.production:
			buffer.put_32(int(entry[0]))
			buffer.put_utf8_string(String(entry[1]))
			buffer.put_32(int(entry[2]))
			buffer.put_32(int(entry[3]))
		var resource_keys: Array = player.resources.keys()
		resource_keys.sort()
		for key: StringName in resource_keys:
			buffer.put_utf8_string(String(key))
			buffer.put_64(int(player.resources[key]))
		buffer.put_8(1 if player.fuel_ok else 0)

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
		buffer.put_32(entity.radius_raw)
		buffer.put_32(entity.speed_raw)
		buffer.put_8(1 if entity.immovable else 0)
		# La ruta completa se deduce de los comandos; se hashea su tamaño, el
		# puntero y la celda final, que es lo que delata una desincronización.
		buffer.put_32(entity.path.size())
		buffer.put_32(entity.path_index)
		buffer.put_32(entity.route_retry_tick)
		buffer.put_32(entity.current_target_cell())
		buffer.put_8(1 if entity.is_building else 0)
		buffer.put_utf8_string(String(entity.resource_kind))
		buffer.put_32(entity.resource_amount)
		buffer.put_utf8_string(String(entity.carry_kind))
		buffer.put_32(entity.carry_amount)
		buffer.put_32(entity.carry_capacity)
		buffer.put_32(entity.gather_target_id)
		buffer.put_32(entity.gather_progress)
		buffer.put_32(entity.gather_ticks_per_unit)
		buffer.put_32(entity.task)
		buffer.put_32(entity.attack_target_id)
		buffer.put_32(entity.attack_cooldown_remaining)
		buffer.put_32(entity.kills)
		buffer.put_8(1 if entity.burn_naval_only else 0)
		buffer.put_32(entity.burn_per_period)
		buffer.put_32(entity.burn_received)
		buffer.put_32(entity.burn_ticks_left)
		buffer.put_32(entity.burn_source)

	var cargo_ids: Array = embarked.keys()
	cargo_ids.sort()
	buffer.put_32(cargo_ids.size())
	for cargo_id: int in cargo_ids:
		var cargo: SimEntity = embarked[cargo_id]
		buffer.put_32(cargo.id)
		buffer.put_32(cargo.owner_id)
		buffer.put_utf8_string(String(cargo.type_id))
		buffer.put_32(cargo.embarked_in)
		buffer.put_32(cargo.hp)
		buffer.put_32(cargo.kills)

	for player_id: int in sorted_player_ids():
		var visible: PackedByteArray = visibility.get(player_id, PackedByteArray())
		buffer.put_32(Crc32.of(visible))
		var seen: PackedByteArray = explored.get(player_id, PackedByteArray())
		buffer.put_32(Crc32.of(seen))

	if map != null:
		buffer.put_32(map.checksum)

	return crc32(buffer.data_array)


static func crc32(data: PackedByteArray) -> int:
	## Se conserva por compatibilidad; la implementación vive en Crc32.
	return Crc32.of(data)


func maybe_update_hash() -> void:
	if tick % HASH_INTERVAL_TICKS == 0:
		last_hash = compute_hash()
