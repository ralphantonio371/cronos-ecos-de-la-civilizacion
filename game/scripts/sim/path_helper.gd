class_name PathHelper
extends RefCounted

## Utilidades de navegación compartidas por los sistemas que mandan unidades
## hacia otra entidad (recolección, ataque, apoyo). Centralizarlas evita que
## cada sistema resuelva a su manera los edificios de varias celdas.


static func approach(
	state: GameState,
	entity: SimEntity,
	target: SimEntity,
	stop_distance: int,
	max_radius: int = 3
) -> bool:
	## Calcula una ruta hasta una celda transitable lo bastante cerca del
	## objetivo. Se tantan anillos sucesivos y se descartan las celdas que
	## quedan fuera del radio de interacción: si no, la unidad llegaría a un
	## punto desde el que no puede interactuar y se quedaría oscilando.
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
