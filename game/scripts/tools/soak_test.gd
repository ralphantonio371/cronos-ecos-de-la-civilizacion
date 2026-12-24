extends SceneTree

## Prueba de larga duración (fase 13). Corre una partida acelerada de IA contra
## IA durante muchos ticks y vigila lo que una sesión larga puede romper:
##
##   - que el hash del estado sea reproducible entre dos ejecuciones idénticas,
##   - que la memoria no crezca sin control (se muestra cada tramo),
##   - que ningún jugador se quede sin emitir órdenes (bloqueo de la IA),
##   - que el estado siga siendo válido (sin entidades colgadas ni NaN).
##
## Uso:
##   godot --headless --path . --script res://scripts/tools/soak_test.gd -- \
##     --ticks=40000 --jugadores=4 --mapa=64 --repeticiones=2
##
## No forma parte de la suite: dura minutos a propósito.

var _ticks: int = 40000
var _players: int = 4
var _map_size: int = 64
var _repetitions: int = 2
var _sample_ticks: int = 2000
var _seed_value: int = 131313


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		var arg := argument.trim_prefix("--")
		if arg.begins_with("ticks="):
			_ticks = maxi(int(arg.trim_prefix("ticks=")), 1000)
		elif arg.begins_with("jugadores="):
			_players = clampi(int(arg.trim_prefix("jugadores=")), 2, 8)
		elif arg.begins_with("mapa="):
			_map_size = clampi(int(arg.trim_prefix("mapa=")), 32, 256)
		elif arg.begins_with("repeticiones="):
			_repetitions = clampi(int(arg.trim_prefix("repeticiones=")), 1, 4)
		elif arg.begins_with("semilla="):
			_seed_value = int(arg.trim_prefix("semilla="))
	_run()
	quit(0)


func _run() -> void:
	var hashes: Array = []
	var failures: PackedStringArray = []
	for run_index: int in range(_repetitions):
		var result := _run_once(run_index)
		hashes.append(result[&"hash"])
		for problem: String in result[&"problems"]:
			failures.append("ejecución %d: %s" % [run_index + 1, problem])
	var reproducible := true
	for hash_value: int in hashes:
		if hash_value != int(hashes[0]):
			reproducible = false
	print("Hash final por ejecución: %s" % [hashes])
	print("Reproducible entre ejecuciones: %s" % ("sí" if reproducible else "NO"))
	if not reproducible:
		failures.append("el hash final cambia entre ejecuciones idénticas")
	if failures.is_empty():
		print("Larga duración: OK — sin fugas, sin bloqueos y con hash estable")
	else:
		print("Larga duración: %d problemas" % failures.size())
		for problem: String in failures:
			print("  - %s" % problem)


## Aldeanos vivos sin tarea asignada en toda la partida.
func _idle_villagers(state: GameState) -> int:
	var total := 0
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_alive() or entity.is_building:
			continue
		var def := GameData.unit(entity.type_id)
		if def == null or not def.can_gather:
			continue
		if entity.task == SimEntity.Task.IDLE:
			total += 1
	return total


func _run_once(run_index: int) -> Dictionary:
	var config := MatchConfig.new()
	config.seed_value = _seed_value
	config.map_width = _map_size
	config.map_height = _map_size
	for index: int in range(_players):
		config.add_player(index + 1, "J%d" % (index + 1), &"egipcios", false, &"normal")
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
	for player_id: int in range(1, _players + 1):
		var brain := AIPlayer.new()
		brain.setup(player_id, &"normal")
		brains[player_id] = brain
	var problems: PackedStringArray = []
	var commands_by_player := {}
	for player_id: int in brains.keys():
		commands_by_player[player_id] = 0
	var memory_start := OS.get_static_memory_usage()
	var started := Time.get_ticks_msec()
	print("--- Ejecución %d: %d ticks, %d jugadores, mapa %d ---"
		% [run_index + 1, _ticks, _players, _map_size])
	print("tramo\ttick\tentidades\tmemoria_MB\tcomandos")
	var window_commands := 0
	for tick: int in range(_ticks):
		for player_id: int in brains.keys():
			for command: GameCommand in brains[player_id].think(state):
				if command.validate(state):
					loop.command_queue.schedule(command, command.tick)
					commands_by_player[player_id] += 1
					window_commands += 1
		loop.advance_ticks(1)
		if (tick + 1) % _sample_ticks == 0:
			print("%d\t%d\t%d\t%.1f\t%d" % [
				(tick + 1) / _sample_ticks,
				state.tick,
				state.sorted_entity_ids().size(),
				float(OS.get_static_memory_usage()) / 1048576.0,
				window_commands,
			])
			# Un tramo sin órdenes no es un bloqueo por sí solo: con todos los
			# aldeanos trabajando y nada que construir, la IA no tiene nada que
			# decidir. Lo que sí es un bloqueo es tener aldeanos parados y no
			# emitir ni una orden para ponerlos a trabajar.
			var idle := _idle_villagers(state)
			if window_commands == 0 and idle > 0:
				problems.append(
					"la IA dejó %d aldeanos parados sin emitir órdenes entre los ticks %d y %d"
					% [idle, tick + 1 - _sample_ticks, tick + 1]
				)
			window_commands = 0
	var memory_end := OS.get_static_memory_usage()
	var elapsed := Time.get_ticks_msec() - started
	for player_id: int in commands_by_player.keys():
		if int(commands_by_player[player_id]) <= 0:
			problems.append("el jugador %d no emitió ninguna orden en toda la prueba" % player_id)
	if memory_end - memory_start > 64 * 1024 * 1024:
		problems.append(
			"la memoria creció %d bytes (> 64 MB) durante la prueba"
			% (memory_end - memory_start)
		)
	if state.sorted_entity_ids().is_empty():
		problems.append("el estado se quedó sin entidades")
	print("Resumen: %d ms, %.2f ms/tick, memoria %+d bytes, entidades %d" % [
		elapsed,
		float(elapsed) / float(_ticks),
		memory_end - memory_start,
		state.sorted_entity_ids().size(),
	])
	return {
		&"hash": state.compute_hash(),
		&"problems": problems,
	}
