extends RefCounted

## Pruebas del arranque de partida multijugador: configuración compartida,
## construcción determinista del mundo y bloqueo con ocho clientes. Es la base
## para que dos máquinas empiecen exactamente en el mismo estado.

const TICKS: int = 400
const INPUT_DELAY: int = 3
const PLAYER_COUNT: int = 8

const CIVS := [
	&"egipcios", &"romanos", &"griegos", &"chinos",
	&"mayas", &"mongoles", &"japoneses", &"zulues",
]


static func _config(player_count: int, seed_value: int, map_size: int = 48) -> MatchConfig:
	var config := MatchConfig.new()
	config.seed_value = seed_value
	config.map_width = map_size
	config.map_height = map_size
	for index: int in range(player_count):
		config.add_player(index + 1, "Jugador %d" % (index + 1), CIVS[index % CIVS.size()])
	return config


static func run(t: TestContext) -> void:
	t.begin("Partida: la configuración viaja entera")
	var config := _config(PLAYER_COUNT, 9090)
	t.eq(config.validate().size(), 0, "la configuración de ocho jugadores es válida")
	var bytes := config.encode()
	var copy := MatchConfig.decode(bytes)
	t.ok(copy != null, "la configuración se decodifica")
	if copy != null:
		t.eq(copy.seed_value, 9090, "la semilla se conserva")
		t.eq(copy.map_width, 48, "el ancho se conserva")
		t.eq(copy.players.size(), PLAYER_COUNT, "los jugadores se conservan")
		t.eq(copy.player_ids(), config.player_ids(), "los identificadores se conservan")
		t.eq(copy.civilization_of(3), &"griegos", "la civilización se conserva")
		t.eq(String(copy.players[0][&"name"]), "Jugador 1", "el nombre se conserva")
	var truncated := bytes.slice(0, bytes.size() - 5)
	t.ok(MatchConfig.decode(truncated) == null, "una configuración truncada se rechaza")
	var corrupted := bytes.duplicate()
	corrupted[1] = 99
	t.ok(MatchConfig.decode(corrupted) == null, "un tipo de paquete incorrecto se rechaza")

	t.begin("Partida: la configuración rechaza datos imposibles")
	var bad := MatchConfig.new()
	bad.map_width = 4
	bad.map_height = 900
	bad.players = [
		{&"id": 1, &"name": "Uno", &"civ": &"egipcios"},
		{&"id": 1, &"name": "Dos", &"civ": &"romanos"},
		{&"id": 99, &"name": "Tres", &"civ": &"inexistente"},
	]
	t.ok(bad.validate().size() >= 4, "se acumulan los errores de configuración")
	var empty := MatchConfig.new()
	t.ok(empty.validate().size() >= 1, "una partida sin jugadores no es válida")
	var civil := MatchConfig.new()
	civil.seed_value = 1
	civil.map_width = 48
	civil.map_height = 48
	civil.add_player(1, "Uno", &"egipcios")
	t.eq(civil.validate().size(), 0, "una partida de un jugador es válida como configuración")

	t.begin("Partida: el mundo inicial es idéntico en dos clientes")
	var eight := _config(PLAYER_COUNT, 123456)
	var first := MatchBuilder.build(eight)
	var second := MatchBuilder.build(eight)
	t.ok(not first.is_empty(), "el primer cliente construye el mundo")
	t.ok(not second.is_empty(), "el segundo cliente construye el mundo")
	if not first.is_empty() and not second.is_empty():
		var state_a: GameState = first[&"state"]
		var state_b: GameState = second[&"state"]
		t.eq(state_a.compute_hash(), state_b.compute_hash(), "los dos mundos empiezan con el mismo hash")
		t.eq(state_a.alive_entity_count(), state_b.alive_entity_count(), "hay las mismas entidades")
		for player_id: int in range(1, PLAYER_COUNT + 1):
			var player_a := state_a.get_player(player_id)
			t.eq(player_a.civilization, eight.civilization_of(player_id), "cada jugador conserva su civilización")
			var own := 0
			for entity_id: int in state_a.sorted_entity_ids():
				if state_a.entities[entity_id].owner_id == player_id:
					own += 1
			t.eq(own, 7, "cada jugador empieza con centro urbano y seis aldeanos")
		var other := MatchBuilder.build(_config(PLAYER_COUNT, 123457))
		t.ne(
			state_a.compute_hash(),
			(other[&"state"] as GameState).compute_hash(),
			"otra semilla produce otro mundo"
		)

	t.begin("Partida: ocho clientes avanzan sin desincronización")
	var sessions := {}
	var worlds := {}
	for player_id: int in range(1, PLAYER_COUNT + 1):
		var session := LockstepSession.new()
		session.setup(player_id, range(1, PLAYER_COUNT + 1), INPUT_DELAY)
		sessions[player_id] = session
		var built := MatchBuilder.build(eight)
		var loop := GameLoop.new()
		loop.setup(built[&"state"])
		loop.add_system(MovementSystem.new())
		worlds[player_id] = {&"state": built[&"state"], &"loop": loop, &"units": _first_unit(built[&"state"], player_id)}
	var hash_mismatches := 0
	var order_mismatches := 0
	var final_hashes := {}
	for tick: int in range(TICKS):
		for player_id: int in range(1, PLAYER_COUNT + 1):
			var session: LockstepSession = sessions[player_id]
			session.ensure_local_tick(tick)
			if tick % 53 == player_id:
				var world: Dictionary = worlds[player_id]
				var move := MoveEntityCommand.new()
				move.entity_id = int(world[&"units"])
				move.target = FixedVec2.from_ints(12 + player_id * 2, 24 + (tick % 3))
				session.queue_local(move)
		for player_id: int in range(1, PLAYER_COUNT + 1):
			var payload: PackedByteArray = (sessions[player_id] as LockstepSession).take_local_batch(tick)
			if payload.is_empty():
				continue
			var batch_data := NetPacket.decode_command_batch(payload)
			for target_id: int in range(1, PLAYER_COUNT + 1):
				if target_id == player_id:
					continue
				(sessions[target_id] as LockstepSession).receive_batch(
					player_id, tick, batch_data.get(&"commands", [])
				)
		var reference: Array = (sessions[1] as LockstepSession).take_commands(tick)
		for player_id: int in range(2, PLAYER_COUNT + 1):
			var commands: Array = (sessions[player_id] as LockstepSession).take_commands(tick)
			if commands.size() != reference.size():
				order_mismatches += 1
			for index: int in range(mini(commands.size(), reference.size())):
				var a: GameCommand = reference[index]
				var b: GameCommand = commands[index]
				if a.player_id != b.player_id or a.sequence != b.sequence:
					order_mismatches += 1
		for player_id: int in range(1, PLAYER_COUNT + 1):
			var world: Dictionary = worlds[player_id]
			var loop: GameLoop = world[&"loop"]
			var ordered: Array = (sessions[player_id] as LockstepSession).take_commands(tick)
			for scheduled: GameCommand in ordered:
				loop.command_queue.schedule(scheduled, tick)
			loop.advance_ticks(1)
			(sessions[player_id] as LockstepSession).mark_executed(tick)
		var check_tick := tick + 1
		if (sessions[1] as LockstepSession).should_hash(check_tick):
			var hashes := {}
			for player_id: int in range(1, PLAYER_COUNT + 1):
				var session: LockstepSession = sessions[player_id]
				var value: int = (worlds[player_id][&"state"] as GameState).compute_hash()
				hashes[player_id] = value
				session.report_local_hash(check_tick, value)
			for player_id: int in range(1, PLAYER_COUNT + 1):
				for other_id: int in range(1, PLAYER_COUNT + 1):
					if other_id == player_id:
						continue
					(sessions[player_id] as LockstepSession).receive_hash(
						other_id, check_tick, int(hashes[other_id])
					)
			for player_id: int in range(1, PLAYER_COUNT + 1):
				var session: LockstepSession = sessions[player_id]
				if not session.desyncs.is_empty():
					hash_mismatches += 1
				final_hashes[player_id] = int(hashes[player_id])
	t.eq(order_mismatches, 0, "los ocho clientes ordenan los comandos igual")
	t.eq(hash_mismatches, 0, "ningún cliente detectó desincronización")
	var distinct := {}
	for value: int in final_hashes.values():
		distinct[value] = true
	t.eq(distinct.size(), 1, "los ocho mundos terminan con el mismo hash")

	t.begin("Partida: el coordinador de red une sala, mundo y simulación")
	var pair := _config(2, 777, 40)
	var host_match := NetworkMatch.new()
	var client_match := NetworkMatch.new()
	t.ok(host_match.setup(pair, 1), "el anfitrión arranca su partida")
	t.ok(client_match.setup(pair, 2), "el cliente arranca la suya")
	t.ok(host_match.state.compute_hash() == client_match.state.compute_hash(), "ambos empiezan con el mismo estado")
	t.ok(not host_match.advance_one_tick(), "sin lote del otro cliente no se puede avanzar")
	var chat_bytes := host_match.send_chat("hola desde el anfitrión")
	t.ok(client_match.receive_packet(1, chat_bytes), "el chat se entrega al cliente")
	t.eq(client_match.chat_log.size(), 1, "el cliente guarda el mensaje")
	t.eq(String(client_match.chat_log[0][&"text"]), "hola desde el anfitrión", "el texto del chat llega intacto")
	var unit_host := _first_unit(host_match.state, 1)
	var network_desyncs := 0
	for tick: int in range(80):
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
		if host_match.should_send_hash():
			var host_hash := host_match.local_hash_packet()
			var client_hash := client_match.local_hash_packet()
			client_match.receive_packet(1, host_hash)
			host_match.receive_packet(2, client_hash)
			if host_match.state.compute_hash() != client_match.state.compute_hash():
				network_desyncs += 1
	t.eq(network_desyncs, 0, "los estados del anfitrión y del cliente no divergen")
	t.eq(host_match.desync_ticks.size(), 0, "el coordinador no registra desincronizaciones")
	t.eq(client_match.desync_ticks.size(), 0, "el cliente tampoco")
	t.eq(host_match.state.compute_hash(), client_match.state.compute_hash(), "el coordinador termina sincronizado")


static func _first_unit(state: GameState, player_id: int) -> int:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id == player_id and not entity.is_building:
			return entity_id
	return 0
