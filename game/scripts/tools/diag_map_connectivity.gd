extends SceneTree

## Conectividad de los mapas generados (fase 13, bloque A).
##
## Para varias semillas construye una partida y comprueba si existe ruta entre los
## centros de los dos jugadores. Si no existe, ninguna partida puede resolverse:
## los ejércitos no pueden alcanzarse. No forma parte de la suite.
##
## Uso:
##   godot --headless --path . --script res://scripts/tools/diag_map_connectivity.gd -- \
##     --semillas=5 --mapa=48

var _seeds: int = 5
var _map_size: int = 48
var _base_seed: int = 700000


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		var arg := argument.trim_prefix("--")
		if arg.begins_with("semillas="):
			_seeds = maxi(int(arg.trim_prefix("semillas=")), 1)
		elif arg.begins_with("mapa="):
			_map_size = clampi(int(arg.trim_prefix("mapa=")), 32, 256)
		elif arg.begins_with("semilla="):
			_base_seed = int(arg.trim_prefix("semilla="))
	print("semilla\tmapa\tterreno\tmayor\tpartida\tceldas\tdistancia\thash_mapa\thash_partida")
	for index: int in range(_seeds):
		var seed_value := _base_seed + index * 7919
		var config := MatchConfig.new()
		config.seed_value = seed_value
		config.map_width = _map_size
		config.map_height = _map_size
		for player_index: int in range(2):
			config.add_player(player_index + 1, "J%d" % (player_index + 1), &"egipcios", false, &"normal")
		var built := MatchBuilder.build(config)
		var state: GameState = built[&"state"]
		var start := _first_building_cell(state, 1)
		var goal := _first_building_cell(state, 2)
		if start < 0 or goal < 0 or state.pathfinder == null:
			print("%d\terror\t0\t0" % seed_value)
			continue
		var raw_map := MapGenerator.generate(_map_size, _map_size, seed_value)
		var raw_start := _nearest_walkable(raw_map, start)
		var raw_goal := _nearest_walkable(raw_map, goal)
		var raw_connected := false
		if raw_start >= 0 and raw_goal >= 0:
			raw_connected = _raw_path_exists(raw_map, raw_start, raw_goal)
		var terrain_connected := false
		if start >= 0 and goal >= 0 and state.map != null:
			var terrain_start := _nearest_walkable(state.map, start)
			var terrain_goal := _nearest_walkable(state.map, goal)
			if terrain_start >= 0 and terrain_goal >= 0:
				terrain_connected = _raw_path_exists(state.map, terrain_start, terrain_goal)
		var main_mask := _largest_component_mask(state.map)
		var main_start := _nearest_in_component(state.map, start, main_mask)
		var main_goal := _nearest_in_component(state.map, goal, main_mask)
		var main_connected := false
		if main_start >= 0 and main_goal >= 0:
			main_connected = _raw_path_exists(state.map, main_start, main_goal)
		var path := state.pathfinder.find_path(
			main_start if main_start >= 0 else start, main_goal if main_goal >= 0 else goal
		)
		var ax := state.map.cell_x(start)
		var ay := state.map.cell_y(start)
		var bx := state.map.cell_x(goal)
		var by := state.map.cell_y(goal)
		var distance := absi(ax - bx) + absi(ay - by)
		print("%d\t%s\t%s\t%s\t%s\t%d\t%d\t%d\t%d" % [
			seed_value,
			"si" if raw_connected else "no",
			"si" if terrain_connected else "no",
			"si" if main_connected else "no",
			"si" if path.size() > 0 else "no",
			path.size(),
			raw_map.checksum,
			state.map.checksum,
			distance,
		])
	quit(0)


