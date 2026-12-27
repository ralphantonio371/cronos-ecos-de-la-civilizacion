extends RefCounted

## Regresión de economía: una construcción no puede cerrarse sobre una unidad ni
## sobre su ruta pendiente, y un recolector sin ruta a su nodo no debe quedarse
## parado para siempre con la orden puesta.

const MAP_SIZE: int = 32


static func _build_world() -> Dictionary:
	var state := GameState.new()
	state.reset(5151)
	var map := MapDef.new(MAP_SIZE, MAP_SIZE)
	map.recompute_checksum()
	state.set_map(map)
	var player := state.add_player(1, "Uno")
	for kind: StringName in [&"food", &"wood", &"gold", &"stone"]:
		player.add_resource(kind, 5000)
	return {"state": state, "map": map}


static func _cell_position(map: MapDef, x: int, y: int) -> FixedVec2:
	var center := map.world_center_raw(map.index(x, y))
	return FixedVec2.from_raw(center.x, center.y)


static func _house_at(state: GameState, x: int, y: int) -> BuildCommand:
	var command := BuildCommand.new()
	command.player_id = 1
	command.building_id = &"casa"
	command.cell_x = x
	command.cell_y = y
	return command


static func run(t: TestContext) -> void:
	_test_build_blocked_by_unit_inside_footprint(t)
	_test_build_blocked_by_unit_path_through_footprint(t)
	_test_gatherer_without_route_is_released(t)
	_test_melee_reaches_town_center(t)
	_test_building_needs_its_era(t)


static func _test_melee_reaches_town_center(t: TestContext) -> void:
	var world := _build_world()
	var state: GameState = world["state"]
	var map: MapDef = world["map"]
	state.add_player(2, "Dos")
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(MovementSystem.new())
	loop.add_system(CombatSystem.new())
	loop.add_system(VisionSystem.new())
	var center := Spawner.spawn_building(state, 2, &"centro_urbano", _cell_position(map, 20, 20))
	var warrior := Spawner.spawn_unit(state, 1, &"guerrero", _cell_position(map, 14, 20))
	var start_hp := center.hp
	var command := AttackCommand.new()
	command.player_id = 1
	command.entity_id = warrior.id
	command.target_id = center.id
	command.sequence = 1
	command.tick = 0
	loop.command_queue.schedule(command, 0)
	loop.advance_ticks(400)
	t.ok(center.hp < start_hp,
		"un guerrero cuerpo a cuerpo llega a dañar un centro urbano")


static func _test_build_blocked_by_unit_inside_footprint(t: TestContext) -> void:
	var world := _build_world()
	var state: GameState = world["state"]
	var map: MapDef = world["map"]
	# La casa ocupa 2x2 desde su celda base: el aldeano está dentro de esa huella.
	var villager := Spawner.spawn_unit(state, 1, &"aldeano", _cell_position(map, 10, 10))
	t.ok(villager != null, "se crea el aldeano de prueba")
	t.ok(not _house_at(state, 10, 10).validate(state),
		"no se puede construir encima de una unidad viva")
	villager.alive = false
	t.ok(_house_at(state, 10, 10).validate(state),
		"sin unidad viva la misma casa sí se puede construir")


static func _test_build_blocked_by_unit_path_through_footprint(t: TestContext) -> void:
	var world := _build_world()
	var state: GameState = world["state"]
	var map: MapDef = world["map"]
	var villager := Spawner.spawn_unit(state, 1, &"aldeano", _cell_position(map, 6, 10))
	# Ruta pendiente que pasa por la huella de la casa (celdas 10,10 y 11,10).
	villager.path = PackedInt32Array([map.index(6, 10), map.index(10, 10), map.index(11, 10)])
	villager.path_index = 1
	t.ok(not _house_at(state, 10, 10).validate(state),
		"no se construye sobre una ruta pendiente de un aldeano")
	villager.clear_path()
	t.ok(_house_at(state, 10, 10).validate(state),
		"sin ruta que cruce la huella la casa se puede construir")


static func _test_gatherer_without_route_is_released(t: TestContext) -> void:
	var world := _build_world()
	var state: GameState = world["state"]
	var map: MapDef = world["map"]
	var villager := Spawner.spawn_unit(state, 1, &"aldeano", _cell_position(map, 3, 3))
	var node := Spawner.spawn_resource_node(state, &"wood", _cell_position(map, 20, 20), 500)
	# El nodo queda rodeado: no hay celda de aproximación alcanzable.
	for offset_y: int in range(-1, 2):
		for offset_x: int in range(-1, 2):
			if offset_x == 0 and offset_y == 0:
				continue
			map.set_cell(20 + offset_x, 20 + offset_y, 0, false)
	villager.task = SimEntity.Task.GATHER
	villager.gather_target_id = node.id
	villager.carry_amount = 0
	GatherSystem.new().step(state)
	t.ok(villager.task == SimEntity.Task.IDLE,
		"sin ruta al nodo el aldeano queda libre para reasignarse")
	t.ok(not villager.has_path(), "no queda una ruta pendiente que nunca se recorre")


static func _test_building_needs_its_era(t: TestContext) -> void:
	var world := _build_world()
	var state: GameState = world["state"]
	var player := state.get_player(1)
	var command := BuildCommand.new()
	command.player_id = 1
	command.building_id = &"cuartel"
	command.cell_x = 10
	command.cell_y = 10
	player.era = 1
	t.ok(not command.validate(state), "un cuartel de era 3 no se puede construir en era 1")
	player.era = 3
	t.ok(command.validate(state), "con era 3 el cuartel ya se puede construir")
