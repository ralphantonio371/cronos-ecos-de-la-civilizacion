class_name GatherSystem
extends RefCounted

## Recolección, transporte y entrega. Cada aldeano mantiene una máquina de
## estados mínima: va al nodo, extrae hasta llenar la carga, vuelve al punto de
## entrega y regresa. Todo con enteros y en orden de id, así que es determinista.

const ADJACENT_RAW: int = 1900
const DEPOSIT_RAW: int = 2600
## Espera antes de volver a buscar una ruta de entrega que ya falló.
const ROUTE_RETRY_TICKS: int = 20


func step(state: GameState) -> void:
	for entity_id: int in state.sorted_entity_ids():
		# Un nodo agotado se elimina durante este mismo bucle, así que hay que
		# tolerar que su id ya no exista en el estado.
		var entity: SimEntity = state.get_entity(entity_id)
		if entity == null:
			continue
		if not entity.is_alive() or entity.is_building:
			continue
		if entity.task == SimEntity.Task.GATHER:
			_step_gather(state, entity)
		elif entity.task == SimEntity.Task.RETURN:
			_step_return(state, entity)


func _effective_gather_ticks(state: GameState, entity: SimEntity, resource_kind: StringName) -> int:
	## Las tecnologías de recolección acortan el ciclo en lugar de dar recursos
	## extra: así el valor entregado sigue siendo entero y determinista.
	var base := entity.gather_ticks_per_unit
	var percent := state.modifiers_for(entity.owner_id).gather_bonus_percent(resource_kind)
	if percent <= 0:
		return base
	return maxi(1, base * 100 / (100 + percent))


func _step_gather(state: GameState, entity: SimEntity) -> void:
	var target: SimEntity = state.get_entity(entity.gather_target_id)
	if target == null or target.resource_amount <= 0:
		# El nodo se agotó o desapareció. Si el aldeano ya lleva carga no se
		# puede quedar parado con ella: antes se limpiaba la tarea y quedaba
		# IDLE cargando, invisible para la IA y sin volver nunca a depositar,
		# así que la economía perdía aldeanos para siempre. Ahora devuelve la
		# carga y luego vuelve a estar disponible.
		entity.clear_path()
		if entity.is_carrying():
			_start_return(state, entity)
		else:
			entity.clear_task()
		return
	if entity.carry_amount >= entity.carry_capacity:
		# Carga ya completa (por ejemplo, tras una orden nueva sobre un aldeano
		# que venía cargado): deposita antes de seguir recolectando.
		_start_return(state, entity)
		return
	if _distance_squared(entity, target) > ADJACENT_RAW * ADJACENT_RAW:
		if not entity.has_path():
			var routed := _path_to_entity(state, entity, target, ADJACENT_RAW)
			# Sin ruta, o con una ruta de una sola celda que aun así deja al aldeano
			# fuera de alcance, no hay forma de llegar: recalcularla cada tick costaba
			# un A* por tick y aldeano. Si lleva carga la entrega; si no, queda libre.
			if not routed or entity.path.size() <= 1:
				entity.clear_path()
				if entity.is_carrying():
					_start_return(state, entity)
				else:
					entity.clear_task()
		return
	entity.clear_path()
	entity.gather_progress += 1
	if entity.gather_progress < _effective_gather_ticks(state, entity, target.resource_kind):
		return
	entity.gather_progress = 0
	target.resource_amount -= 1
	entity.carry_kind = target.resource_kind
	entity.carry_amount += 1
	if target.resource_amount <= 0:
		state.despawn_entity(target.id)
	if entity.carry_amount >= entity.carry_capacity:
		_start_return(state, entity)


func _start_return(state: GameState, entity: SimEntity) -> void:
	var drop_off := _find_drop_off(state, entity)
	if drop_off == null:
		# Sin punto de entrega no hay economía: el aldeano se queda esperando
		# junto al recurso en lugar de perder la carga.
		entity.clear_task()
		return
	entity.task = SimEntity.Task.RETURN
	if not _path_to_entity(state, entity, drop_off, _deposit_reach(drop_off)):
		entity.route_retry_tick = state.tick + ROUTE_RETRY_TICKS


func _step_return(state: GameState, entity: SimEntity) -> void:
	var drop_off := _find_drop_off(state, entity)
	if drop_off == null:
		entity.clear_task()
		return
	var reach := _deposit_reach(drop_off)
	if _distance_squared(entity, drop_off) > reach * reach:
		if not entity.has_path() and state.tick >= entity.route_retry_tick:
			if not _path_to_entity(state, entity, drop_off, reach):
				entity.route_retry_tick = state.tick + ROUTE_RETRY_TICKS
		return
	var player := state.get_player(entity.owner_id)
	if player != null and entity.is_carrying():
		player.deposit(entity.carry_kind, entity.carry_amount,
			FuelRules.capacity_for(state, entity.owner_id) if entity.carry_kind == &"oil" else 0)
	entity.carry_amount = 0
	entity.carry_kind = &""
	entity.clear_path()
	entity.task = SimEntity.Task.GATHER


## Distancia desde la que un aldeano puede entregar. Se mide desde el borde del
## edificio, no desde su centro: la huella no es simétrica (una huella de 4 ocupa
## de -2 a +1 celdas), y con el radio fijo de 2,6 celdas solo una celda exterior
## quedaba en alcance, y esa no tenía camino. Así los aldeanos no volvían nunca.
static func _deposit_reach(drop_off: SimEntity) -> int:
	var def := GameData.building(drop_off.type_id)
	var footprint := 1 if def == null else def.footprint
	return maxi(DEPOSIT_RAW, (footprint / 2 + 1) * 1000)


func _find_drop_off(state: GameState, entity: SimEntity) -> SimEntity:
	var best: SimEntity = null
	var best_distance := 0x7FFFFFFFFFFFFFFF
	for entity_id: int in state.sorted_entity_ids():
		var candidate: SimEntity = state.entities[entity_id]
		if not candidate.is_building or candidate.owner_id != entity.owner_id:
			continue
		if not candidate.is_alive():
			continue
		var building_def := GameData.building(candidate.type_id)
		if building_def == null:
			continue
		if not building_def.drop_off_kinds.has(entity.carry_kind):
			continue
		var distance := _distance_squared(entity, candidate)
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best


func _path_to_entity(state: GameState, entity: SimEntity, target: SimEntity, stop_distance: int) -> bool:
	## La búsqueda de celda de aproximación es común a varios sistemas.
	var max_radius := 8 if target.is_building else 3
	return PathHelper.approach(state, entity, target, stop_distance, max_radius)


func _distance_squared(first: SimEntity, second: SimEntity) -> int:
	var dx := second.position.x.raw - first.position.x.raw
	var dy := second.position.y.raw - first.position.y.raw
	return dx * dx + dy * dy
