class_name Pathfinder
extends RefCounted

## A* sobre la rejilla del mapa, con costes enteros y desempate determinista.
## Reutiliza sus buffers entre búsquedas para no asignar memoria en cada orden.

const COST_STRAIGHT: int = 10
const COST_DIAGONAL: int = 14
const DEFAULT_MAX_EXPANSIONS: int = 40000
const HEURISTIC_WEIGHT: int = 105

const NEIGHBOR_DX: Array[int] = [1, -1, 0, 0, 1, 1, -1, -1]
const NEIGHBOR_DY: Array[int] = [0, 0, 1, -1, 1, -1, 1, -1]
const NEIGHBOR_COST: Array[int] = [10, 10, 10, 10, 14, 14, 14, 14]

var map: MapDef
var expansions: int = 0

var _g: PackedInt64Array = PackedInt64Array()
var _from: PackedInt32Array = PackedInt32Array()
var _closed: PackedByteArray = PackedByteArray()
var _heap_f: PackedInt64Array = PackedInt64Array()
var _heap_cell: PackedInt32Array = PackedInt32Array()
var _heap_count: int = 0


func _init(p_map: MapDef = null) -> void:
	if p_map != null:
		bind(p_map)


func bind(p_map: MapDef) -> void:
	map = p_map
	var size := map.cell_count()
	_g.resize(size)
	_from.resize(size)
	_closed.resize(size)
	_heap_f.resize(size * 2)
	_heap_cell.resize(size * 2)
	_g.fill(-1)
	_from.fill(-1)
	_closed.fill(0)
	_heap_count = 0


func find_path(
	start_cell: int,
	goal_cell: int,
	max_expansions: int = DEFAULT_MAX_EXPANSIONS,
	passable: PackedByteArray = PackedByteArray()
) -> PackedInt32Array:
	## A* con heurística octil ponderada al 105%. La ponderación reduce mucho
	## las expansiones a cambio de rutas hasta un 5% más largas: en un RTS eso
	## no se nota, y el criterio de rendimiento sí. Sigue siendo determinista.
	var empty := PackedInt32Array()
	expansions = 0
	if map == null:
		return empty
	# Sin máscara se busca por tierra; naval y aéreo pasan la suya (MapDef.passable_mask).
	var walkable := passable if passable.size() == map.cell_count() else map.walkable
	var width := map.width
	var height := map.height
	var size := width * height
	if start_cell < 0 or start_cell >= size or goal_cell < 0 or goal_cell >= size:
		return empty
	if walkable[start_cell] != 1 or walkable[goal_cell] != 1:
		return empty
	if start_cell == goal_cell:
		var single := PackedInt32Array()
		single.append(start_cell)
		return single

	var g := _g
	var came_from := _from
	var closed := _closed
	var heap_f := _heap_f
	var heap_cell := _heap_cell
	g.fill(-1)
	came_from.fill(-1)
	closed.fill(0)
	_heap_count = 0

	var goal_x := goal_cell % width
	var goal_y := goal_cell / width

	var start_x := start_cell % width
	var start_y := start_cell / width
	var start_dx := absi(start_x - goal_x)
	var start_dy := absi(start_y - goal_y)
	var start_h := (COST_STRAIGHT * (start_dx + start_dy) - (COST_STRAIGHT * 2 - COST_DIAGONAL) * mini(start_dx, start_dy)) * HEURISTIC_WEIGHT / 100

	g[start_cell] = 0
	_heap_push(start_h, start_cell)

	while _heap_count > 0:
		var current := _heap_pop()
		if closed[current] == 1:
			continue
		if current == goal_cell:
			return _reconstruct(start_cell, goal_cell)
		closed[current] = 1
		expansions += 1
		if expansions > max_expansions:
			break

		var current_x := current % width
		var current_y := current / width
		var current_g := g[current]
		var row_base := current - current_x

		for direction: int in range(8):
			var nx := current_x + NEIGHBOR_DX[direction]
			var ny := current_y + NEIGHBOR_DY[direction]
			if nx < 0 or ny < 0 or nx >= width or ny >= height:
				continue
			var neighbor := nx + ny * width
			if closed[neighbor] == 1 or walkable[neighbor] != 1:
				continue
			if NEIGHBOR_DX[direction] != 0 and NEIGHBOR_DY[direction] != 0:
				# Sin cortar esquinas: los dos ortogonales deben ser transitables.
				if walkable[row_base + nx] != 1:
					continue
				if walkable[neighbor - NEIGHBOR_DX[direction]] != 1:
					continue
			var tentative := current_g + NEIGHBOR_COST[direction]
			if g[neighbor] != -1 and tentative >= g[neighbor]:
				continue
			g[neighbor] = tentative
			came_from[neighbor] = current

			var dx := absi(nx - goal_x)
			var dy := absi(ny - goal_y)
			var heuristic := (COST_STRAIGHT * (dx + dy) - (COST_STRAIGHT * 2 - COST_DIAGONAL) * mini(dx, dy)) * HEURISTIC_WEIGHT / 100
			var priority := tentative + heuristic

			var position := _heap_count
			_heap_count += 1
			while position > 0:
				var parent := (position - 1) / 2
				if heap_f[parent] < priority or (heap_f[parent] == priority and heap_cell[parent] <= neighbor):
					break
				heap_f[position] = heap_f[parent]
				heap_cell[position] = heap_cell[parent]
				position = parent
			heap_f[position] = priority
			heap_cell[position] = neighbor

	return empty


func _reconstruct(start_cell: int, goal_cell: int) -> PackedInt32Array:
	var reversed := PackedInt32Array()
	var current := goal_cell
	while current != -1:
		reversed.append(current)
		if current == start_cell:
			break
		current = _from[current]
	reversed.reverse()
	return reversed


func _heap_push(priority: int, cell: int) -> void:
	var position := _heap_count
	_heap_count += 1
	while position > 0:
		var parent := (position - 1) / 2
		if _heap_f[parent] < priority or (_heap_f[parent] == priority and _heap_cell[parent] <= cell):
			break
		_heap_f[position] = _heap_f[parent]
		_heap_cell[position] = _heap_cell[parent]
		position = parent
	_heap_f[position] = priority
	_heap_cell[position] = cell


func _heap_pop() -> int:
	var result := _heap_cell[0]
	_heap_count -= 1
	if _heap_count == 0:
		return result
	var last_priority := _heap_f[_heap_count]
	var last_cell := _heap_cell[_heap_count]
	var position := 0
	while true:
		var left := position * 2 + 1
		if left >= _heap_count:
			break
		var right := left + 1
		var child := left
		if right < _heap_count:
			if _heap_f[right] < _heap_f[left]:
				child = right
			elif _heap_f[right] == _heap_f[left] and _heap_cell[right] < _heap_cell[left]:
				child = right
		if last_priority < _heap_f[child]:
			break
		if last_priority == _heap_f[child] and last_cell <= _heap_cell[child]:
			break
		_heap_f[position] = _heap_f[child]
		_heap_cell[position] = _heap_cell[child]
		position = child
	_heap_f[position] = last_priority
	_heap_cell[position] = last_cell
	return result
