class_name GatherSystem
extends RefCounted

## Recolección, transporte y entrega. Cada aldeano mantiene una máquina de
## estados mínima: va al nodo, extrae hasta llenar la carga, vuelve al punto de
## entrega y regresa. Todo con enteros y en orden de id, así que es determinista.

const ADJACENT_RAW: int = 1900
const DEPOSIT_RAW: int = 2600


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


func _step_gather(state: GameState, entity: SimEntity) -> void:
	var target: SimEntity = state.get_entity(entity.gather_target_id)
	if target == null or target.resource_amount <= 0:
		entity.clear_task()
		entity.clear_path()
		return
	if _distance_squared(entity, target) > ADJACENT_RAW * ADJACENT_RAW:
		if not entity.has_path():
			_path_to_entity(state, entity, target, ADJACENT_RAW)
		return
	entity.clear_path()
	entity.gather_progress += 1
	if entity.gather_progress < entity.gather_ticks_per_unit:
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
	_path_to_entity(state, entity, drop_off, DEPOSIT_RAW)


func _step_return(state: GameState, entity: SimEntity) -> void:
	var drop_off := _find_drop_off(state, entity)
	if drop_off == null:
		entity.clear_task()
		return
	if _distance_squared(entity, drop_off) > DEPOSIT_RAW * DEPOSIT_RAW:
		if not entity.has_path():
			_path_to_entity(state, entity, drop_off, DEPOSIT_RAW)
		return
	var player := state.get_player(entity.owner_id)
	if player != null and entity.is_carrying():
		player.add_resource(entity.carry_kind, entity.carry_amount)
	entity.carry_amount = 0
	entity.carry_kind = &""
	entity.clear_path()
	entity.task = SimEntity.Task.GATHER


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
	## Calcula una ruta hasta una celda transitable lo bastante cerca del
	## objetivo. Los edificios ocupan varias celdas, así que hay que tantear
	## anillos sucesivos y descartar las celdas que queden fuera del radio de
	## interacción (si no, la unidad llegaría a un punto desde el que no puede
	## ni recolectar ni entregar y se quedaría oscilando).
	if state.map == null or state.pathfinder == null:
		return false
	var start_cell := state.map.cell_at_raw(entity.position.x.raw, entity.position.y.raw)
	if start_cell < 0:
		return false
	var target_cell := state.map.cell_at_raw(target.position.x.raw, target.position.y.raw)
	if target_cell < 0:
		return false
	var target_x := state.map.cell_x(target_cell)
	var target_y := state.map.cell_y(target_cell)
	var stop_squared := stop_distance * stop_distance
	var max_radius := 8 if target.is_building else 3
	var best_cell := -1
	var best_distance := 0x7FFFFFFFFFFFFFFF
	for radius: int in range(1, max_radius + 1):
		for offset_y: int in range(-radius, radius + 1):
			for offset_x: int in range(-radius, radius + 1):
				if maxi(absi(offset_x), absi(offset_y)) != radius:
					continue
				var x := target_x + offset_x
				var y := target_y + offset_y
				if not state.map.is_walkable_xy(x, y):
					continue
				var candidate_cell := state.map.index(x, y)
				var center := state.map.world_center_raw(candidate_cell)
				var to_target_x := center.x - target.position.x.raw
				var to_target_y := center.y - target.position.y.raw
				if to_target_x * to_target_x + to_target_y * to_target_y > stop_squared:
					continue
				var dx := center.x - entity.position.x.raw
				var dy := center.y - entity.position.y.raw
				var distance := dx * dx + dy * dy
				if distance < best_distance:
					best_distance = distance
					best_cell = candidate_cell
		if best_cell >= 0:
			# El primer anillo con celdas válidas ya es el más cercano al
			# objetivo, así que no hace falta seguir ampliando.
			break
	if best_cell < 0:
		return false
	var path := state.pathfinder.find_path(start_cell, best_cell)
	if path.is_empty():
		return false
	entity.path = path
	entity.path_index = 1 if path.size() > 1 else 0
	if entity.path_index >= entity.path.size():
		entity.clear_path()
	return true


func _distance_squared(first: SimEntity, second: SimEntity) -> int:
	var dx := second.position.x.raw - first.position.x.raw
	var dy := second.position.y.raw - first.position.y.raw
	return dx * dx + dy * dy
