class_name MatchBuilder
extends RefCounted

## Construye el mundo inicial de una partida a partir de su configuración. Es
## determinista: dos clientes con el mismo `MatchConfig` obtienen el mismo mapa,
## las mismas entidades y el mismo hash, que es la base del multijugador. No usa
## nada de presentación ni aleatoriedad global.

const VILLAGERS_PER_PLAYER: int = 6
const STARTING_FOOD: int = 300
const STARTING_WOOD: int = 300
const STARTING_STONE: int = 100
const STARTING_GOLD: int = 50
## Reparto de recursos alrededor de cada base. La comida va primero para que
## quede junto al centro urbano: sin una fuente de comida la economía se agota y
## la partida se queda sin salida, ni para la IA ni para un jugador humano.
const MIN_OPEN_COMPONENT: int = 40
## Zona mínima en la que debe caer el centro urbano inicial. Un centro dentro de un
## bolsillo pequeño no tiene entrega: sus aldeanos nunca llevan nada al centro.
const MIN_START_REGION: int = 200
## Oro y piedra neutrales: dos de cada por base (colocados por turnos entre
## bases, así todas reciben lo mismo) y dos de cada en el centro del mapa.
const NEUTRAL_PER_BASE := [
	{&"kind": &"gold", &"amount": 600},
	{&"kind": &"stone", &"amount": 800},
	{&"kind": &"gold", &"amount": 600},
	{&"kind": &"stone", &"amount": 800},
]
const NEUTRAL_CENTER := [
	{&"kind": &"gold", &"amount": 600},
	{&"kind": &"gold", &"amount": 600},
	{&"kind": &"stone", &"amount": 800},
	{&"kind": &"stone", &"amount": 800},
]
const RESOURCE_PLAN := [
	{&"kind": &"food", &"amount": 2000},
	{&"kind": &"food", &"amount": 2000},
	{&"kind": &"wood", &"amount": 1200},
	{&"kind": &"wood", &"amount": 1200},
	{&"kind": &"wood", &"amount": 1200},
	{&"kind": &"stone", &"amount": 800},
	{&"kind": &"gold", &"amount": 600},
	# Madera extra al final del plan: los nodos anteriores conservan su celda.
	# Medido en el banco: con solo tres árboles por base la IA se quedaba sin
	# madera para la era 2 en la semilla 715838 y ninguna partida avanzaba.
	{&"kind": &"wood", &"amount": 1200},
	{&"kind": &"wood", &"amount": 1200},
	# Carbón y petróleo (docs/02): la central de carbón y la refinería los convierten.
	{&"kind": &"coal", &"amount": 1200},
	{&"kind": &"oil", &"amount": 1200},
]
## Posiciones relativas alrededor del centro del mapa. Se usan enteros y una
## tabla fija para que el reparto sea idéntico en cualquier plataforma.
const START_OFFSETS := [
	Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1),
	Vector2i(0, -2), Vector2i(0, 2), Vector2i(-2, 0), Vector2i(2, 0),
]


static func build(config: MatchConfig) -> Dictionary:
	return build_on(config, null)


## Igual que build, pero con un mapa ya hecho (el banco lo usa para mapas con
## islas). Sin mapa, genera el del juego.
static func build_on(config: MatchConfig, custom_map: MapDef) -> Dictionary:
	if config == null or not config.validate().is_empty():
		return {}
	var state := GameState.new()
	state.reset(config.seed_value)
	var map := custom_map
	if map == null:
		map = MapGenerator.generate(config.map_width, config.map_height, config.seed_value)
	state.set_map(map)
	var ids := config.player_ids()
	var total := ids.size()
	var origins := PackedInt32Array()
	for index: int in range(total):
		var player_id: int = ids[index]
		var player := state.add_player(player_id, "Jugador %d" % player_id)
		player.civilization = config.civilization_of(player_id)
		for key: StringName in PlayerState.RESOURCE_KEYS:
			player.set_resource(key, 0)
		player.set_resource(&"food", STARTING_FOOD)
		player.set_resource(&"wood", STARTING_WOOD)
		player.set_resource(&"stone", STARTING_STONE)
		player.set_resource(&"gold", STARTING_GOLD)
		var start_cell := _start_cell(map, index, total)
		origins.append(start_cell)
		_spawn_company(state, map, player_id, start_cell)
	# Componentes medidos con las bases ya levantadas: sus huellas son las que
	# dejan o cortan el paso de los aldeanos.
	ResourceLayout.spawn_layout(
		state, map, ResourceLayout.component_labels(map), origins, RESOURCE_PLAN, NEUTRAL_PER_BASE, NEUTRAL_CENTER
	)
	return {&"state": state, &"map": map}


