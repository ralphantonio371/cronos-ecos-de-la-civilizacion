class_name AIPlayer
extends RefCounted

## Inteligencia artificial determinista para un jugador de la simulación.
##
## Reglas de diseño (fase 8):
## - No usa azar, reloj del sistema ni coma flotante: decide con enteros y con
##   el estado visible del jugador, así que dos ejecuciones dan lo mismo.
## - No recibe recursos gratis ni conoce el mapa oculto: solo mira celdas
##   exploradas y entidades visibles, y paga los mismos costes que un humano.
## - Las dificultades cambian la cadencia de decisión y los objetivos económicos
##   y militares, nunca las reglas ni las trampas.
## - Devuelve comandos serializables normales; la simulación los valida y los
##   aplica como los de cualquier jugador.

const COMMAND_DELAY_TICKS: int = 2
const MAX_GATHER_ORDERS: int = 4
const MAX_ATTACK_ORDERS: int = 12
const MAX_REACH_CHECKS: int = 8
const MAX_NODE_REACH_CHECKS: int = 4
const MAX_SCOUT_ORDERS: int = 1
const MAX_SCOUT_ORDERS_READY: int = 12
const DEFAULT_DIFFICULTY: StringName = &"normal"

## Cada dificultad define comportamiento, no ventajas. Los valores son enteros
## para que el cálculo sea idéntico en todas las plataformas.
const DIFFICULTY_CONFIG := {
	&"muy_facil": {
		&"nombre": "Muy Fácil",
		&"decision_ticks": 80,
		&"villager_target": 8,
		&"army_target": 4,
		&"population_target": 10,
		&"attack_threshold": 6,
		&"max_queue": 1,
		&"research": false,
		&"advance_era": false,
		&"scout": false,
	},
	&"facil": {
		&"nombre": "Fácil",
		&"decision_ticks": 55,
		&"villager_target": 10,
		&"army_target": 8,
		&"population_target": 20,
		&"attack_threshold": 8,
		&"max_queue": 2,
		&"research": true,
		&"advance_era": false,
		&"scout": true,
	},
	&"normal": {
		&"nombre": "Normal",
		&"decision_ticks": 35,
		&"villager_target": 12,
		&"army_target": 12,
		&"population_target": 30,
		&"attack_threshold": 10,
		&"max_queue": 2,
		&"research": true,
		&"advance_era": true,
		&"scout": true,
	},
	&"dificil": {
		&"nombre": "Difícil",
		&"decision_ticks": 22,
		&"villager_target": 14,
		&"army_target": 18,
		&"population_target": 50,
		&"attack_threshold": 12,
		&"max_queue": 3,
		&"research": true,
		&"advance_era": true,
		&"scout": true,
	},
	&"legendaria": {
		&"nombre": "Legendaria",
		&"decision_ticks": 14,
		&"villager_target": 16,
		&"army_target": 24,
		&"population_target": 70,
		&"attack_threshold": 14,
		&"max_queue": 3,
		&"research": true,
		&"advance_era": true,
		&"scout": true,
	},
}

const DIFFICULTY_ORDER := [&"muy_facil", &"facil", &"normal", &"dificil", &"legendaria"]

var player_id: int = 0
var difficulty: StringName = DEFAULT_DIFFICULTY
var decision_ticks: int = 35
var villager_target: int = 12
var army_target: int = 12
var attack_threshold: int = 10
var max_queue: int = 2
var research_enabled: bool = true
var era_enabled: bool = true
## Transportes que la IA tiene en misión este turno. El ataque no los envía a pelear.
var _ferry_ids: Dictionary = {}
## Edificio rival al que se dirige la misión de transporte en curso (0 = ninguna).
var _ferry_target_id: int = 0
var _ferry_started_tick: int = 0
## Celdas que las construcciones de esta decisión ya ocupan (solo dura una decisión).
var _decision_reserved: Dictionary = {}
var scout_enabled: bool = true
## Tope de población que la IA intenta alcanzar construyendo casas. Cambia con la
## dificultad, pero no da ninguna ventaja: las casas se pagan como las de un
## humano y ocupan terreno.
var population_target: int = 30

var _last_decision_tick: int = -1
## Último tick en que la IA pidió una investigación. Evita encolar dos veces la
## misma tecnología mientras la primera todavía no ha empezado (la segunda se
## rechazaría al ejecutarse).
var _last_research_tick: int = -100000
var _sequence: int = 0
var _node_reach_checks: int = 0
## Nodos sin ruta de acercamiento: tick en que fallaron. Sin esto, el nodo más
## cercano (que no tenía ruta) se reintentaba en cada decisión y los aldeanos
## quedaban ociosos para siempre: medido, la comida de una base quedó sin recolectar.
var _unreachable_nodes: Dictionary = {}
const NODE_BLACKLIST_TICKS: int = 600
## Último tick en que esta IA emitió gasto (construir, entrenar, investigar) y
## último en que emitió una orden de era. Sirven para no dejar la era sin pagar.
var _last_spend_tick: int = -100000
var _era_order_tick: int = -100000

## Mercancías que la IA intenta mantener en reserva antes de gastar en ejército.
const ECONOMY_RESERVE := {
	&"food": 200,
	&"wood": 200,
	&"gold": 80,
	&"stone": 60,
}
const GATHER_PRIORITY := [&"food", &"wood", &"gold", &"stone"]
## Porcentaje mínimo de aldeanos para cada recurso que falta para la era.
const ERA_MIN_SHARE: int = 10
## Reparto deseado de aldeanos por recurso (porcentajes sobre el total). Sin
## reparto todos los aldeanos persiguen el recurso más deficitario a la vez y la
## economía se queda sin madera ni oro aunque sobre comida.
const GATHER_PLAN := {
	&"food": 40,
	&"wood": 35,
	&"gold": 20,
	&"stone": 5,
}
## Cuando la comida escasea se vuelca la economía en ella: es el recurso que
## limita criar aldeanos y ejército.
const GATHER_PLAN_HUNGRY := {
	&"food": 65,
	&"wood": 22,
	&"gold": 13,
	&"stone": 0,
}
const FOOD_ALERT: int = 50
## Carbón y petróleo entran en el reparto cuando la IA tiene terminada su central o
## su refinería (docs/02). Cada uno toma esta parte fija de los aldeanos.
const FUEL_SHARE: int = 10
const CENTRAL_ID: StringName = &"central_de_carbon"
const REFINERY_ID: StringName = &"refineria"
## Todo recurso que la IA puede repartir a sus aldeanos, por orden de prioridad.
const GATHER_KINDS := [&"food", &"wood", &"gold", &"stone", &"coal", &"oil"]
## Margen para que una investigación pedida llegue a ejecutarse antes de pedir
## otra; cubre el retardo de entrada de la red.
const RESEARCH_COOLDOWN: int = 40
## Margen por recurso: entre que se pide la investigación y se ejecuta pueden
## completarse otras órdenes que gasten ese mismo recurso.
const RESEARCH_SURPLUS: int = 60
## Vivienda básica: la única construcción que la IA levanta por ahora. Sube el
## tope de población, que es lo que la deja crecer más allá del inicial.
const HOUSE_ID: StringName = &"casa"
const TOWN_CENTER_ID: StringName = &"centro_urbano"
const HOUSE_SEARCH_RADIUS: int = 12
## Una casa a radio 3 ocupa el anillo por el que los aldeanos y el ejército
## llegan al centro urbano (huella 4): cerrado ese anillo, el centro queda
## intacto pero inalcanzable, y ni se entrega ni se ataca. Medido en el banco.
const HOUSE_MIN_RADIUS: int = 5
## Edificios militares que la IA mantiene desde la era 1, más uno cada tres eras.
const MILITARY_BUILDING_BASE: int = 1
const HOUSE_CELLS_PER_RING: int = 48
const FREE_POPULATION_MARGIN: int = 3


static func difficulty_ids() -> Array:
	return DIFFICULTY_ORDER.duplicate()


static func difficulty_name(difficulty_id: StringName) -> String:
	## Nombre visible de la dificultad. Se resuelve al pintar; el valor de la
	## tabla queda como respaldo para una dificultad sin traducir.
	var config: Dictionary = DIFFICULTY_CONFIG.get(difficulty_id, {})
	return Locale.data_text(&"difficulty", difficulty_id, String(config.get(&"nombre", "Normal")))


func setup(p_player_id: int, p_difficulty: StringName = DEFAULT_DIFFICULTY) -> bool:
	var config: Dictionary = DIFFICULTY_CONFIG.get(p_difficulty, {})
	if config.is_empty():
		return false
	player_id = p_player_id
	difficulty = p_difficulty
	decision_ticks = int(config[&"decision_ticks"])
	villager_target = int(config[&"villager_target"])
	army_target = int(config[&"army_target"])
	attack_threshold = int(config[&"attack_threshold"])
	max_queue = int(config[&"max_queue"])
	research_enabled = bool(config[&"research"])
	era_enabled = bool(config[&"advance_era"])
	scout_enabled = bool(config[&"scout"])
	population_target = int(config.get(&"population_target", 30))
	_last_decision_tick = -1
	_sequence = 0
	return true


