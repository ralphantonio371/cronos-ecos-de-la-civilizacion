extends RefCounted

## Transporte (docs/31 §8): subir a un transporte pegado, capacidad y dominio,
## bajar a tierra firme libre, muerte de la carga con el transporte y codificación.

const MAP_SIZE: int = 48


## Mapa con un canal de agua en x = 10: la canoa navega por él y la tierra queda a
## ambos lados. Las celdas de tierra junto a la canoa son x = 9 y x = 11.
static func _world() -> GameState:
	var state := GameState.new()
	state.reset(4242)
	var map := MapDef.new(MAP_SIZE, MAP_SIZE)
	for y: int in range(MAP_SIZE):
		map.set_cell(10, y, MapDef.Terrain.AGUA, false)
	map.recompute_checksum()
	state.set_map(map)
	state.add_player(1, "Uno")
	state.add_player(2, "Dos")
	return state


## Centro exacto de una celda, para que cell_at_raw devuelva esa misma celda.
static func _cell(state: GameState, x: int, y: int) -> FixedVec2:
	var map := state.map
	var center := map.world_center_raw(map.index(x, y))
	return FixedVec2.from_raw(center.x, center.y)


static func _cell_of(state: GameState, entity: SimEntity) -> int:
	return state.map.cell_at_raw(entity.position.x.raw, entity.position.y.raw)


static func _board(player: int, transport_id: int, cargo_id: int) -> LoadUnitCommand:
	var command := LoadUnitCommand.new()
	command.player_id = player
	command.entity_id = transport_id
	command.target_id = cargo_id
	return command


static func _unload(player: int, transport_id: int, cargo_id: int) -> UnloadUnitCommand:
	var command := UnloadUnitCommand.new()
	command.player_id = player
	command.entity_id = transport_id
	command.target_id = cargo_id
	return command


static func _scenario(with_cargo: bool) -> GameState:
	var state := _world()
	var canoa := Spawner.spawn_unit(state, 1, &"canoa", _cell(state, 10, 10))
	var footman := Spawner.spawn_unit(state, 1, &"espadachin", _cell(state, 11, 10))
	if with_cargo:
		var loop := GameLoop.new()
		loop.setup(state)
		var board := _board(1, canoa.id, footman.id)
		loop.command_queue.schedule(board, 0)
		loop.advance_ticks(1)
	return state