static func _start_cell(map: MapDef, index: int, total: int) -> int:
	## Punto de partida en anillo alrededor del centro, desplazado para que ocho
	## jugadores no compartan esquina, y corregido al punto transitable más
	## cercano con una búsqueda en espiral determinista.
	var center_x := map.width / 2
	var center_y := map.height / 2
	var radius := maxi(4, mini(map.width, map.height) / 4)
	var slot: Vector2i = START_OFFSETS[index % START_OFFSETS.size()]
	var scale := radius / 2 if total > 4 else radius
	var ideal_x := clampi(center_x + slot.x * scale, 2, map.width - 3)
	var ideal_y := clampi(center_y + slot.y * scale, 2, map.height - 3)
	for ring: int in range(0, maxi(map.width, map.height)):
		for offset_y: int in range(-ring, ring + 1):
			for offset_x: int in range(-ring, ring + 1):
				if maxi(absi(offset_x), absi(offset_y)) != ring:
					continue
				var x := ideal_x + offset_x
				var y := ideal_y + offset_y
				if map.is_walkable_xy(x, y) and _flood_count(map, map.index(x, y)) >= MIN_START_REGION \
						and not _footprint_cuts_region(map, map.index(x, y), _start_footprint()):
					return map.index(x, y)
	return map.index(center_x, center_y)


static func _start_footprint() -> int:
	var def := GameData.building(&"centro_urbano")
	return 4 if def == null else def.footprint


## Verdadero si el edificio inicial, al ocupar su huella, deja fuera de su propia
## región a parte de lo que alcanza con la huella abierta. Medido con la semilla
## 807919: el centro quedaba en el único paso de una sala sin recursos, y esa
## base nunca consiguió comida (la partida quedaba en tablas).
static func _footprint_cuts_region(map: MapDef, center_cell: int, footprint: int) -> bool:
	var half := footprint / 2
	var footprint_cells := PackedInt32Array()
	for offset_y: int in range(-half, footprint - half):
		for offset_x: int in range(-half, footprint - half):
			var x := map.cell_x(center_cell) + offset_x
			var y := map.cell_y(center_cell) + offset_y
			if not map.in_bounds(x, y) or not map.is_walkable_xy(x, y):
				return true
			footprint_cells.append(map.index(x, y))
	var open_count := _flood_count(map, center_cell)
	var ring_cell := -1
	for cell: int in footprint_cells:
		for direction: int in range(4):
			var nx := map.cell_x(cell) + (1 if direction == 0 else (-1 if direction == 1 else 0))
			var ny := map.cell_y(cell) + (1 if direction == 2 else (-1 if direction == 3 else 0))
			if not map.in_bounds(nx, ny):
				continue
			var neighbor := map.index(nx, ny)
			if not footprint_cells.has(neighbor) and map.is_walkable_index(neighbor):
				ring_cell = neighbor
				break
		if ring_cell >= 0:
			break
	if ring_cell < 0:
		return true
	var saved := PackedByteArray()
	for cell: int in footprint_cells:
		saved.append(map.walkable[cell])
		map.walkable[cell] = 0
	var blocked_count := _flood_count(map, ring_cell)
	for index: int in range(footprint_cells.size()):
		map.walkable[footprint_cells[index]] = saved[index]
	return blocked_count < open_count - footprint_cells.size()