## Punto de entrada periódico: decide como mucho una vez cada `decision_ticks`.
## Devuelve una lista de comandos ya programados para el tick de ejecución.
func think(state: GameState) -> Array:
	if state == null:
		return []
	if _last_decision_tick >= 0 and state.tick - _last_decision_tick < decision_ticks:
		return []
	_last_decision_tick = state.tick
	return decide(state)


## Decide sin tocar el estado. Es pública para poder probar una decisión aislada.
func decide(state: GameState) -> Array:
	var commands: Array = []
	_ferry_ids.clear()
	_decision_reserved.clear()
	var player := state.get_player(player_id)
	if player == null or not player.alive:
		return commands
	var units := _own_units(state, player_id)
	var buildings := _own_buildings(state, player_id)
	if units.is_empty() and buildings.is_empty():
		return commands
	_collect_gather_orders(state, units, commands)
	# La era va antes que el gasto: si se puede pagar, tiene prioridad. Las órdenes
	# se ejecutan COMMAND_DELAY_TICKS después, así que mientras una era está en
	# vuelo no se emite gasto nuevo: lo dejaría sin recursos al ejecutarse.
	_collect_era_order(state, player, buildings, commands)
	var first_spend := commands.size()
	if not _era_order_pending(state):
		_collect_build_orders(state, player, buildings, commands)
		_collect_military_building_orders(state, player, buildings, commands)
		_collect_energy_orders(state, player, buildings, commands)
		_collect_training_orders(state, player, units, buildings, commands)
		_collect_research_orders(state, player, commands)
		_collect_ferry_orders(state, player, units, buildings, commands)
	commands = _keep_affordable(state, player, commands)
	for index: int in range(first_spend, commands.size()):
		if _is_spending(commands[index]):
			_last_spend_tick = state.tick
	_collect_attack_orders(state, units, commands)
	_collect_scout_orders(state, units, commands)
	return commands


func _new_command(template: GameCommand, state: GameState) -> GameCommand:
	template.player_id = player_id
	template.tick = state.tick + COMMAND_DELAY_TICKS
	template.sequence = _sequence
	_sequence += 1
	return template


func _own_units(state: GameState, owner: int) -> Array:
	var result: Array = []
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id != owner or not entity.is_alive() or entity.is_building:
			continue
		result.append(entity)
	return result


func _own_buildings(state: GameState, owner: int) -> Array:
	var result: Array = []
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id != owner or not entity.is_alive() or not entity.is_building:
			continue
		result.append(entity)
	return result


func _entity_cell(state: GameState, entity: SimEntity) -> int:
	if state.map == null:
		return -1
	return state.map.cell_at_raw(entity.position.x.raw, entity.position.y.raw)


func _distance_sq(a: SimEntity, b: SimEntity) -> int:
	var dx: int = a.position.x.raw - b.position.x.raw
	var dy: int = a.position.y.raw - b.position.y.raw
	return dx * dx + dy * dy


# --- Economía -------------------------------------------------------------


func _collect_gather_orders(state: GameState, units: Array, commands: Array) -> void:
	_node_reach_checks = 0
	# El reparto se calcula una sola vez por pasada: buscar los edificios de
	# combustible recorre todas las entidades, y se pediría por cada aldeano.
	var plan := _resource_plan(state)
	var orders := 0
	var villager_total := 0
	var kind_counts := {}
	# Cuenta a todo aldeano asignado a un nodo, esté recolectando o volviendo con
	# carga: si solo contara a los que van sin carga, el reparto no vería la
	# comida que ya llega al centro y seguiría sin asignar madera.
	for entity: SimEntity in units:
		var def := GameData.unit(entity.type_id)
		if def == null or not def.can_gather:
			continue
		villager_total += 1
		var current: SimEntity = state.get_entity(entity.gather_target_id)
		if current == null or not current.is_alive() or current.resource_amount <= 0:
			continue
		var kind: StringName = current.resource_kind
		kind_counts[kind] = int(kind_counts.get(kind, 0)) + 1
	for entity: SimEntity in units:
		if orders >= MAX_GATHER_ORDERS:
			return
		var unit_def := GameData.unit(entity.type_id)
		if unit_def == null or not unit_def.can_gather:
			continue
		if entity.task == SimEntity.Task.RETURN:
			# Está volviendo con la carga: interrumpirlo perdería el viaje.
			continue
		var held: SimEntity = state.get_entity(entity.gather_target_id)
		var holds_node := held != null and held.is_alive() and held.resource_amount > 0
		if entity.task == SimEntity.Task.GATHER and holds_node:
			if entity.carry_amount > 0:
				continue
			# Sin carga, el aldeano puede cambiar de nodo sin perder nada. Se le
			# quita de su recurso actual para que el reparto decida si lo cambia.
			var held_kind: StringName = held.resource_kind
			kind_counts[held_kind] = int(kind_counts.get(held_kind, 0)) - 1
			var wanted_now := _pick_resource_kind(plan, kind_counts, villager_total)
			if wanted_now == held_kind:
				kind_counts[held_kind] = int(kind_counts.get(held_kind, 0)) + 1
				continue
			var moved := _best_resource(state, entity, unit_def, wanted_now, plan)
			if moved != null and not _can_reach_node(state, entity, moved):
				moved = null
			if moved == null or moved.id == held.id or moved.resource_kind != wanted_now:
				kind_counts[held_kind] = int(kind_counts.get(held_kind, 0)) + 1
				continue
			kind_counts[wanted_now] = int(kind_counts.get(wanted_now, 0)) + 1
			var switch := GatherCommand.new()
			switch.entity_id = entity.id
			switch.target_id = moved.id
			_new_command(switch, state)
			if switch.validate(state):
				commands.append(switch)
				orders += 1
			continue
		var wanted := _pick_resource_kind(plan, kind_counts, villager_total)
		# Un nodo sin ruta se marca como inalcanzable y la búsqueda vuelve a
		# elegir, así que el aldeano prueba los siguientes en vez de quedarse
		# parado hasta la próxima decisión (medido: seis ociosos junto al centro).
		var target: SimEntity = null
		for _attempt: int in range(MAX_NODE_REACH_CHECKS):
			var candidate := _best_resource(state, entity, unit_def, wanted, plan)
			if candidate == null or _node_reach_checks >= MAX_NODE_REACH_CHECKS:
				break
			if _can_reach_node(state, entity, candidate):
				target = candidate
				break
		if target == null:
			continue
		kind_counts[target.resource_kind] = int(kind_counts.get(target.resource_kind, 0)) + 1
		var command := GatherCommand.new()
		command.entity_id = entity.id
		command.target_id = target.id
		_new_command(command, state)
		if command.validate(state):
			commands.append(command)
			orders += 1


## Verdadero si el aldeano tiene ruta hasta el nodo, con el mismo radio que usa
## el sistema de recolección para acercarse.
func _can_reach_node(state: GameState, entity: SimEntity, node: SimEntity) -> bool:
	if _node_blocked(state, node):
		return false
	# Tope por decisión: cada comprobación es una búsqueda de ruta, y un aldeano
	# encerrado se comprobaba en cada decisión (medido: partidas de 5 veces más
	# tiempo). Lo que no se comprueba espera a la siguiente decisión, y no se
	# marca como inalcanzable porque no se llegó a probar.
	if _node_reach_checks >= MAX_NODE_REACH_CHECKS:
		return false
	_node_reach_checks += 1
	var reachable := not PathHelper.approach_route(
		state, entity, node, GatherSystem.ADJACENT_RAW, 3
	).is_empty()
	if not reachable:
		_unreachable_nodes[node.id] = state.tick
	return reachable


## Verdadero mientras el nodo esté marcado como inalcanzable hace poco.
func _node_blocked(state: GameState, node: SimEntity) -> bool:
	if not _unreachable_nodes.has(node.id):
		return false
	return state.tick - int(_unreachable_nodes[node.id]) < NODE_BLACKLIST_TICKS


## Elige el recurso que más falta para el reparto deseado, en unidades de tanto
## por ciento, con el orden de prioridad como desempate determinista.
func _pick_resource_kind(
	plan: Dictionary, kind_counts: Dictionary, villager_total: int
) -> StringName:
	var best: StringName = GATHER_PRIORITY[0]
	var best_score := 0
	var first := true
	for kind: StringName in GATHER_KINDS:
		var share := int(plan.get(kind, 0))
		# Un recurso sin reparto no se persigue, ni cuando nadie lo recolecta: su
		# puntuación sería 0 y ganaría a los que están sobreasignados.
		if share <= 0:
			continue
		var score := share * villager_total - int(kind_counts.get(kind, 0)) * 100
		if first or score > best_score:
			best = kind
			best_score = score
			first = false
	return best


## Reparto vigente: el de la era cuando se está ahorrando para avanzar, el de
## emergencia si la comida está por debajo del aviso, y el normal el resto del
## tiempo. Determinista: depende solo del estado de la simulación.
func _resource_plan(state: GameState) -> Dictionary:
	var base := _base_resource_plan(state)
	var extra := {}
	if state.has_completed_building(player_id, CENTRAL_ID):
		extra[&"coal"] = FUEL_SHARE
	if state.has_completed_building(player_id, REFINERY_ID):
		extra[&"oil"] = FUEL_SHARE
	if extra.is_empty():
		return base
	# Lo que piden el carbón y el petróleo sale del reparto normal, en proporción.
	var reserved := 0
	for kind: StringName in extra.keys():
		reserved += int(extra[kind])
	var plan := {}
	for kind: StringName in base.keys():
		plan[kind] = int(base[kind]) * (100 - reserved) / 100
	for kind: StringName in extra.keys():
		plan[kind] = int(extra[kind])
	return plan


