class_name MapGenerator
extends RefCounted

## Generador procedural determinista. La misma semilla produce siempre el
## mismo mapa, byte a byte. Garantiza conectividad entre las zonas de inicio:
## si un mapa sale con islas incomunicadas, se abren pasillos hasta unirlas.

const MIN_WALKABLE_PERCENT: int = 55
const MAX_CONNECT_ITERATIONS: int = 12
const START_AREA_RADIUS: int = 5

const START_OFFSETS := [
	Vector2i(6, 6),
	Vector2i(-7, 6),
	Vector2i(6, -7),
	Vector2i(-7, -7),
]


static func generate(p_width: int, p_height: int, seed_value: int) -> MapDef:
	assert(p_width >= 32 and p_height >= 32, "El mapa mínimo es de 32x32 celdas")
	var map := MapDef.new(p_width, p_height)
	var rng := DeterministicRng.new(seed_value, 4242)
	_paint_border(map)
	_paint_lakes(map, rng)
	_paint_clusters(map, rng, MapDef.Terrain.BOSQUE, 14, 3, 2, 4)
	_paint_clusters(map, rng, MapDef.Terrain.ROCA, 8, 2, 1, 3)
	_paint_clusters(map, rng, MapDef.Terrain.ORO, 4, 1, 1, 2)
	_paint_start_areas(map)
	_connect_components(map)
	_validate_walkable(map)
	map.recompute_checksum()
	return map


static func start_cells(map: MapDef) -> PackedInt32Array:
	## Celdas centrales de las cuatro zonas de inicio, en orden determinista.
	var cells := PackedInt32Array()
	for offset: Vector2i in START_OFFSETS:
		var x: int = offset.x if offset.x >= 0 else map.width + offset.x
		var y: int = offset.y if offset.y >= 0 else map.height + offset.y
		cells.append(map.index(clampi(x, 0, map.width - 1), clampi(y, 0, map.height - 1)))
	return cells


static func _paint_border(map: MapDef) -> void:
	for x: int in range(map.width):
		map.set_cell(x, 0, MapDef.Terrain.AGUA, false)
		map.set_cell(x, map.height - 1, MapDef.Terrain.AGUA, false)
	for y: int in range(map.height):
		map.set_cell(0, y, MapDef.Terrain.AGUA, false)
		map.set_cell(map.width - 1, y, MapDef.Terrain.AGUA, false)


static func _paint_lakes(map: MapDef, rng: DeterministicRng) -> void:
	var lake_count := 3 + rng.next_int(4)
	for _i: int in range(lake_count):
		var center_x := 2 + rng.next_int(maxi(1, map.width - 4))
		var center_y := 2 + rng.next_int(maxi(1, map.height - 4))
		var radius := 2 + rng.next_int(5)
		_paint_blob(map, center_x, center_y, radius, MapDef.Terrain.AGUA, false, true)


static func _paint_clusters(
	map: MapDef,
	rng: DeterministicRng,
	terrain_type: int,
	cluster_count: int,
	radius_min: int,
	radius_extra_min: int,
	radius_extra_max: int
) -> void:
	var count := cluster_count / 2 + rng.next_int(maxi(1, cluster_count))
	for _i: int in range(count):
		var center_x := 2 + rng.next_int(maxi(1, map.width - 4))
		var center_y := 2 + rng.next_int(maxi(1, map.height - 4))
		var radius := radius_min + rng.next_int(radius_extra_max - radius_extra_min + 1) + radius_extra_min - 1
		_paint_blob(map, center_x, center_y, radius, terrain_type, true, false)


static func _paint_blob(
	map: MapDef,
	center_x: int,
	center_y: int,
	radius: int,
	terrain_type: int,
	skip_water: bool,
	force_water: bool
) -> void:
	var radius_squared := radius * radius
	for dy: int in range(-radius, radius + 1):
		for dx: int in range(-radius, radius + 1):
			var x := center_x + dx
			var y := center_y + dy
			if not map.in_bounds(x, y):
				continue
			# Perfil irregular: mezcla dos radios para que no salgan círculos perfectos.
			var limit := radius_squared + radius * (dx + dy) / 3
			if dx * dx + dy * dy > limit:
				continue
			if skip_water and map.terrain_at(x, y) == MapDef.Terrain.AGUA:
				continue
			if force_water:
				map.set_cell(x, y, terrain_type, terrain_type != MapDef.Terrain.AGUA and terrain_type != MapDef.Terrain.ROCA)
			else:
				var blocked := terrain_type == MapDef.Terrain.BOSQUE \
					or terrain_type == MapDef.Terrain.ROCA \
					or terrain_type == MapDef.Terrain.ORO
				map.set_cell(x, y, terrain_type, not blocked)