static func run(t: TestContext) -> void:
	t.begin("Transporte: los datos de las naves de carga son correctos")
	t.eq(GameData.unit(&"canoa").capacity, 4, "la canoa lleva 4 (docs/02)")
	t.eq(GameData.unit(&"helicoptero").capacity, 4, "el helicóptero lleva 4")
	t.eq(GameData.unit(&"canoa").cargo_domain, &"tierra", "la canoa lleva tropas de tierra")
	t.eq(GameData.unit(&"espadachin").capacity, 0, "un espadachín no transporta")
	t.ok(GameData.unit(&"canoa").validate().is_empty(), "la canoa tiene datos válidos")

	t.begin("Transporte: sube una unidad de tierra solo si está pegada a la nave")
	var state := _world()
	var canoa := Spawner.spawn_unit(state, 1, &"canoa", _cell(state, 10, 10))
	var footman := Spawner.spawn_unit(state, 1, &"espadachin", _cell(state, 11, 10))
	var far := Spawner.spawn_unit(state, 1, &"espadachin", _cell(state, 13, 10))
	t.ok(not _board(1, canoa.id, far.id).validate(state), "no sube una unidad que no está pegada")
	var board := _board(1, canoa.id, footman.id)
	t.ok(board.validate(state), "sube una unidad pegada a la canoa")
	board.apply(state)
	t.ok(state.embarked.has(footman.id), "la unidad queda dentro del transporte")
	t.ok(not state.entities.has(footman.id), "la unidad sale del mapa al subir")
	t.eq(footman.embarked_in, canoa.id, "la unidad recuerda su transporte")
	t.eq(state.cargo_count(canoa.id), 1, "el transporte cuenta su carga")
	t.ok(state.get_entity(footman.id) == null, "una unidad embarcada no aparece como entidad")

	t.begin("Transporte: la nave no pasa de su capacidad")
	var fleet := _world()
	var hull := Spawner.spawn_unit(fleet, 1, &"canoa", _cell(fleet, 10, 10))
	var spots: Array = [[11, 9], [11, 10], [11, 11], [9, 9], [9, 10], [9, 11]]
	var crew: Array = []
	for spot: Array in spots:
		crew.append(Spawner.spawn_unit(fleet, 1, &"espadachin", _cell(fleet, spot[0], spot[1])))
	var capacity: int = GameData.unit(&"canoa").capacity
	for index: int in range(capacity):
		var seat := _board(1, hull.id, (crew[index] as SimEntity).id)
		t.ok(seat.validate(fleet), "la plaza %d está libre" % (index + 1))
		seat.apply(fleet)
	t.eq(fleet.cargo_count(hull.id), capacity, "la canoa va completa")
	t.ok(not _board(1, hull.id, (crew[capacity] as SimEntity).id).validate(fleet), "una unidad más no cabe")

	t.begin("Transporte: solo sube tierra; ni aeronaves, ni barcos, ni tropas enemigas")
	var mixed := _world()
	var ship := Spawner.spawn_unit(mixed, 1, &"canoa", _cell(mixed, 10, 10))
	var plane := Spawner.spawn_unit(mixed, 1, &"caza", _cell(mixed, 11, 10))
	var other_ship := Spawner.spawn_unit(mixed, 1, &"canoa", _cell(mixed, 9, 10))
	var enemy := Spawner.spawn_unit(mixed, 2, &"espadachin", _cell(mixed, 11, 11))
	t.ok(not _board(1, ship.id, plane.id).validate(mixed), "una aeronave no sube a una canoa")
	t.ok(not _board(1, ship.id, other_ship.id).validate(mixed), "una nave no se mete dentro de otra")
	t.ok(not _board(1, ship.id, enemy.id).validate(mixed), "no sube tropas del enemigo")

	t.begin("Transporte: la carga baja a tierra firme libre, junto a la nave")
	var port := _world()
	var canoa_port := Spawner.spawn_unit(port, 1, &"canoa", _cell(port, 10, 10))
	var first := Spawner.spawn_unit(port, 1, &"espadachin", _cell(port, 11, 10))
	var second := Spawner.spawn_unit(port, 1, &"espadachin", _cell(port, 9, 10))
	_board(1, canoa_port.id, first.id).apply(port)
	_board(1, canoa_port.id, second.id).apply(port)
	var unload_all := _unload(1, canoa_port.id, 0)
	t.ok(unload_all.validate(port), "la canoa puede bajar toda su carga")
	unload_all.apply(port)
	t.eq(port.cargo_count(canoa_port.id), 0, "la canoa queda vacía")
	t.ok(port.entities.has(first.id) and port.entities.has(second.id), "las dos unidades vuelven al mapa")
	t.eq(_cell_of(port, first), port.map.index(9, 9), "la primera baja a la celda libre de la esquina")
	t.eq(_cell_of(port, second), port.map.index(11, 9), "la segunda baja a la siguiente celda libre")
	t.ok(port.map.is_walkable_xy(port.map.cell_x(_cell_of(port, first)), port.map.cell_y(_cell_of(port, first))), "la unidad baja a tierra")

	t.begin("Transporte: se puede bajar una unidad concreta")
	var single := _world()
	var ferry := Spawner.spawn_unit(single, 1, &"canoa", _cell(single, 10, 10))
	var left := Spawner.spawn_unit(single, 1, &"espadachin", _cell(single, 11, 10))
	var right := Spawner.spawn_unit(single, 1, &"espadachin", _cell(single, 9, 10))
	_board(1, ferry.id, left.id).apply(single)
	_board(1, ferry.id, right.id).apply(single)
	var only_right := _unload(1, ferry.id, right.id)
	t.ok(only_right.validate(single), "la canoa baja a una unidad concreta")
	only_right.apply(single)
	t.ok(single.entities.has(right.id) and single.embarked.has(left.id), "solo baja la unidad pedida")
	t.ok(_unload(1, ferry.id, left.id).validate(single), "la otra sigue pudiendo bajar")
	t.ok(not _unload(2, ferry.id, left.id).validate(single), "otro jugador no puede bajar la carga")

	t.begin("Transporte: en mar abierto no hay dónde bajar")
	var open_sea := _world()
	var lonely := Spawner.spawn_unit(open_sea, 1, &"canoa", _cell(open_sea, 10, 10))
	var stowed := Spawner.spawn_unit(open_sea, 1, &"espadachin", _cell(open_sea, 14, 14))
	for x: int in range(7, 14):
		for y: int in range(7, 14):
			open_sea.map.set_cell(x, y, MapDef.Terrain.AGUA, false)
	open_sea.map.recompute_checksum()
	open_sea.embark_entity(stowed.id, lonely.id)
	t.ok(not _unload(1, lonely.id, 0).validate(open_sea), "sin tierra firme cerca no se puede bajar")
	t.ok(open_sea.embarked.has(stowed.id), "la unidad sigue dentro")

	t.begin("Transporte: si la nave muere, su carga muere con ella")
	var sinking := _world()
	var doomed := Spawner.spawn_unit(sinking, 1, &"canoa", _cell(sinking, 10, 10))
	var crewman := Spawner.spawn_unit(sinking, 1, &"espadachin", _cell(sinking, 11, 10))
	var crewman_two := Spawner.spawn_unit(sinking, 1, &"espadachin", _cell(sinking, 9, 10))
	var owner: PlayerState = sinking.get_player(1)
	_board(1, doomed.id, crewman.id).apply(sinking)
	_board(1, doomed.id, crewman_two.id).apply(sinking)
	var canoa_cost: int = GameData.unit(&"canoa").population_cost
	var soldier_cost: int = GameData.unit(&"espadachin").population_cost
	owner.population_used = canoa_cost + 2 * soldier_cost
	sinking.kill_entity(doomed.id, 0)
	t.ok(not crewman.is_alive() and not crewman_two.is_alive(), "la carga muere con el transporte")
	t.ok(sinking.embarked.is_empty(), "no queda nadie dentro de una nave hundida")
	t.eq(owner.population_used, 0, "la población baja por la nave y por cada tripulante")

	t.begin("Transporte: una unidad embarcada no puede ser atacada")
	var hidden := _world()
	var hull_hidden := Spawner.spawn_unit(hidden, 1, &"canoa", _cell(hidden, 10, 10))
	var passenger := Spawner.spawn_unit(hidden, 1, &"espadachin", _cell(hidden, 11, 10))
	var raider := Spawner.spawn_unit(hidden, 2, &"espadachin", _cell(hidden, 12, 10))
	_board(1, hull_hidden.id, passenger.id).apply(hidden)
	var strike := AttackCommand.new()
	strike.player_id = 2
	strike.entity_id = raider.id
	strike.target_id = passenger.id
	t.ok(not strike.validate(hidden), "el enemigo no puede atacar a quien va dentro")

	t.begin("Transporte: la carga entra en el hash y dos partidas iguales coinciden")
	var first_run := _scenario(true).compute_hash()
	var second_run := _scenario(true).compute_hash()
	t.eq(first_run, second_run, "dos partidas con la misma carga dan el mismo hash")
	t.ne(_scenario(true).compute_hash(), _scenario(false).compute_hash(), "subir a la nave cambia el hash")

	t.begin("Transporte: los comandos pasan por el bucle y se codifican sin pérdida")
	var loop_world := _world()
	var loop_hull := Spawner.spawn_unit(loop_world, 1, &"canoa", _cell(loop_world, 10, 10))
	var loop_man := Spawner.spawn_unit(loop_world, 1, &"espadachin", _cell(loop_world, 11, 10))
	var loop := GameLoop.new()
	loop.setup(loop_world)
	var scheduled := _board(1, loop_hull.id, loop_man.id)
	scheduled.tick = loop_world.tick
	loop.command_queue.schedule(scheduled, loop_world.tick)
	loop.advance_ticks(1)
	t.ok(loop_world.embarked.has(loop_man.id), "el bucle sube a la unidad en el tick de la orden")
	var drop := _unload(1, loop_hull.id, loop_man.id)
	drop.tick = loop_world.tick
	loop.command_queue.schedule(drop, loop_world.tick)
	loop.advance_ticks(1)
	t.ok(loop_world.entities.has(loop_man.id), "el bucle baja a la unidad en el tick de la orden")

	var encoded_board := CommandCodec.decode(_board(1, 5, 9).serialize())
	t.ok(encoded_board is LoadUnitCommand, "subir se decodifica como LoadUnitCommand")
	t.eq((encoded_board as LoadUnitCommand).entity_id, 5, "el transporte sobrevive a la codificación")
	t.eq((encoded_board as LoadUnitCommand).target_id, 9, "la unidad sobrevive a la codificación")
	var encoded_drop := CommandCodec.decode(_unload(1, 5, 0).serialize())
	t.ok(encoded_drop is UnloadUnitCommand, "bajar se decodifica como UnloadUnitCommand")
	t.eq((encoded_drop as UnloadUnitCommand).target_id, 0, "bajar todo se conserva al codificar")