func _base_resource_plan(state: GameState) -> Dictionary:
	var player := state.get_player(player_id)
	if player == null:
		return GATHER_PLAN
	if _saving_for_era(state, player):
		var era_plan := _era_gather_plan(player)
		if not era_plan.is_empty():
			return era_plan
	if player.get_resource(&"food") < FOOD_ALERT:
		return GATHER_PLAN_HUNGRY
	return GATHER_PLAN


## Mientras falta para la siguiente era, el reparto apunta a lo que de verdad
## falta. Medido en el banco de balance: sin esto la IA juntaba miles de
## recursos sobrantes de piedra y oro, dejaba la comida corta y no llegaba a
## pagar la era en 9000 ticks, así que ninguna partida salía de la era 1.
func _era_gather_plan(player: PlayerState) -> Dictionary:
	var era_def := GameData.era(player.era)
	if era_def == null or era_def.is_final():
		return {}
	var total := 0
	var missing := {}
	for kind: StringName in GATHER_PRIORITY:
		var needed := int(era_def.advance_cost.get(kind, 0))
		var gap := maxi(0, needed - player.get_resource(kind))
		missing[kind] = gap
		total += gap
	if total <= 0:
		return {}
	# Cada recurso que falta recibe al menos ERA_MIN_SHARE. Antes, un hueco
	# pequeño (2 de oro frente a 243 de comida) redondeaba a 0 aldeanos y la era
	# no se pagaba nunca: la IA se quedaba guardando para siempre. Medido en el
	# banco de islas. El resto se reparte según lo que falta y el total suma 100.
	var missing_kinds: Array = []
	for kind: StringName in GATHER_PRIORITY:
		if int(missing[kind]) > 0:
			missing_kinds.append(kind)
	var plan := {}
	var free := 100 - ERA_MIN_SHARE * missing_kinds.size()
	var assigned := 0
	var largest: StringName = &""
	for kind: StringName in missing_kinds:
		var share := ERA_MIN_SHARE + int(missing[kind]) * free / total
		plan[kind] = share
		assigned += share
		if largest == &"" or int(missing[kind]) > int(missing[largest]):
			largest = kind
	if largest != &"":
		plan[largest] = int(plan[largest]) + (100 - assigned)
	return plan


func _best_resource(
	state: GameState, entity: SimEntity, unit_def: UnitDef, desired_override: StringName, plan: Dictionary
) -> SimEntity:
	var desired := desired_override
	if desired == &"":
		desired = _desired_resource(state)
	var best: SimEntity = null
	var best_distance := 0
	for entity_id: int in state.sorted_entity_ids():
		var node: SimEntity = state.entities[entity_id]
		if not node.is_alive() or node.resource_kind == &"" or node.resource_amount <= 0:
			continue
		if not unit_def.gather_kinds.has(node.resource_kind):
			continue
		if _node_blocked(state, node):
			continue
		var cell := _entity_cell(state, node)
		if cell < 0 or not state.is_explored_by(player_id, cell):
			continue
		if node.resource_kind != desired:
			continue
		var distance := _distance_sq(entity, node)
		if best == null or distance < best_distance or (
			distance == best_distance and node.id < best.id
		):
			best = node
			best_distance = distance
	if best != null:
		return best
	# Si no queda el recurso prioritario, cualquier recurso conocido sirve. El carbón y
	# el petróleo solo cuentan si la IA tiene el edificio que los recibe.
	for entity_id: int in state.sorted_entity_ids():
		var node: SimEntity = state.entities[entity_id]
		if not node.is_alive() or node.resource_kind == &"" or node.resource_amount <= 0:
			continue
		if not unit_def.gather_kinds.has(node.resource_kind):
			continue
		if _node_blocked(state, node):
			continue
		var is_fuel := node.resource_kind == &"coal" or node.resource_kind == &"oil"
		if is_fuel and int(plan.get(node.resource_kind, 0)) <= 0:
			continue
		var cell := _entity_cell(state, node)
		if cell < 0 or not state.is_explored_by(player_id, cell):
			continue
		var distance := _distance_sq(entity, node)
		if best == null or distance < best_distance or (
			distance == best_distance and node.id < best.id
		):
			best = node
			best_distance = distance
	return best


func _desired_resource(state: GameState) -> StringName:
	var player := state.get_player(player_id)
	if player == null:
		return &"food"
	var best_kind: StringName = &"food"
	var best_deficit := -1
	for kind: StringName in GATHER_PRIORITY:
		var reserve := int(ECONOMY_RESERVE.get(kind, 0))
		var deficit := reserve - player.get_resource(kind)
		if deficit > best_deficit:
			best_deficit = deficit
			best_kind = kind
	return best_kind


func _count_role(state: GameState, units: Array, gathering: bool) -> int:
	var total := 0
	for entity: SimEntity in units:
		var unit_def := GameData.unit(entity.type_id)
		if unit_def == null:
			continue
		if unit_def.can_gather == gathering:
			total += 1
	return total


func _queued_count(player: PlayerState, gathering: bool) -> int:
	var total := 0
	for entry: Array in player.production:
		var unit_def := GameData.unit(StringName(entry[1]))
		if unit_def == null:
			continue
		if unit_def.can_gather == gathering:
			total += 1
	return total


func _collect_training_orders(
	state: GameState, player: PlayerState, units: Array, buildings: Array, commands: Array
) -> void:
	if player.production.size() >= max_queue * maxi(1, buildings.size()):
		return
	var villagers := _count_role(state, units, true) + _queued_count(player, true)
	if villagers < villager_target:
		var villager_id := _choose_trainable(state, player, buildings, true)
		if villager_id != &"":
			_append_train(state, player, buildings, villager_id, commands)
			return
	var army := _count_role(state, units, false) + _queued_count(player, false)
	if army >= _army_cap(player):
		return
	if villagers * 2 < villager_target:
		# Primero la economía: sin aldeanos el ejército no se sostiene.
		return
	if _saving_for_era(state, player) and army >= attack_threshold:
		# Guardando para la siguiente era: se deja de producir solo cuando el
		# ejército ya puede atacar. Medido: con el tope en la mitad del umbral la
		# IA se quedaba en cinco unidades, nunca atacaba y las partidas no se
		# resolvían ni en 30000 ticks.
		return
	if not _has_economy_reserve(player):
		return
	# Se prueban las candidatas en orden hasta que una pase la validación real:
	# así una unidad inasequible no bloquea toda la producción militar.
	for unit_id: StringName in _military_candidates(state, player, buildings, _naval_due(state)):
		if _append_train(state, player, buildings, unit_id, commands):
			return


# --- Construcción ---------------------------------------------------------


func _collect_build_orders(
	state: GameState, player: PlayerState, buildings: Array, commands: Array
) -> void:
	## Solo casas, y solo cuando el tope de población se queda corto. La IA paga
	## el mismo coste y necesita terreno libre, igual que el jugador humano.
	if state.map == null or buildings.is_empty():
		return
	if player.population_capacity >= _population_cap(player):
		return
	if player.population_free() > FREE_POPULATION_MARGIN:
		return
	var house_def := GameData.building(HOUSE_ID)
	if house_def == null or not player.can_afford(house_def.cost):
		return
	var origin := _entity_cell(state, buildings[0])
	if origin < 0:
		return
	var cell := _find_build_cell(state, origin, HOUSE_ID, 2)
	if cell.x < 0:
		return
	var command := BuildCommand.new()
	command.building_id = HOUSE_ID
	command.cell_x = cell.x
	command.cell_y = cell.y
	_new_command(command, state)
	if command.validate(state):
		commands.append(command)


## Edificios militares de era: la IA construye uno de cada tipo que su era permite,
## con un tope que crece con la era. Así obtiene las unidades de esa era.
func _collect_military_building_orders(
	state: GameState, player: PlayerState, buildings: Array, commands: Array
) -> void:
	if state.map == null or buildings.is_empty():
		return
	if _saving_for_era(state, player) or not _has_economy_reserve(player):
		return
	# El tope cuenta solo edificios de tierra. Un puerto o un aeródromo no compite
	# con ellos por ese cupo: se levanta uno de cada, aparte.
	var over_cap := _owned_military_buildings(state, player) >= MILITARY_BUILDING_BASE + player.era / 3
	var origin := _entity_cell(state, buildings[0])
	if origin < 0:
		return
	# Se prueba en orden de era. Si el primero no tiene sitio (un puerto sin costa
	# cerca, por ejemplo) se pasa al siguiente en vez de bloquear toda la cadena.
	for candidate: StringName in _military_building_candidates(state, player):
		var def := GameData.building(candidate)
		if over_cap and _is_land_military(def):
			continue
		if def == null or not player.can_afford(def.cost):
			continue
		var cell := _find_build_cell(state, origin, candidate, def.footprint)
		if cell.x < 0:
			continue
		var command := BuildCommand.new()
		command.building_id = candidate
		command.cell_x = cell.x
		command.cell_y = cell.y
		_new_command(command, state)
		if command.validate(state):
			commands.append(command)
		return


