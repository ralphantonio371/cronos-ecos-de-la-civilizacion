extends RefCounted

## Pruebas de la IA determinista (fase 8): legalidad de sus comandos, economía
## real sin trampas, orden de dificultades y partida con ocho cerebros.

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


static func _world(config: MatchConfig) -> Dictionary:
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
	return {&"state": built[&"state"], &"loop": loop}


static func _run(world: Dictionary, brains: Dictionary, ticks: int) -> Dictionary:
	var state: GameState = world[&"state"]
	var loop: GameLoop = world[&"loop"]
	var issued := 0
	var invalid := 0
	var per_player := {}
	for player_id: int in brains.keys():
		per_player[player_id] = 0
	for _tick: int in range(ticks):
		for player_id: int in brains.keys():
			var brain: AIPlayer = brains[player_id]
			for command: GameCommand in brain.think(state):
				issued += 1
				per_player[player_id] = int(per_player[player_id]) + 1
				if command.validate(state):
					loop.command_queue.schedule(command, command.tick)
				else:
					invalid += 1
		loop.advance_ticks(1)
	return {
		&"issued": issued,
		&"invalid": invalid,
		&"per_player": per_player,
		&"final_hash": state.last_hash,
	}


static func _count(state: GameState, player_id: int, building: bool, gather: bool = false) -> int:
	var total := 0
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id != player_id or not entity.is_alive():
			continue
		if entity.is_building != building:
			continue
		if not building and gather:
			var unit_def := GameData.unit(entity.type_id)
			if unit_def == null or not unit_def.can_gather:
				continue
		total += 1
	return total


