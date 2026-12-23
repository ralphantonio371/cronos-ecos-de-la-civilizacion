extends RefCounted

## Pruebas del núcleo de repeticiones: serialización versionada, reejecución
## determinista, comparación del hash final y diagnóstico de archivos dañados.
## No abren ventanas ni dependen del reloj real.

const TEST_PATH := "user://test_replay.cronosrep"
const TICKS: int = 60


static func run(t: TestContext) -> void:
	_test_round_trip(t)
	_test_local_round_trip(t)
	_test_save_filters_pending(t)
	_test_launcher(t)
	_test_invalid_documents(t)
	_test_hash_mismatch(t)


static func _test_round_trip(t: TestContext) -> void:
	t.begin("Repeticiones: documento versionado y reproducción idéntica")
	var recorded := _record_match()
	var document: ReplayDocument = recorded[&"document"]
	t.eq(document.last_error, &"", "la partida original produce un documento válido")
	t.eq(document.setup_kind, &"match", "la configuración conserva su tipo")
	t.eq(document.commands.size(), 2, "se guardan los dos comandos ejecutados")
	t.eq(document.final_tick, TICKS, "se guarda el tick final")
	if document.commands.size() == 2:
		var first: GameCommand = document.commands[0]
		var second: GameCommand = document.commands[1]
		t.ok(first.tick <= second.tick, "los comandos quedan ordenados por tick")
		t.eq(first.tick, 2, "el primer comando conserva su tick")
		t.eq(second.tick, 20, "el segundo comando conserva su tick")
	var bytes := document.encode()
	t.ok(not bytes.is_empty(), "el documento se serializa")
	t.eq(document.encode(), bytes, "la serialización es estable")
	var decoded := ReplayDocument.decode(bytes)
	t.eq(decoded.last_error, &"", "el documento serializado se decodifica")
	t.eq(decoded.setup_bytes, document.setup_bytes, "la configuración se conserva")
	t.eq(decoded.map_checksum, document.map_checksum, "el checksum del mapa se conserva")
	t.eq(decoded.final_hash, document.final_hash, "el hash final se conserva")
	t.eq(decoded.commands.size(), 2, "los comandos sobreviven al viaje")
	t.eq(decoded.encode(), bytes, "decodificar y volver a codificar no cambia el archivo")

	_remove(TEST_PATH)
	t.ok(decoded.save_to(TEST_PATH), "el documento se guarda en disco")
	t.ok(FileAccess.file_exists(TEST_PATH), "el archivo de repetición existe")
	var loaded := ReplayDocument.load_from(TEST_PATH)
	t.eq(loaded.last_error, &"", "el archivo guardado se carga sin diagnóstico")
	t.eq(loaded.encode(), bytes, "el archivo cargado conserva el contenido")
	t.eq(loaded.path, TEST_PATH, "la carga conserva la ruta")

	var player := ReplayPlayer.new()
	t.ok(player.setup(loaded), "el reproductor reconstruye la partida")
	t.eq(player.last_error, &"", "la reconstrucción no deja error")
	if player.state != null:
		t.eq(player.state.tick, 0, "la reconstrucción empieza desde cero")
		t.ok(player.advance_to(2), "se puede avanzar al primer comando")
		t.ok(player.advance_to(loaded.final_tick), "se llega al tick final")
		t.ok(player.hash_verified, "el hash final coincide con el original")
		t.eq(player.state.compute_hash(), document.final_hash, "el estado final se reproduce")
		t.ok(player.at_end(), "el reproductor queda al final")
		t.ok(player.seek_to(5), "se puede retroceder a un tick anterior")
		if player.state != null:
			t.eq(player.state.tick, 5, "el salto atrás reconstruye el estado")
		t.ok(player.advance_to(loaded.final_tick), "tras retroceder se puede volver al final")
		t.ok(player.hash_verified, "el hash vuelve a coincidir tras retroceder")
	player.dispose()
	_remove(TEST_PATH)


static func _test_local_round_trip(t: TestContext) -> void:
	t.begin("Repeticiones: partida local determinista")
	var recorded := _record_local()
	var document: ReplayDocument = recorded[&"document"]
	t.eq(document.last_error, &"", "la partida local produce un documento válido")
	t.eq(document.setup_kind, &"local", "la configuración local conserva su tipo")
	t.eq(document.commands.size(), 2, "se guardan los comandos de la partida local")
	var player := ReplayPlayer.new()
	t.ok(player.setup(document), "el reproductor reconstruye la partida local")
	t.eq(player.last_error, &"", "la reconstrucción local no deja error")
	t.ok(not player.local_config.is_empty(), "se conserva la configuración local")
	if player.state != null:
		t.eq(player.state.tick, 0, "la reconstrucción local empieza desde cero")
		t.eq(player.state.players.size(), 2, "la reconstrucción local conserva los jugadores")
		t.ok(player.advance_to(document.final_tick), "la partida local llega al final")
		t.ok(player.hash_verified, "el hash local coincide con el original")
		t.eq(player.state.compute_hash(), document.final_hash, "el estado local final se reproduce")
		t.ok(player.seek_to(4), "la partida local se puede rebobinar")
		if player.state != null:
			t.eq(player.state.tick, 4, "el salto local reconstruye el estado")
		t.ok(player.advance_to(document.final_tick), "tras rebobinar se vuelve al final local")
		t.ok(player.hash_verified, "el hash local vuelve a coincidir")
	player.dispose()


