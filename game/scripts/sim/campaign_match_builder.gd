class_name CampaignMatchBuilder
extends RefCounted

## Construye una partida de campaña a partir de una misión válida. Comparte el
## generador de mapas y el `Spawner` del modo normal, pero respeta los jugadores,
## recursos y posiciones de la misión. No usa presentación, reloj del sistema ni
## azar global, así que la misma misión produce siempre el mismo estado inicial.

const START_SLOTS: int = 4


static func build(mission: CampaignMissionDef) -> Dictionary:
	if mission == null or mission.players.is_empty():
		return {}
	var human_id := mission.human_player_id()
	if human_id == 0:
		return {}
	var map := MapGenerator.generate(mission.map_width, mission.map_height, mission.map_seed)
	var state := GameState.new()
	state.reset(mission.map_seed)
	state.set_map(map)
	var starts := MapGenerator.start_cells(map)
	if starts.size() < START_SLOTS:
		return {}
	for player_def: Dictionary in mission.players:
		var player_id := int(player_def.get(&"id", 0))
		if player_id <= 0:
			return {}
		var slot := int(player_def.get(&"start_slot", -1))
		if slot < 0 or slot >= starts.size():
			return {}
		var player := state.add_player(player_id, "Jugador %d" % player_id)
		player.civilization = player_def.get(&"civ", &"")
		player.era = int(player_def.get(&"era", 1))
		var resources: Dictionary = player_def.get(&"resources", {})
		for key: StringName in resources.keys():
			player.set_resource(key, int(resources[key]))
		if not _spawn_player(state, map, player_id, starts[slot], player_def):
			return {}
	return {
		&"state": state,
		&"map": map,
		&"human_player": human_id,
	}


static func _spawn_player(
	state: GameState,
	map: MapDef,
	player_id: int,
	origin_cell: int,
	player_def: Dictionary
) -> bool:
	var origin_x := map.cell_x(origin_cell)
	var origin_y := map.cell_y(origin_cell)
	for item: Dictionary in player_def.get(&"buildings", []):
		var offset: Vector2i = item.get(&"offset", Vector2i.ZERO)
		var cell := map.index(origin_x + offset.x, origin_y + offset.y)
		if cell < 0:
			return false
		var center := map.world_center_raw(cell)
		var entity := Spawner.spawn_building(
			state,
			player_id,
			item.get(&"id", &""),
			FixedVec2.from_raw(center.x, center.y)
		)
		if entity == null:
			return false
	for item: Dictionary in player_def.get(&"units", []):
		var offset: Vector2i = item.get(&"offset", Vector2i.ZERO)
		var cell := map.index(origin_x + offset.x, origin_y + offset.y)
		if cell < 0:
			return false
		cell = _nearest_walkable(map, cell)
		if cell < 0:
			return false
		var center := map.world_center_raw(cell)
		var entity := Spawner.spawn_unit(
			state,
			player_id,
			item.get(&"id", &""),
			FixedVec2.from_raw(center.x, center.y)
		)
		if entity == null:
			return false
	for item: Dictionary in player_def.get(&"resource_nodes", []):
		var offset: Vector2i = item.get(&"offset", Vector2i.ZERO)
		var cell := map.index(origin_x + offset.x, origin_y + offset.y)
		if cell < 0:
			return false
		var center := map.world_center_raw(cell)
		Spawner.spawn_resource_node(
			state,
			item.get(&"kind", &""),
			FixedVec2.from_raw(center.x, center.y),
			int(item.get(&"amount", 0))
		)
	return true


static func _nearest_walkable(map: MapDef, origin_cell: int) -> int:
	if map.is_walkable_index(origin_cell):
		return origin_cell
	var origin_x := map.cell_x(origin_cell)
	var origin_y := map.cell_y(origin_cell)
	for radius: int in range(1, 8):
		for offset_y: int in range(-radius, radius + 1):
			for offset_x: int in range(-radius, radius + 1):
				if maxi(absi(offset_x), absi(offset_y)) != radius:
					continue
				var x := origin_x + offset_x
				var y := origin_y + offset_y
				if map.is_walkable_xy(x, y):
					return map.index(x, y)
	return -1
