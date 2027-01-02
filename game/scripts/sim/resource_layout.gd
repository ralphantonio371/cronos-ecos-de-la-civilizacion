class_name ResourceLayout
extends RefCounted

## Reparto de recursos del mapa, inspirado en el de Age of Empires II:
##   1. Cada base recibe el mismo paquete de recursos, agrupado en yacimientos
##      cerca del centro urbano, no esparcido en un anillo amplio.
##   2. El oro y la piedra neutrales se colocan en el mismo número para cada
##      base (por turnos) y en el centro del mapa, no al azar.
## Es determinista: mismas entradas, mismas posiciones, sin azar global.

## Radio del primer yacimiento de cada base y separación entre anillos.
const PACKAGE_RADIUS: int = 5
const PACKAGE_RING_STEP: int = 3
## Un yacimiento agrupa como mucho este número de nodos del mismo tipo.
const CLUMP_MAX_NODES: int = 3
## Zona libre alrededor del centro urbano: ningún nodo entra aquí.
const BASE_CLEARANCE: int = 3
## Neutrales: distancia objetivo a la base propietaria y separaciones mínimas.
const NEUTRAL_BAND_MIN: int = 9
const NEUTRAL_BAND_MAX: int = 14
const NEUTRAL_TARGET: int = 11
const NEUTRAL_SPACING: int = 4
const CENTER_SPACING: int = 5
## Ninguna mina central queda a menos de esta distancia de una base.
const NEUTRAL_CENTER_CLEARANCE: int = 12
const NEUTRAL_FALLBACK_MIN: int = 7

const DIRECTIONS := [
	Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1),
]


## Coloca todos los recursos de la partida.
##   origins: celdas de los centros urbanos, en orden determinista.
##   package_plan: lista de {kind, amount}; los consecutivos del mismo tipo forman yacimientos.
##   neutral_per_base: lista de {kind, amount}; se coloca una de cada por base y por turnos.
##   neutral_center: lista de {kind, amount}; se colocan en el centro del mapa.
static func spawn_layout(
	state: GameState,
	map: MapDef,
	labels: PackedInt32Array,
	origins: PackedInt32Array,
	package_plan: Array,
	neutral_per_base: Array,
	neutral_center: Array
) -> void:
	var occupied := PackedByteArray()
	occupied.resize(map.cell_count())
	occupied.fill(0)
	var placed := PackedInt32Array()
	for origin: int in origins:
		# Cada base solo recibe recursos dentro de su propio componente de tierra:
		# un paquete en una zona separada por terreno no lo puede recolectar nadie.
		var open := _mask_for(labels, _home_label(map, labels, origin))
		var clumps := _clumps(package_plan)
		for index: int in range(clumps.size()):
			var direction: Vector2i = DIRECTIONS[index % DIRECTIONS.size()]
			var radius := PACKAGE_RADIUS + (index / DIRECTIONS.size()) * PACKAGE_RING_STEP
			var clump: Dictionary = clumps[index]
			var cells := _clump_cells(map, open, occupied, origin, direction, radius, clump[&"amounts"].size())
			for position: int in range(cells.size()):
				_place(state, map, occupied, placed, cells[position], clump[&"kind"], clump[&"amounts"][position])
	var global_open := _mask_for(labels, -2)
	for entry: Dictionary in neutral_per_base:
		for origin: int in origins:
			var home_open := _mask_for(labels, _home_label(map, labels, origin))
			var cell := _neutral_cell(map, home_open, occupied, placed, origins, origin, entry[&"kind"])
			if cell >= 0:
				_place(state, map, occupied, placed, cell, entry[&"kind"], int(entry[&"amount"]))
	for entry: Dictionary in neutral_center:
		var cell := _center_cell(map, global_open, occupied, placed, origins, entry[&"kind"])
		if cell >= 0:
			_place(state, map, occupied, placed, cell, entry[&"kind"], int(entry[&"amount"]))


