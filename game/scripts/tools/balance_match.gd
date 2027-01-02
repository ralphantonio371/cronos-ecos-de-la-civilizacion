class_name BalanceMatch
extends RefCounted

## Partida de balance IA contra IA, sin presentación, pensada para medirse.
##
## Vive en `scripts/tools` para no alterar el inventario auditado de
## `scripts/sim` (16 archivos) y no toca nodos, relojes del sistema ni azar:
## recibe una semilla, construye el mundo con las mismas piezas que una partida
## real, deja pensar a la IA y avanza ticks. Devuelve un diccionario con lo que de verdad se
## puede medir del estado de la simulación, para que el banco de balance y las
## pruebas usen exactamente la misma ruta de código.

const DEFAULT_TICKS: int = 9000
const DEFAULT_MAP_SIZE: int = 48
const SAMPLE_TICKS: int = 10
## Ticks de calentamiento que no cuentan para el máximo de aldeanos ociosos: la
## IA todavía no ha repartido a nadie y contarlos mediría el arranque.
const IDLE_WARMUP_TICKS: int = 400
const TOWN_CENTER: StringName = &"centro_urbano"
const VILLAGER: StringName = &"aldeano"

## Orden fijo de las columnas: lo usan el CSV del banco y las pruebas.
const COLUMNS: Array[String] = [
	"semilla", "civilizacion_1", "civilizacion_2", "resultado", "ganador",
	"ticks", "era_1", "era_2", "tick_era_2_1", "tick_era_2_2",
	"primer_ataque_1", "primer_ataque_2", "primer_militar_1", "primer_militar_2",
	"aldeanos_1", "aldeanos_2", "ociosos_max_1", "ociosos_max_2",
	"unidades_1", "unidades_2", "edificios_1", "edificios_2",
	"bajas_1", "bajas_2", "recursos_1", "recursos_2",
	"tecnologias_1", "tecnologias_2", "comida_1", "comida_2",
	"madera_1", "madera_2", "oro_1", "oro_2",
	"rechazos_entrenar_1", "rechazos_entrenar_2",
	"rechazos_construir_1", "rechazos_construir_2",
	"rechazos_ataque_1", "rechazos_ataque_2",
	"cargas_1", "cargas_2", "descargas_1", "descargas_2",
	"saqueo_oro_1", "saqueo_oro_2", "naval_oro_1", "naval_oro_2",
	"hash",
]


## Mapa de dos islas separadas por un canal de agua de lado a lado. El generador
## del juego conecta toda la tierra, así que en sus mapas nunca hay un enemigo
## inalcanzable por tierra y el transporte naval de la IA no se activa. El banco
## usa este mapa para medir ese caso. Los jugadores caen a cada lado del canal
## (ver MatchBuilder._start_cell).
const CHANNEL_FIRST_X: int = 20
const CHANNEL_LAST_X: int = 23


## Se parte del mapa del juego (mismos bosques, rocas y oro) y se talla el canal
## encima: sin recursos la IA se queda esperando oro para avanzar de era.
static func island_map(map_size: int, seed_value: int) -> MapDef:
	var map := MapGenerator.generate(map_size, map_size, seed_value)
	var first := map_size * 5 / 12
	var last := first + (CHANNEL_LAST_X - CHANNEL_FIRST_X)
	for y: int in range(map_size):
		for x: int in range(first, last + 1):
			map.set_cell(x, y, MapDef.Terrain.AGUA, false)
	_drop_isolated_water(map, first)
	map.recompute_checksum()
	return map


## Convierte en tierra el agua que no llega al canal. Los lagos del generador
## son agua aislada: un puerto levantado junto a uno produce barcos que nunca
## pueden cruzar al otro lado, así que en el modo islas solo queda agua navegable.
static func _drop_isolated_water(map: MapDef, channel_x: int) -> void:
	var start := map.index(channel_x, 0)
	var reached := PackedByteArray()
	reached.resize(map.cell_count())
	reached.fill(0)
	reached[start] = 1
	var stack := PackedInt32Array([start])
	while not stack.is_empty():
		var current: int = stack[stack.size() - 1]
		stack.remove_at(stack.size() - 1)
		var cx := map.cell_x(current)
		var cy := map.cell_y(current)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx := cx + d.x
			var ny := cy + d.y
			if not map.in_bounds(nx, ny) or not map.is_water_xy(nx, ny):
				continue
			var neighbor := map.index(nx, ny)
			if reached[neighbor] == 0:
				reached[neighbor] = 1
				stack.append(neighbor)
	for y: int in range(map.height):
		for x: int in range(map.width):
			if map.is_water_xy(x, y) and reached[map.index(x, y)] == 0:
				map.set_cell(x, y, MapDef.Terrain.HIERBA, true)


