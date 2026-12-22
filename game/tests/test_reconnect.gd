extends RefCounted

## Pruebas de la reconexión: el anfitrión archiva los lotes ya ejecutados y un
## cliente que vuelve los repite sin red hasta alcanzar el mismo tick y el mismo
## hash. También se comprueba que un historial truncado se rechaza entero.

const TARGET_TICK: int = 40
const TOTAL_TICKS: int = 80


static func run(t: TestContext) -> void:
	t.begin("Reconexión: repetición del historial hasta el mismo hash")
	var config := _config(2, 909, 48)
	var host_match := NetworkMatch.new()
	var client_match := NetworkMatch.new()
	t.ok(host_match.setup(config, 1), "el anfitrión construye el mundo")
	t.ok(client_match.setup(config, 2), "el cliente construye el mundo")
	var history: Dictionary = {}
	var hash_at_target := 0
	var unit_host := _first_unit(host_match.state, 1)
	for tick: int in range(TOTAL_TICKS):
		host_match.prepare_tick(tick)
		client_match.prepare_tick(tick)
		if tick == 20:
			var move := MoveEntityCommand.new()
			move.entity_id = unit_host
			move.target = FixedVec2.from_ints(18, 22)
			host_match.queue_command(move)
		var host_packet := host_match.outbound_batch(tick)
		var client_packet := client_match.outbound_batch(tick)
		if not host_packet.is_empty():
			client_match.receive_packet(1, host_packet)
		if not client_packet.is_empty():
			host_match.receive_packet(2, client_packet)
		t.ok(host_match.advance_one_tick(), "el anfitrión avanza el tick %d" % tick)
		t.ok(client_match.advance_one_tick(), "el cliente avanza el tick %d" % tick)
		history[tick] = {1: host_packet, 2: client_packet}
		if tick == TARGET_TICK - 1:
			hash_at_target = client_match.state.compute_hash()

	var source := NetworkSession.new()
	source._history = history
	var blob := source._build_history_blob(TARGET_TICK)
	t.ok(blob.size() > 0, "el historial se serializa")
	t.eq(_ticks_in_blob(blob), TARGET_TICK, "el historial contiene todos los ticks pedidos")

	var resumed := NetworkMatch.new()
	t.ok(resumed.setup(config, 2), "el cliente reconectado construye el mundo desde la configuración")
	var session := NetworkSession.new()
	session.local_player_id = 2
	session.network_match = resumed
	session._resync_target = TARGET_TICK
	session._resync_buffer = blob
	session._finish_resync()
	t.eq(session.last_error, "", "la repetición termina sin errores")
	t.ok(session.started, "la sesión reconectada queda lista para jugar")
	t.eq(resumed.state.tick, TARGET_TICK, "el cliente reconectado alcanza el tick del anfitrión")
	t.eq(resumed.state.compute_hash(), hash_at_target, "el hash reconstruido coincide con el original")
	t.eq(session._last_resync_hash, hash_at_target, "la sesión guarda el hash de la reconexión")
	t.eq(resumed.desync_ticks.size(), 0, "la reconstrucción no registra desincronizaciones")

	t.begin("Reconexión: un historial truncado se rechaza sin tocar el estado")
	var broken_match := NetworkMatch.new()
	t.ok(broken_match.setup(config, 2), "el cliente construye su mundo para la prueba negativa")
	var broken := NetworkSession.new()
	broken.local_player_id = 2
	broken.network_match = broken_match
	broken._resync_target = TARGET_TICK
	broken._resync_buffer = blob.slice(0, blob.size() / 2)
	broken._finish_resync()
	t.ok(not broken.started, "una reconexión incompleta no arranca la partida")
	t.ok(not broken.last_error.is_empty(), "se informa del historial incompleto")
	t.ok(broken_match.state.tick < TARGET_TICK, "el mundo no llega al tick objetivo con datos truncados")

	t.begin("Reconexión: un historial con un lote ajeno se rechaza")
	var foreign_match := NetworkMatch.new()
	t.ok(foreign_match.setup(config, 2), "el cliente construye su mundo para el lote ajeno")
	var bad_blob := _blob_with_swapped_player(history, 5)
	var foreign := NetworkSession.new()
	foreign.local_player_id = 2
	foreign.network_match = foreign_match
	foreign._resync_target = TARGET_TICK
	foreign._resync_buffer = bad_blob
	foreign._finish_resync()
	t.ok(not foreign.started, "un lote con jugador cambiado no se acepta")
	t.ok(not foreign.last_error.is_empty(), "se informa del lote inválido")
	source.free()
	session.free()
	broken.free()
	foreign.free()


static func _config(count: int, seed_value: int, size: int) -> MatchConfig:
	var config := MatchConfig.new()
	config.seed_value = seed_value
	config.map_width = size
	config.map_height = size
	var civs: Array = [&"egipcios", &"romanos", &"griegos", &"persas"]
	for index: int in range(count):
		config.add_player(index + 1, "Jugador %d" % (index + 1), civs[index % civs.size()])
	return config


static func _first_unit(state: GameState, player_id: int) -> int:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id == player_id and not entity.is_building and entity.is_alive():
			return entity_id
	return 0


static func _ticks_in_blob(blob: PackedByteArray) -> int:
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = blob
	var ticks := 0
	while buffer.get_available_bytes() > 0:
		var count := buffer.get_8()
		for _index: int in range(count):
			buffer.get_8()
			var size := buffer.get_32()
			buffer.get_data(size)
		ticks += 1
	return ticks


static func _blob_with_swapped_player(history: Dictionary, tick_to_break: int) -> PackedByteArray:
	## Reconstruye el historial cambiando el identificador de un lote sin
	## reordenarlo, que es justo lo que un cliente no debe aceptar.
	var buffer := StreamPeerBuffer.new()
	for tick: int in range(TARGET_TICK):
		var by_tick: Dictionary = history.get(tick, {})
		var ids: Array = by_tick.keys()
		ids.sort()
		buffer.put_8(ids.size())
		for player_id: int in ids:
			var payload: PackedByteArray = by_tick[player_id]
			var written_id := player_id
			if tick == tick_to_break and player_id == 1:
				written_id = 2
			buffer.put_8(written_id)
			buffer.put_32(payload.size())
			buffer.put_data(payload)
	return buffer.data_array
