extends RefCounted

## La IA construye edificios militares de su era y luego usa las unidades que entrenan.
## Antes solo producía del centro urbano, así que las unidades de cuartel, establo o
## taller nunca se usaban.


static func _state_with_centro(era: int) -> GameState:
	var state := GameState.new()
	state.reset(606060)
	var map := MapDef.new(48, 48)
	map.recompute_checksum()
	state.set_map(map)
	var player := state.add_player(1, "IA")
	player.civilization = &"egipcios"
	player.era = era
	for kind: StringName in [&"food", &"wood", &"gold", &"stone"]:
		player.set_resource(kind, 5000)
	var center := map.world_center_raw(map.index(24, 24))
	Spawner.spawn_building(state, 1, &"centro_urbano", FixedVec2.from_raw(center.x, center.y))
	return state


static func run(t: TestContext) -> void:
	t.begin("IA: edificios militares por era")
	var state := _state_with_centro(1)
	var brain := AIPlayer.new()
	brain.setup(1, &"normal")
	var first := brain._next_military_building(state, state.get_player(1))
	t.ok(first != &"", "en era 1 la IA tiene un edificio militar al que aspirar")
	t.ok(GameData.building(first).era == 1, "en era 1 elige un edificio de era 1 (%s)" % first)

	## La orden se prueba sola: con recursos de sobra la IA primero ordena el avance
	## de era, y en esa decisión no emite gasto nuevo (es lo esperado).
	var commands: Array = []
	brain._collect_military_building_orders(state, state.get_player(1), brain._own_buildings(state, 1), commands)
	var built := false
	for command: GameCommand in commands:
		if command.type == GameCommand.Type.BUILD and (command as BuildCommand).building_id == first:
			built = true
	t.ok(built, "en era 1 la IA ordena construir ese edificio militar")

	var late := _state_with_centro(3)
	var late_player := late.get_player(1)
	var owned_first := AIPlayer.new()
	owned_first.setup(1, &"normal")
	var early_id := owned_first._next_military_building(late, late_player)
	var cell := late.map.index(10, 30)
	var center := late.map.world_center_raw(cell)
	Spawner.spawn_building(late, 1, early_id, FixedVec2.from_raw(center.x, center.y))
	var next_id := owned_first._next_military_building(late, late_player)
	t.ok(next_id != &"", "con la era 1 ya cubierta, la IA pasa al siguiente edificio militar")
	t.ok(GameData.building(next_id).era <= 3, "el siguiente edificio militar no supera la era 3 (%s)" % next_id)

	t.begin("IA: ataca un edificio rival explorado aunque no lo vea")
	var raid := _state_with_centro(1)
	var rival := raid.add_player(2, "Rival")
	rival.civilization = &"griegos"
	var raid_map: MapDef = raid.map
	var rival_center := raid_map.world_center_raw(raid_map.index(40, 40))
	var rival_building := Spawner.spawn_building(raid, 2, &"centro_urbano", FixedVec2.from_raw(rival_center.x, rival_center.y))
	var rival_cell := raid_map.cell_at_raw(rival_building.position.x.raw, rival_building.position.y.raw)
	var explored_layer := PackedByteArray()
	explored_layer.resize(raid_map.cell_count())
	explored_layer[rival_cell] = 1
	raid.explored[1] = explored_layer
	var home := raid_map.world_center_raw(raid_map.index(24, 24))
	var scout := Spawner.spawn_unit(raid, 1, &"arquero", FixedVec2.from_raw(home.x, home.y))
	var raider := AIPlayer.new()
	raider.setup(1, &"normal")
	var picked := raider._visible_enemy(raid, scout)
	t.ok(picked != null and picked.id == rival_building.id, "sin enemigos a la vista, la IA va al centro rival explorado")
