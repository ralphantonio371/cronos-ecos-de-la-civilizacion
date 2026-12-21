extends RefCounted

## Pruebas de la Fase 3: validación de datos, recolección, entrega, saturación,
## producción con población y simulación económica de diez minutos.

const ECONOMY_TICKS: int = 12000


static func _build_world() -> Dictionary:
	var state := GameState.new()
	state.reset(31337)
	var map := MapDef.new(48, 48)
	map.recompute_checksum()
	state.set_map(map)
	state.add_player(1, "Uno")
	var town_center := Spawner.spawn_building(
		state, 1, &"centro_urbano", FixedVec2.from_ints(24, 24)
	)
	var villager_position := FixedVec2.from_ints(20, 24)
	var villager := Spawner.spawn_unit(state, 1, &"aldeano", villager_position)
	var tree := Spawner.spawn_resource_node(state, &"wood", FixedVec2.from_ints(18, 24), 100)
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(MovementSystem.new())
	loop.add_system(GatherSystem.new())
	loop.add_system(ProductionSystem.new())
	return {
		"state": state,
		"loop": loop,
		"town_center": town_center,
		"villager": villager,
		"tree": tree,
	}


static func _issue_gather(loop: GameLoop, villager: SimEntity, tree: SimEntity, tick: int = 0) -> void:
	var command := GatherCommand.new()
	command.player_id = villager.owner_id
	command.entity_id = villager.id
	command.target_id = tree.id
	command.tick = tick
	loop.command_queue.schedule(command, tick)


static func run(t: TestContext) -> void:
	t.begin("Datos: las definiciones del juego son válidas")
	t.eq(GameData.validate_all().size(), 0, "no hay errores en los datos base")
	t.ok(GameData.unit(&"aldeano") != null, "existe el aldeano")
	t.ok(GameData.building(&"centro_urbano") != null, "existe el centro urbano")

	t.begin("Datos: el validador rechaza datos incorrectos")
	var bad_unit := UnitDef.new()
	bad_unit.id = &"roto"
	bad_unit.display_name = "Roto"
	bad_unit.hp = -5
	bad_unit.cost = {&"recursos_inexistentes": 10}
	bad_unit.can_gather = true
	var errors := bad_unit.validate()
	t.ok(errors.size() >= 3, "se acumulan varios errores (%d)" % errors.size())
	var bad_building := BuildingDef.new()
	bad_building.id = &"edificio_roto"
	bad_building.display_name = "Edificio roto"
	bad_building.trains = [&"unidad_que_no_existe"]
	var building_errors := bad_building.validate([&"aldeano"])
	t.ok(building_errors.size() >= 1, "el edificio rechaza unidades inexistentes")

	t.begin("Economía: recolección y entrega")
	var world := _build_world()
	var state: GameState = world["state"]
	var loop: GameLoop = world["loop"]
	var villager: SimEntity = world["villager"]
	var tree: SimEntity = world["tree"]
	_issue_gather(loop, villager, tree)
	var tree_before := tree.resource_amount
	loop.advance_ticks(900)
	var player: PlayerState = state.get_player(1)
	t.ok(player.get_resource(&"wood") > 0, "el jugador recibió madera (%d)" % player.get_resource(&"wood"))
	t.ok(tree.resource_amount < tree_before, "el nodo se agotó parcialmente")
	t.ok(villager.carry_capacity > 0, "el aldeano conserva su capacidad de carga")
	loop.free()

	t.begin("Economía: saturación del nodo")
	var saturated := _build_world()
	var saturated_state: GameState = saturated["state"]
	var saturated_loop: GameLoop = saturated["loop"]
	var saturated_villager: SimEntity = saturated["villager"]
	var small_tree: SimEntity = Spawner.spawn_resource_node(
		saturated_state, &"wood", FixedVec2.from_ints(19, 22), 3
	)
	_issue_gather(saturated_loop, saturated_villager, small_tree)
	var node_id := small_tree.id
	saturated_loop.advance_ticks(400)
	t.ok(saturated_state.get_entity(node_id) == null, "el nodo desaparece al agotarse")
	saturated_loop.free()

	t.begin("Economía: producción con coste y población")
	var production := _build_world()
	var production_state: GameState = production["state"]
	var production_loop: GameLoop = production["loop"]
	var town_center: SimEntity = production["town_center"]
	var production_player: PlayerState = production_state.get_player(1)
	production_player.set_resource(&"food", 200)
	var population_before := production_player.population_used
	var unit_count_before := production_state.alive_entity_count()
	var train := TrainUnitCommand.new()
	train.player_id = 1
	train.building_id = town_center.id
	train.unit_id = &"aldeano"
	train.tick = 0
	production_loop.command_queue.schedule(train, 0)
	production_loop.advance_ticks(300)
	t.eq(production_player.get_resource(&"food"), 150, "se descontó el coste de la unidad")
	t.eq(production_state.alive_entity_count(), unit_count_before + 1, "apareció una unidad nueva")
	t.eq(production_player.population_used, population_before + 1, "la población usada subió")
	production_loop.free()

	t.begin("Economía: no se produce sin población libre")
	var capped := _build_world()
	var capped_state: GameState = capped["state"]
	var capped_loop: GameLoop = capped["loop"]
	var capped_center: SimEntity = capped["town_center"]
	var capped_player: PlayerState = capped_state.get_player(1)
	capped_player.set_resource(&"food", 500)
	capped_player.population_used = capped_player.population_capacity
	var rejected := TrainUnitCommand.new()
	rejected.player_id = 1
	rejected.building_id = capped_center.id
	rejected.unit_id = &"aldeano"
	t.ok(not rejected.validate(capped_state), "la orden se rechaza con la población llena")
	capped_loop.free()

	t.begin("Economía: diez minutos sin intervención")
	var started := Time.get_ticks_msec()
	var first := _run_ten_minutes(4242)
	var second := _run_ten_minutes(4242)
	var elapsed := Time.get_ticks_msec() - started
	t.eq(first["hash"], second["hash"], "dos ejecuciones económicas producen el mismo hash")
	t.ok(first["wood"] + first["food"] > 0, "los recursos crecieron (%d madera, %d comida)" % [first["wood"], first["food"]])
	t.ok(first["population"] > first["initial_population"], "se entrenaron unidades nuevas")
	t.ok(elapsed < 60000, "las dos simulaciones terminaron en menos de 60 s (%d ms)" % elapsed)