static func run(
	seed_value: int,
	civ_a: StringName,
	civ_b: StringName,
	difficulty: StringName = &"normal",
	map_size: int = DEFAULT_MAP_SIZE,
	ticks: int = DEFAULT_TICKS,
	islands: bool = false
) -> Dictionary:
	var config := MatchConfig.new()
	config.seed_value = seed_value
	config.map_width = map_size
	config.map_height = map_size
	config.add_player(1, "IA 1", civ_a, true, difficulty)
	config.add_player(2, "IA 2", civ_b, true, difficulty)
	var built := MatchBuilder.build_on(config, island_map(map_size, seed_value) if islands else null)
	if built.is_empty():
		return {}
	var state: GameState = built[&"state"]
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(MovementSystem.new())
	loop.add_system(GatherSystem.new())
	loop.add_system(ProductionSystem.new())
	loop.add_system(CombatSystem.new())
	loop.add_system(VisionSystem.new())
	loop.add_system(EraSystem.new())
	loop.add_system(ResearchSystem.new())
	var brains := {}
	for player_id: int in config.player_ids():
		var brain := AIPlayer.new()
		brain.setup(player_id, difficulty)
		brains[player_id] = brain
	var stats := {1: _empty_stats(), 2: _empty_stats()}
	# Órdenes que la IA emite y pasan la validación de la decisión, por tipo.
	var issued := {1: {}, 2: {}}
	var ended_at := 0
	for tick: int in range(ticks):
		for player_id: int in brains.keys():
			if not _has_town_center(state, player_id):
				continue
			var brain: AIPlayer = brains[player_id]
			for command: GameCommand in brain.think(state):
				if command.validate(state):
					loop.command_queue.schedule(command, command.tick)
					issued[player_id][command.type] = int(issued[player_id].get(command.type, 0)) + 1
		loop.advance_ticks(1)
		if tick % SAMPLE_TICKS == 0:
			_sample(state, stats)
		var one_down := not _has_town_center(state, 1)
		var two_down := not _has_town_center(state, 2)
		if one_down or two_down:
			ended_at = state.tick
			break
	if ended_at == 0:
		ended_at = state.tick
	_sample(state, stats)
	var outcome := _outcome(state)
	return {
		&"semilla": seed_value,
		&"civilizacion_1": str(civ_a),
		&"civilizacion_2": str(civ_b),
		&"resultado": outcome[0],
		&"ganador": outcome[1],
		&"ticks": ended_at,
		&"rechazos_avance_era": int(loop.rejected_by_type.get(GameCommand.Type.ADVANCE_ERA, 0)),
		&"era_1": state.get_player(1).era,
		&"era_2": state.get_player(2).era,
		&"tick_era_2_1": int(stats[1][&"tick_era"]),
		&"tick_era_2_2": int(stats[2][&"tick_era"]),
		&"primer_ataque_1": int(stats[1][&"first_attack"]),
		&"primer_ataque_2": int(stats[2][&"first_attack"]),
		&"primer_militar_1": int(stats[1][&"first_military"]),
		&"primer_militar_2": int(stats[2][&"first_military"]),
		&"aldeanos_1": int(stats[1][&"villagers"]),
		&"aldeanos_2": int(stats[2][&"villagers"]),
		&"ociosos_max_1": int(stats[1][&"max_idle"]),
		&"ociosos_max_2": int(stats[2][&"max_idle"]),
		&"unidades_1": int(stats[1][&"units"]),
		&"unidades_2": int(stats[2][&"units"]),
		&"edificios_1": int(stats[1][&"buildings"]),
		&"edificios_2": int(stats[2][&"buildings"]),
		&"bajas_1": int(stats[1][&"kills"]),
		&"bajas_2": int(stats[2][&"kills"]),
		&"recursos_1": int(stats[1][&"resources"]),
		&"recursos_2": int(stats[2][&"resources"]),
		&"tecnologias_1": state.get_player(1).techs.size(),
		&"tecnologias_2": state.get_player(2).techs.size(),
		&"comida_1": state.get_player(1).get_resource(&"food"),
		&"comida_2": state.get_player(2).get_resource(&"food"),
		&"madera_1": state.get_player(1).get_resource(&"wood"),
		&"madera_2": state.get_player(2).get_resource(&"wood"),
		&"oro_1": state.get_player(1).get_resource(&"gold"),
		&"oro_2": state.get_player(2).get_resource(&"gold"),
		&"rechazos_entrenar_1": _rejected(loop, 1, GameCommand.Type.TRAIN_UNIT),
		&"rechazos_entrenar_2": _rejected(loop, 2, GameCommand.Type.TRAIN_UNIT),
		&"rechazos_construir_1": _rejected(loop, 1, GameCommand.Type.BUILD),
		&"rechazos_construir_2": _rejected(loop, 2, GameCommand.Type.BUILD),
		&"rechazos_ataque_1": _rejected(loop, 1, GameCommand.Type.ATTACK),
		&"rechazos_ataque_2": _rejected(loop, 2, GameCommand.Type.ATTACK),
		&"cargas_1": _count(issued, 1, GameCommand.Type.LOAD_UNIT),
		&"cargas_2": _count(issued, 2, GameCommand.Type.LOAD_UNIT),
		&"descargas_1": _count(issued, 1, GameCommand.Type.UNLOAD_UNIT),
		&"descargas_2": _count(issued, 2, GameCommand.Type.UNLOAD_UNIT),
		&"saqueo_oro_1": state.get_player(1).gold_from_loot,
		&"saqueo_oro_2": state.get_player(2).gold_from_loot,
		&"naval_oro_1": state.get_player(1).gold_from_naval,
		&"naval_oro_2": state.get_player(2).gold_from_naval,
		&"hash": state.last_hash,
	}


