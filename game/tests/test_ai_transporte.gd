extends RefCounted

## La IA lleva tropas en barco hasta un edificio rival que no se alcanza por tierra
## (docs/31 §10). Un canal separa las dos islas: con transporte el ejército cruza y
## ataca el centro urbano rival; sin transporte no sale de su isla.

const TICKS: int = 2600
const SEED_VALUE: int = 808080
const CHANNEL_FIRST_X: int = 20
const CHANNEL_LAST_X: int = 23
const FAR_SHORE_X: int = 24


static func _raw_at(state: GameState, x: int, y: int) -> FixedVec2:
	var center := state.map.world_center_raw(state.map.index(x, y))
	return FixedVec2.from_raw(center.x, center.y)


## Dos islas separadas por un canal de agua de lado a lado del mapa.
static func _state(with_ferry: bool) -> Dictionary:
	var state := GameState.new()
	state.reset(SEED_VALUE)
	var map := MapDef.new(48, 48)
	for y: int in range(48):
		for x: int in range(CHANNEL_FIRST_X, CHANNEL_LAST_X + 1):
			map.set_cell(x, y, MapDef.Terrain.AGUA, false)
	map.recompute_checksum()
	state.set_map(map)
	var player := state.add_player(1, "IA")
	player.civilization = &"egipcios"
	player.era = 1
	var rival := state.add_player(2, "Rival")
	rival.civilization = &"egipcios"
	rival.era = 1
	Spawner.spawn_building(state, 2, &"centro_urbano", _raw_at(state, 30, 24))
	for index: int in range(4):
		Spawner.spawn_unit(state, 1, &"espadachin", _raw_at(state, 15 + (index & 1), 22 + index))
	var ferry_id := 0
	if with_ferry:
		var ferry := Spawner.spawn_unit(state, 1, &"canoa", _raw_at(state, CHANNEL_FIRST_X, 24))
		ferry_id = ferry.id
	var layer := PackedByteArray()
	layer.resize(map.cell_count())
	layer.fill(1)
	state.explored[1] = layer
	return {&"state": state, &"ferry_id": ferry_id}


static func _brain() -> AIPlayer:
	var brain := AIPlayer.new()
	brain.setup(1, &"normal")
	brain.era_enabled = false
	brain.scout_enabled = false
	brain.attack_threshold = 2
	return brain


static func _run(with_ferry: bool) -> Dictionary:
	var built := _state(with_ferry)
	var state: GameState = built[&"state"]
	var ferry_id: int = built[&"ferry_id"]
	var brain := _brain()
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(MovementSystem.new())
	loop.add_system(GatherSystem.new())
	loop.add_system(ProductionSystem.new())
	loop.add_system(CombatSystem.new())
	loop.add_system(VisionSystem.new())
	loop.add_system(EraSystem.new())
	loop.add_system(ResearchSystem.new())
	var carried := false
	var landed := false
	for _tick: int in range(TICKS):
		for command: GameCommand in brain.think(state):
			if command.validate(state):
				loop.command_queue.schedule(command, command.tick)
		loop.advance_ticks(1)
		if ferry_id != 0 and state.cargo_count(ferry_id) > 0:
			carried = true
		if not landed and _any_on_far_shore(state, 1):
			landed = true
	return {&"state": state, &"carried": carried, &"landed": landed}


static func _any_on_far_shore(state: GameState, owner_id: int) -> bool:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id != owner_id or entity.is_building or not entity.is_alive():
			continue
		var cell := state.map.cell_at_raw(entity.position.x.raw, entity.position.y.raw)
		if cell >= 0 and state.map.cell_x(cell) >= FAR_SHORE_X:
			return true
	return false


static func _rival_center(state: GameState) -> SimEntity:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id == 2 and entity.type_id == &"centro_urbano":
			return entity
	return null


static func run(t: TestContext) -> void:
	t.begin("IA transporte: sin barco el ejército no cruza el canal")
	var without := _run(false)
	t.ok(not bool(without[&"landed"]), "sin transporte las tropas se quedan en su isla")

	t.begin("IA transporte: con barco sube tropas, cruza y ataca al rival")
	var with_ferry := _run(true)
	t.ok(bool(with_ferry[&"carried"]), "la IA sube tropas al transporte")
	t.ok(bool(with_ferry[&"landed"]), "las tropas llegan a la isla rival")
	var center := _rival_center(with_ferry[&"state"])
	t.ok(center == null or center.hp < center.max_hp, "el ejército daña el centro urbano rival")
