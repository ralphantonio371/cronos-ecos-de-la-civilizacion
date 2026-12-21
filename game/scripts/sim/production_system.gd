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
			position = building.position
		var spawned := Spawner.spawn_unit(state, player_id, unit_id, position)
		if spawned != null:
			player.production.remove_at(0)
