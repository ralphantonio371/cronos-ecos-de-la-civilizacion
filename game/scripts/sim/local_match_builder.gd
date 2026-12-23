class_name LocalMatchBuilder
extends RefCounted

## Construye el mundo de una partida local rápida con exactamente las mismas
## reglas que usaba la pantalla principal: mapa de 96 celdas, dos jugadores y
## recursos limitados alrededor de cada base. Es determinista y no depende de
## presentación, reloj real ni azar global, así que también sirve para
## reconstruir una repetición local.

const CONFIG_VERSION: int = 1
const MAP_SIZE: int = 96
const MAP_SEED: int = 20261221
const HUMAN_PLAYER: int = 1
const RIVAL_PLAYER: int = 2
const VILLAGERS_PER_PLAYER: int = 6
const STARTING_FOOD: int = 300
const STARTING_WOOD: int = 300
const STARTING_STONE: int = 100
const STARTING_GOLD: int = 50
const MAX_MAP_SIZE: int = 256
const MAX_CIV_BYTES: int = 32
const MAX_TECH_VERSION: int = 65535
## La partida rápida no coloca comida: conserva el reparto original para no
## alterar el comportamiento existente de este modo.
const RESOURCE_PLAN := [
	{&"kind": &"wood", &"amount": 400},
	{&"kind": &"wood", &"amount": 400},
	{&"kind": &"wood", &"amount": 400},
	{&"kind": &"wood", &"amount": 400},
	{&"kind": &"stone", &"amount": 300},
	{&"kind": &"stone", &"amount": 300},
	{&"kind": &"gold", &"amount": 200},
]


static func default_config() -> Dictionary:
	return {
		&"seed_value": MAP_SEED,
		&"map_width": MAP_SIZE,
		&"map_height": MAP_SIZE,
		&"human_player": HUMAN_PLAYER,
		&"rival_player": RIVAL_PLAYER,
		&"human_civ": &"",
		&"rival_civ": &"",
		&"human_tech_version": 0,
	}


static func encode_config(config: Dictionary) -> PackedByteArray:
	if not validate_config(config).is_empty():
		return PackedByteArray()
	var buffer := StreamPeerBuffer.new()
	buffer.put_8(CONFIG_VERSION)
	buffer.put_64(int(config[&"seed_value"]))
	buffer.put_16(int(config[&"map_width"]))
	buffer.put_16(int(config[&"map_height"]))
	buffer.put_8(int(config[&"human_player"]))
	buffer.put_8(int(config[&"rival_player"]))
	buffer.put_16(int(config[&"human_tech_version"]))
	var human_civ := String(config[&"human_civ"]).to_utf8_buffer()
	var rival_civ := String(config[&"rival_civ"]).to_utf8_buffer()
	buffer.put_8(human_civ.size())
	buffer.put_data(human_civ)
	buffer.put_8(rival_civ.size())
	buffer.put_data(rival_civ)
	return buffer.data_array


static func decode_config(bytes: PackedByteArray) -> Dictionary:
	const FIXED_BYTES: int = 1 + 8 + 2 + 2 + 1 + 1 + 2 + 1 + 1
	if bytes.size() < FIXED_BYTES:
		return {}
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = bytes
	if buffer.get_8() != CONFIG_VERSION:
		return {}
	var config := {
		&"seed_value": buffer.get_64(),
		&"map_width": buffer.get_16(),
		&"map_height": buffer.get_16(),
		&"human_player": buffer.get_8(),
		&"rival_player": buffer.get_8(),
		&"human_tech_version": buffer.get_16(),
	}
	var human_size := buffer.get_8()
	if human_size > MAX_CIV_BYTES or buffer.get_available_bytes() < human_size:
		return {}
	var human_civ := &""
	if human_size > 0:
		var raw_human: PackedByteArray = buffer.get_data(human_size)[1]
		human_civ = StringName(raw_human.get_string_from_utf8())
	if buffer.get_available_bytes() < 1:
		return {}
	var rival_size := buffer.get_8()
	if rival_size > MAX_CIV_BYTES or buffer.get_available_bytes() < rival_size:
		return {}
	var rival_civ := &""
	if rival_size > 0:
		var raw_rival: PackedByteArray = buffer.get_data(rival_size)[1]
		rival_civ = StringName(raw_rival.get_string_from_utf8())
	if buffer.get_available_bytes() != 0:
		return {}
	config[&"human_civ"] = human_civ
	config[&"rival_civ"] = rival_civ
	if not validate_config(config).is_empty():
		return {}
	return config


