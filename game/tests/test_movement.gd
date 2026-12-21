extends RefCounted

## Pruebas de movimiento y colisión: llegada a destino, 200 unidades en un
## pasillo sin atravesarse, y determinismo del conjunto.

const CORRIDOR_WIDTH: int = 100
const CORRIDOR_HEIGHT: int = 20
const UNIT_COUNT: int = 200
const UNIT_SPEED: int = 8000
const SIMULATION_TICKS: int = 900
const SPACING_RAW: int = 700
const OVERLAP_TOLERANCE_RAW: int = 6


static func _build_corridor() -> MapDef:
	var map := MapDef.new(CORRIDOR_WIDTH, CORRIDOR_HEIGHT)
	for x: int in range(CORRIDOR_WIDTH):
		for y: int in range(CORRIDOR_HEIGHT):
			var blocked := y < 4 or y > 15 or x == 0 or x == CORRIDOR_WIDTH - 1
			if blocked:
				map.set_cell(x, y, MapDef.Terrain.ROCA, false)
	return map


static func _slot_position(index: int, origin_x: int, origin_y: int, columns: int) -> Vector2i:
	var column := index % columns
	var row := index / columns
	return Vector2i(
		origin_x * 1000 + column * SPACING_RAW + 500,
		origin_y * 1000 + row * SPACING_RAW + 500
	)


static func _spawn_units(state: GameState, count: int, speed: int) -> void:
	for index: int in range(count):
		var position := _slot_position(index, 3, 4, 22)
		var entity := state.spawn_entity(1, &"aldeano", FixedVec2.from_raw(position.x, position.y), FixedVec2.new(), 100)
		entity.radius_raw = 300
		entity.speed_raw = speed


static func _issue_orders(state: GameState, loop: GameLoop, count: int) -> void:
	var sequence := 0
	for index: int in range(count):
		var entity_id := index + 1
		var goal := _slot_position(index, 76, 4, 22)
		var goal_cell := state.map.cell_at_raw(goal.x, goal.y)
		var command := MoveToCommand.new()
		command.player_id = 1
		command.tick = 0
		command.sequence = sequence
		command.entity_id = entity_id
		command.target_cell = goal_cell
		loop.command_queue.schedule(command, 0)
		sequence += 1


static func _scenario(seed_value: int, count: int) -> Dictionary:
	var state := GameState.new()
	state.reset(seed_value)
	state.set_map(_build_corridor())
	state.add_player(1, "Uno")
	_spawn_units(state, count, UNIT_SPEED)
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(MovementSystem.new())
	_issue_orders(state, loop, count)
	loop.advance_ticks(SIMULATION_TICKS)
	var hash := state.compute_hash()
	loop.free()
	return {"state": state, "hash": hash}


static func _overlapping_pairs(state: GameState) -> int:
	var ids := state.sorted_entity_ids()
	var count := 0
	for first_index: int in range(ids.size()):
		var first: SimEntity = state.entities[ids[first_index]]
		for second_index: int in range(first_index + 1, ids.size()):
			var second: SimEntity = state.entities[ids[second_index]]
			var dx := second.position.x.raw - first.position.x.raw
			var dy := second.position.y.raw - first.position.y.raw
			var minimum := first.radius_raw + second.radius_raw - OVERLAP_TOLERANCE_RAW
			if dx * dx + dy * dy < minimum * minimum:
				count += 1
	return count


static func run(t: TestContext) -> void:
	t.begin("Movimiento: una unidad llega a su destino")
	var single_state := GameState.new()
	single_state.reset(5)
	single_state.set_map(_build_corridor())
	single_state.add_player(1, "Uno")
	var unit := single_state.spawn_entity(1, &"aldeano", FixedVec2.from_raw(3500, 9500), FixedVec2.new(), 100)
	unit.speed_raw = UNIT_SPEED
	var goal_cell := single_state.map.index(90, 10)
	var single_loop := GameLoop.new()
	single_loop.setup(single_state)
	single_loop.add_system(MovementSystem.new())
	var order := MoveToCommand.new()
	order.player_id = 1
	order.entity_id = unit.id
	order.target_cell = goal_cell
	single_loop.command_queue.schedule(order, 0)
	single_loop.advance_ticks(400)
	var center := single_state.map.world_center_raw(goal_cell)
	var dx := unit.position.x.raw - center.x
	var dy := unit.position.y.raw - center.y
	t.ok(dx * dx + dy * dy <= 400 * 400, "la unidad termina dentro de una celda del destino")
	t.ok(not unit.has_path(), "la ruta se limpia al llegar")
	single_loop.free()

	t.begin("Movimiento: 200 unidades en pasillo sin atravesarse")
	var started := Time.get_ticks_msec()
	var result := _scenario(2027, UNIT_COUNT)
	var elapsed := Time.get_ticks_msec() - started
	var state: GameState = result["state"]
	var arrived := 0
	var advanced := 0
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.has_path():
			arrived += 1
		if entity.position.x.raw > 40000:
			advanced += 1
	t.eq(state.alive_entity_count(), UNIT_COUNT, "las 200 unidades siguen vivas")
	t.ok(arrived >= UNIT_COUNT - 6, "al menos 194 unidades terminaron su ruta (%d)" % arrived)
	t.ok(advanced >= UNIT_COUNT - 2, "casi todas cruzaron el pasillo (%d)" % advanced)
	t.eq(_overlapping_pairs(state), 0, "ninguna pareja de unidades se solapa")
	t.ok(elapsed < 45000, "la simulación de 900 ticks terminó en menos de 45 s (%d ms)" % elapsed)

	t.begin("Movimiento: el conjunto es determinista")
	var second := _scenario(2027, 40)
	var first_small := _scenario(2027, 40)
	t.eq(first_small["hash"], second["hash"], "dos ejecuciones producen el mismo hash")
