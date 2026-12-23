extends RefCounted

## Pruebas de la Fase 7: formato binario de paquetes, sala de espera, bloqueo
## determinista con hashes y descubrimiento en red local. La simulación se
## ejecuta de verdad en dos clientes simulados para comprobar que el mismo flujo
## de comandos produce el mismo hash, que es lo que sostiene el multijugador.

const TICKS: int = 300
const INPUT_DELAY: int = 3


static func _build_state(seed_value: int) -> Dictionary:
	var state := GameState.new()
	state.reset(seed_value)
	var map := MapDef.new(32, 32)
	map.recompute_checksum()
	state.set_map(map)
	var units := {}
	for player_id: int in [1, 2]:
		state.add_player(player_id, "Jugador %d" % player_id)
		var player := state.get_player(player_id)
		for key: StringName in [&"food", &"wood", &"stone", &"gold"]:
			player.set_resource(key, 1000)
		var cell := map.index(6 + player_id * 4, 16)
		var center := map.world_center_raw(cell)
		Spawner.spawn_building(state, player_id, &"centro_urbano", FixedVec2.from_raw(center.x, center.y))
		var unit_cell := map.index(6 + player_id * 4, 20)
		var unit_center := map.world_center_raw(unit_cell)
		var unit := Spawner.spawn_unit(state, player_id, &"guerrero", FixedVec2.from_raw(unit_center.x, unit_center.y))
		units[player_id] = unit.id
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(MovementSystem.new())
	return {"state": state, "loop": loop, "units": units, "map": map}


