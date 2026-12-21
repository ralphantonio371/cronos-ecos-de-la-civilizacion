extends RefCounted

## Pruebas de serialización, validación y orden de comandos.


static func _build_state() -> GameState:
	var state := GameState.new()
	state.reset(1)
	state.add_player(1, "Uno")
	state.add_player(2, "Dos")
	state.spawn_entity(1, &"infanteria", FixedVec2.from_ints(0, 0), FixedVec2.new(), 100)
	return state


static func run(t: TestContext) -> void:
	t.begin("Comandos: ida y vuelta de movimiento")
	var command := MoveEntityCommand.new()
	command.player_id = 1
	command.tick = 50
	command.sequence = 3
	command.entity_id = 1
	command.target = FixedVec2.from_ints(10, -4)
	var encoded := CommandCodec.encode(command)
	var decoded := CommandCodec.decode(encoded)
	t.ok(decoded is MoveEntityCommand, "se decodifica como MoveEntityCommand")
	var move := decoded as MoveEntityCommand
	t.eq(move.player_id, 1, "jugador conservado")
	t.eq(move.tick, 50, "tick conservado")
	t.eq(move.sequence, 3, "secuencia conservada")
	t.eq(move.entity_id, 1, "entidad conservada")
	t.ok(move.target.equals(FixedVec2.from_ints(10, -4)), "objetivo conservado")

	t.begin("Comandos: validación de propiedad")
	var state := _build_state()
	var valid := MoveEntityCommand.new()
	valid.player_id = 1
	valid.entity_id = 1
	t.ok(valid.validate(state), "el dueño puede mover su entidad")
	var invalid := MoveEntityCommand.new()
	invalid.player_id = 2
	invalid.entity_id = 1
	t.ok(not invalid.validate(state), "otro jugador no puede mover esa entidad")
	var missing := MoveEntityCommand.new()
	missing.player_id = 1
	missing.entity_id = 999
	t.ok(not missing.validate(state), "una entidad inexistente no valida")

	t.begin("Comandos: orden determinista en la cola")
	var queue := CommandQueue.new()
	for player_id: int in [2, 1]:
		for sequence: int in [2, 1]:
			var queued := StopEntityCommand.new()
			queued.player_id = player_id
			queued.sequence = sequence
			queue.schedule(queued, 10)
	var batch := queue.pop_for_tick(10)
	t.eq(batch.size(), 4, "se recuperan los cuatro comandos")
	var ordered := true
	for index: int in range(batch.size() - 1):
		var first: GameCommand = batch[index]
		var second: GameCommand = batch[index + 1]
		if first.player_id > second.player_id:
			ordered = false
		elif first.player_id == second.player_id and first.sequence > second.sequence:
			ordered = false
	t.ok(ordered, "orden por jugador y secuencia")
	t.eq(queue.pop_for_tick(10).size(), 0, "la cola se vacía al consumir el tick")
