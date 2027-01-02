extends RefCounted

## Saqueo costero (vikingos) y comercio marítimo (cartagineses), docs/03.
## Saqueo: destruir un edificio enemigo a 3 celdas o menos del agua da oro al
## atacante de esa civilización. Comercio: cada unidad desembarcada desde el mar da oro.


static func _state(civilization: StringName) -> GameState:
	var state := GameState.new()
	state.reset(424242)
	var map := MapDef.new(48, 48)
	for y: int in range(48):
		map.set_cell(2, y, MapDef.Terrain.AGUA, false)
	map.recompute_checksum()
	state.set_map(map)
	var player := state.add_player(1, "Jugador")
	player.civilization = civilization
	player.era = 1
	var rival := state.add_player(2, "Rival")
	rival.civilization = &"egipcios"
	rival.era = 1
	return state


static func _raw_at(state: GameState, x: int, y: int) -> FixedVec2:
	var center := state.map.world_center_raw(state.map.index(x, y))
	return FixedVec2.from_raw(center.x, center.y)


static func _kill_building(state: GameState, x: int, y: int) -> int:
	var before := state.get_player(1).get_resource(&"gold")
	var building := Spawner.spawn_building(state, 2, &"centro_urbano", _raw_at(state, x, y))
	var killer := Spawner.spawn_unit(state, 1, &"espadachin", _raw_at(state, x + 2, y))
	state.kill_entity(building.id, killer.id)
	return state.get_player(1).get_resource(&"gold") - before


static func run(t: TestContext) -> void:
	t.begin("saqueo costero: solo vikingos, solo junto al agua")
	var vikings := _state(&"vikingos")
	t.eq(_kill_building(vikings, 4, 20), 20, "vikingos destruyen un edificio a 2 celdas del agua y ganan 20 de oro")
	t.eq(_kill_building(vikings, 20, 20), 0, "lejos del agua no hay saqueo")
	var egypt := _state(&"egipcios")
	t.eq(_kill_building(egypt, 4, 20), 0, "otra civilización junto al agua no saquea")

	t.begin("comercio marítimo: oro por unidad desembarcada desde el mar")
	var carthage := _state(&"cartagineses")
	var canoa := Spawner.spawn_unit(carthage, 1, &"canoa", _raw_at(carthage, 2, 20))
	var soldier := Spawner.spawn_unit(carthage, 1, &"espadachin", _raw_at(carthage, 3, 20))
	var soldier_b := Spawner.spawn_unit(carthage, 1, &"espadachin", _raw_at(carthage, 3, 21))
	carthage.embark_entity(soldier.id, canoa.id)
	carthage.embark_entity(soldier_b.id, canoa.id)
	var before := carthage.get_player(1).get_resource(&"gold")
	var unload := UnloadUnitCommand.new()
	unload.player_id = 1
	unload.entity_id = canoa.id
	unload.target_id = 0
	t.ok(unload.validate(carthage), "la descarga es válida")
	unload.apply(carthage)
	t.eq(carthage.get_player(1).get_resource(&"gold") - before, 20, "dos unidades desembarcadas dan 20 de oro")

	var egyptians := _state(&"egipcios")
	var egyptian_canoa := Spawner.spawn_unit(egyptians, 1, &"canoa", _raw_at(egyptians, 2, 20))
	var egyptian_soldier := Spawner.spawn_unit(egyptians, 1, &"espadachin", _raw_at(egyptians, 3, 20))
	egyptians.embark_entity(egyptian_soldier.id, egyptian_canoa.id)
	var egypt_before := egyptians.get_player(1).get_resource(&"gold")
	var egypt_unload := UnloadUnitCommand.new()
	egypt_unload.player_id = 1
	egypt_unload.entity_id = egyptian_canoa.id
	egypt_unload.target_id = 0
	egypt_unload.apply(egyptians)
	t.eq(egyptians.get_player(1).get_resource(&"gold") - egypt_before, 0, "sin la mejora no hay oro por desembarco")
