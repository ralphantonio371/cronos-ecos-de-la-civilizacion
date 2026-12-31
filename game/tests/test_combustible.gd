extends RefCounted

## Energía y combustible (docs/02 eras 9 y 12, docs/31 §9): carbón a la central,
## petróleo a la refinería, depósito de combustible, consumo de aeronaves y vehículos.

const MAP_SIZE: int = 48


static func _world(seed_value: int) -> GameState:
	var state := GameState.new()
	state.reset(seed_value)
	var map := MapDef.new(MAP_SIZE, MAP_SIZE)
	map.recompute_checksum()
	state.set_map(map)
	state.add_player(1, "Uno")
	return state


static func _at(x: int, y: int) -> FixedVec2:
	return FixedVec2.from_ints(x, y)


static func _issue_gather(loop: GameLoop, villager: SimEntity, node: SimEntity) -> void:
	var command := GatherCommand.new()
	command.player_id = villager.owner_id
	command.entity_id = villager.id
	command.target_id = node.id
	command.tick = 0
	loop.command_queue.schedule(command, 0)


static func run(t: TestContext) -> void:
	t.begin("Combustible: los edificios de energía y combustible son válidos")
	var unit_ids := GameData.units().keys()
	t.eq(GameData.building(&"central_de_carbon").validate(unit_ids).size(), 0, "la central de carbón es válida")
	t.eq(GameData.building(&"refineria").validate(unit_ids).size(), 0, "la refinería es válida")
	t.eq(GameData.building(&"deposito_de_combustible").validate(unit_ids).size(), 0, "el depósito es válido")
	t.ok(PlayerState.is_gather_kind(&"coal") and PlayerState.is_gather_kind(&"oil"), "carbón y petróleo se recolectan")
	t.ok(not PlayerState.is_gather_kind(&"diamante"), "un recurso inventado no se recolecta")
	t.ok(GameData.unit(&"caza").cost.has(&"fuel"), "el caza cuesta combustible")
	t.eq(GameData.unit(&"caza").fuel_upkeep, 2, "el caza consume 2 por periodo")
	t.eq(GameData.unit(&"vehiculo_blindado").fuel_upkeep, 1, "el vehículo blindado consume 1 por periodo")
	t.eq(GameData.unit(&"espadachin").fuel_upkeep, 0, "el espadachín no usa combustible")

	t.begin("Combustible: la entrega convierte carbón y petróleo y respeta el almacén")
	var player := PlayerState.new(1, "Uno")
	player.deposit(&"coal", 10, 500)
	t.eq(player.get_resource(&"energy"), 10, "el carbón entregado da energía")
	t.eq(player.get_resource(&"coal"), 0, "el carbón no se guarda como recurso")
	player.set_resource(&"fuel", 495)
	player.deposit(&"oil", 10, 500)
	t.eq(player.get_resource(&"fuel"), 500, "el combustible llena el almacén y no pasa de 500")
	player.deposit(&"oil", 10, 500)
	t.eq(player.get_resource(&"fuel"), 500, "con el almacén lleno el petróleo se pierde")
	player.deposit(&"wood", 7, 500)
	t.eq(player.get_resource(&"wood"), 7, "la madera entra sin conversión")

	t.begin("Combustible: el depósito añade capacidad y las aeronaves consumen por periodo")
	var state := _world(9191)
	t.eq(FuelRules.capacity_for(state, 1), 500, "sin depósito el almacén guarda 500")
	Spawner.spawn_building(state, 1, &"deposito_de_combustible", _at(10, 10))
	t.eq(FuelRules.capacity_for(state, 1), 1000, "un depósito suma 500")
	var plane := Spawner.spawn_unit(state, 1, &"caza", _at(20, 20))
	var soldier := Spawner.spawn_unit(state, 1, &"espadachin", _at(22, 20))
	state.get_player(1).set_resource(&"fuel", 100)
	var loop := GameLoop.new()
	loop.setup(state)
	loop.advance_ticks(1)
	t.eq(state.get_player(1).get_resource(&"fuel"), 98, "el primer periodo cobra 2 al caza")
	t.ok(state.is_operative(plane), "con combustible el caza opera")
	t.ok(state.is_operative(soldier), "el espadachín no depende del combustible")
	loop.advance_ticks(199)
	t.eq(state.get_player(1).get_resource(&"fuel"), 98, "no cobra hasta el periodo siguiente")
	loop.advance_ticks(1)
	t.eq(state.get_player(1).get_resource(&"fuel"), 96, "al llegar al periodo siguiente vuelve a cobrar")

	t.begin("Combustible: sin combustible el caza se detiene hasta que se pague")
	var state2 := _world(9292)
	var plane2 := Spawner.spawn_unit(state2, 1, &"caza", _at(20, 20))
	var foot := Spawner.spawn_unit(state2, 1, &"espadachin", _at(24, 20))
	state2.get_player(1).set_resource(&"fuel", 1)
	var loop2 := GameLoop.new()
	loop2.setup(state2)
	loop2.advance_ticks(1)
	t.ok(not state2.is_operative(plane2), "con 1 de combustible y consumo 2 el caza no opera")
	t.eq(state2.get_player(1).get_resource(&"fuel"), 1, "el cobro es todo o nada: no descuenta nada")
	t.ok(state2.is_operative(foot), "el espadachín sigue operando")
	state2.get_player(1).set_resource(&"fuel", 10)
	loop2.advance_ticks(199)
	t.ok(not state2.is_operative(plane2), "antes del periodo siguiente sigue sin operar")
	loop2.advance_ticks(1)
	t.ok(state2.is_operative(plane2), "al pagar el periodo siguiente el caza vuelve a operar")
	t.eq(state2.get_player(1).get_resource(&"fuel"), 8, "el periodo pagado descuenta 2")

	t.begin("Combustible: un aldeano lleva petróleo a la refinería y carbón a la central")
	var state3 := _world(9393)
	var oil := Spawner.spawn_resource_node(state3, &"oil", _at(30, 30), 600)
	var coal := Spawner.spawn_resource_node(state3, &"coal", _at(10, 30), 600)
	Spawner.spawn_building(state3, 1, &"refineria", _at(30, 25))
	Spawner.spawn_building(state3, 1, &"central_de_carbon", _at(10, 25))
	var digger := Spawner.spawn_unit(state3, 1, &"aldeano", _at(31, 31))
	var miner := Spawner.spawn_unit(state3, 1, &"aldeano", _at(11, 31))
	var loop3 := GameLoop.new()
	loop3.setup(state3)
	loop3.add_system(MovementSystem.new())
	loop3.add_system(GatherSystem.new())
	_issue_gather(loop3, digger, oil)
	_issue_gather(loop3, miner, coal)
	loop3.advance_ticks(1500)
	t.ok(oil.resource_amount < 600, "el aldeano extrae petróleo del nodo")
	t.ok(coal.resource_amount < 600, "el aldeano extrae carbón del nodo")
	t.ok(state3.get_player(1).get_resource(&"fuel") > 0, "el petróleo entregado en la refinería se vuelve combustible")
	t.ok(state3.get_player(1).get_resource(&"energy") > 0, "el carbón entregado en la central se vuelve energía")