static func _test_save_filters_pending(t: TestContext) -> void:
	t.begin("Repeticiones: guardar no incluye órdenes futuras")
	var config := LocalMatchBuilder.default_config()
	var built := LocalMatchBuilder.build(config)
	var map := built[&"map"] as MapDef
	var state := built[&"state"] as GameState
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(MovementSystem.new())
	loop.add_system(GatherSystem.new())
	loop.add_system(ProductionSystem.new())
	loop.add_system(CombatSystem.new())
	loop.add_system(VisionSystem.new())
	loop.add_system(EraSystem.new())
	loop.add_system(ResearchSystem.new())
	loop.advance_ticks(3)
	loop.free()
	var pending := MoveToCommand.new()
	pending.player_id = 1
	pending.tick = 5
	pending.entity_id = _first_unit(state, 1)
	pending.target_cell = _walkable_cell(map)
	var screen := MainScreen.new()
	screen.map = map
	screen.state = state
	screen.local_config = config
	screen._recording_local = true
	screen._recorded_commands = [pending]
	_remove(TEST_PATH)
	t.ok(screen.save_local_replay(TEST_PATH), "una orden todavía en cola no impide guardar")
	var saved := ReplayDocument.load_from(TEST_PATH)
	t.eq(saved.last_error, &"", "la repetición guardada con una orden pendiente es válida")
	t.eq(saved.commands.size(), 0, "la orden futura queda fuera del documento")
	var player := ReplayPlayer.new()
	t.ok(player.setup(saved), "la repetición guardada se reconstruye")
	if player.state != null:
		t.ok(player.advance_to(saved.final_tick), "la repetición guardada llega a su tick final")
		t.ok(player.hash_verified, "la repetición guardada conserva el hash del estado alcanzado")
	player.dispose()
	screen.free()
	_remove(TEST_PATH)


static func _test_launcher(t: TestContext) -> void:
	t.begin("Repeticiones: el traspaso de la interfaz es de un solo uso")
	ReplayLauncher.clear()
	ReplayLauncher.offer("user://primera.crn")
	t.eq(ReplayLauncher.take(), "user://primera.crn", "el navegador entrega la repetición elegida")
	t.eq(ReplayLauncher.take(), "", "una segunda escena no hereda la repetición anterior")
	t.ok(not ReplayLauncher.has_pending(), "el traspaso queda vacío tras recogerlo")
	ReplayLauncher.offer("user://segunda.crn")
	ReplayLauncher.clear()
	t.eq(ReplayLauncher.take(), "", "limpiar descarta una entrega pendiente")


static func _test_invalid_documents(t: TestContext) -> void:
	t.begin("Repeticiones: datos inválidos dejan diagnóstico sin cerrar")
	var empty := ReplayDocument.decode(PackedByteArray())
	t.ok(empty.last_error != &"", "un documento vacío deja diagnóstico")
	var recorded := _record_match()
	var document: ReplayDocument = recorded[&"document"]
	var bytes := document.encode()
	var truncated := ReplayDocument.decode(bytes.slice(0, bytes.size() - 7))
	t.ok(truncated.last_error != &"", "un documento truncado se rechaza")
	t.eq(truncated.commands.size(), 0, "un documento truncado no aporta comandos")
	var bad_version := bytes.duplicate()
	if bad_version.size() > 13:
		bad_version[13] = 99
	var future := ReplayDocument.decode(bad_version)
	t.eq(future.last_error, &"replay.error.version", "una versión desconocida se diagnostica")
	var trailing := bytes.duplicate()
	trailing.append(1)
	t.eq(
		ReplayDocument.decode(trailing).last_error,
		&"replay.error.trailing",
		"los bytes sobrantes se rechazan"
	)
	_remove(TEST_PATH)
	var missing := ReplayDocument.load_from(TEST_PATH)
	t.eq(missing.last_error, &"replay.error.missing", "un archivo ausente se diagnostica")

	var late := MoveToCommand.new()
	late.player_id = 1
	late.tick = TICKS
	late.target_cell = 0
	var invalid := ReplayDocument.create(
		&"match",
		document.setup_bytes,
		document.map_checksum,
		GameLoop.TICK_RATE,
		TICKS,
		document.final_hash,
		[late]
	)
	t.eq(invalid.last_error, &"replay.error.command_tick", "un comando fuera del final se rechaza")
	t.eq(invalid.commands.size(), 0, "el comando inválido no entra en el documento")

	var unsupported := ReplayDocument.create(
		&"otro",
		document.setup_bytes,
		document.map_checksum,
		GameLoop.TICK_RATE,
		0,
		document.final_hash,
		[]
	)
	t.eq(unsupported.last_error, &"", "el documento genérico acepta un tipo desconocido")
	var player := ReplayPlayer.new()
	t.ok(not player.setup(unsupported), "el reproductor rechaza un tipo no soportado")
	t.eq(player.last_error, &"replay.error.setup_kind", "el tipo no soportado se diagnostica")
	player.dispose()