static func run(t: TestContext) -> void:
	t.begin("IA: cinco dificultades sin trampas")
	var ids := AIPlayer.difficulty_ids()
	t.eq(ids.size(), 5, "hay cinco dificultades")
	t.eq(AIPlayer.difficulty_name(&"muy_facil"), "Muy Fácil", "el nombre de Muy Fácil es correcto")
	t.eq(AIPlayer.difficulty_name(&"legendaria"), "Legendaria", "el nombre de Legendaria es correcto")
	var expected_keys := [
		&"nombre", &"decision_ticks", &"villager_target", &"army_target",
		&"attack_threshold", &"max_queue", &"research", &"advance_era", &"scout",
		&"population_target",
	]
	var no_cheats := true
	var ordered := true
	var previous_ticks := 1000000
	var previous_army := -1
	for difficulty_id: StringName in ids:
		var config: Dictionary = AIPlayer.DIFFICULTY_CONFIG[difficulty_id]
		var keys: Array = config.keys()
		keys.sort()
		var sorted_expected: Array = expected_keys.duplicate()
		sorted_expected.sort()
		if keys != sorted_expected:
			no_cheats = false
		if int(config[&"decision_ticks"]) > previous_ticks:
			ordered = false
		if int(config[&"army_target"]) < previous_army:
			ordered = false
		previous_ticks = int(config[&"decision_ticks"])
		previous_army = int(config[&"army_target"])
	t.ok(no_cheats, "la configuración no incluye bonificaciones ni recursos gratis")
	t.ok(ordered, "las dificultades deciden más rápido y producen más ejército en orden")
	var invalid := AIPlayer.new()
	t.ok(not invalid.setup(1, &"imposible"), "una dificultad desconocida se rechaza")
	t.ok(invalid.setup(1, &"legendaria"), "la dificultad Legendaria se acepta")

	t.begin("IA: economía real y comandos legales")
	var world := _world(_config(2, 4242, 48))
	var state: GameState = world[&"state"]
	var initial_nodes := _node_resources(state)
	var brain := AIPlayer.new()
	brain.setup(2, &"normal")
	var single := _run(world, {2: brain}, 900)
	t.eq(int(single[&"invalid"]), 0, "todos los comandos de la IA son legales al emitirse")
	t.ok(int(single[&"issued"]) >= 8, "la IA emite órdenes de forma continua")
	t.ok(_count(state, 2, false, true) >= 4, "la IA conserva y usa aldeanos")
	## Se mide la recolección por lo que sale del mapa, no por el saldo del
	## jugador: mientras invierte, la IA gasta más de lo que ingresa y el saldo
	## puede bajar aunque esté recolectando. Lo que no puede pasar es que los
	## nodos sigan intactos.
	t.ok(
		_node_resources(state) < initial_nodes,
		"la economía produce recursos reales por recolección"
	)
	t.ok(state.get_player(2).alive, "el jugador de la IA sigue vivo")

	t.begin("IA: dos ejecuciones idénticas")
	var first := _run(_world(_config(2, 777, 48)), {2: _brain_for(2, &"dificil")}, 600)
	var second := _run(_world(_config(2, 777, 48)), {2: _brain_for(2, &"dificil")}, 600)
	t.eq(int(first[&"issued"]), int(second[&"issued"]), "la misma semilla emite las mismas órdenes")
	t.eq(int(first[&"final_hash"]), int(second[&"final_hash"]), "el estado final tiene el mismo hash")
	t.eq(int(first[&"invalid"]), 0, "la primera ejecución no genera comandos inválidos")
	t.eq(int(second[&"invalid"]), 0, "la segunda ejecución no genera comandos inválidos")

	t.begin("IA: ocho cerebros avanzan sin bloqueos")
	var eight := _world(_config(8, 31337, 48))
	var brains := {}
	for player_id: int in range(1, 9):
		brains[player_id] = _brain_for(player_id, &"facil")
	var result := _run(eight, brains, 260)
	var eight_state: GameState = eight[&"state"]
	t.eq(int(result[&"invalid"]), 0, "ocho IA no emiten comandos inválidos")
	t.ok(int(result[&"issued"]) >= 16, "ocho IA siguen emitiendo órdenes")
	var all_active := true
	for player_id: int in range(1, 9):
		if int(result[&"per_player"][player_id]) <= 0:
			all_active = false
		if not eight_state.get_player(player_id).alive:
			all_active = false
	t.ok(all_active, "los ocho jugadores de la IA están activos")
	t.ok(eight_state.tick == 260, "la simulación avanzó exactamente los ticks pedidos")

	t.begin("IA: cada dificultad rinde más que la anterior")
	var previous_villagers := -1
	var increasing := true
	var all_legal := true
	var all_alive := true
	var measured := {}
	for difficulty_id: StringName in ids:
		var run_world := _world(_config(2, 4242, 48))
		var outcome := _run(run_world, {2: _brain_for(2, difficulty_id)}, 3000)
		var run_state: GameState = run_world[&"state"]
		var villagers := _count(run_state, 2, false, true)
		measured[difficulty_id] = villagers
		if villagers <= previous_villagers:
			increasing = false
		previous_villagers = villagers
		if int(outcome[&"invalid"]) != 0:
			all_legal = false
		if not run_state.get_player(2).alive:
			all_alive = false
	t.ok(increasing, "los aldeanos de la IA crecen con cada dificultad: %s" % str(measured))
	t.ok(all_legal, "ninguna dificultad emite comandos ilegales en una partida larga")
	t.ok(all_alive, "la IA sobrevive y sigue jugando en las cinco dificultades")
	t.ok(
		int(measured[&"legendaria"]) >= int(measured[&"muy_facil"]) + 4,
		"la diferencia entre la IA más dura y la más blanda es amplia"
	)

	t.begin("IA: la configuración guarda los huecos de IA")
	var ai_config := MatchConfig.new()
	ai_config.seed_value = 5150
	ai_config.map_width = 40
	ai_config.map_height = 40
	ai_config.add_player(1, "Humano", &"egipcios")
	ai_config.add_player(2, "Máquina", &"romanos", true, &"legendaria")
	t.eq(ai_config.validate().size(), 0, "una partida con IA es válida")
	t.ok(ai_config.is_ai(2), "el hueco de IA se reconoce")
	t.ok(not ai_config.is_ai(1), "el hueco humano no es IA")
	t.eq(ai_config.ai_difficulty_of(2), &"legendaria", "la dificultad viaja en la configuración")
	t.eq(ai_config.ai_player_ids(), [2], "se listan los jugadores de IA")
	var decoded_ai := MatchConfig.decode(ai_config.encode())
	t.ok(decoded_ai != null, "la configuración con IA se decodifica")
	if decoded_ai != null:
		t.ok(decoded_ai.is_ai(2), "el indicador de IA sobrevive al viaje")
		t.eq(decoded_ai.ai_difficulty_of(2), &"legendaria", "la dificultad sobrevive al viaje")
		t.ok(not decoded_ai.is_ai(1), "el humano sigue siendo humano")
	var bad_ai := MatchConfig.new()
	bad_ai.map_width = 40
	bad_ai.map_height = 40
	bad_ai.add_player(1, "Máquina", &"romanos", true, &"imposible")
	t.ok(bad_ai.validate().size() >= 1, "una dificultad de IA desconocida se rechaza")

	t.begin("IA: el anfitrión ejecuta la IA y el cliente la recibe")
	var net_config := MatchConfig.new()
	net_config.seed_value = 9091
	net_config.map_width = 40
	net_config.map_height = 40
	net_config.add_player(1, "Anfitrión", &"egipcios")
	net_config.add_player(2, "Cliente", &"griegos")
	net_config.add_player(3, "Máquina", &"romanos", true, &"dificil")
	var net_host := NetworkMatch.new()
	var net_client := NetworkMatch.new()
	t.ok(net_host.setup(net_config, 1, true), "el anfitrión arranca con la IA activa")
	t.ok(net_client.setup(net_config, 2), "el cliente arranca sin ejecutar IA")
	t.eq(net_host.ai_player_ids(), [3], "solo el anfitrión tiene el cerebro de IA")
	t.eq(net_client.ai_player_ids(), [], "el cliente no duplica la IA")
	var net_ok := true
	var ai_orders := 0
	for tick: int in range(160):
		net_host.prepare_tick(tick)
		net_client.prepare_tick(tick)
		var host_packet := net_host.outbound_batch(tick)
		var client_packet := net_client.outbound_batch(tick)
		if not host_packet.is_empty() and not net_client.receive_packet(1, host_packet):
			net_ok = false
		if not client_packet.is_empty() and not net_host.receive_packet(2, client_packet):
			net_ok = false
		for entry: Dictionary in net_host.take_ai_batches(tick):
			ai_orders += 1
			if not net_client.receive_packet(int(entry[&"player_id"]), entry[&"payload"]):
				net_ok = false
		if not net_host.advance_one_tick() or not net_client.advance_one_tick():
			net_ok = false
			break
		if net_host.should_send_hash():
			net_client.receive_packet(1, net_host.local_hash_packet())
			net_host.receive_packet(2, net_client.local_hash_packet())
	t.ok(net_ok, "los lotes humanos y de IA se entregan sin rechazos")
	t.ok(ai_orders >= 160, "la IA confirma todos los ticks por la red")
	t.eq(net_host.desync_ticks.size(), 0, "el anfitrión no detecta desincronización con IA")
	t.eq(
		net_host.state.compute_hash(),
		net_client.state.compute_hash(),
		"anfitrión y cliente terminan idénticos con una IA en la partida"
	)


static func _brain_for(player_id: int, difficulty: StringName) -> AIPlayer:
	var brain := AIPlayer.new()
	brain.setup(player_id, difficulty)
	return brain


## Recursos que quedan en los nodos del mapa. Si baja, alguien recolectó.
static func _node_resources(state: GameState) -> int:
	var total := 0
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.resource_kind == &"" or not entity.is_alive():
			continue
		total += entity.resource_amount
	return total