## Central de carbón y refinería: sin ellas el carbón y el petróleo no se convierten
## en energía ni en combustible (docs/02). Se levanta una de cada cuando su era está
## al alcance y la IA puede pagarla; no se repite mientras exista o esté en obra.
func _collect_energy_orders(
	state: GameState, player: PlayerState, buildings: Array, commands: Array
) -> void:
	if state.map == null or buildings.is_empty():
		return
	if _saving_for_era(state, player) or not _has_economy_reserve(player):
		return
	var origin := _entity_cell(state, buildings[0])
	if origin < 0:
		return
	for building_id: StringName in [CENTRAL_ID, REFINERY_ID]:
		var def := GameData.building(building_id)
		if def == null or def.era > player.era or _owns_building(state, building_id):
			continue
		if not player.can_afford(def.cost):
			continue
		var cell := _find_build_cell(state, origin, building_id, def.footprint)
		if cell.x < 0:
			continue
		var command := BuildCommand.new()
		command.building_id = building_id
		command.cell_x = cell.x
		command.cell_y = cell.y
		_new_command(command, state)
		if command.validate(state):
			commands.append(command)
		return


func _owns_building(state: GameState, building_id: StringName) -> bool:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.is_building and entity.owner_id == player_id and entity.type_id == building_id:
			return true
	return false


static func _is_military_building(definition: BuildingDef) -> bool:
	if definition == null or definition.id == HOUSE_ID or definition.id == TOWN_CENTER_ID:
		return false
	for unit_id: StringName in definition.trains:
		var unit := GameData.unit(unit_id)
		if unit != null and unit.attack > 0:
			return true
	return false


func _owned_military_buildings(state: GameState, player: PlayerState) -> int:
	var count := 0
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.is_building and entity.owner_id == player_id and _is_land_military(GameData.building(entity.type_id)):
			count += 1
	return count


## Militar de tierra: entrena algo de combate que no es naval ni aéreo.
static func _is_land_military(definition: BuildingDef) -> bool:
	if not _is_military_building(definition) or definition.requires_water:
		return false
	for unit_id: StringName in definition.trains:
		var unit := GameData.unit(unit_id)
		if unit != null and unit.domain == Domains.AEREO:
			return false
	return true


## Primer edificio militar de la era del jugador que aún no tiene, por era y luego por id.
func _next_military_building(state: GameState, player: PlayerState) -> StringName:
	var candidates := _military_building_candidates(state, player)
	return candidates[0] if not candidates.is_empty() else &""


## Edificios militares que el jugador aún puede levantar, por era y luego por id.
## Un edificio que entrena navales solo cuenta si hay agua cerca de la base.
func _military_building_candidates(state: GameState, player: PlayerState) -> Array:
	var owned := {}
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.is_building and entity.owner_id == player_id:
			owned[entity.type_id] = true
	var coast := _coast_near_base(state)
	var ferry_wanted := _ferry_wanted(state)
	var found: Array = []
	var ids: Array = GameData.buildings().keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		var era_a := GameData.building(a).era
		var era_b := GameData.building(b).era
		return era_a < era_b or (era_a == era_b and String(a) < String(b))
	)
	for building_id: StringName in ids:
		var def := GameData.building(building_id)
		# El puerto primitivo entrena canoas de transporte, que no atacan y por eso no
		# cuentan como militares. Solo se levanta cuando hace falta un barco.
		var transport_port := _is_transport_building(def) and ferry_wanted
		if not (_is_military_building(def) or transport_port) or owned.has(building_id):
			continue
		if def.era > player.era:
			continue
		if def.civilization != &"" and def.civilization != player.civilization:
			continue
		if def.requires_water and not coast:
			continue
		found.append(building_id)
	return found


## Edificio que entrena algún barco de transporte.
static func _is_transport_building(definition: BuildingDef) -> bool:
	if definition == null:
		return false
	for unit_id: StringName in definition.trains:
		var unit := GameData.unit(unit_id)
		if unit != null and unit.is_naval_transport():
			return true
	return false


## Verdadero si la IA necesita un barco ahora: hay ejército listo y, o no conoce
## ningún edificio rival, o el que conoce no lo alcanza por tierra.
func _ferry_wanted(state: GameState) -> bool:
	var units: Array = []
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_building and entity.is_alive() and entity.owner_id == player_id:
			units.append(entity)
	var army := _ferry_army(units)
	if army.size() < attack_threshold:
		return false
	if not _enemy_known(state):
		return true
	return _unreachable_enemy(state, army[0]) != null


## ¿Hay agua a menos de 12 celdas de algún edificio propio?
func _coast_near_base(state: GameState) -> bool:
	if state.map == null:
		return false
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_building or entity.owner_id != player_id:
			continue
		var cell := _entity_cell(state, entity)
		if cell >= 0 and Domains.nearest_water_cell(state.map, cell, 12) >= 0:
			return true
	return false


func _find_build_cell(state: GameState, origin: int, building_id: StringName, footprint: int) -> Vector2i:
	## Anillos alrededor del primer edificio propio, en orden fijo: la misma
	## partida coloca siempre el edificio en el mismo sitio.
	var origin_x := state.map.cell_x(origin)
	var origin_y := state.map.cell_y(origin)
	var probe := BuildCommand.new()
	probe.building_id = building_id
	probe.player_id = player_id
	var min_radius := maxi(HOUSE_MIN_RADIUS, footprint + 1)
	var needs_water := GameData.building(building_id) != null and GameData.building(building_id).requires_water
	for radius: int in range(min_radius, HOUSE_SEARCH_RADIUS + 1):
		var step: int = maxi(1, (radius * 8) / HOUSE_CELLS_PER_RING)
		for offset: int in range(-radius, radius + 1, step):
			for candidate: Vector2i in [
				Vector2i(origin_x + offset, origin_y - radius),
				Vector2i(origin_x + offset, origin_y + radius),
				Vector2i(origin_x - radius, origin_y + offset),
				Vector2i(origin_x + radius, origin_y + offset),
			]:
				if candidate.x < 0 or candidate.y < 0:
					continue
				if candidate.x >= state.map.width or candidate.y >= state.map.height:
					continue
				var cells := _footprint_cells(state, candidate.x, candidate.y, footprint)
				if _touches_reserved(cells):
					continue
				if _unit_near_footprint(state, candidate.x, candidate.y, footprint):
					continue
				probe.cell_x = candidate.x
				probe.cell_y = candidate.y
				if probe.validate(state):
					for cell: int in cells:
						_decision_reserved[cell] = true
					return candidate
	if needs_water:
		return _find_coastal_cell(state, origin_x, origin_y, probe, footprint)
	return Vector2i(-1, -1)


## Búsqueda exhaustiva para edificios de agua. Los anillos con muestreo pueden
## saltarse la franja de costa libre donde cabe un puerto; aquí se prueban todas
## las celdas cercanas, en orden fijo.
func _find_coastal_cell(
	state: GameState, origin_x: int, origin_y: int, probe: BuildCommand, footprint: int
) -> Vector2i:
	var reach := HOUSE_SEARCH_RADIUS + 4
	for offset_y: int in range(-reach, reach + 1):
		for offset_x: int in range(-reach, reach + 1):
			var x := origin_x + offset_x
			var y := origin_y + offset_y
			if x < 0 or y < 0 or x >= state.map.width or y >= state.map.height:
				continue
			var cells := _footprint_cells(state, x, y, footprint)
			if _touches_reserved(cells) or _unit_near_footprint(state, x, y, footprint):
				continue
			probe.cell_x = x
			probe.cell_y = y
			if probe.validate(state):
				for cell: int in cells:
					_decision_reserved[cell] = true
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## Celdas de una huella centrada en (x, y) que caen dentro del mapa.
func _footprint_cells(state: GameState, x: int, y: int, footprint: int) -> Array:
	var cells: Array = []
	var half := footprint / 2
	for offset_y: int in range(-half, footprint - half):
		for offset_x: int in range(-half, footprint - half):
			if state.map.in_bounds(x + offset_x, y + offset_y):
				cells.append(state.map.index(x + offset_x, y + offset_y))
	return cells


## Una unidad a una celda de la huella puede entrar en ella antes de que la orden
## se ejecute, y entonces la construcción se rechaza. Medido en el banco: la IA
## proponía sitios libres que una unidad pisaba dos ticks después. Se exige un
## margen de una celda.
func _unit_near_footprint(state: GameState, x: int, y: int, footprint: int) -> bool:
	var half := footprint / 2
	var low_x := x - half - 1
	var high_x := x + footprint - half
	var low_y := y - half - 1
	var high_y := y + footprint - half
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.is_building or not entity.is_alive():
			continue
		var cell := state.map.cell_at_raw(entity.position.x.raw, entity.position.y.raw)
		if cell < 0:
			continue
		var ux := state.map.cell_x(cell)
		var uy := state.map.cell_y(cell)
		if ux >= low_x and ux <= high_x and uy >= low_y and uy <= high_y:
			return true
	return false


