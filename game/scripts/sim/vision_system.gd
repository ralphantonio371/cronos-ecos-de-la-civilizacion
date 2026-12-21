class_name VisionSystem
extends RefCounted

## Visibilidad por jugador. Se recalcula cada pocos ticks, no cada tick: el
## resultado es determinista porque depende solo de posiciones enteras y del
## contador de ticks, y el coste se mantiene bajo aunque haya muchas unidades.
##
## Cada jugador tiene dos capas:
##   - visible: celdas que ve ahora mismo.
##   - explorado: celdas que ha visto alguna vez (memoria del mapa).

const REFRESH_TICKS: int = 10


func step(state: GameState) -> void:
	if state.map == null:
		return
	if state.tick % REFRESH_TICKS != 0:
		return
	state.ensure_visibility()
	var cell_count := state.map.cell_count()
	for player_id: int in state.sorted_player_ids():
		var visible: PackedByteArray = state.visibility[player_id]
		if visible.size() != cell_count:
			visible = PackedByteArray()
			visible.resize(cell_count)
			visible.fill(0)
		else:
			visible.fill(0)
		var explored: PackedByteArray = state.explored[player_id]
		if explored.size() != cell_count:
			explored = PackedByteArray()
			explored.resize(cell_count)
			explored.fill(0)
		for entity_id: int in state.sorted_entity_ids():
			var entity: SimEntity = state.entities[entity_id]
			if entity.owner_id != player_id or not entity.is_alive():
				continue
			_reveal(state, visible, explored, entity)
		state.visibility[player_id] = visible
		state.explored[player_id] = explored


func _reveal(
	state: GameState,
	visible: PackedByteArray,
	explored: PackedByteArray,
	entity: SimEntity
) -> void:
	var sight := maxi(entity.sight_raw, MapDef.CELL_SIZE_RAW)
	var sight_cells := sight / MapDef.CELL_SIZE_RAW
	var center_x := entity.position.x.raw / MapDef.CELL_SIZE_RAW
	var center_y := entity.position.y.raw / MapDef.CELL_SIZE_RAW
	var sight_squared := sight_cells * sight_cells
	for offset_y: int in range(-sight_cells, sight_cells + 1):
		var y := center_y + offset_y
		if y < 0 or y >= state.map.height:
			continue
		for offset_x: int in range(-sight_cells, sight_cells + 1):
			if offset_x * offset_x + offset_y * offset_y > sight_squared:
				continue
			var x := center_x + offset_x
			if x < 0 or x >= state.map.width:
				continue
			var cell := state.map.index(x, y)
			visible[cell] = 1
			explored[cell] = 1
