class_name PathHelper
extends RefCounted

## Utilidades de navegación compartidas por los sistemas que mandan unidades
## hacia otra entidad (recolección, ataque, apoyo). Centralizarlas evita que
## cada sistema resuelva a su manera los edificios de varias celdas.


## Alcance de ataque de `entity` contra `target`, en unidades crudas. Es la misma
## distancia que usa el combate para decidir si ya puede golpear.
static func attack_reach(entity: SimEntity, target: SimEntity) -> int:
	return maxi(entity.attack_range_raw, entity.radius_raw + target.radius_raw)


## Radio, en celdas, en el que se busca un punto desde el que golpear. Los
## edificios ocupan varias celdas, así que se busca más lejos.
static func attack_radius(target: SimEntity) -> int:
	return 8 if target.is_building else 3


## ¿Hay ruta para que `entity` llegue a golpear a `target`? No cambia la unidad.
## La IA lo usa para no elegir enemigos a los que nunca podrá llegar.
static func can_reach(state: GameState, entity: SimEntity, target: SimEntity) -> bool:
	var route := approach_route(
		state,
		entity,
		target,
		attack_reach(entity, target),
		attack_radius(target),
		not target.is_building
	)
	return not route.is_empty()


## Ruta de ataque hasta un objetivo. Las unidades pueden ocupar la celda del
## objetivo; los edificios no, así que para ellos se busca en los vecinos.
static func approach(
	state: GameState,
	entity: SimEntity,
	target: SimEntity,
	stop_distance: int,
	max_radius: int = 3,
	include_target_cell: bool = false
) -> bool:
	## Asigna a la unidad la ruta hasta el punto de interacción. Devuelve false si
	## no existe ninguna, para que el llamador decida qué hacer en vez de quedarse
	## esperando un camino que nunca llegará.
	var path := approach_route(
		state, entity, target, stop_distance, max_radius, include_target_cell
	)
	if path.is_empty():
		return false
	entity.path = path
	entity.path_index = 1 if path.size() > 1 else 0
	if entity.path_index >= entity.path.size():
		entity.clear_path()
	return true


## Ruta hasta una celda transitable lo bastante cerca del objetivo, sin tocar la
## unidad. Vacía si no hay punto de interacción o no hay camino hasta él.
static func approach_route(
	state: GameState,
	entity: SimEntity,
	target: SimEntity,
	stop_distance: int,
	max_radius: int,
	include_target_cell: bool = false
) -> PackedInt32Array:
	## Se tantan anillos sucesivos y se descartan las celdas que quedan fuera del
	## radio de interacción: si no, la unidad llegaría a un punto desde el que no
	## puede interactuar y se quedaría oscilando.
	##
	## Las rutas terminan en centros de celda, que distan 1000 unidades crudas. Un
	## alcance menor que eso (el guerrero tiene 850) no lo cumple ningún vecino, así
	## que contra una unidad hay que poder ocupar la celda del propio objetivo: es
	## lo que hace un cuerpo a cuerpo al trabarse con su enemigo.
	var empty := PackedInt32Array()
	var first_radius := 0 if include_target_cell else 1
	if state.map == null or state.pathfinder == null:
		return empty
	var start_cell := state.map.cell_at_raw(entity.position.x.raw, entity.position.y.raw)
	if start_cell < 0:
		return empty
	var target_cell := state.map.cell_at_raw(target.position.x.raw, target.position.y.raw)
	if target_cell < 0:
		return empty
	var target_x := state.map.cell_x(target_cell)
	var target_y := state.map.cell_y(target_cell)
	var stop_squared := stop_distance * stop_distance
	var best_cell := -1
	var best_distance := 0x7FFFFFFFFFFFFFFF
	for radius: int in range(first_radius, max_radius + 1):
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
		return empty
	return state.pathfinder.find_path(start_cell, best_cell)