func _touches_reserved(cells: Array) -> bool:
	for cell: int in cells:
		if _decision_reserved.has(cell):
			return true
	return false


## Deja un margen sobre el coste: entre que se pide y se ejecuta pueden gastarse
## recursos en otras órdenes y la investigación se rechazaría.
func _has_surplus_for(state: GameState, player: PlayerState, tech_id: StringName) -> bool:
	var tech := GameData.tech(tech_id)
	if tech == null:
		return false
	for kind: StringName in GATHER_PRIORITY:
		var needed := int(tech.cost.get(kind, 0))
		if needed <= 0:
			continue
		if player.get_resource(kind) < needed + RESEARCH_SURPLUS:
			return false
	return true


## Verdadero mientras falte reunir el coste de la siguiente era. La IA no
## recibe recursos de más: deja de gastar en ejército y los ahorra.
func _saving_for_era(state: GameState, player: PlayerState) -> bool:
	if not era_enabled or player.is_advancing_era():
		return false
	var era_def := GameData.era(player.era)
	if era_def == null or era_def.is_final():
		return false
	# Una era que cuesta algo que la IA no puede recolectar (conocimiento, fe) no
	# se alcanza ahorrando: guardar para ella dejaba de entrenar tropas para
	# siempre, con miles de comida y madera sin usar. Medido en el banco.
	if not _era_cost_is_gatherable(era_def):
		return false
	return not player.can_afford(era_def.advance_cost)


## Verdadero si todo el costo de la era sale de la recolección de la IA.
func _era_cost_is_gatherable(era_def: EraDef) -> bool:
	for kind: Variant in era_def.advance_cost.keys():
		if not GATHER_PRIORITY.has(kind):
			return false
	return true


## Con excedente de recursos la IA sigue produciendo por encima de su objetivo
## normal. Antes se quedaba con miles de comida sin gastar en cuanto llegaba al
## tope, así que nunca reunía un ejército capaz de destruir al rival.
const SURPLUS_FOOD: int = 600
const SURPLUS_WOOD: int = 400
const SURPLUS_ARMY_BONUS: int = 12
const SURPLUS_POPULATION_BONUS: int = 20


func _has_surplus(player: PlayerState) -> bool:
	return player.get_resource(&"food") >= SURPLUS_FOOD and player.get_resource(&"wood") >= SURPLUS_WOOD


func _army_cap(player: PlayerState) -> int:
	return army_target + (SURPLUS_ARMY_BONUS if _has_surplus(player) else 0)


func _population_cap(player: PlayerState) -> int:
	return population_target + (SURPLUS_POPULATION_BONUS if _has_surplus(player) else 0)


func _has_economy_reserve(player: PlayerState) -> bool:
	var total := 0
	for kind: StringName in GATHER_PRIORITY:
		total += player.get_resource(kind)
	return total >= 300


func _choose_trainable(
	state: GameState, player: PlayerState, buildings: Array, gathering: bool
) -> StringName:
	if not gathering:
		var military := _military_candidates(state, player, buildings, _naval_due(state))
		return military[0] if not military.is_empty() else &""
	var candidates: Array = []
	for unit_id: StringName in GameData.units().keys():
		var unit_def := GameData.unit(unit_id)
		if unit_def == null or not unit_def.can_gather:
			continue
		if unit_def.civilization != &"" and unit_def.civilization != player.civilization:
			continue
		if unit_def.population_cost <= 0:
			continue
		if not _has_producer(state, buildings, unit_id):
			continue
		candidates.append(unit_id)
	candidates.sort()
	return candidates[0] if not candidates.is_empty() else &""


## Unidades militares entrenables, de mejor a peor relación ataque/coste.
##
## Devolver todas y no solo la mejor es lo que evita que la IA se quede sin
## ejército: la unidad de mejor puntuación puede ser una de legado que el jugador
## todavía no puede pagar, y antes ese único intento fallido la dejaba sin
## producir nada durante el resto de la partida.
func _military_candidates(
	state: GameState, player: PlayerState, buildings: Array, prefer_naval: bool = false
) -> Array:
	var scored: Array = []
	for unit_id: StringName in GameData.units().keys():
		var unit_def := GameData.unit(unit_id)
		if unit_def == null or unit_def.can_gather or unit_def.attack <= 0:
			continue
		if unit_def.civilization != &"" and unit_def.civilization != player.civilization:
			continue
		if not _has_producer(state, buildings, unit_id):
			continue
		var cost := 0
		for key: StringName in unit_def.cost.keys():
			cost += int(unit_def.cost[key])
		scored.append([unit_def.attack * 1000 - cost, unit_id])
	# Orden total y estable: puntuación descendente, identificador ascendente.
	scored.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) != int(b[0]):
			return int(a[0]) > int(b[0])
		return String(a[1]) < String(b[1])
	)
	# Con la cuota naval pendiente, las navales van primero (sin romper el orden).
	var naval_first: Array = []
	var others: Array = []
	for entry: Array in scored:
		var def := GameData.unit(entry[1])
		if prefer_naval and def != null and def.domain == Domains.NAVAL:
			naval_first.append(entry[1])
		else:
			others.append(entry[1])
	return naval_first + others


## Con puerto y costa la IA quiere que uno de cada tres soldados sea naval. Sin
## esta cuota la puntuación ataque/coste nunca elegía un barco y el puerto no servía.
func _naval_due(state: GameState) -> bool:
	var naval := 0
	var army := 0
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.is_building or not entity.is_alive() or entity.owner_id != player_id:
			continue
		var unit_def := GameData.unit(entity.type_id)
		if unit_def == null or unit_def.can_gather or unit_def.attack <= 0:
			continue
		army += 1
		if unit_def.domain == Domains.NAVAL:
			naval += 1
	return naval * 3 < army


func _has_producer(state: GameState, buildings: Array, unit_id: StringName) -> bool:
	for building: SimEntity in buildings:
		var def := GameData.building(building.type_id)
		if def != null and def.trains.has(unit_id):
			return true
	return false


func _append_train(
	state: GameState, player: PlayerState, buildings: Array, unit_id: StringName, commands: Array
) -> bool:
	for building: SimEntity in buildings:
		var def := GameData.building(building.type_id)
		if def == null or not def.trains.has(unit_id):
			continue
		var command := TrainUnitCommand.new()
		command.building_id = building.id
		command.unit_id = unit_id
		_new_command(command, state)
		if command.validate(state):
			commands.append(command)
			return true
	return false


# --- Tecnología y eras ----------------------------------------------------


func _collect_research_orders(state: GameState, player: PlayerState, commands: Array) -> void:
	if not research_enabled or player.is_researching():
		return
	if state.tick - _last_research_tick < RESEARCH_COOLDOWN:
		return
	if not _has_economy_reserve(player):
		return
	var tech_ids: Array = GameData.techs().keys()
	tech_ids.sort()
	for tech_id: StringName in tech_ids:
		var command := ResearchTechCommand.new()
		command.tech_id = tech_id
		_new_command(command, state)
		if command.validate(state) and _has_surplus_for(state, player, tech_id):
			commands.append(command)
			_last_research_tick = state.tick
			return


## Verdadero mientras una orden de era de esta IA todavía puede estar en vuelo.
func _era_order_pending(state: GameState) -> bool:
	return state.tick - _era_order_tick <= COMMAND_DELAY_TICKS


## Gasto que reduce los recursos al ejecutarse: construir, entrenar e investigar.
func _is_spending(command: GameCommand) -> bool:
	return command.type in [
		GameCommand.Type.BUILD, GameCommand.Type.TRAIN_UNIT, GameCommand.Type.RESEARCH_TECH,
	]


## Las órdenes de gasto se ejecutan COMMAND_DELAY_TICKS después. Si varias se
## emiten en la misma decisión, cada una se validó contra recursos que ya no
## estarán. Esto descuenta lo comprometido por las anteriores de la misma decisión
## (recursos, cola y población) y descarta la que ya no cabe. Medido: sin esto
## los entrenamientos se rechazaban al ejecutarse cuando iban junto a una
## construcción.
func _keep_affordable(state: GameState, player: PlayerState, commands: Array) -> Array:
	var committed: Dictionary = {}
	var reserved_cells: Dictionary = {}
	var kept: Array = []
	for command: GameCommand in commands:
		if not _is_budgeted(command):
			kept.append(command)
			continue
		if not _fits_budget(state, player, command, committed):
			continue
		if command is BuildCommand and not _reserve_footprint(state, command as BuildCommand, reserved_cells):
			continue
		kept.append(command)
	return kept


## Reserva las celdas de la huella de una construcción. Falso si otra orden de la
## misma decisión ya ocupa alguna: la validación del comando no ve esas órdenes
## porque aún no se han ejecutado.
func _reserve_footprint(state: GameState, build: BuildCommand, reserved: Dictionary) -> bool:
	var building_def := GameData.building(build.building_id)
	if building_def == null:
		return false
	var footprint := building_def.footprint
	var half := footprint / 2
	var cells: Array = []
	for offset_y: int in range(-half, footprint - half):
		for offset_x: int in range(-half, footprint - half):
			var x := build.cell_x + offset_x
			var y := build.cell_y + offset_y
			if not state.map.in_bounds(x, y):
				continue
			var cell := state.map.index(x, y)
			if reserved.has(cell):
				return false
			cells.append(cell)
	for cell: int in cells:
		reserved[cell] = true
	return true


