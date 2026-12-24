extends SceneTree

## Perfilado final de la simulación (fase 13). Mide, con el reloj del sistema y
## sobre una partida real, lo que el plan pide comparar con el presupuesto de
## 50 ms por tick a 20 Hz:
##
##   - tiempo de carga de los datos y de construir la partida,
##   - memoria estática en reposo y en partida,
##   - coste por tick del conjunto y coste de cada sistema por separado,
##   - número de entidades con el que se mide.
##
## Uso:
##   godot --headless --path . --script res://scripts/tools/profile_sim.gd -- \
##     --jugadores=8 --mapa=96 --ticks=4000
##
## No forma parte de la suite: los tiempos dependen de la máquina.

## Los sistemas se instancian por nombre desde un diccionario porque una lista
## de constantes con clases no es una expresión constante en GDScript.
const SYSTEM_NAMES := [
	"movimiento", "recoleccion", "produccion", "combate",
	"vision", "eras", "investigacion",
]

var _players: int = 8
var _map_size: int = 96
var _ticks: int = 4000


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		var arg := argument.trim_prefix("--")
		if arg.begins_with("jugadores="):
			_players = clampi(int(arg.trim_prefix("jugadores=")), 2, 8)
		elif arg.begins_with("mapa="):
			_map_size = clampi(int(arg.trim_prefix("mapa=")), 32, 256)
		elif arg.begins_with("ticks="):
			_ticks = maxi(int(arg.trim_prefix("ticks=")), 100)
	_run()
	quit(0)


func _run() -> void:
	var memory_idle := OS.get_static_memory_usage()
	print("Memoria en reposo: %d bytes" % memory_idle)

	var load_started := Time.get_ticks_usec()
	var civ_count := GameData.civilizations().size()
	var unit_count := GameData.units().size()
	var build_count := GameData.buildings().size()
	print(
		"Carga de datos: %.2f ms | %d civilizaciones, %d unidades, %d edificios"
		% [_ms_since(load_started), civ_count, unit_count, build_count]
	)

	var config := MatchConfig.new()
	config.seed_value = 909
	config.map_width = _map_size
	config.map_height = _map_size
	for index: int in range(_players):
		config.add_player(index + 1, "J%d" % (index + 1), &"egipcios", false, &"normal")
	var match_started := Time.get_ticks_usec()
	var built := MatchBuilder.build(config)
	var match_ms := _ms_since(match_started)
	var state: GameState = built[&"state"]
	print(
		"Construcción de la partida: %.2f ms | %d jugadores, mapa %d"
		% [match_ms, _players, _map_size]
	)

	var loop := GameLoop.new()
	loop.setup(state)
	var systems: Array = []
	for system_name: String in SYSTEM_NAMES:
		var system: RefCounted = _make_system(system_name)
		loop.add_system(system)
		systems.append([system_name, system])
	var brains := {}
	for player_id: int in range(1, _players + 1):
		var brain := AIPlayer.new()
		brain.setup(player_id, &"dificil")
		brains[player_id] = brain

	var memory_match := OS.get_static_memory_usage()
	print("Memoria en partida: %d bytes (delta %d)" % [memory_match, memory_match - memory_idle])

	var command_usec := 0
	var system_usec := {}
	for entry: Array in systems:
		system_usec[entry[0]] = 0
	var total_started := Time.get_ticks_usec()
	for _tick: int in range(_ticks):
		var command_started := Time.get_ticks_usec()
		for player_id: int in brains.keys():
			for command: GameCommand in brains[player_id].think(state):
				if command.validate(state):
					loop.command_queue.schedule(command, command.tick)
		command_usec += Time.get_ticks_usec() - command_started
		var commands: Array = loop.command_queue.pop_for_tick(state.tick)
		command_started = Time.get_ticks_usec()
		for command: GameCommand in commands:
			if command.validate(state):
				command.apply(state)
		command_usec += Time.get_ticks_usec() - command_started
		for entry: Array in systems:
			var started := Time.get_ticks_usec()
			var system: RefCounted = entry[1]
			system.step(state)
			system_usec[entry[0]] += Time.get_ticks_usec() - started
		state.tick += 1
		state.maybe_update_hash()
	var total_usec := Time.get_ticks_usec() - total_started

	var entities := state.sorted_entity_ids().size()
	var per_tick := float(total_usec) / float(_ticks)
	print(
		"Perfil: %d ticks, %d entidades | %.0f µs/tick (%.2f ms/tick) | presupuesto 50 ms"
		% [_ticks, entities, per_tick, per_tick / 1000.0]
	)
	print("Comandos y cola: %.0f µs/tick" % (float(command_usec) / float(_ticks)))
	var systems_total := 0
	for entry: Array in systems:
		var usec := int(system_usec[entry[0]])
		systems_total += usec
		print(
			"  %s: %.1f µs/tick (%.1f%%)"
			% [entry[0], float(usec) / float(_ticks), 100.0 * float(usec) / float(maxi(total_usec, 1))]
		)
	print(
		"Suma de sistemas: %.0f µs/tick (%.1f%% del total)"
		% [float(systems_total) / float(_ticks), 100.0 * float(systems_total) / float(maxi(total_usec, 1))]
	)


## Instancia el sistema pedido. El orden de la lista es el orden real del bucle,
## así que el reparto de tiempo corresponde a la ruta de código de la partida.
func _make_system(system_name: String) -> RefCounted:
	match system_name:
		"movimiento":
			return MovementSystem.new()
		"recoleccion":
			return GatherSystem.new()
		"produccion":
			return ProductionSystem.new()
		"combate":
			return CombatSystem.new()
		"vision":
			return VisionSystem.new()
		"eras":
			return EraSystem.new()
		"investigacion":
			return ResearchSystem.new()
	return null


func _ms_since(started_usec: int) -> float:
	return float(Time.get_ticks_usec() - started_usec) / 1000.0
