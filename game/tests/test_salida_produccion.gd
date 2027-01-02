extends RefCounted

## Regresión: la unidad entrenada sale a una celda transitable de la zona
## principal del mapa. Antes nacía en el centro del edificio y la separación de
## colisiones la empujaba a un bolsillo sin salida: cada aldeano nuevo quedaba
## atrapado en la misma celda (medido en islas, semilla 920001).


static func run(t: TestContext) -> void:
	_test_exit_is_in_main_region_on_island(t)


static func _test_exit_is_in_main_region_on_island(t: TestContext) -> void:
	t.begin("salida de unidades en zona principal (mapa de islas)")
	var config := MatchConfig.new()
	config.seed_value = 920001
	config.map_width = 48
	config.map_height = 48
	config.add_player(1, "IA 1", &"espanoles", true, &"normal")
	config.add_player(2, "IA 2", &"arabes", true, &"normal")
	var built := MatchBuilder.build_on(config, BalanceMatch.island_map(48, 920001))
	t.ok(not built.is_empty(), "la partida de islas se construye")
	if built.is_empty():
		return
	var state: GameState = built[&"state"]
	var map := state.map
	var center: SimEntity = null
	for entity_id: int in state.entities.keys():
		var entity: SimEntity = state.entities[entity_id]
		if entity.alive and entity.owner_id == 1 and entity.type_id == &"centro_urbano":
			center = entity
	t.ok(center != null, "el jugador 1 tiene centro urbano")
	if center == null:
		return
	var exit_position := ProductionSystem._exit_position(state, center)
	var cell := map.cell_at_raw(exit_position.x.raw, exit_position.y.raw)
	t.ok(map.is_walkable_index(cell), "la salida cae en una celda transitable")
	t.ok(ProductionSystem._region_size(map, cell) >= ProductionSystem.EXIT_MAIN_REGION_MIN,
		"la salida pertenece a la zona principal, no a un bolsillo")