func _is_budgeted(command: GameCommand) -> bool:
	return command.type in [
		GameCommand.Type.BUILD, GameCommand.Type.TRAIN_UNIT,
		GameCommand.Type.RESEARCH_TECH, GameCommand.Type.ADVANCE_ERA,
	]


func _fits_budget(
	state: GameState, player: PlayerState, command: GameCommand, committed: Dictionary
) -> bool:
	var cost := _spend_cost(state, player, command)
	var population := 0
	if command is TrainUnitCommand:
		var unit_def := GameData.unit((command as TrainUnitCommand).unit_id)
		population = unit_def.population_cost if unit_def != null else 0
		var queued := int(committed.get(&"__cola", 0))
		if player.production.size() + queued >= TrainUnitCommand.MAX_QUEUE:
			return false
	var pending_population := int(committed.get(&"__poblacion", 0))
	if population > 0 and player.population_used + player.queued_population() + pending_population + population > player.population_capacity:
		return false
	for key: StringName in cost.keys():
		if player.get_resource(key) - int(committed.get(key, 0)) < int(cost[key]):
			return false
	for key: StringName in cost.keys():
		committed[key] = int(committed.get(key, 0)) + int(cost[key])
	if command is TrainUnitCommand:
		committed[&"__cola"] = int(committed.get(&"__cola", 0)) + 1
		committed[&"__poblacion"] = pending_population + population
	return true


## Coste que la orden pagará al ejecutarse. Vacío si no gasta recursos.
func _spend_cost(state: GameState, player: PlayerState, command: GameCommand) -> Dictionary:
	if command is BuildCommand:
		var building_def := GameData.building((command as BuildCommand).building_id)
		return building_def.cost if building_def != null else {}
	if command is TrainUnitCommand:
		var unit_def := GameData.unit((command as TrainUnitCommand).unit_id)
		if unit_def == null:
			return {}
		return state.modifiers_for(player_id).adjusted_unit_cost(unit_def.cost, unit_def.category)
	if command is ResearchTechCommand:
		var tech_def := GameData.tech((command as ResearchTechCommand).tech_id)
		return tech_def.cost if tech_def != null else {}
	if command is AdvanceEraCommand:
		var era_def := GameData.era(player.era)
		return era_def.advance_cost if era_def != null else {}
	return {}


func _collect_era_order(
	state: GameState, player: PlayerState, buildings: Array, commands: Array
) -> void:
	if not era_enabled or player.is_advancing_era():
		return
	# Un gasto en vuelo deja la era sin pagar: se espera a que se ejecute.
	if state.tick - _last_spend_tick <= COMMAND_DELAY_TICKS:
		return
	var era_def := GameData.era(player.era)
	if era_def == null or era_def.is_final():
		return
	var required := era_def.required_building
	for building: SimEntity in buildings:
		if required != &"" and building.type_id != required:
			continue
		var command := AdvanceEraCommand.new()
		command.building_id = building.id
		_new_command(command, state)
		if command.validate(state):
			commands.append(command)
			_era_order_tick = state.tick
			return


# --- Militar y exploración ------------------------------------------------


## Enemigo visible más cercano al que la unidad puede llegar. Un objetivo sin
## ruta se descarta: antes la IA lo elegía igual y la unidad se quedaba parada
## para siempre con la orden de ataque. Solo se comprueban los MAX_REACH_CHECKS
## más cercanos para que el coste por decisión siga acotado.
func _visible_enemy(state: GameState, from: SimEntity) -> SimEntity:
	var candidates: Array = []
	for entity_id: int in state.sorted_entity_ids():
		var target: SimEntity = state.entities[entity_id]
		if not _is_enemy(state, target) or not CombatRules.can_attack(state, from, target):
			continue
		var cell := _entity_cell(state, target)
		if cell < 0 or not state.is_visible_to(player_id, cell):
			continue
		candidates.append([_distance_sq(from, target), target.id])
	candidates.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1])
	)
	# El centro urbano rival decide la partida: si está a la vista y se puede
	# llegar, el ejército va a por él antes que a cualquier otro enemigo.
	var checks := 0
	for pair: Array in candidates:
		var center: SimEntity = state.entities[pair[1]]
		if center.type_id != TOWN_CENTER_ID:
			continue
		if checks >= MAX_REACH_CHECKS:
			break
		checks += 1
		if PathHelper.can_reach(state, from, center):
			return center
	checks = 0
	for pair: Array in candidates:
		if checks >= MAX_REACH_CHECKS:
			break
		checks += 1
		var target: SimEntity = state.entities[pair[1]]
		if PathHelper.can_reach(state, from, target):
			return target
	return _remembered_enemy_building(state, from)


## Sin enemigo visible alcanzable, el ejército va a un edificio rival ya explorado.
## Antes el ejército se quedaba en casa para siempre: con el mapa explorado no
## había exploración y nada estaba a la vista. Medido en la semilla 807919.
func _remembered_enemy_building(state: GameState, from: SimEntity) -> SimEntity:
	var known: Array = []
	for entity_id: int in state.sorted_entity_ids():
		var building: SimEntity = state.entities[entity_id]
		if not building.is_building or not _is_enemy(state, building):
			continue
		if not CombatRules.can_attack(state, from, building):
			continue
		var cell := _entity_cell(state, building)
		if cell < 0 or not state.is_explored_by(player_id, cell):
			continue
		known.append([_distance_sq(from, building), building.id])
	known.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1])
	)
	var checks := 0
	for pair: Array in known:
		if checks >= MAX_REACH_CHECKS:
			break
		checks += 1
		var target: SimEntity = state.entities[pair[1]]
		if PathHelper.can_reach(state, from, target):
			return target
	return null


func _collect_attack_orders(state: GameState, units: Array, commands: Array) -> void:
	var army: Array = []
	for entity: SimEntity in units:
		if entity.attack <= 0:
			continue
		var def := GameData.unit(entity.type_id)
		if def != null and def.can_gather:
			# Los aldeanos se quedan trabajando: sacarlos de la economía la
			# arruinaba en cuanto había un enemigo a la vista.
			continue
		army.append(entity)
	if army.size() < attack_threshold:
		return
	var orders := 0
	for entity: SimEntity in army:
		if orders >= MAX_ATTACK_ORDERS:
			return
		if _ferry_ids.has(entity.id):
			# Un transporte en misión carga o navega: no se le manda a pelear.
			continue
		if entity.task == SimEntity.Task.ATTACK:
			var current: SimEntity = state.get_entity(entity.attack_target_id)
			if current != null and current.is_alive():
				continue
		var target := _visible_enemy(state, entity)
		if target == null:
			# Una unidad sin objetivo a la vista no debe dejar sin orden al resto
			# del ejército: antes este return paralizaba todo el ataque.
			continue
		var command := AttackCommand.new()
		command.entity_id = entity.id
		command.target_id = target.id
		_new_command(command, state)
		if command.validate(state):
			commands.append(command)
			orders += 1


func _collect_scout_orders(state: GameState, units: Array, commands: Array) -> void:
	if not scout_enabled:
		return
	# Con un enemigo a la vista las tropas de tierra esperan, pero los barcos
	# siguen explorando: en islas el rival se ve a través del canal y, antes, eso
	# dejaba a todos los barcos parados.
	var enemy_visible := _has_visible_enemy(state)
	# Con ejército listo se explora en grupo: un explorador por decisión dejaba al
	# resto esperando en casa y el ataque no llegaba a encontrar al rival.
	var max_orders := MAX_SCOUT_ORDERS
	if _count_role(state, units, false) >= attack_threshold:
		max_orders = MAX_SCOUT_ORDERS_READY
	var orders := 0
	# Primero los barcos: las unidades de tierra casi nunca encuentran celdas
	# sin explorar alcanzables a pie, y antes el bucle de tierra cortaba aquí y
	# los barcos ociosos nunca recibían orden (medido: siempre en la misma celda).
	for entity: SimEntity in units:
		if orders >= max_orders:
			break
		if entity.domain != Domains.NAVAL or entity.task != SimEntity.Task.IDLE:
			continue
		if _ferry_ids.has(entity.id):
			continue
		var before := commands.size()
		_order_sea_scout(state, entity, commands)
		if commands.size() > before:
			orders += 1
	for entity: SimEntity in units:
		if orders >= max_orders:
			break
		if enemy_visible or not _ferry_ids.is_empty():
			break
		if entity.task != SimEntity.Task.IDLE or entity.domain == Domains.NAVAL or entity.attack <= 0:
			continue
		var cell := _nearest_unexplored_cell(state)
		if cell < 0:
			break
		var command := MoveToCommand.new()
		command.entity_id = entity.id
		command.target_cell = cell
		_new_command(command, state)
		if command.validate(state):
			commands.append(command)
			orders += 1


func _has_visible_enemy(state: GameState) -> bool:
	for entity_id: int in state.sorted_entity_ids():
		var target: SimEntity = state.entities[entity_id]
		if not _is_enemy(state, target):
			continue
		var cell := _entity_cell(state, target)
		if cell >= 0 and state.is_visible_to(player_id, cell):
			return true
	return false