## Componente de tierra de cada celda transitable (-1 fuera de tierra o en
## componentes de menos de 40 celdas: huecos de edificios, no zonas de juego).
static func component_labels(map: MapDef) -> PackedInt32Array:
	var labels := PackedInt32Array()
	labels.resize(map.cell_count())
	labels.fill(-1)
	var next_label := 0
	for y: int in range(map.height):
		for x: int in range(map.width):
			var start := map.index(x, y)
			if labels[start] != -1 or not map.is_walkable_xy(x, y):
				continue
			var component := PackedInt32Array([start])
			labels[start] = -3
			var cursor := 0
			while cursor < component.size():
				var current := component[cursor]
				cursor += 1
				var cx := map.cell_x(current)
				var cy := map.cell_y(current)
				for direction: int in range(4):
					var nx := cx + (1 if direction == 0 else (-1 if direction == 1 else 0))
					var ny := cy + (1 if direction == 2 else (-1 if direction == 3 else 0))
					if not map.is_walkable_xy(nx, ny):
						continue
					var neighbor := map.index(nx, ny)
					if labels[neighbor] != -1:
						continue
					labels[neighbor] = -3
					component.append(neighbor)
			if component.size() >= 40:
				for cell: int in component:
					labels[cell] = next_label
				next_label += 1
			else:
				for cell: int in component:
					labels[cell] = -1
	return labels


## Componente de la base: la celda del centro urbano no es transitable, y su
## entorno puede quedar partido en un trozo pequeño (un hueco entre edificios) y
## el resto del terreno. Se toma el componente más grande de los que tocan el
## origen, porque es el que los aldeanos pueden recorrer.
static func _home_label(map: MapDef, labels: PackedInt32Array, origin: int) -> int:
	var sizes := {}
	for label: int in labels:
		if label >= 0:
			sizes[label] = int(sizes.get(label, 0)) + 1
	var ox := map.cell_x(origin)
	var oy := map.cell_y(origin)
	var best := -1
	var best_size := -1
	for ring: int in range(0, 4):
		for dy: int in range(-ring, ring + 1):
			for dx: int in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring or not map.in_bounds(ox + dx, oy + dy):
					continue
				var label := labels[map.index(ox + dx, oy + dy)]
				if label >= 0 and int(sizes[label]) > best_size:
					best = label
					best_size = int(sizes[label])
	return best


## Máscara de celdas que pertenecen a `label`. Con -2 son todas las celdas de
## cualquier componente válido.
static func _mask_for(labels: PackedInt32Array, label: int) -> PackedByteArray:
	var mask := PackedByteArray()
	mask.resize(labels.size())
	for index: int in range(labels.size()):
		if labels[index] < 0:
			mask[index] = 0
		elif label == -2 or labels[index] == label:
			mask[index] = 1
		else:
			mask[index] = 0
	return mask


static func _clumps(plan: Array) -> Array:
	var clumps: Array = []
	for item: Dictionary in plan:
		var kind: StringName = item[&"kind"]
		var last: Dictionary = clumps[clumps.size() - 1] if not clumps.is_empty() else {}
		if not last.is_empty() and last[&"kind"] == kind and last[&"amounts"].size() < CLUMP_MAX_NODES:
			last[&"amounts"].append(int(item[&"amount"]))
		else:
			clumps.append({&"kind": kind, &"amounts": [int(item[&"amount"])]})
	return clumps


static func _clump_cells(
	map: MapDef,
	open: PackedByteArray,
	occupied: PackedByteArray,
	origin: int,
	direction: Vector2i,
	radius: int,
	count: int
) -> Array:
	var ox := map.cell_x(origin)
	var oy := map.cell_y(origin)
	var anchor := _nearest_free(map, open, occupied, ox + direction.x * radius, oy + direction.y * radius)
	var cells: Array = []
	if anchor < 0:
		return cells
	var ax := map.cell_x(anchor)
	var ay := map.cell_y(anchor)
	var candidates: Array = []
	for dy: int in range(-4, 5):
		for dx: int in range(-4, 5):
			var x := ax + dx
			var y := ay + dy
			if not _free(map, open, occupied, x, y):
				continue
			if _chebyshev(x, y, ox, oy) <= BASE_CLEARANCE:
				continue
			candidates.append(Vector3i(dx * dx + dy * dy, map.index(x, y), 0))
	candidates.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
		return a.x < b.x or (a.x == b.x and a.y < b.y))
	for candidate: Vector3i in candidates:
		if cells.size() >= count:
			break
		cells.append(candidate.y)
		# Marca la celda para que el siguiente nodo del mismo yacimiento no la repita.
		occupied[candidate.y] = 1
	# Libera las marcas temporales: _place marcará las definitivas.
	for cell: int in cells:
		occupied[cell] = 0
	return cells