static func validate_config(config: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	if config.is_empty():
		errors.append("Configuración vacía")
		return errors
	var seed_value := int(config.get(&"seed_value", -1))
	if seed_value < 0:
		errors.append("Semilla inválida")
	var map_width := int(config.get(&"map_width", 0))
	var map_height := int(config.get(&"map_height", 0))
	if map_width < 8 or map_width > MAX_MAP_SIZE:
		errors.append("Ancho de mapa fuera de rango")
	if map_height < 8 or map_height > MAX_MAP_SIZE:
		errors.append("Alto de mapa fuera de rango")
	var human_player := int(config.get(&"human_player", 0))
	var rival_player := int(config.get(&"rival_player", 0))
	if human_player <= 0 or human_player > 16:
		errors.append("Jugador humano inválido")
	if rival_player <= 0 or rival_player > 16:
		errors.append("Jugador rival inválido")
	if human_player == rival_player:
		errors.append("Los jugadores deben ser distintos")
	var tech_version := int(config.get(&"human_tech_version", -1))
	if tech_version < 0 or tech_version > MAX_TECH_VERSION:
		errors.append("Versión tecnológica inválida")
	for key: StringName in [&"human_civ", &"rival_civ"]:
		var civ_id := config.get(key, &"") as StringName
		if String(civ_id).to_utf8_buffer().size() > MAX_CIV_BYTES:
			errors.append("Civilización demasiado larga")
		elif civ_id != &"" and GameData.civilization(civ_id) == null:
			errors.append("Civilización inexistente")
	return errors


static func build(config: Dictionary) -> Dictionary:
	if not validate_config(config).is_empty():
		return {}
	var state := GameState.new()
	state.reset(int(config[&"seed_value"]))
	var map := MapGenerator.generate(
		int(config[&"map_width"]), int(config[&"map_height"]), int(config[&"seed_value"])
	)
	state.set_map(map)
	var human_player := int(config[&"human_player"])
	var rival_player := int(config[&"rival_player"])
	var human := state.add_player(human_player, "Jugador")
	human.civilization = config[&"human_civ"] as StringName
	human.tech_version = int(config[&"human_tech_version"])
	var rival := state.add_player(rival_player, "Rival")
	rival.civilization = config[&"rival_civ"] as StringName
	var starts := MapGenerator.start_cells(map)
	_spawn_company(state, map, human_player, starts[0])
	_spawn_company(state, map, rival_player, starts[starts.size() - 1])
	return {&"state": state, &"map": map}


static func _spawn_company(state: GameState, map: MapDef, owner_id: int, origin_cell: int) -> void:
	var player := state.get_player(owner_id)
	if player != null:
		player.set_resource(&"food", STARTING_FOOD)
		player.set_resource(&"wood", STARTING_WOOD)
		player.set_resource(&"stone", STARTING_STONE)
		player.set_resource(&"gold", STARTING_GOLD)
	var center := map.world_center_raw(origin_cell)
	Spawner.spawn_building(state, owner_id, &"centro_urbano", FixedVec2.from_raw(center.x, center.y))
	var cells := nearby_walkable_cells(map, origin_cell, VILLAGERS_PER_PLAYER + 1)
	for index: int in range(1, cells.size()):
		var spawn_center := map.world_center_raw(cells[index])
		Spawner.spawn_unit(state, owner_id, &"aldeano", FixedVec2.from_raw(spawn_center.x, spawn_center.y))
	_spawn_resource_cluster(state, map, origin_cell)


static func _spawn_resource_cluster(state: GameState, map: MapDef, origin_cell: int) -> void:
	var cells: Array = []
	var radius := 5
	while cells.size() < RESOURCE_PLAN.size() and radius <= 16:
		for offset_y: int in range(-radius, radius + 1):
			for offset_x: int in range(-radius, radius + 1):
				if maxi(absi(offset_x), absi(offset_y)) != radius:
					continue
				var x := map.cell_x(origin_cell) + offset_x
				var y := map.cell_y(origin_cell) + offset_y
				if not map.is_walkable_xy(x, y):
					continue
				cells.append(map.index(x, y))
				if cells.size() >= RESOURCE_PLAN.size():
					break
		radius += 1
	for index: int in range(mini(cells.size(), RESOURCE_PLAN.size())):
		var plan: Dictionary = RESOURCE_PLAN[index]
		var node_center := map.world_center_raw(cells[index])
		Spawner.spawn_resource_node(
			state, plan[&"kind"], FixedVec2.from_raw(node_center.x, node_center.y), plan[&"amount"]
		)


static func nearby_walkable_cells(map: MapDef, center_cell: int, count: int) -> Array:
	var cells: Array = []
	if map.is_walkable_index(center_cell):
		cells.append(center_cell)
	var center_x := map.cell_x(center_cell)
	var center_y := map.cell_y(center_cell)
	var radius := 1
	while cells.size() < count and radius <= 14:
		for offset_y: int in range(-radius, radius + 1):
			for offset_x: int in range(-radius, radius + 1):
				if maxi(absi(offset_x), absi(offset_y)) != radius:
					continue
				var x := center_x + offset_x
				var y := center_y + offset_y
				if not map.is_walkable_xy(x, y):
					continue
				cells.append(map.index(x, y))
				if cells.size() >= count:
					return cells
		radius += 1
	return cells
