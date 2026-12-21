extends RefCounted

## Prueba de determinismo: dos ejecuciones con la misma semilla y los mismos
## comandos deben producir el mismo hash. Es el criterio bloqueante de la Fase 1.

const TICK_COUNT: int = 10000
const PLAYER_COUNT: int = 8
const ENTITIES_PER_PLAYER: int = 4


static func _run_scenario(seed_value: int) -> Dictionary:
	var state := GameState.new()
	state.reset(seed_value)
	var rng := DeterministicRng.new(seed_value, 99)
	for player_id: int in range(1, PLAYER_COUNT + 1):
		state.add_player(player_id, "Jugador %d" % player_id)
		for _i: int in range(ENTITIES_PER_PLAYER):
			var position := FixedVec2.from_ints(rng.next_int(64), rng.next_int(64))
			var velocity := FixedVec2.from_raw(
				rng.next_fixed_signed().raw,
				rng.next_fixed_signed().raw
			)
			state.spawn_entity(player_id, &"infanteria", position, velocity, 100)

	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(MovementSystem.new())

	var command_rng := DeterministicRng.new(seed_value, 7)
	var sequence := 0
	for command_tick: int in range(100, TICK_COUNT, 500):
		var entity_id := command_rng.next_range(1, state.next_entity_id - 1)
		var entity: SimEntity = state.get_entity(entity_id)
		var command := MoveEntityCommand.new()
		command.player_id = entity.owner_id
		command.tick = command_tick
		command.sequence = sequence
		command.entity_id = entity_id
		command.target = FixedVec2.from_ints(command_rng.next_int(64), command_rng.next_int(64))
		loop.command_queue.schedule(command, command_tick)
		sequence += 1

	loop.advance_ticks(TICK_COUNT)

	var result := {
		"hash": state.compute_hash(),
		"tick": state.tick,
		"entities": state.entities.size(),
		"last_hash": state.last_hash,
	}
	loop.free()
	return result


static func run(t: TestContext) -> void:
	t.begin("Determinismo: misma semilla, mismo resultado")
	var started := Time.get_ticks_msec()
	var first := _run_scenario(20261221)
	var second := _run_scenario(20261221)
	var elapsed := Time.get_ticks_msec() - started
	t.eq(first["hash"], second["hash"], "el hash final coincide en dos ejecuciones")
	t.eq(first["tick"], second["tick"], "el número de ticks coincide")
	t.eq(first["tick"], TICK_COUNT, "se ejecutaron los 10 000 ticks")
	t.eq(first["entities"], PLAYER_COUNT * ENTITIES_PER_PLAYER, "todas las entidades siguen vivas")
	t.ok(elapsed < 60000, "la prueba terminó en menos de 60 s (tomó %d ms)" % elapsed)

	t.begin("Determinismo: semillas distintas divergen")
	var third := _run_scenario(20261222)
	t.ne(first["hash"], third["hash"], "una semilla distinta produce otro estado")

	t.begin("Determinismo: el tick final es coherente")
	t.eq(first["last_hash"], first["hash"], "el último hash periódico coincide con el final")
