class_name MoveToCommand
extends GameCommand

## Orden de mover una entidad a una celda del mapa. La ruta se calcula con A*
## dentro de la simulación, así que todos los clientes obtienen la misma.

var entity_id: int = 0
var target_cell: int = -1


func _init() -> void:
	type = Type.MOVE_TO_CELL


func validate(state: GameState) -> bool:
	var entity := state.get_entity(entity_id)
	if entity == null or not entity.is_alive():
		return false
	if entity.owner_id != player_id:
		return false
	if state.map == null or state.pathfinder == null:
		return false
	if not state.map.index_in_bounds(target_cell):
		return false
	return state.map.passable_mask(entity.domain)[target_cell] == 1


func apply(state: GameState) -> void:
	var entity := state.get_entity(entity_id)
	if entity == null or state.map == null or state.pathfinder == null:
		return
	var start_cell := state.map.cell_at_raw(entity.position.x.raw, entity.position.y.raw)
	if start_cell < 0:
		entity.clear_path()
		return
	var path := state.pathfinder.find_path(
		start_cell, target_cell, Pathfinder.DEFAULT_MAX_EXPANSIONS, state.map.passable_mask(entity.domain)
	)
	if path.is_empty():
		entity.clear_path()
		return
	entity.path = path
	# La primera celda es la actual: empezar en 1 evita retroceder al centro.
	entity.path_index = 1 if path.size() > 1 else 0


func _serialize_payload(buffer: StreamPeerBuffer) -> void:
	buffer.put_32(entity_id)
	buffer.put_32(target_cell)


func _deserialize_payload(buffer: StreamPeerBuffer) -> void:
	entity_id = buffer.get_32()
	target_cell = buffer.get_32()
