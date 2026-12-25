extends RefCounted

## Prueba de regresión del ejército de la IA (fase 13, bloque 2).
##
## La IA elegía solo la unidad militar de mejor puntuación. Cuando esa unidad era
## una de legado que el jugador aún no podía pagar, la validación fallaba y no se
## producía nada: el ejército se quedaba congelado en dos unidades para siempre y
## ninguna partida podía resolverse. Ahora prueba las candidatas en orden.

const SEED_VALUE := 700000
const MAP_SIZE := 32
const TICKS := 4000


static func _run_match() -> Dictionary:
	var config := MatchConfig.new()
	config.seed_value = SEED_VALUE
	config.map_width = MAP_SIZE
	config.map_height = MAP_SIZE
	for index: int in range(2):
		config.add_player(index + 1, "Jugador %d" % (index + 1), &"egipcios", false, &"normal")
	var built := MatchBuilder.build(config)
	var loop := GameLoop.new()
	loop.setup(built[&"state"])
	loop.add_system(MovementSystem.new())
	loop.add_system(GatherSystem.new())
	loop.add_system(ProductionSystem.new())
	loop.add_system(CombatSystem.new())
	loop.add_system(VisionSystem.new())
	loop.add_system(EraSystem.new())
	loop.add_system(ResearchSystem.new())
	var state: GameState = built[&"state"]
	var brains := {}
	for player_id: int in range(1, 3):
		var brain := AIPlayer.new()
		brain.setup(player_id, &"normal")
		brains[player_id] = brain
	for _tick: int in range(TICKS):
		for player_id: int in brains.keys():
			for command: GameCommand in brains[player_id].think(state):
				if command.validate(state):
					loop.command_queue.schedule(command, command.tick)
		loop.advance_ticks(1)
	var army := {}
	for player_id: int in brains.keys():
		army[player_id] = _military_count(state, player_id)
	return {&"state": state, &"army": army}


static func _military_count(state: GameState, player_id: int) -> int:
	var total := 0
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id != player_id or not entity.is_alive() or entity.is_building:
			continue
		var def := GameData.unit(entity.type_id)
		if def == null or def.can_gather or entity.attack <= 0:
			continue
		total += 1
	return total


static func run(t: TestContext) -> void:
	t.begin("IA: forma ejército aunque la unidad de legado sea inasequible")
	var result := _run_match()
	var army: Dictionary = result[&"army"]
	for player_id: int in army.keys():
		t.ok(
			int(army[player_id]) >= 3,
			"el jugador %d forma ejército pese a la unidad de legado inasequible (militar=%d)"
			% [player_id, int(army[player_id])],
		)
	var state: GameState = result[&"state"]
	t.eq(state.tick, TICKS, "la partida avanza los ticks pedidos")