static func _run_ten_minutes(seed_value: int) -> Dictionary:
	var state := GameState.new()
	state.reset(seed_value)
	var map := MapDef.new(64, 64)
	map.recompute_checksum()
	state.set_map(map)
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(MovementSystem.new())
	loop.add_system(GatherSystem.new())
	loop.add_system(ProductionSystem.new())

	var building_def := GameData.building(&"centro_urbano")
	var village_count := 6
	for player_id: int in [1, 2]:
		state.add_player(player_id, "Jugador %d" % player_id)
		var base_x := 20 if player_id == 1 else 44
		var base_y := 20 if player_id == 1 else 44
		var town_center := Spawner.spawn_building(
			state, player_id, &"centro_urbano", FixedVec2.from_ints(base_x, base_y)
		)
		var wood_node := Spawner.spawn_resource_node(
			state, &"wood", FixedVec2.from_ints(base_x - 4, base_y), 400
		)
		var food_node := Spawner.spawn_resource_node(
			state, &"food", FixedVec2.from_ints(base_x, base_y - 4), 400
		)
		var scenario_player: PlayerState = state.get_player(player_id)
		scenario_player.set_resource(&"food", 300)
		scenario_player.set_resource(&"wood", 300)
		scenario_player.set_resource(&"gold", 100)
		scenario_player.set_resource(&"stone", 100)
		for index: int in range(village_count):
			var villager := Spawner.spawn_unit(
				state, player_id, &"aldeano",
				FixedVec2.from_ints(base_x + 2 + index % 3, base_y + 2 + index / 3)
			)
			var gather := GatherCommand.new()
			gather.player_id = player_id
			gather.entity_id = villager.id
			gather.target_id = wood_node.id if index % 2 == 0 else food_node.id
			gather.tick = 0
			gather.sequence = index
			loop.command_queue.schedule(gather, 0)
		# Órdenes de producción repartidas en el tiempo, como haría un jugador.
		for order_index: int in range(6):
			var train := TrainUnitCommand.new()
			train.player_id = player_id
			train.building_id = town_center.id
			train.unit_id = &"aldeano"
			train.tick = 200 + order_index * 1400
			train.sequence = 100 + order_index
			loop.command_queue.schedule(train, train.tick)
		player_id = player_id

	var player_one: PlayerState = state.get_player(1)
	var initial_population := player_one.population_used
	loop.advance_ticks(ECONOMY_TICKS)
	var result := {
		"hash": state.compute_hash(),
		"wood": player_one.get_resource(&"wood"),
		"food": player_one.get_resource(&"food"),
		"population": player_one.population_used,
		"initial_population": initial_population,
	}
	loop.free()
	return result
