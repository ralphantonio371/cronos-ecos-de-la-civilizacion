extends SceneTree

## Diagnóstico de la formación de ejército de la IA (fase 13, bloque 2).
##
## El banco de balance muestra partidas que no se resuelven. Este diagnóstico
## explica por qué: en cada tramo imprime, por jugador, aldeanos, unidades
## militares vivas, población usada y capacidad, cola de producción, edificios y
## cuántas órdenes decide la IA en ese instante. No forma parte de la suite.
##
## Uso:
##   godot --headless --path . --script res://scripts/tools/diag_ai_army.gd -- \
##     --ticks=20000 --jugadores=2 --mapa=48

var _ticks: int = 20000
var _players: int = 2
var _map_size: int = 48
var _sample_ticks: int = 2000
var _seed_value: int = 700000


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

	print("tramo\ttick\tcomando_por_jugador")
	for tick: int in range(_ticks):
		for player_id: int in brains.keys():
			for command: GameCommand in brains[player_id].think(state):
				if command.validate(state):
					loop.command_queue.schedule(command, command.tick)
		loop.advance_ticks(1)
		if (tick + 1) % _sample_ticks != 0:
			continue
		print("%d\t%d\t%s" % [
			(tick + 1) / _sample_ticks,
			state.tick,
			_per_player_summary(state, brains),
		])


## Por jugador: aldeanos, militares, población, cola, edificios y decisión actual.
func _per_player_summary(state: GameState, brains: Dictionary) -> String:
	var parts: PackedStringArray = []
	for player_id: int in brains.keys():
		var player := state.get_player(player_id)
		if player == null:
			continue
		var villagers := 0
		var military := 0
		var buildings := 0
		for entity_id: int in state.sorted_entity_ids():
			var entity: SimEntity = state.entities[entity_id]
			if entity.owner_id != player_id or not entity.is_alive():
				continue
			if entity.is_building:
				buildings += 1
				continue
			var def := GameData.unit(entity.type_id)
			if def == null:
				continue
			if def.can_gather:
				villagers += 1
			elif entity.attack > 0:
				military += 1
		var attacking := 0
		var moving := 0
		var idle := 0
		var hp_sum := 0
		var nearest := 1 << 30
		var targets_buildings := 0
		for entity_id: int in state.sorted_entity_ids():
			var unit: SimEntity = state.entities[entity_id]
			if unit.owner_id != player_id or not unit.is_alive() or unit.is_building:
				continue
			if unit.attack <= 0:
				continue
			var def := GameData.unit(unit.type_id)
			if def != null and def.can_gather:
				continue
			if unit.task == SimEntity.Task.ATTACK:
				attacking += 1
				hp_sum += unit.hp
				var target: SimEntity = state.get_entity(unit.attack_target_id)
				if target != null and target.is_alive():
					var dx := target.position.x.raw - unit.position.x.raw
					var dy := target.position.y.raw - unit.position.y.raw
					var dist := int(sqrt(float(dx * dx + dy * dy)))
					if dist < nearest:
						nearest = dist
					if target.is_building:
						targets_buildings += 1
			elif unit.has_path():
				moving += 1
			elif unit.task == SimEntity.Task.IDLE:
				idle += 1
		var probe_path := -1
		if state.pathfinder != null and state.map != null:
			for entity_id: int in state.sorted_entity_ids():
				var unit: SimEntity = state.entities[entity_id]
				if unit.owner_id != player_id or not unit.is_alive() or unit.is_building:
					continue
				if unit.task != SimEntity.Task.ATTACK:
					continue
				var target: SimEntity = state.get_entity(unit.attack_target_id)
				if target == null or not target.is_alive():
					continue
				var a := state.map.cell_at_raw(unit.position.x.raw, unit.position.y.raw)
				var b := _nearest_walkable(state.map, state.map.cell_at_raw(target.position.x.raw, target.position.y.raw))
				if a >= 0 and b >= 0:
					var wa: int = state.pathfinder.map.walkable[a] if state.pathfinder.map != null else -9
					var wb: int = state.pathfinder.map.walkable[b] if state.pathfinder.map != null else -9
					probe_path = state.pathfinder.find_path(a, b).size()
					if probe_path == 0:
						print("sonda a=%d(w=%d) b=%d(w=%d) mapa_igual=%s" % [
							a, wa, b, wb,
							"si" if state.pathfinder.map == state.map else "no",
						])
				break
		var visible_enemies := 0
		for entity_id: int in state.sorted_entity_ids():
			var other: SimEntity = state.entities[entity_id]
			if other.owner_id == player_id or not other.is_alive():
				continue
			var cell := state.map.cell_at_raw(other.position.x.raw, other.position.y.raw) if state.map != null else -1
			if cell >= 0 and state.is_visible_to(player_id, cell):
				visible_enemies += 1
		var probe := AIPlayer.new()
		probe.setup(player_id, &"normal")
		var would: int = probe.decide(state).size()
		parts.append(
			"J%d(v=%d,m=%d,pob=%d/%d,cola=%d,edif=%d,decidiria=%d,atk=%d,mov=%d,par=%d,ven=%d,hp=%d,dmin=%d,tged=%d,cam=%d,mil=%s)"
			% [
				player_id,
				villagers,
				military,
				player.population_used,
				player.population_capacity,
				player.production.size(),
				buildings,
				would,
				attacking,
				moving,
				idle,
				visible_enemies,
				hp_sum,
				nearest,
				targets_buildings,
				probe_path,
				_military_probe(state, player),
			]
		)
	return " ".join(parts)