## Fila CSV en el orden de COLUMNS. Se genera desde el diccionario para que no
## puedan desincronizarse la cabecera y los valores.
static func to_row(result: Dictionary) -> String:
	var values: Array[String] = []
	for column: String in COLUMNS:
		values.append(str(result.get(StringName(column), "")))
	return ",".join(values)


static func _rejected(loop: GameLoop, player_id: int, type: int) -> int:
	return int(loop.rejected_by_player.get("%d:%d" % [player_id, type], 0))


static func _count(issued: Dictionary, player_id: int, type: int) -> int:
	return int(issued[player_id].get(type, 0))


static func _empty_stats() -> Dictionary:
	return {
		# -1 significa «nunca»: el tick 0 también es un tick válido.
		&"first_attack": -1,
		&"first_military": -1,
		&"tick_era": -1,
		&"villagers": 0,
		&"units": 0,
		&"buildings": 0,
		&"kills": 0,
		&"resources": 0,
		&"max_idle": 0,
	}


static func _sample(state: GameState, stats: Dictionary) -> void:
	for player_id: int in [1, 2]:
		var record: Dictionary = stats[player_id]
		var player := state.get_player(player_id)
		if player == null:
			continue
		var villagers := 0
		var idle := 0
		var units := 0
		var buildings := 0
		var kills := 0
		var attacking := false
		var military_building := false
		for entity_id: int in state.sorted_entity_ids():
			var entity: SimEntity = state.entities[entity_id]
			if entity.owner_id != player_id or not entity.is_alive():
				continue
			kills += entity.kills
			if entity.is_building:
				buildings += 1
				if not military_building and entity.type_id != TOWN_CENTER and _trains_military(entity.type_id):
					military_building = true
				continue
			units += 1
			if entity.type_id == VILLAGER:
				villagers += 1
				if entity.task == SimEntity.Task.IDLE:
					idle += 1
			if entity.attack_target_id != 0:
				attacking = true
		if int(record[&"first_attack"]) < 0 and attacking:
			record[&"first_attack"] = state.tick
		if int(record[&"first_military"]) < 0 and military_building:
			record[&"first_military"] = state.tick
		if player.era >= 2 and int(record[&"tick_era"]) < 0:
			record[&"tick_era"] = state.tick
		record[&"villagers"] = villagers
		record[&"units"] = units
		record[&"buildings"] = buildings
		record[&"kills"] = kills
		if state.tick > IDLE_WARMUP_TICKS:
			record[&"max_idle"] = maxi(int(record[&"max_idle"]), idle)
		var total := 0
		for key: StringName in PlayerState.RESOURCE_KEYS:
			total += player.get_resource(key)
		record[&"resources"] = total


static func _trains_military(building_id: StringName) -> bool:
	var definition := GameData.building(building_id)
	if definition == null:
		return false
	for unit_id: StringName in definition.trains:
		var unit := GameData.unit(unit_id)
		if unit != null and unit.attack > 0:
			return true
	return false


static func _has_town_center(state: GameState, player_id: int) -> bool:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id != player_id or not entity.is_building or not entity.is_alive():
			continue
		if entity.type_id == TOWN_CENTER:
			return true
	return false


static func _outcome(state: GameState) -> Array:
	## Gana quien conserva su centro urbano. Si los dos lo conservan al llegar al
	## límite de ticks, la partida queda tablas y se decide por bajas, no por una
	## impresión: es la única medida de progreso que el estado guarda por entidad.
	var one := _has_town_center(state, 1)
	var two := _has_town_center(state, 2)
	if one and not two:
		return ["victoria", 1]
	if two and not one:
		return ["victoria", 2]
	if not one and not two:
		return ["mutua", 0]
	var kills_one := _kills(state, 1)
	var kills_two := _kills(state, 2)
	if kills_one > kills_two:
		return ["tablas_por_bajas", 1]
	if kills_two > kills_one:
		return ["tablas_por_bajas", 2]
	return ["tablas", 0]


static func _kills(state: GameState, player_id: int) -> int:
	var total := 0
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id == player_id:
			total += entity.kills
	return total