## Un enemigo es una unidad o edificio de otro jugador vivo. Los nodos de
## recurso y cualquier entidad neutral no lo son: atacarlos dejaba al ejército
## golpeando un árbol para siempre.
func _is_enemy(state: GameState, target: SimEntity) -> bool:
	if not target.is_alive() or target.owner_id == player_id:
		return false
	if target.resource_kind != &"":
		return false
	if state.get_player(target.owner_id) == null:
		return false
	return true


func _nearest_unexplored_cell(state: GameState) -> int:
	if state.map == null:
		return -1
	var layer: PackedByteArray = state.explored.get(player_id, PackedByteArray())
	var count := mini(layer.size(), state.map.cell_count())
	if count <= 0:
		return -1
	# Barrido circular con desplazamiento entero: mismo resultado siempre y sin
	# recorrer siempre las mismas celdas del principio.
	var start := (state.tick * 37 + player_id * 101) % count
	for step: int in range(count):
		var cell := (start + step) % count
		if layer[cell] == 1:
			continue
		if state.map.is_walkable_index(cell):
			return cell
	return -1


# --- Transporte naval (docs/31 §10) ---------------------------------------
#
# Si el ejército no llega por tierra a un edificio rival, pero hay agua a pocas
# celdas de él, la IA sube tropas a un transporte naval y lo lleva hasta esa
# costa. Al bajar, las tropas atacan por tierra como siempre. Sin transporte,
# encola el más barato que pueda producir.

## Distancia, en celdas, a la que el transporte recoge tropas.
const FERRY_GATHER_RANGE: int = 6
## Hasta qué distancia del objetivo se busca el atracadero de costa.
const FERRY_TARGET_REACH: int = 12
## Agua que se busca junto a la tropa para atracar el transporte.
const FERRY_DOCK_SEARCH: int = 3
const FERRY_TARGET_CHECKS: int = 4
## Si una misión no termina en este plazo se aborta y el ejército vuelve a atacar.
const FERRY_TIMEOUT_TICKS: int = 2400
## Tiempo máximo esperando a que suban tropas. Pasado, el barco zarpa con lo que
## lleve; sin carga, suelta el objetivo y libera a las tropas. Antes la espera no
## tenía límite y el barco y sus tropas quedaban parados para siempre.
const FERRY_GATHER_TIMEOUT_TICKS: int = 600
## Celdas de agua que se prueban por decisión al explorar por mar.
const FERRY_SCOUT_CHECKS: int = 60


func _collect_ferry_orders(
	state: GameState, player: PlayerState, units: Array, buildings: Array, commands: Array
) -> void:
	var army := _ferry_army(units)
	var ferry := _first_ferry(units)
	if ferry == null:
		_ferry_target_id = 0
		if army.size() >= attack_threshold:
			# Sin edificio rival conocido, el barco también sirve para explorar el
			# otro lado del agua; con objetivo inalcanzable, para llevar tropas.
			if not _enemy_known(state) or _unreachable_enemy(state, army[0]) != null:
				_train_ferry(state, player, buildings, commands)
		return
	if _ferry_target_id != 0 and state.tick - _ferry_started_tick > FERRY_TIMEOUT_TICKS:
		_ferry_target_id = 0
	var cargo := state.cargo_count(ferry.id)
	var target := _valid_ferry_target(state)
	if target != null and cargo == 0 and state.tick - _ferry_started_tick > FERRY_GATHER_TIMEOUT_TICKS:
		# Nadie ha subido en todo este tiempo: se olvida el objetivo y las tropas
		# vuelven a atacar por tierra.
		_ferry_target_id = 0
		return
	var waited := target != null and state.tick - _ferry_started_tick > FERRY_GATHER_TIMEOUT_TICKS
	if target == null:
		if cargo > 0:
			# El objetivo cayó con tropas dentro: se bajan donde se pueda.
			_ferry_ids[ferry.id] = true
			_order_unload(state, ferry, commands)
			return
		if not _enemy_known(state):
			# Sin rival a la vista del mapa conocido, el barco explora el agua.
			_order_sea_scout(state, ferry, commands)
			return
		if army.size() < attack_threshold:
			return
		target = _unreachable_enemy(state, army[0])
		if target == null:
			return
		_ferry_target_id = target.id
		_ferry_started_tick = state.tick
	_ferry_ids[ferry.id] = true
	var capacity := TransportRules.capacity_of(state, ferry)
	var gather := _gather_for_ferry(state, ferry, army, commands)
	if int(gather["issued"]) > 0:
		# Las órdenes tardan unos ticks en ejecutarse: no se navega hasta verlas.
		return
	if int(gather["walking"]) > 0 and cargo < capacity and not waited:
		return
	if cargo == 0:
		_ferry_target_id = 0
		return
	_sail_ferry(state, ferry, target, commands)


## Edificio rival que ningún soldado alcanza por tierra pero sí se puede
## atacar desde el agua. Los centros urbanos van primero.
func _unreachable_enemy(state: GameState, from: SimEntity) -> SimEntity:
	var candidates: Array = []
	for entity_id: int in state.sorted_entity_ids():
		var building: SimEntity = state.entities[entity_id]
		if not building.is_building or not _is_enemy(state, building):
			continue
		var cell := _entity_cell(state, building)
		if cell < 0 or not state.is_explored_by(player_id, cell):
			continue
		candidates.append([building.type_id != TOWN_CENTER_ID, _distance_sq(from, building), building.id])
	candidates.sort_custom(func(a: Array, b: Array) -> bool:
		if a[0] != b[0]:
			return not a[0]
		return a[1] < b[1] or (a[1] == b[1] and a[2] < b[2])
	)
	var checks := 0
	for pair: Array in candidates:
		if checks >= FERRY_TARGET_CHECKS:
			break
		var target: SimEntity = state.entities[pair[2]]
		if PathHelper.can_reach(state, from, target):
			continue
		checks += 1
		var target_cell := _entity_cell(state, target)
		if _shore_dock(state, target_cell, FERRY_TARGET_REACH) >= 0:
			return target
	return null


## Verdadero si algún edificio rival está en una celda explorada.
func _enemy_known(state: GameState) -> bool:
	for entity_id: int in state.sorted_entity_ids():
		var building: SimEntity = state.entities[entity_id]
		if not building.is_building or not _is_enemy(state, building):
			continue
		var cell := _entity_cell(state, building)
		if cell >= 0 and state.is_explored_by(player_id, cell):
			return true
	return false


## Explora por mar: el barco va a la celda de agua sin explorar más cercana en el
## barrido que pueda alcanzar navegando. Las unidades de tierra nunca encuentran
## celdas del otro lado del agua, así que sin esto la IA nunca ve al rival.
func _order_sea_scout(state: GameState, ship: SimEntity, commands: Array) -> void:
	if ship.has_path() or state.map == null:
		return
	var layer: PackedByteArray = state.explored.get(player_id, PackedByteArray())
	var count := mini(layer.size(), state.map.cell_count())
	if count <= 0:
		return
	var start := (state.tick * 37 + player_id * 101 + ship.id) % count
	if state.pathfinder == null:
		return
	var checks := 0
	for step: int in range(count):
		var cell := (start + step) % count
		if layer[cell] == 1:
			continue
		if not state.map.is_water_xy(state.map.cell_x(cell), state.map.cell_y(cell)):
			continue
		checks += 1
		if checks > FERRY_SCOUT_CHECKS:
			return
		# MoveToCommand solo valida la celda destino. Un lago aislado o otra masa de
		# agua pasaba la validación y el barco se quedaba parado para siempre: se
		# exige una ruta real desde el barco.
		if not _has_water_route(state, ship, cell):
			continue
		var move := MoveToCommand.new()
		move.entity_id = ship.id
		move.target_cell = cell
		_new_command(move, state)
		if move.validate(state):
			commands.append(move)
			return


func _valid_ferry_target(state: GameState) -> SimEntity:
	if _ferry_target_id == 0:
		return null
	var target := state.get_entity(_ferry_target_id)
	if target == null or not target.is_alive() or not _is_enemy(state, target):
		return null
	return target


func _ferry_army(units: Array) -> Array:
	var army: Array = []
	for entity: SimEntity in units:
		if entity.attack <= 0 or entity.domain != Domains.TIERRA:
			continue
		var def := GameData.unit(entity.type_id)
		if def != null and def.can_gather:
			continue
		army.append(entity)
	return army


func _first_ferry(units: Array) -> SimEntity:
	for entity: SimEntity in units:
		if entity.domain == Domains.NAVAL and entity.transport_capacity > 0:
			return entity
	return null


## Encola el transporte naval más barato que se pueda producir. Si ya hay uno
## en cola, no encola otro.
func _train_ferry(state: GameState, player: PlayerState, buildings: Array, commands: Array) -> void:
	if player.production.size() >= max_queue * maxi(1, buildings.size()):
		return
	for entry: Array in player.production:
		var queued := GameData.unit(StringName(entry[1]))
		if queued != null and queued.is_naval_transport():
			return
	if _saving_for_era(state, player) or not _has_economy_reserve(player):
		return
	var options: Array = []
	for unit_id: StringName in GameData.units().keys():
		var def := GameData.unit(unit_id)
		if def == null or not def.is_naval_transport():
			continue
		if def.civilization != &"" and def.civilization != player.civilization:
			continue
		if not _has_producer(state, buildings, unit_id):
			continue
		var cost := 0
		for key: StringName in def.cost.keys():
			cost += int(def.cost[key])
		options.append([cost, String(unit_id), unit_id])
	options.sort_custom(func(a: Array, b: Array) -> bool:
		if a[0] != b[0]:
			return a[0] < b[0]
		return a[1] < b[1]
	)
	for option: Array in options:
		if _append_train(state, player, buildings, option[2], commands):
			return