static func _test_hash_mismatch(t: TestContext) -> void:
	t.begin("Repeticiones: un hash distinto es un error bloqueante")
	var recorded := _record_match()
	var document: ReplayDocument = recorded[&"document"]
	document.final_hash = document.final_hash ^ 1
	var player := ReplayPlayer.new()
	t.ok(player.setup(document), "la partida se reconstruye antes de comprobar el hash")
	if player.state != null:
		t.ok(not player.advance_to(document.final_tick), "el hash distinto no se acepta")
		t.eq(player.last_error, &"replay.error.hash", "la divergencia se diagnostica")
		t.ok(not player.hash_verified, "no se marca una reproducción divergente como válida")
	player.dispose()

	var map_document: ReplayDocument = _record_match()[&"document"]
	map_document.map_checksum += 1
	var map_player := ReplayPlayer.new()
	t.ok(not map_player.setup(map_document), "un checksum de mapa distinto no se acepta")
	t.eq(map_player.last_error, &"replay.error.map", "el mapa divergente se diagnostica")
	map_player.dispose()


static func _record_local() -> Dictionary:
	var config := LocalMatchBuilder.default_config()
	config[&"human_civ"] = &"egipcios"
	config[&"human_tech_version"] = 1
	var built := LocalMatchBuilder.build(config)
	var map := built[&"map"] as MapDef
	var state := built[&"state"] as GameState
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(MovementSystem.new())
	loop.add_system(GatherSystem.new())
	loop.add_system(ProductionSystem.new())
	loop.add_system(CombatSystem.new())
	loop.add_system(VisionSystem.new())
	loop.add_system(EraSystem.new())
	loop.add_system(ResearchSystem.new())
	var target_cell := _walkable_cell(map)
	var commands: Array = []
	var first := MoveToCommand.new()
	first.player_id = 1
	first.tick = 2
	first.sequence = 0
	first.entity_id = _first_unit(state, 1)
	first.target_cell = target_cell
	commands.append(first)
	var second := MoveToCommand.new()
	second.player_id = 2
	second.tick = 20
	second.sequence = 0
	second.entity_id = _first_unit(state, 2)
	second.target_cell = target_cell
	commands.append(second)
	for command: GameCommand in commands:
		loop.command_queue.schedule(command, command.tick)
	loop.advance_ticks(TICKS)
	var final_hash := state.compute_hash()
	var final_tick := state.tick
	var document := ReplayDocument.create(
		&"local",
		LocalMatchBuilder.encode_config(config),
		map.checksum,
		GameLoop.TICK_RATE,
		final_tick,
		final_hash,
		commands
	)
	loop.free()
	return {&"document": document}


static func _record_match() -> Dictionary:
	var config := MatchConfig.new()
	config.seed_value = 424242
	config.map_width = 40
	config.map_height = 40
	config.add_player(1, "Uno", &"egipcios")
	config.add_player(2, "Dos", &"romanos")
	var built := MatchBuilder.build(config)
	var map := built[&"map"] as MapDef
	var state := built[&"state"] as GameState
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(MovementSystem.new())
	loop.add_system(GatherSystem.new())
	loop.add_system(ProductionSystem.new())
	loop.add_system(CombatSystem.new())
	loop.add_system(VisionSystem.new())
	loop.add_system(EraSystem.new())
	loop.add_system(ResearchSystem.new())
	var target_cell := _walkable_cell(map)
	var commands: Array = []
	var first := MoveToCommand.new()
	first.player_id = 1
	first.tick = 2
	first.sequence = 0
	first.entity_id = _first_unit(state, 1)
	first.target_cell = target_cell
	commands.append(first)
	var second := MoveToCommand.new()
	second.player_id = 2
	second.tick = 20
	second.sequence = 0
	second.entity_id = _first_unit(state, 2)
	second.target_cell = target_cell
	commands.append(second)
	for command: GameCommand in commands:
		loop.command_queue.schedule(command, command.tick)
	loop.advance_ticks(TICKS)
	var final_hash := state.compute_hash()
	var final_tick := state.tick
	var document := ReplayDocument.create(
		&"match",
		config.encode(),
		map.checksum,
		GameLoop.TICK_RATE,
		final_tick,
		final_hash,
		commands
	)
	loop.free()
	return {&"document": document}


static func _first_unit(state: GameState, player_id: int) -> int:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id == player_id and not entity.is_building:
			return entity_id
	return 0


static func _walkable_cell(map: MapDef) -> int:
	var center_x := map.width / 2
	var center_y := map.height / 2
	for radius: int in range(0, 12):
		for offset_y: int in range(-radius, radius + 1):
			for offset_x: int in range(-radius, radius + 1):
				if maxi(absi(offset_x), absi(offset_y)) != radius:
					continue
				var x := center_x + offset_x
				var y := center_y + offset_y
				if map.is_walkable_xy(x, y):
					return map.index(x, y)
	return 0


static func _remove(file_path: String) -> void:
	if FileAccess.file_exists(file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path))
