class_name ProductionSystem
extends RefCounted

## Cola de producción por jugador. El coste se paga al encolar; el tick final
## solo comprueba población y coloca la unidad junto al edificio.


func step(state: GameState) -> void:
	for player_id: int in state.sorted_player_ids():
		var player: PlayerState = state.players[player_id]
		if player.production.is_empty():
			continue
		var entry: Array = player.production[0]
		var remaining := int(entry[2]) - 1
		entry[2] = remaining
		if remaining > 0:
			continue
		var unit_id: StringName = entry[1]
		var population_cost := int(entry[3])
		if player.population_used + population_cost > player.population_capacity:
			# Sin población libre la unidad espera; no se pierde el coste.
			entry[2] = 1
			continue
		var building: SimEntity = state.get_entity(int(entry[0]))
		var position := FixedVec2.from_raw(0, 0)
		if building != null:
			position = _exit_position(state, building)
		var spawned := Spawner.spawn_unit(state, player_id, unit_id, position)
		if spawned != null:
			player.production.remove_at(0)


## Punto de salida de una unidad entrenada: una celda transitable junto al
## edificio que pertenezca a la zona principal del mapa. Antes la unidad nacía en
## el centro del edificio y la separación de colisiones la empujaba al primer
## hueco libre, que podía ser un bolsillo sin salida: cada aldeano nuevo quedaba
## atrapado (medido: siempre en la misma celda, cada 240 ticks).
const EXIT_MAIN_REGION_MIN: int = 200
const EXIT_MAX_RADIUS: int = 8


static func _exit_position(state: GameState, building: SimEntity) -> FixedVec2:
	var map := state.map
	var cell := map.cell_at_raw(building.position.x.raw, building.position.y.raw)
	var cx := map.cell_x(cell)
	var cy := map.cell_y(cell)
	for radius: int in range(1, EXIT_MAX_RADIUS + 1):
		for dy: int in range(-radius, radius + 1):
			for dx: int in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius or not map.in_bounds(cx + dx, cy + dy):
					continue
				var candidate := map.index(cx + dx, cy + dy)
				if not map.is_walkable_index(candidate):
					continue
				if _region_size(map, candidate) >= EXIT_MAIN_REGION_MIN:
					var center := map.world_center_raw(candidate)
					return FixedVec2.from_raw(center.x, center.y)
	return building.position


## Tamaño de la zona transitable que contiene `start` (cortada en el máximo).
static func _region_size(map: MapDef, start: int) -> int:
	var seen := PackedByteArray()
	seen.resize(map.cell_count())
	seen.fill(0)
	seen[start] = 1
	var stack := PackedInt32Array([start])
	var count := 0
	while not stack.is_empty() and count < EXIT_MAIN_REGION_MIN:
		var current: int = stack[stack.size() - 1]
		stack.remove_at(stack.size() - 1)
		count += 1
		var x := map.cell_x(current)
		var y := map.cell_y(current)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx := x + d.x
			var ny := y + d.y
			if not map.in_bounds(nx, ny):
				continue
			var neighbor := map.index(nx, ny)
			if seen[neighbor] == 1 or not map.is_walkable_index(neighbor):
				continue
			seen[neighbor] = 1
			stack.append(neighbor)
	return count