static func _paint_start_areas(map: MapDef) -> void:
	for cell: int in start_cells(map):
		var center_x := map.cell_x(cell)
		var center_y := map.cell_y(cell)
		for dy: int in range(-START_AREA_RADIUS, START_AREA_RADIUS + 1):
			for dx: int in range(-START_AREA_RADIUS, START_AREA_RADIUS + 1):
				if dx * dx + dy * dy > START_AREA_RADIUS * START_AREA_RADIUS:
					continue
				map.set_cell(center_x + dx, center_y + dy, MapDef.Terrain.HIERBA, true)


static func _connect_components(map: MapDef) -> void:
	for _iteration: int in range(MAX_CONNECT_ITERATIONS):
		var components := _walkable_components(map)
		if components.size() <= 1:
			return
		components.sort_custom(
			func(a: PackedInt32Array, b: PackedInt32Array) -> bool:
				if a.size() == b.size():
					return a[0] < b[0]
				return a.size() > b.size()
		)
		var main_component: PackedInt32Array = components[0]
		for component_index: int in range(1, components.size()):
			var component: PackedInt32Array = components[component_index]
			_carve_corridor(map, component, main_component)
			main_component.append_array(component)


static func _carve_corridor(
	map: MapDef,
	from_component: PackedInt32Array,
	to_component: PackedInt32Array
) -> void:
	var start_cell := from_component[0]
	var best_cell := to_component[0]
	var best_distance := 0x7FFFFFFFFFFFFFFF
	var start_x := map.cell_x(start_cell)
	var start_y := map.cell_y(start_cell)
	for candidate: int in to_component:
		var dx := map.cell_x(candidate) - start_x
		var dy := map.cell_y(candidate) - start_y
		var distance := dx * dx + dy * dy
		if distance < best_distance:
			best_distance = distance
			best_cell = candidate
	var goal_x := map.cell_x(best_cell)
	var goal_y := map.cell_y(best_cell)
	## El corredor se abre con tres celdas de ancho. Medido: con una sola celda,
	## las entidades que se colocan al montar la partida (árboles, minas,
	## edificios) lo sellaban y los dos bandos quedaban incomunicados en 2 de 8
	## semillas, con lo que la partida no podía resolverse nunca.
	var x := start_x
	while x != goal_x:
		_carve_column(map, x, start_y)
		x += signi(goal_x - x)
	_carve_column(map, goal_x, start_y)
	var y := start_y
	while y != goal_y:
		_carve_row(map, goal_x, y)
		y += signi(goal_y - y)
	_carve_row(map, goal_x, goal_y)


static func _carve_column(map: MapDef, x: int, center_y: int) -> void:
	for offset: int in range(-1, 2):
		var y := center_y + offset
		if map.in_bounds(x, y):
			map.set_cell(x, y, MapDef.Terrain.HIERBA, true)


static func _carve_row(map: MapDef, center_x: int, y: int) -> void:
	for offset: int in range(-1, 2):
		var x := center_x + offset
		if map.in_bounds(x, y):
			map.set_cell(x, y, MapDef.Terrain.HIERBA, true)


static func _walkable_components(map: MapDef) -> Array:
	var visited := PackedByteArray()
	visited.resize(map.cell_count())
	visited.fill(0)
	var components: Array = []
	for cell: int in range(map.cell_count()):
		if visited[cell] == 1 or not map.is_walkable_index(cell):
			continue
		var component := PackedInt32Array()
		var stack := PackedInt32Array([cell])
		visited[cell] = 1
		while not stack.is_empty():
			var current := stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			component.append(current)
			var current_x := map.cell_x(current)
			var current_y := map.cell_y(current)
			for direction: int in range(4):
				var nx := current_x + (1 if direction == 0 else (-1 if direction == 1 else 0))
				var ny := current_y + (1 if direction == 2 else (-1 if direction == 3 else 0))
				if not map.in_bounds(nx, ny):
					continue
				var neighbor := map.index(nx, ny)
				if visited[neighbor] == 1 or not map.is_walkable_index(neighbor):
					continue
				visited[neighbor] = 1
				stack.append(neighbor)
		component.sort()
		components.append(component)
	return components


static func _validate_walkable(map: MapDef) -> void:
	## Garantía final: si el mapa quedó demasiado cerrado, se abre el centro.
	if map.walkable_ratio() >= MIN_WALKABLE_PERCENT:
		return
	var center_x := map.width / 2
	var center_y := map.height / 2
	for dy: int in range(-6, 7):
		for dx: int in range(-6, 7):
			map.set_cell(center_x + dx, center_y + dy, MapDef.Terrain.HIERBA, true)