## Celda transitable más cercana al primer edificio del jugador. El centro del
## edificio no es transitable, así que buscar ruta hasta él siempre fallaría.
## Celda transitable más cercana a una celda dada dentro de un mapa crudo.
func _nearest_walkable(map: MapDef, cell: int) -> int:
	if cell < 0:
		return -1
	if map.is_walkable_index(cell):
		return cell
	var cx := map.cell_x(cell)
	var cy := map.cell_y(cell)
	for radius: int in range(1, 17):
		for offset_y: int in range(-radius, radius + 1):
			for offset_x: int in range(-radius, radius + 1):
				if maxi(absi(offset_x), absi(offset_y)) != radius:
					continue
				if map.is_walkable_xy(cx + offset_x, cy + offset_y):
					return map.index(cx + offset_x, cy + offset_y)
	return -1


## Conectividad sobre el mapa crudo, con el mismo criterio ortogonal del generador.
func _largest_component_mask(map: MapDef) -> PackedByteArray:
	var mask := PackedByteArray()
	mask.resize(map.cell_count())
	mask.fill(0)
	var visited := PackedByteArray()
	visited.resize(map.cell_count())
	visited.fill(0)
	var best := PackedInt32Array()
	for y: int in range(map.height):
		for x: int in range(map.width):
			var start := map.index(x, y)
			if visited[start] == 1 or not map.is_walkable_xy(x, y):
				continue
			var component := PackedInt32Array([start])
			visited[start] = 1
			var cursor := 0
			while cursor < component.size():
				var current := component[cursor]
				cursor += 1
				var cx := map.cell_x(current)
				var cy := map.cell_y(current)
				for direction: int in range(4):
					var nx := cx + (1 if direction == 0 else (-1 if direction == 1 else 0))
					var ny := cy + (1 if direction == 2 else (-1 if direction == 3 else 0))
					if not map.is_walkable_xy(nx, ny):
						continue
					var neighbor := map.index(nx, ny)
					if visited[neighbor] == 1:
						continue
					visited[neighbor] = 1
					component.append(neighbor)
			if component.size() > best.size():
				best = component
	for cell: int in best:
		mask[cell] = 1
	return mask


func _nearest_in_component(map: MapDef, cell: int, mask: PackedByteArray) -> int:
	if cell < 0:
		return -1
	var cx := map.cell_x(cell)
	var cy := map.cell_y(cell)
	for radius: int in range(0, 17):
		for offset_y: int in range(-radius, radius + 1):
			for offset_x: int in range(-radius, radius + 1):
				if maxi(absi(offset_x), absi(offset_y)) != radius:
					continue
				var x := cx + offset_x
				var y := cy + offset_y
				if not map.is_walkable_xy(x, y):
					continue
				var index := map.index(x, y)
				if mask[index] == 1:
					return index
	return -1


func _raw_path_exists(map: MapDef, start: int, goal: int) -> bool:
	var visited := {}
	var stack := PackedInt32Array([start])
	visited[start] = true
	while not stack.is_empty():
		var current := stack[stack.size() - 1]
		stack.remove_at(stack.size() - 1)
		if current == goal:
			return true
		var cx := map.cell_x(current)
		var cy := map.cell_y(current)
		for direction: int in range(4):
			var nx := cx + (1 if direction == 0 else (-1 if direction == 1 else 0))
			var ny := cy + (1 if direction == 2 else (-1 if direction == 3 else 0))
			if not map.is_walkable_xy(nx, ny):
				continue
			var neighbor := map.index(nx, ny)
			if visited.has(neighbor):
				continue
			visited[neighbor] = true
			stack.append(neighbor)
	return false


func _first_building_cell(state: GameState, owner: int) -> int:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id != owner or not entity.is_building or not entity.is_alive():
			continue
		var cell := state.map.cell_at_raw(entity.position.x.raw, entity.position.y.raw)
		if cell < 0:
			continue
		if state.map.is_walkable_index(cell):
			return cell
		var cx := state.map.cell_x(cell)
		var cy := state.map.cell_y(cell)
		for radius: int in range(1, 17):
			for offset_y: int in range(-radius, radius + 1):
				for offset_x: int in range(-radius, radius + 1):
					if maxi(absi(offset_x), absi(offset_y)) != radius:
						continue
					var x := cx + offset_x
					var y := cy + offset_y
					if not state.map.is_walkable_xy(x, y):
						continue
					return state.map.index(x, y)
	return -1
