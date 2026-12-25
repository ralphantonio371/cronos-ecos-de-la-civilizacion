extends RefCounted

## Regresión del aldeano que se queda parado con la carga encima.
##
## Cuando un nodo se agotaba mientras el aldeano llevaba recursos, la tarea se
## limpiaba a IDLE pero la carga se conservaba. El sistema de recolección solo
## atiende tareas GATHER y RETURN, así que ese aldeano no volvía a depositar
## nunca, y la IA lo ignoraba porque cualquier unidad con carga se daba por
## «volviendo». Medido en la prueba de larga duración: 39 aldeanos parados, todos
## con carga, y tramos de 2000 ticks sin una sola orden.
##
## La prueba agota un nodo con el aldeano cargando y exige que devuelva la carga
## al centro urbano en lugar de quedarse idle.

const MAP_SIZE: int = 48
const TICKS_TO_SPAWN: int = 400
const TICKS_TO_DEPOSIT: int = 3000


static func run(t: TestContext) -> void:
	t.begin("Recolección: el aldeano que agota el nodo devuelve la carga")
	var config := MatchConfig.new()
	config.seed_value = 424242
	config.map_width = MAP_SIZE
	config.map_height = MAP_SIZE
	config.add_player(1, "Prueba", &"romanos", false, &"normal")
	var built := MatchBuilder.build(config)
	t.ok(not built.is_empty(), "la partida de prueba se construye")
	if built.is_empty():
		return
	var state: GameState = built[&"state"]
	var player := state.get_player(1)
	for key: StringName in PlayerState.RESOURCE_KEYS:
		player.set_resource(key, 2000)
	var town := _town_center(state, 1)
	t.ok(town != null, "el jugador empieza con centro urbano")
	if town == null:
		return
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(MovementSystem.new())
	loop.add_system(ProductionSystem.new())
	loop.add_system(GatherSystem.new())
	var train := TrainUnitCommand.new()
	train.player_id = 1
	train.tick = 0
	train.building_id = town.id
	train.unit_id = &"aldeano"
	if train.validate(state):
		loop.command_queue.schedule(train, 0)
	loop.advance_ticks(TICKS_TO_SPAWN)
	var villager := _newest_villager(state, 1)
	t.ok(villager != null, "hay un aldeano para la prueba")
	if villager == null:
		return
	var node := _nearest_node(state, town)
	t.ok(node != null, "el mapa tiene un nodo de recurso cerca")
	if node == null:
		return
	var standing := _walkable_neighbor(state, node)
	t.ok(standing >= 0, "el nodo tiene una celda transitable al lado")
	if standing < 0:
		return
	# Aldeano junto al nodo, con una unidad ya recolectada y el nodo a punto de
	# agotarse: el siguiente tick quita el nodo de la simulación.
	var center := state.map.world_center_raw(standing)
	villager.position = FixedVec2.from_raw(center.x, center.y)
	villager.clear_path()
	villager.task = SimEntity.Task.GATHER
	villager.gather_target_id = node.id
	villager.gather_progress = 0
	villager.gather_ticks_per_unit = 1
	villager.carry_capacity = 5
	villager.carry_kind = node.resource_kind
	villager.carry_amount = 1
	node.resource_amount = 1
	var carried: int = villager.carry_amount
	var kind: StringName = villager.carry_kind
	var before: int = player.get_resource(kind)

	loop.advance_ticks(2)
	t.ok(state.get_entity(node.id) == null, "el nodo agotado desaparece del estado")
	t.eq(villager.carry_amount, carried + 1, "el aldeano conserva la carga recogida")
	t.ok(
		villager.task == SimEntity.Task.RETURN,
		"el aldeano vuelve a depositar en vez de quedarse parado cargando"
	)

	loop.advance_ticks(TICKS_TO_DEPOSIT)
	t.eq(villager.carry_amount, 0, "el aldeano entrega la carga")
	t.eq(
		player.get_resource(kind),
		before + carried + 1,
		"el jugador recibe exactamente lo que el aldeano llevaba"
	)


static func _town_center(state: GameState, player_id: int) -> SimEntity:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id != player_id or not entity.is_building or not entity.is_alive():
			continue
		if entity.type_id == &"centro_urbano":
			return entity
	return null


static func _newest_villager(state: GameState, player_id: int) -> SimEntity:
	var found: SimEntity = null
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id != player_id or not entity.is_alive() or entity.is_building:
			continue
		var def := GameData.unit(entity.type_id)
		if def == null or not def.can_gather:
			continue
		if entity.task != SimEntity.Task.IDLE:
			continue
		found = entity
	return found


static func _nearest_node(state: GameState, from: SimEntity) -> SimEntity:
	var best: SimEntity = null
	var best_distance := 0
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_alive() or entity.resource_kind == &"" or entity.resource_amount <= 0:
			continue
		var distance := _distance_sq(entity, from)
		if best == null or distance < best_distance:
			best = entity
			best_distance = distance
	return best


static func _walkable_neighbor(state: GameState, node: SimEntity) -> int:
	if state.map == null:
		return -1
	var cell := state.map.cell_at_raw(node.position.x.raw, node.position.y.raw)
	if cell < 0:
		return -1
	var x := state.map.cell_x(cell)
	var y := state.map.cell_y(cell)
	for offset: Vector2i in [
		Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0),
	]:
		var nx := x + offset.x
		var ny := y + offset.y
		if nx < 0 or ny < 0 or nx >= state.map.width or ny >= state.map.height:
			continue
		var index := state.map.index(nx, ny)
		if state.map.is_walkable_index(index):
			return index
	return -1


static func _distance_sq(a: SimEntity, b: SimEntity) -> int:
	var dx: int = a.position.x.raw - b.position.x.raw
	var dy: int = a.position.y.raw - b.position.y.raw
	return dx * dx + dy * dy
