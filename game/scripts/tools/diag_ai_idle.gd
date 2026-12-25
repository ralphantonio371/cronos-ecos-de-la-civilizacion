extends SceneTree

## Diagnóstico del bloqueo de la IA (fase 13, bloque 1).
##
## Reproduce la partida del banco de larga duración y, en cada tramo, explica por
## qué la IA no emite órdenes: cuántos aldeanos están parados, cuántos nodos de
## recurso con existencias conoce cada jugador, cuántos quedan en el mapa y qué
## recursos tiene. No forma parte de la suite: es una herramienta de medida.
##
## Uso:
##   godot --headless --path . --script res://scripts/tools/diag_ai_idle.gd -- \
##     --ticks=20000 --jugadores=4 --mapa=64

var _ticks: int = 20000
var _players: int = 4
var _map_size: int = 64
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
		elif arg.begins_with("semilla="):
			_seed_value = int(arg.trim_prefix("semilla="))
	_run()
	quit(0)


func _run() -> void:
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

	print("tramo\ttick\tcomandos\tparados\tgather_atascados\tnodos_mapa\tvease_por_jugador")
	for tick: int in range(_ticks):
		for player_id: int in brains.keys():
			for command: GameCommand in brains[player_id].think(state):
				if command.validate(state):
					loop.command_queue.schedule(command, command.tick)
					_window_commands += 1
		loop.advance_ticks(1)
		if (tick + 1) % _sample_ticks != 0:
			continue
		var idle := _idle_villagers(state)
		var stuck := _stuck_gatherers(state)
		var nodes := _nodes_with_stock(state)
		var window := _window_commands
		print("%d\t%d\t%d\t%d\t%d\t%d\t%s" % [
			(tick + 1) / _sample_ticks,
			state.tick,
			window,
			idle,
			stuck,
			nodes,
			_per_player_summary(state, brains),
		])
		_window_commands = 0


var _window_commands: int = 0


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


## Aldeanos con tarea de recolección cuyo nodo sigue vivo pero que llevan sin
## avanzar: síntoma de ruta imposible o de objetivo inalcanzable.
func _stuck_gatherers(state: GameState) -> int:
	var total := 0
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_alive() or entity.is_building:
			continue
		var def := GameData.unit(entity.type_id)
		if def == null or not def.can_gather:
			continue
		if entity.task != SimEntity.Task.GATHER:
			continue
		var target: SimEntity = state.get_entity(entity.gather_target_id)
		if target == null or not target.is_alive() or target.resource_amount <= 0:
			continue
		if not entity.has_path() and entity.gather_progress == 0:
			total += 1
	return total


func _nodes_with_stock(state: GameState) -> int:
	var total := 0
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_alive() or entity.resource_kind == &"":
			continue
		if entity.resource_amount > 0:
			total += 1
	return total


## Por jugador: aldeanos parados, nodos conocidos con existencias por recurso,
## recursos y cola de producción.
func _per_player_summary(state: GameState, brains: Dictionary) -> String:
	var parts: PackedStringArray = []
	for player_id: int in brains.keys():
		var player := state.get_player(player_id)
		if player == null:
			continue
		var idle := 0
		var idle_carry := 0
		var villager_total := 0
		for entity_id: int in state.sorted_entity_ids():
			var entity: SimEntity = state.entities[entity_id]
			if entity.owner_id != player_id or not entity.is_alive() or entity.is_building:
				continue
			var def := GameData.unit(entity.type_id)
			if def == null or not def.can_gather:
				continue
			villager_total += 1
			if entity.task == SimEntity.Task.IDLE:
				idle += 1
				if entity.carry_amount > 0:
					idle_carry += 1
		var known := {}
		for entity_id: int in state.sorted_entity_ids():
			var node: SimEntity = state.entities[entity_id]
			if not node.is_alive() or node.resource_kind == &"" or node.resource_amount <= 0:
				continue
			if state.map == null:
				continue
			var cell := state.map.cell_at_raw(node.position.x.raw, node.position.y.raw)
			if cell < 0 or not state.is_explored_by(player_id, cell):
				continue
			var key := String(node.resource_kind)
			known[key] = int(known.get(key, 0)) + 1
		var probe := AIPlayer.new()
		probe.setup(player_id, &"normal")
		var would: int = probe.decide(state).size()
		parts.append(
			"J%d(v=%d,par=%d,carga=%d,nod=%s,rec=f%d/m%d/o%d/p%d,cola=%d,decidiria=%d)"
			% [
				player_id,
				villager_total,
				idle,
				idle_carry,
				str(known),
				player.get_resource(&"food"),
				player.get_resource(&"wood"),
				player.get_resource(&"gold"),
				player.get_resource(&"stone"),
				player.production.size(),
				would,
			]
		)
	return " ".join(parts)