static func _neutral_cell(
	map: MapDef,
	open: PackedByteArray,
	occupied: PackedByteArray,
	placed: PackedInt32Array,
	origins: PackedInt32Array,
	owner_origin: int,
	kind: StringName
) -> int:
	var owner_x := map.cell_x(owner_origin)
	var owner_y := map.cell_y(owner_origin)
	var best := -1
	var best_score := 1 << 30
	for pass_index: int in range(2):
		for index: int in range(map.cell_count()):
			if not _free_index(map, open, occupied, index):
				continue
			var x := map.cell_x(index)
			var y := map.cell_y(index)
			var distance := _chebyshev(x, y, owner_x, owner_y)
			if pass_index == 0 and (distance < NEUTRAL_BAND_MIN or distance > NEUTRAL_BAND_MAX):
				continue
			if pass_index == 1 and distance < NEUTRAL_FALLBACK_MIN:
				continue
			if not _clear_of_origins(map, origins, x, y, NEUTRAL_FALLBACK_MIN):
				continue
			if not _spaced(map, placed, index, NEUTRAL_SPACING):
				continue
			var score := absi(distance - NEUTRAL_TARGET) + (0 if _touches_terrain(map, x, y, kind) else 2)
			if score < best_score:
				best_score = score
				best = index
		if best >= 0:
			return best
	return best


static func _center_cell(
	map: MapDef,
	open: PackedByteArray,
	occupied: PackedByteArray,
	placed: PackedInt32Array,
	origins: PackedInt32Array,
	kind: StringName
) -> int:
	## Centro del mapa: la celda libre más cercana al centro geométrico que
	## quede lejos de todas las bases.
	var middle_x := map.width / 2
	var middle_y := map.height / 2
	var best := -1
	var best_score := 1 << 30
	for index: int in range(map.cell_count()):
		if not _free_index(map, open, occupied, index):
			continue
		if not _spaced(map, placed, index, CENTER_SPACING):
			continue
		var x := map.cell_x(index)
		var y := map.cell_y(index)
		if not _clear_of_origins(map, origins, x, y, NEUTRAL_CENTER_CLEARANCE):
			continue
		var score := _chebyshev(x, y, middle_x, middle_y) + (0 if _touches_terrain(map, x, y, kind) else 2)
		if score < best_score:
			best_score = score
			best = index
	return best


static func _nearest_free(
	map: MapDef, open: PackedByteArray, occupied: PackedByteArray, x: int, y: int
) -> int:
	for ring: int in range(0, 12):
		for dy: int in range(-ring, ring + 1):
			for dx: int in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				if _free(map, open, occupied, x + dx, y + dy):
					return map.index(x + dx, y + dy)
	return -1


static func _place(
	state: GameState,
	map: MapDef,
	occupied: PackedByteArray,
	placed: PackedInt32Array,
	cell: int,
	kind: StringName,
	amount: int
) -> void:
	occupied[cell] = 1
	placed.append(cell)
	var center := map.world_center_raw(cell)
	Spawner.spawn_resource_node(state, kind, FixedVec2.from_raw(center.x, center.y), amount)


static func _free(map: MapDef, open: PackedByteArray, occupied: PackedByteArray, x: int, y: int) -> bool:
	if not map.in_bounds(x, y):
		return false
	return _free_index(map, open, occupied, map.index(x, y))


static func _free_index(map: MapDef, open: PackedByteArray, occupied: PackedByteArray, index: int) -> bool:
	return map.is_walkable_index(index) and open[index] == 1 and occupied[index] == 0


static func _clear_of_origins(map: MapDef, origins: PackedInt32Array, x: int, y: int, minimum: int) -> bool:
	for origin: int in origins:
		if _chebyshev(x, y, map.cell_x(origin), map.cell_y(origin)) < minimum:
			return false
	return true


static func _spaced(map: MapDef, placed: PackedInt32Array, index: int, spacing: int) -> bool:
	var x := map.cell_x(index)
	var y := map.cell_y(index)
	for cell: int in placed:
		if _chebyshev(x, y, map.cell_x(cell), map.cell_y(cell)) < spacing:
			return false
	return true


static func _touches_terrain(map: MapDef, x: int, y: int, kind: StringName) -> bool:
	var wanted := -1
	if kind == &"gold":
		wanted = MapDef.Terrain.ORO
	elif kind == &"stone":
		wanted = MapDef.Terrain.ROCA
	if wanted < 0:
		return false
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if map.in_bounds(x + dx, y + dy) and map.terrain_at(x + dx, y + dy) == wanted:
				return true
	return false


static func _chebyshev(ax: int, ay: int, bx: int, by: int) -> int:
	return maxi(absi(ax - bx), absi(ay - by))
