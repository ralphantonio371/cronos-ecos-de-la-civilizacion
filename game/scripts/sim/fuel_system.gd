class_name FuelSystem
extends RefCounted

## Consumo de combustible (docs/31 §9). Cada FuelRules.PERIOD_TICKS cobra a cada
## jugador lo que gastan sus unidades que usan combustible (aeronaves y vehículos).
## Si el almacén no alcanza para todas, ninguna opera durante ese periodo: «se
## detiene». El cobro es todo o nada, así que no depende del orden de las unidades.
## GameLoop lo ejecuta en cada tick, antes que el resto de sistemas.


func step(state: GameState) -> void:
	if state.tick % FuelRules.PERIOD_TICKS != 0:
		return
	var demand: Dictionary = {}
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_alive() or entity.fuel_upkeep <= 0:
			continue
		demand[entity.owner_id] = int(demand.get(entity.owner_id, 0)) + entity.fuel_upkeep
	for player_id: int in state.sorted_player_ids():
		var player: PlayerState = state.players[player_id]
		var need := int(demand.get(player_id, 0))
		if need <= 0:
			player.fuel_ok = true
		elif player.get_resource(&"fuel") >= need:
			player.add_resource(&"fuel", -need)
			player.fuel_ok = true
		else:
			player.fuel_ok = false
