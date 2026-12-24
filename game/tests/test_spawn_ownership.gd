extends RefCounted

## Regresión de propiedad de posición al crear entidades.
##
## `FixedVec2` es RefCounted y la producción entregaba la posición del edificio
## tal cual, así que la unidad nueva y su centro urbano compartían el mismo
## vector: al caminar la unidad, el edificio se movía con ella. Medido en el
## banco de balance, ese arrastre sacaba al centro urbano de su base y hundía la
## economía de la partida entera. Esta prueba entrena un aldeano de verdad, lo
## manda lejos y comprueba que el edificio no se mueve ni un raw.

const MAP_SIZE: int = 48
const TICKS_TO_SPAWN: int = 400
const TICKS_TO_WALK: int = 200


static func run(t: TestContext) -> void:
	t.begin("Producción: la unidad nueva no arrastra al edificio")
	var config := MatchConfig.new()
	config.seed_value = 31337
	config.map_width = MAP_SIZE
	config.map_height = MAP_SIZE
	config.add_player(1, "Prueba", &"romanos", false, &"normal")
	var built := MatchBuilder.build(config)
	t.ok(not built.is_empty(), "la partida de prueba se construye")
	var state: GameState = built[&"state"]
	var player := state.get_player(1)
	for key: StringName in PlayerState.RESOURCE_KEYS:
		player.set_resource(key, 2000)
	var town := _town_center(state, 1)
	t.ok(town != null, "el jugador empieza con centro urbano")
	if town == null:
		return
	var town_x := town.position.x.raw
	var town_y := town.position.y.raw
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(MovementSystem.new())
	loop.add_system(ProductionSystem.new())
	var train := TrainUnitCommand.new()
	train.player_id = 1
	train.tick = 0
	train.building_id = town.id
	train.unit_id = &"aldeano"
	t.ok(train.validate(state), "la orden de entrenar valida")
	loop.command_queue.schedule(train, 0)
	loop.advance_ticks(TICKS_TO_SPAWN)
	var newcomer := _newest_villager(state, 1)
	t.ok(newcomer != null, "el aldeano nuevo aparece")
	if newcomer == null:
		return
	t.ok(
		newcomer.position != town.position,
		"el aldeano nuevo no comparte el objeto de posición del edificio"
	)
	var start_x := newcomer.position.x.raw
	var start_y := newcomer.position.y.raw
	var move := MoveToCommand.new()
	move.player_id = 1
	move.tick = state.tick
	move.entity_id = newcomer.id
	move.target_cell = _far_cell(state, town)
	if move.validate(state):
		loop.command_queue.schedule(move, state.tick)
	loop.advance_ticks(TICKS_TO_WALK)
	var walked := absi(newcomer.position.x.raw - start_x) + absi(newcomer.position.y.raw - start_y)
	t.ok(walked > 0, "el aldeano se mueve de verdad al recibir la orden")
	t.eq(town.position.x.raw, town_x, "el centro urbano conserva su x")
	t.eq(town.position.y.raw, town_y, "el centro urbano conserva su y")


static func _town_center(state: GameState, player_id: int) -> SimEntity:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id != player_id or not entity.is_building or not entity.is_alive():
			continue
		if entity.type_id == &"centro_urbano":
			return entity
	return null


static func _newest_villager(state: GameState, player_id: int) -> SimEntity:
	var newest: SimEntity = null
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id != player_id or entity.is_building or not entity.is_alive():
			continue
		if entity.type_id != &"aldeano":
			continue
		if newest == null or entity.id > newest.id:
			newest = entity
	return newest


## Celda transitable lo más lejos posible del centro, para que el paseo sea real.
static func _far_cell(state: GameState, town: SimEntity) -> int:
	var best := -1
	var best_distance := -1
	for cell: int in range(state.map.cell_count()):
		if not state.map.is_walkable_index(cell):
			continue
		var center := state.map.world_center_raw(cell)
		var dx := center.x - town.position.x.raw
		var dy := center.y - town.position.y.raw
		var distance := dx * dx + dy * dy
		if distance > best_distance:
			best_distance = distance
			best = cell
	return best