## Sube tropas a la nave y la acerca a la costa donde están. Devuelve cuántas
## órdenes emitió y cuántas tropas siguen caminando hacia ella.
func _gather_for_ferry(
	state: GameState, ferry: SimEntity, army: Array, commands: Array
) -> Dictionary:
	var result := {"issued": 0, "walking": 0}
	var ferry_cell := _entity_cell(state, ferry)
	if state.map == null or ferry_cell < 0 or army.is_empty():
		return result
	var capacity := TransportRules.capacity_of(state, ferry)
	var total := state.cargo_count(ferry.id)
	var ordered := _army_by_gap(state, ferry_cell, army)
	for entity: SimEntity in ordered:
		var unit_cell := _entity_cell(state, entity)
		var gap := _cell_gap(state, ferry_cell, unit_cell)
		if gap > FERRY_GATHER_RANGE:
			break
		_ferry_ids[entity.id] = true
		if total < capacity and TransportRules.can_load(state, ferry, entity):
			var load_command := LoadUnitCommand.new()
			load_command.entity_id = ferry.id
			load_command.target_id = entity.id
			_new_command(load_command, state)
			if load_command.validate(state):
				commands.append(load_command)
				total += 1
				result["issued"] = int(result["issued"]) + 1
			continue
		if gap <= 1:
			continue
		if entity.has_path():
			result["walking"] = int(result["walking"]) + 1
			continue
		var landing := _landing_cell(state, ferry_cell, unit_cell)
		if landing < 0:
			continue
		var move := MoveToCommand.new()
		move.entity_id = entity.id
		move.target_cell = landing
		_new_command(move, state)
		if move.validate(state):
			commands.append(move)
			result["issued"] = int(result["issued"]) + 1
			result["walking"] = int(result["walking"]) + 1
	if int(result["issued"]) == 0 and int(result["walking"]) == 0 and not ferry.has_path():
		# Nadie puede subir desde aquí: la nave se acerca a la costa de la tropa
		# más próxima.
		var dock := _reachable_shore_dock(state, ferry, _entity_cell(state, ordered[0]), FERRY_TARGET_REACH)
		if dock >= 0 and dock != ferry_cell:
			result["issued"] = int(result["issued"]) + _order_ferry_move(state, ferry, dock, commands)
	return result


## Navega hasta el atracadero de costa más cercano al objetivo y descarga allí.
func _sail_ferry(state: GameState, ferry: SimEntity, target: SimEntity, commands: Array) -> void:
	var ferry_cell := _entity_cell(state, ferry)
	var dock := _reachable_shore_dock(state, ferry, _entity_cell(state, target), FERRY_TARGET_REACH)
	if ferry_cell < 0 or dock < 0:
		# Sin atracadero alcanzable, la carga baja donde está.
		if ferry_cell >= 0 and state.cargo_count(ferry.id) > 0:
			_order_unload(state, ferry, commands)
		return
	if ferry_cell == dock:
		_order_unload(state, ferry, commands)
		return
	if ferry.has_path():
		return
	if _order_ferry_move(state, ferry, dock, commands) == 0:
		# Ningún muelle alcanzable por agua: las tropas bajan donde estén en vez de
		# viajar con la carga dentro para siempre.
		_order_unload(state, ferry, commands)


## Verdadero si el barco puede llegar navegando a `cell`. MoveToCommand solo valida
## el destino; sin esta comprobación una celda aislada deja al barco parado.
func _has_water_route(state: GameState, ship: SimEntity, cell: int) -> bool:
	var from := _entity_cell(state, ship)
	if from < 0 or cell < 0 or state.pathfinder == null:
		return false
	var passable := state.map.passable_mask(ship.domain)
	return not state.pathfinder.find_path(from, cell, Pathfinder.DEFAULT_MAX_EXPANSIONS, passable).is_empty()


func _order_ferry_move(state: GameState, ferry: SimEntity, cell: int, commands: Array) -> int:
	if not _has_water_route(state, ferry, cell):
		return 0
	var command := MoveToCommand.new()
	command.entity_id = ferry.id
	command.target_cell = cell
	_new_command(command, state)
	if not command.validate(state):
		return 0
	commands.append(command)
	return 1


## Descarga toda la carga. El objetivo se olvida solo si la orden es válida.
func _order_unload(state: GameState, ferry: SimEntity, commands: Array) -> void:
	var command := UnloadUnitCommand.new()
	command.entity_id = ferry.id
	command.target_id = 0
	_new_command(command, state)
	if command.validate(state):
		commands.append(command)
		_ferry_target_id = 0


func _army_by_gap(state: GameState, origin_cell: int, army: Array) -> Array:
	var keyed: Array = []
	for entity: SimEntity in army:
		keyed.append([_cell_gap(state, origin_cell, _entity_cell(state, entity)), entity.id, entity])
	keyed.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1])
	)
	var result: Array = []
	for item: Array in keyed:
		result.append(item[2])
	return result


## Distancia de Chebyshev entre dos celdas. Una celda inválida queda muy lejos.
func _cell_gap(state: GameState, a: int, b: int) -> int:
	if a < 0 or b < 0 or state.map == null:
		return 100000
	return maxi(
		absi(state.map.cell_x(a) - state.map.cell_x(b)),
		absi(state.map.cell_y(a) - state.map.cell_y(b))
	)


## Celda de tierra firme junto al transporte, la más cercana a la tropa.
func _landing_cell(state: GameState, ferry_cell: int, unit_cell: int) -> int:
	var map := state.map
	var best := -1
	var best_gap := 100000
	var fx := map.cell_x(ferry_cell)
	var fy := map.cell_y(ferry_cell)
	for offset_y: int in range(-1, 2):
		for offset_x: int in range(-1, 2):
			if offset_x == 0 and offset_y == 0:
				continue
			var x := fx + offset_x
			var y := fy + offset_y
			if not map.in_bounds(x, y) or not map.is_walkable_xy(x, y):
				continue
			var cell := map.index(x, y)
			var gap := _cell_gap(state, cell, unit_cell)
			if gap < best_gap:
				best_gap = gap
				best = cell
	return best


## Agua con tierra firme pegada, lo más cerca posible de `origin_cell`. Un
## transporte atracado ahí puede dejar a sus tropas en tierra.
func _shore_dock(state: GameState, origin_cell: int, radius: int) -> int:
	var map := state.map
	if map == null or origin_cell < 0:
		return -1
	var origin_x := map.cell_x(origin_cell)
	var origin_y := map.cell_y(origin_cell)
	for ring: int in range(0, radius + 1):
		for offset_y: int in range(-ring, ring + 1):
			for offset_x: int in range(-ring, ring + 1):
				if maxi(absi(offset_x), absi(offset_y)) != ring:
					continue
				var x := origin_x + offset_x
				var y := origin_y + offset_y
				if not map.in_bounds(x, y) or not map.is_water_xy(x, y):
					continue
				if _walkable_neighbor(map, x, y) >= 0:
					return map.index(x, y)
	return -1


## Como _shore_dock, pero solo acepta un atracadero al que el barco llegue
## navegando. Sin esta comprobación la búsqueda devolvía costas aisladas (por
## ejemplo la esquina del mapa) y el barco quedaba parado con la carga dentro.
func _reachable_shore_dock(state: GameState, ship: SimEntity, origin_cell: int, radius: int) -> int:
	var map := state.map
	if map == null or origin_cell < 0:
		return -1
	var checks := 0
	var origin_x := map.cell_x(origin_cell)
	var origin_y := map.cell_y(origin_cell)
	for ring: int in range(0, radius + 1):
		for offset_y: int in range(-ring, ring + 1):
			for offset_x: int in range(-ring, ring + 1):
				if maxi(absi(offset_x), absi(offset_y)) != ring:
					continue
				var x := origin_x + offset_x
				var y := origin_y + offset_y
				if not map.in_bounds(x, y) or not map.is_water_xy(x, y):
					continue
				if _walkable_neighbor(map, x, y) < 0:
					continue
				checks += 1
				if checks > FERRY_TARGET_CHECKS * 3:
					return -1
				if _has_water_route(state, ship, map.index(x, y)):
					return map.index(x, y)
	return -1


## Primera celda de tierra firme pegada a (x, y), o -1.
func _walkable_neighbor(map: MapDef, x: int, y: int) -> int:
	for offset_y: int in range(-1, 2):
		for offset_x: int in range(-1, 2):
			if offset_x == 0 and offset_y == 0:
				continue
			var nx := x + offset_x
			var ny := y + offset_y
			if map.in_bounds(nx, ny) and map.is_walkable_xy(nx, ny):
				return map.index(nx, ny)
	return -1
