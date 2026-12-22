extends SceneTree

## Prueba de larga duración del multijugador: ocho clientes simulados durante
## treinta minutos de partida (36 000 ticks a 20 Hz). No forma parte de la suite
## rápida porque tarda varios minutos; se ejecuta a mano:
##
## godot --headless --path game --script res://tests/soak_network.gd
##
## Comprueba en cada corte de hash que los ocho mundos coinciden y que ninguna
## sesión detecta desincronización. Devuelve código 0 si todo va bien.

const PLAYER_COUNT: int = 8
const TICKS: int = 36000
const INPUT_DELAY: int = 3
const CIVS := [
	&"egipcios", &"romanos", &"griegos", &"chinos",
	&"mayas", &"mongoles", &"japoneses", &"zulues",
]


static func _config() -> MatchConfig:
	var config := MatchConfig.new()
	config.seed_value = 20261222
	config.map_width = 48
	config.map_height = 48
	for index: int in range(PLAYER_COUNT):
		config.add_player(index + 1, "Jugador %d" % (index + 1), CIVS[index])
	return config


static func _first_unit(state: GameState, player_id: int) -> int:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id == player_id and not entity.is_building:
			return entity_id
	return 0


func _initialize() -> void:
	var config := _config()
	var sessions := {}
	var worlds := {}
	for player_id: int in range(1, PLAYER_COUNT + 1):
		var session := LockstepSession.new()
		session.setup(player_id, range(1, PLAYER_COUNT + 1), INPUT_DELAY)
		sessions[player_id] = session
		var built := MatchBuilder.build(config)
		var loop := GameLoop.new()
		loop.setup(built[&"state"])
		loop.add_system(MovementSystem.new())
		worlds[player_id] = {
			&"state": built[&"state"],
			&"loop": loop,
			&"unit": _first_unit(built[&"state"], player_id),
		}
	var started := Time.get_ticks_msec()
	var desyncs := 0
	var hash_mismatches := 0
	for tick: int in range(TICKS):
		for player_id: int in range(1, PLAYER_COUNT + 1):
			var session: LockstepSession = sessions[player_id]
			session.ensure_local_tick(tick)
			# Cada jugador mueve una unidad cada cierto tiempo, suficiente para
			# que el estado cambie sin convertir la prueba en una batalla.
			if tick % 53 == player_id:
				var move := MoveEntityCommand.new()
				move.entity_id = int(worlds[player_id][&"unit"])
				move.target = FixedVec2.from_ints(12 + player_id * 2, 24 + (tick % 3))
				session.queue_local(move)
		for player_id: int in range(1, PLAYER_COUNT + 1):
			var session: LockstepSession = sessions[player_id]
			var payload := session.take_local_batch(tick)
			if payload.is_empty():
				continue
			var batch_data := NetPacket.decode_command_batch(payload)
			for target_id: int in range(1, PLAYER_COUNT + 1):
				if target_id == player_id:
					continue
				(sessions[target_id] as LockstepSession).receive_batch(
					player_id, tick, batch_data.get(&"commands", [])
				)
		for player_id: int in range(1, PLAYER_COUNT + 1):
			var loop: GameLoop = worlds[player_id][&"loop"]
			for command: GameCommand in (sessions[player_id] as LockstepSession).take_commands(tick):
				loop.command_queue.schedule(command, tick)
			loop.advance_ticks(1)
			(sessions[player_id] as LockstepSession).mark_executed(tick)
		var check_tick := tick + 1
		if (sessions[1] as LockstepSession).should_hash(check_tick):
			var hashes := {}
			for player_id: int in range(1, PLAYER_COUNT + 1):
				var value: int = (worlds[player_id][&"state"] as GameState).compute_hash()
				hashes[player_id] = value
				(sessions[player_id] as LockstepSession).report_local_hash(check_tick, value)
			var reference: int = hashes[1]
			for player_id: int in range(1, PLAYER_COUNT + 1):
				if int(hashes[player_id]) != reference:
					hash_mismatches += 1
				for other_id: int in range(1, PLAYER_COUNT + 1):
					if other_id == player_id:
						continue
					(sessions[player_id] as LockstepSession).receive_hash(
						other_id, check_tick, int(hashes[other_id])
					)
				if not (sessions[player_id] as LockstepSession).desyncs.is_empty():
					desyncs += 1
		if tick > 0 and tick % 4000 == 0:
			print("  ... tick %d de %d" % [tick, TICKS])
	var elapsed_ms := Time.get_ticks_msec() - started
	print("Soada de red: %d ticks, %d clientes, %d ms" % [TICKS, PLAYER_COUNT, elapsed_ms])
	print("  desincronizaciones detectadas: %d" % desyncs)
	print("  cortes de hash con diferencias: %d" % hash_mismatches)
	var final_hashes := {}
	for player_id: int in range(1, PLAYER_COUNT + 1):
		final_hashes[(worlds[player_id][&"state"] as GameState).compute_hash()] = true
	print("  hashes finales distintos: %d" % final_hashes.size())
	var ok := desyncs == 0 and hash_mismatches == 0 and final_hashes.size() == 1
	print("RESULTADO: %s" % ("OK" if ok else "FALLOS"))
	quit(0 if ok else 1)