## Qué unidades militares puede entrenar el jugador y si el comando pasaría la
## validación: separa «no hay productor» de «no se puede pagar» de «sin población».
func _military_probe(state: GameState, player: PlayerState) -> String:
	var owned: Array = []
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id != player.id or not entity.is_alive() or not entity.is_building:
			continue
		owned.append(entity)
	var out: PackedStringArray = []
	var unit_ids: Array = GameData.units().keys()
	unit_ids.sort()
	for unit_id: StringName in unit_ids:
		var unit_def := GameData.unit(unit_id)
		if unit_def == null or unit_def.can_gather or unit_def.attack <= 0:
			continue
		if unit_def.civilization != &"" and unit_def.civilization != player.civilization:
			continue
		var producer := -1
		for building: SimEntity in owned:
			var building_def := GameData.building(building.type_id)
			if building_def != null and building_def.trains.has(unit_id):
				producer = building.id
				break
		if producer < 0:
			continue
		var command := TrainUnitCommand.new()
		command.player_id = player.id
		command.building_id = producer
		command.unit_id = unit_id
		var valid := command.validate(state)
		out.append("%s/%s" % [String(unit_id), "si" if valid else "no"])
	var units: Array = []
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id == player.id and entity.is_alive() and not entity.is_building:
			units.append(entity)
	var probe := AIPlayer.new()
	probe.setup(player.id, &"normal")
	var train_commands: Array = []
	probe.call("_collect_training_orders", state, player, units, owned, train_commands)
	var villagers: int = int(probe.call("_count_role", state, units, true))
	var army: int = int(probe.call("_count_role", state, units, false))
	var reserve: bool = bool(probe.call("_has_economy_reserve", player))
	var saving: bool = bool(probe.call("_saving_for_era", state, player))
	var chosen: StringName = probe.call("_choose_trainable", state, player, owned, false)
	out.append("traza[v=%d,a=%d,reserva=%s,ahorra=%s,elige=%s,ordenes=%d]" % [
		villagers,
		army,
		"si" if reserve else "no",
		"si" if saving else "no",
		String(chosen),
		train_commands.size(),
	])
	return ",".join(out)


## Celda transitable más cercana. El centro de un edificio no es transitable, así
## que sondear la ruta hasta él siempre devolvía cero celdas y hacía parecer que
## el objetivo era inalcanzable.
func _nearest_walkable(map: MapDef, cell: int) -> int:
	if cell < 0:
		return -1
	if map.is_walkable_index(cell):
		return cell
	var cx := map.cell_x(cell)
	var cy := map.cell_y(cell)
	for radius: int in range(1, 9):
		for offset_y: int in range(-radius, radius + 1):
			for offset_x: int in range(-radius, radius + 1):
				if maxi(absi(offset_x), absi(offset_y)) != radius:
					continue
				if map.is_walkable_xy(cx + offset_x, cy + offset_y):
					return map.index(cx + offset_x, cy + offset_y)
	return -1