static func run(t: TestContext) -> void:
	t.begin("Red: los secretos de sesión no viajan en claro")
	var password_id := SessionSecrets.digest(SessionSecrets.PURPOSE_PASSWORD, "secreta")
	var token_id := SessionSecrets.digest(SessionSecrets.PURPOSE_RECONNECT, "token-local")
	t.eq(password_id.length(), 64, "la contraseña se resume en SHA-256")
	t.ok(password_id != "secreta", "el verificador no contiene la contraseña")
	t.ok(token_id != "token-local", "el token tampoco viaja en claro")
	t.eq(password_id, SessionSecrets.digest(SessionSecrets.PURPOSE_PASSWORD, "secreta"), "el verificador es estable")
	t.ok(password_id != token_id, "el mismo secreto no se reutiliza entre campos")
	t.eq(SessionSecrets.digest(SessionSecrets.PURPOSE_PASSWORD, ""), "", "un secreto vacío no genera verificador")

	t.begin("Red: los lotes de comandos sobreviven al viaje binario")
	var wire_command := MoveEntityCommand.new()
	wire_command.player_id = 1
	wire_command.tick = 42
	wire_command.sequence = 7
	wire_command.entity_id = 3
	wire_command.target = FixedVec2.from_raw(12000, 34000)
	var batch := NetPacket.encode_command_batch(1, 42, [wire_command])
	var decoded := NetPacket.decode_command_batch(batch)
	t.eq(int(decoded.get(&"player_id", 0)), 1, "el lote conserva el jugador")
	t.eq(int(decoded.get(&"tick", 0)), 42, "el lote conserva el tick")
	var decoded_commands: Array = decoded.get(&"commands", [])
	t.eq(decoded_commands.size(), 1, "el lote conserva la cantidad de comandos")
	if decoded_commands.size() == 1:
		var copy: MoveEntityCommand = decoded_commands[0]
		t.eq(copy.entity_id, 3, "el comando conserva la entidad")
		t.eq(copy.sequence, 7, "el comando conserva la secuencia")
		t.eq(copy.target.x.raw, 12000, "el comando conserva la posición")
	t.eq(NetPacket.peek_kind(batch), NetPacket.Kind.COMMANDS, "el tipo de paquete se reconoce")

	t.begin("Red: los paquetes malformados se descartan")
	t.ok(NetPacket.decode_command_batch(PackedByteArray()).is_empty(), "un lote vacío no se interpreta")
	t.ok(NetPacket.decode_command_batch(batch.slice(0, batch.size() - 3)).is_empty(), "un lote truncado se rechaza")
	var foreign := MoveEntityCommand.new()
	foreign.player_id = 2
	foreign.tick = 5
	foreign.sequence = 0
	foreign.entity_id = 3
	foreign.target = FixedVec2.zero()
	var spoofed := NetPacket.encode_command_batch(1, 5, [foreign])
	t.ok(NetPacket.decode_command_batch(spoofed).is_empty(), "no se aceptan comandos firmados por otro jugador")
	var corrupt := batch.duplicate()
	corrupt[0] = 99
	t.ok(NetPacket.decode_command_batch(corrupt).is_empty(), "una versión distinta se rechaza")
	t.eq(NetPacket.peek_kind(corrupt), 0, "una cabecera inválida no declara tipo")

	t.begin("Red: los hashes y el chat también viajan")
	var hash_packet := NetPacket.encode_hash(2, 200, 1234567, 20)
	var hash_decoded := NetPacket.decode_hash(hash_packet)
	t.eq(int(hash_decoded.get(&"hash", 0)), 1234567, "el hash llega intacto")
	t.eq(int(hash_decoded.get(&"tick_rate", 0)), 20, "la frecuencia de tick llega intacta")
	var chat := NetPacket.encode_chat(3, "hola equipo")
	var chat_decoded := NetPacket.decode_chat(chat)
	t.eq(String(chat_decoded.get(&"text", "")), "hola equipo", "el chat llega como texto")

	t.begin("Red: la sala de espera impone sus reglas")
	var lobby := LobbyState.new()
	lobby.reset(1, 8)
	t.ok(lobby.join(1, &"egipcios"), "el anfitrión entra con su civilización")
	t.ok(not lobby.join(1, &"romanos"), "no se puede entrar dos veces")
	t.ok(not lobby.join(2, &"inexistente"), "se rechaza una civilización inexistente")
	t.ok(lobby.join(2, &"romanos"), "el segundo jugador entra")
	t.ok(not lobby.can_start(), "no se empieza sin estar listos")
	lobby.set_ready(1, true)
	t.ok(not lobby.can_start(), "con uno solo listo no se empieza")
	t.ok(not lobby.set_ready(9, true), "un jugador ausente no puede marcarse listo")
	lobby.set_ready(2, true)
	t.ok(lobby.can_start(), "con dos listos y civilización se puede empezar")
	var lobby_bytes := lobby.to_packet()
	var replica := LobbyState.new()
	replica.reset(1, 8)
	t.ok(replica.apply_packet(lobby_bytes), "la sala se replica a otro cliente")
	t.eq(replica.player_ids(), lobby.player_ids(), "la réplica conserva los jugadores")
	t.eq(replica.civilization_of(2), &"romanos", "la réplica conserva la civilización")
	t.ok(replica.is_ready(2), "la réplica conserva el estado de listo")
	t.eq(replica.civilization_counts().get(&"egipcios", 0), 1, "se cuentan las civilizaciones elegidas")
	lobby.leave(1)
	t.eq(lobby.slots.size(), 0, "si se va el anfitrión la sala se cierra")

	t.begin("Red: bloqueo determinista en dos clientes simulados")
	var first := _build_state(4242)
	var second := _build_state(4242)
	var first_session := LockstepSession.new()
	first_session.setup(1, [1, 2], INPUT_DELAY)
	var second_session := LockstepSession.new()
	second_session.setup(2, [1, 2], INPUT_DELAY)
	var sessions := {1: first_session, 2: second_session}
	var worlds := {1: first, 2: second}
	var hashes_equal := true
	var commands_applied := 0
	var accepted := 0
	var rejected := 0
	var order_mismatches := 0
	var queue_failures := 0
	for tick: int in range(TICKS):
		for player_id: int in [1, 2]:
			var session: LockstepSession = sessions[player_id]
			session.ensure_local_tick(tick)
			if player_id == 1 and tick % 37 == 0:
				var world: Dictionary = worlds[1]
				var move_one := MoveEntityCommand.new()
				move_one.entity_id = int(world["units"][1])
				move_one.target = FixedVec2.from_ints(20 + (tick % 5), 22)
				if not session.queue_local(move_one):
					queue_failures += 1
			if player_id == 2 and tick % 41 == 0:
				var world: Dictionary = worlds[2]
				var move_two := MoveEntityCommand.new()
				move_two.entity_id = int(world["units"][2])
				move_two.target = FixedVec2.from_ints(12, 18 + (tick % 4))
				if not session.queue_local(move_two):
					queue_failures += 1
		# Entrega de lotes entre los dos clientes, como haría el transporte.
		for player_id: int in [1, 2]:
			var session: LockstepSession = sessions[player_id]
			var payload := session.take_local_batch(tick)
			if payload.is_empty():
				continue
			var batch_data := NetPacket.decode_command_batch(payload)
			var target_id := 3 - player_id
			var target_session: LockstepSession = sessions[target_id]
			if target_session.receive_batch(player_id, tick, batch_data.get(&"commands", [])):
				accepted += 1
			else:
				rejected += 1
		var commands_a: Array = first_session.take_commands(tick)
		var commands_b: Array = second_session.take_commands(tick)
		if commands_a.size() != commands_b.size():
			order_mismatches += 1
		for index: int in range(mini(commands_a.size(), commands_b.size())):
			var a: GameCommand = commands_a[index]
			var b: GameCommand = commands_b[index]
			if a.player_id != b.player_id or a.sequence != b.sequence:
				order_mismatches += 1
		for player_id: int in [1, 2]:
			var world: Dictionary = worlds[player_id]
			var loop: GameLoop = world["loop"]
			var ordered: Array = commands_a if player_id == 1 else commands_b
			for scheduled: GameCommand in ordered:
				loop.command_queue.schedule(scheduled, tick)
			loop.advance_ticks(1)
			commands_applied += ordered.size()
			sessions[player_id].mark_executed(tick)
		var check_tick := tick + 1
		if first_session.should_hash(check_tick):
			var hash_a: int = (worlds[1]["state"] as GameState).compute_hash()
			var hash_b: int = (worlds[2]["state"] as GameState).compute_hash()
			var packet_a := first_session.local_hash_packet(hash_a, 20)
			var packet_b := second_session.local_hash_packet(hash_b, 20)
			var data_a := NetPacket.decode_hash(packet_a)
			var data_b := NetPacket.decode_hash(packet_b)
			second_session.receive_hash(1, int(data_a[&"tick"]), int(data_a[&"hash"]))
			first_session.receive_hash(2, int(data_b[&"tick"]), int(data_b[&"hash"]))
			if hash_a != hash_b:
				hashes_equal = false
	t.ok(hashes_equal, "los hashes de ambos clientes coinciden durante toda la partida")
	t.eq(first_session.desyncs.size(), 0, "no se detectó ninguna desincronización")
	t.eq(second_session.desyncs.size(), 0, "el segundo cliente tampoco detectó desincronización")
	t.eq(
		(first["state"] as GameState).compute_hash(),
		(second["state"] as GameState).compute_hash(),
		"los dos mundos terminan con el mismo hash"
	)
	t.ok(commands_applied > 20, "se aplicaron comandos suficientes (%d)" % commands_applied)
	t.eq(queue_failures, 0, "todas las órdenes locales se encolaron")
	t.eq(accepted, TICKS * 2, "todos los lotes se entregaron y se aceptaron")
	t.eq(rejected, 0, "ningún lote legítimo fue rechazado")
	t.eq(order_mismatches, 0, "el orden de comandos coincidió en todos los ticks")

	t.begin("Red: una desincronización se detecta y se reporta")
	var desync_a := LockstepSession.new()
	desync_a.setup(1, [1, 2], INPUT_DELAY)
	var desync_b := LockstepSession.new()
	desync_b.setup(2, [1, 2], INPUT_DELAY)
	desync_a.report_local_hash(20, 1111)
	desync_b.report_local_hash(20, 2222)
	desync_a.receive_hash(2, 20, 2222)
	desync_b.receive_hash(1, 20, 1111)
	t.eq(desync_a.desyncs.size(), 1, "el primer cliente registra la desincronización")
	t.eq(desync_b.desyncs.size(), 1, "el segundo cliente también la registra")
	if desync_a.desyncs.size() == 1:
		t.eq(int(desync_a.desyncs[0][&"tick"]), 20, "la desincronización apunta al tick correcto")

	t.begin("Red: se rechazan lotes fuera de ventana y de jugadores ajenos")
	var strict := LockstepSession.new()
	strict.setup(1, [1, 2], INPUT_DELAY)
	var valid := MoveEntityCommand.new()
	valid.player_id = 2
	valid.tick = 2
	valid.sequence = 0
	valid.entity_id = 1
	valid.target = FixedVec2.zero()
	t.ok(not strict.receive_batch(3, 2, [valid]), "un jugador que no está en la partida no puede enviar")
	t.ok(not strict.receive_batch(1, 2, [valid]), "el cliente no acepta lotes firmados por él mismo")
	var late := MoveEntityCommand.new()
	late.player_id = 2
	late.tick = 2
	late.sequence = 0
	late.entity_id = 1
	late.target = FixedVec2.zero()
	t.ok(strict.receive_batch(2, 2, [late]), "un lote en ventana se acepta")
	t.ok(not strict.receive_batch(2, 2, [late]), "un lote duplicado se rechaza")
	t.ok(not strict.receive_batch(2, 250, [late]), "un lote demasiado lejano se rechaza")
	t.ok(not strict.is_ready(2), "sin lote local el tick no está listo")
	strict.ensure_local_tick(2)
	t.ok(strict.is_ready(2), "con ambos lotes el tick está listo")

	t.begin("Red: descubrimiento de salas en la red local")
	var host := LanDiscovery.new()
	var client := LanDiscovery.new()
	var started := host.host_beacon("Sala de prueba", 27015, 1, 8, "127.0.0.1")
	var listening := client.listen("0.0.0.0", LanDiscovery.DEFAULT_PORT)
	t.ok(started, "el anfitrión abre el anuncio")
	t.ok(listening, "el cliente escucha anuncios")
	if started and listening:
		var found: Array = []
		for _attempt: int in range(80):
			host.poll(1000)
			found = client.poll(0)
			if not found.is_empty():
				break
			OS.delay_msec(10)
		t.ok(not found.is_empty(), "el cliente descubre la sala anunciada")
		if not found.is_empty():
			t.eq(String(found[0][&"name"]), "Sala de prueba", "el anuncio conserva el nombre")
			t.eq(int(found[0][&"port"]), 27015, "el anuncio conserva el puerto del juego")
			t.eq(String(found[0][&"ip"]), "127.0.0.1", "el anuncio conserva la dirección")
	host.stop()
	client.stop()

	t.begin("Red: los huecos de IA viajan con la sala")
	var ai_slots: Array = [
		{&"difficulty": &"dificil", &"civ": &"romanos"},
		{&"difficulty": &"legendaria", &"civ": &"egipcios"},
	]
	var encoded_slots := NetPacket.encode_ai_slots(ai_slots)
	var decoded_slots := NetPacket.decode_ai_slots(encoded_slots)
	t.eq(decoded_slots.size(), 2, "los dos huecos sobreviven al viaje")
	t.eq(String(decoded_slots[0][&"difficulty"]), "dificil", "la dificultad se conserva")
	t.eq(String(decoded_slots[0][&"civ"]), "romanos", "la civilización se conserva")
	t.eq(String(decoded_slots[1][&"difficulty"]), "legendaria", "el segundo hueco mantiene su dificultad")
	t.eq(NetPacket.peek_kind(encoded_slots), NetPacket.Kind.AI_SLOTS, "el paquete se identifica")
	t.eq(NetPacket.decode_ai_slots(PackedByteArray()).size(), 0, "un paquete vacío no devuelve huecos")
	t.eq(NetPacket.decode_ai_slots(NetPacket.encode_simple(NetPacket.Kind.READY)).size(), 0, "otro tipo no se confunde")
	t.eq(NetPacket.decode_ai_slots(NetPacket.encode_ai_slots([])).size(), 0, "una sala sin IA no inventa huecos")
	var long_slots: Array = [{&"difficulty": "x".repeat(NetPacket.MAX_TEXT_BYTES + 20), &"civ": &"romanos"}]
	t.eq(NetPacket.decode_ai_slots(NetPacket.encode_ai_slots(long_slots)).size(), 1, "un texto largo se recorta sin romper")

	t.begin("Red: las marcas del mapa viajan sin tocar la simulación")
	var mark := NetPacket.encode_mark(2, 35, 47, 1)
	t.eq(NetPacket.peek_kind(mark), NetPacket.Kind.MARK, "la marca se identifica como tal")
	var decoded_mark := NetPacket.decode_mark(mark)
	t.eq(int(decoded_mark[&"player_id"]), 2, "la marca conserva al jugador")
	t.eq(int(decoded_mark[&"cell_x"]), 35, "la marca conserva la columna")
	t.eq(int(decoded_mark[&"cell_y"]), 47, "la marca conserva la fila")
	t.eq(int(decoded_mark[&"mark_type"]), 1, "la marca conserva el tipo")
	t.eq(NetPacket.decode_mark(PackedByteArray()).size(), 0, "una marca vacía se descarta")
	t.eq(NetPacket.decode_mark(NetPacket.encode_simple(NetPacket.Kind.READY)).size(), 0, "otro tipo no se confunde con una marca")
	var clipped_mark := NetPacket.decode_mark(NetPacket.encode_mark(1, -50, 999999, 9))
	t.eq(int(clipped_mark[&"cell_x"]), 0, "una columna negativa se recorta a cero")
	t.eq(int(clipped_mark[&"cell_y"]), NetPacket.MAX_MARK_CELL, "una fila enorme se recorta al límite")
	t.eq(int(clipped_mark[&"mark_type"]), NetPacket.MAX_MARK_TYPE, "un tipo fuera de rango se recorta")
	var bad_mark := NetPacket.encode_mark(1, 5, 5, 0)
	bad_mark[bad_mark.size() - 1] = 200
	t.eq(NetPacket.decode_mark(bad_mark).size(), 0, "un tipo imposible invalida la marca")
	var truncated := mark.slice(0, mark.size() - 3)
	t.eq(NetPacket.decode_mark(truncated).size(), 0, "una marca truncada no se acepta")