## Número de celdas transitables alcanzables desde `start` (4 direcciones).
static func _flood_count(map: MapDef, start: int) -> int:
	var seen := PackedByteArray()
	seen.resize(map.cell_count())
	seen.fill(0)
	var stack := PackedInt32Array([start])
	seen[start] = 1
	var count := 0
	while not stack.is_empty():
		var current := stack[stack.size() - 1]
		stack.remove_at(stack.size() - 1)
		count += 1
		for direction: int in range(4):
			var nx := map.cell_x(current) + (1 if direction == 0 else (-1 if direction == 1 else 0))
			var ny := map.cell_y(current) + (1 if direction == 2 else (-1 if direction == 3 else 0))
			if not map.in_bounds(nx, ny):
				continue
			var neighbor := map.index(nx, ny)
			if seen[neighbor] == 1 or not map.is_walkable_index(neighbor):
				continue
			seen[neighbor] = 1
			stack.append(neighbor)
	return count


static func _spawn_company(state: GameState, map: MapDef, player_id: int, origin_cell: int) -> void:
	var center := map.world_center_raw(origin_cell)
	Spawner.spawn_building(
		state, player_id, &"centro_urbano", FixedVec2.from_raw(center.x, center.y)
	)
	## La huella del centro de la ciudad deja huecos pequeños a su alrededor.
	## Medido: un aldeano colocado en uno de esos huecos quedaba encerrado y su
	## buscador de rutas devolvía siempre camino vacío. Solo se colocan aldeanos
	## en zonas transitables amplias.
	var open_cells := _open_cells(map)
	var cells := _nearby_walkable_cells(map, origin_cell, VILLAGERS_PER_PLAYER + 1, open_cells)
	for index: int in range(1, cells.size()):
		var spawn_center := map.world_center_raw(cells[index])
		Spawner.spawn_unit(
			state, player_id, &"aldeano", FixedVec2.from_raw(spawn_center.x, spawn_center.y)
		)


static func _open_cells(map: MapDef) -> PackedByteArray:
	## Marca las celdas que pertenecen a un componente transitable de al menos
	## MIN_OPEN_COMPONENT celdas. Los huecos que deja un edificio al bloquear su
	## huella quedan fuera.
	var mask := PackedByteArray()
	mask.resize(map.cell_count())
	mask.fill(0)
	var visited := PackedByteArray()
	visited.resize(map.cell_count())
	visited.fill(0)
	for y: int in range(map.height):
		for x: int in range(map.width):
			var start := map.index(x, y)
			if visited[start] == 1 or not map.is_walkable_xy(x, y):
				continue
			var component := PackedInt32Array([start])
			visited[start] = 1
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
					if visited[neighbor] == 1:
						continue
					visited[neighbor] = 1
					component.append(neighbor)
			if component.size() >= MIN_OPEN_COMPONENT:
				for cell: int in component:
					mask[cell] = 1
	return mask


static func _nearby_walkable_cells(
	map: MapDef, center_cell: int, count: int, open_cells: PackedByteArray
) -> Array:
	var cells: Array = []
	if map.is_walkable_index(center_cell) \
			and (open_cells.size() == 0 or open_cells[center_cell] == 1):
		cells.append(center_cell)
	var center_x := map.cell_x(center_cell)
	var center_y := map.cell_y(center_cell)
	var radius := 1
	while cells.size() < count and radius <= 14:
		for offset_y: int in range(-radius, radius + 1):
			for offset_x: int in range(-radius, radius + 1):
				if maxi(absi(offset_x), absi(offset_y)) != radius:
					continue
				var x := center_x + offset_x
				var y := center_y + offset_y
				if not map.is_walkable_xy(x, y):
					continue
				if open_cells.size() > 0 and open_cells[map.index(x, y)] != 1:
					continue
				cells.append(map.index(x, y))
				if cells.size() >= count:
					return cells
		radius += 1
	return cells
