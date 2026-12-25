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
	print("semilla\truta\tceldas\tdistancia")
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
		var path := state.pathfinder.find_path(start, goal)
		var ax := state.map.cell_x(start)
		var ay := state.map.cell_y(start)
		var bx := state.map.cell_x(goal)
		var by := state.map.cell_y(goal)
		var distance := absi(ax - bx) + absi(ay - by)
		print("%d\t%s\t%d\t%d" % [seed_value, "si" if path.size() > 0 else "no", path.size(), distance])
	quit(0)


## Celda transitable más cercana al primer edificio del jugador. El centro del
## edificio no es transitable, así que buscar ruta hasta él siempre fallaría.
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
		for radius: int in range(1, 9):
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
