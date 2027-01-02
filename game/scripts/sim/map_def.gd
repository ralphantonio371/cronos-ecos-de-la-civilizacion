class_name MapDef
extends RefCounted

## Mapa de simulación: rejilla de celdas con terreno y transitabilidad.
## No contiene mallas ni nodos: la presentación lo lee, nunca al revés.
##
## Convención: una celda mide una unidad de mundo, es decir 1000 unidades
## crudas de punto fijo.

enum Terrain {
	AGUA = 0,
	ARENA = 1,
	HIERBA = 2,
	BOSQUE = 3,
	ROCA = 4,
	ORO = 5,
}

const TERRAIN_COUNT: int = 6
const CELL_SIZE_RAW: int = 1000

var width: int = 0
var height: int = 0
var terrain: PackedByteArray = PackedByteArray()
var walkable: PackedByteArray = PackedByteArray()
var checksum: int = 0
## Máscaras de celdas por dominio, calculadas bajo demanda y reiniciadas al
## cambiar el terreno. Agua: solo las celdas de agua. Aéreo: todas.
var _water_mask: PackedByteArray = PackedByteArray()
var _open_mask: PackedByteArray = PackedByteArray()


func _init(p_width: int = 0, p_height: int = 0) -> void:
	if p_width > 0 and p_height > 0:
		resize(p_width, p_height)


func resize(p_width: int, p_height: int) -> void:
	width = p_width
	height = p_height
	var cell_count := width * height
	terrain.resize(cell_count)
	terrain.fill(Terrain.HIERBA)
	walkable.resize(cell_count)
	walkable.fill(1)
	checksum = 0
	_water_mask = PackedByteArray()
	_open_mask = PackedByteArray()


func cell_count() -> int:
	return width * height


func index(x: int, y: int) -> int:
	return y * width + x


func cell_x(index_value: int) -> int:
	return index_value % width


func cell_y(index_value: int) -> int:
	return index_value / width


func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < width and y < height


func index_in_bounds(index_value: int) -> bool:
	return index_value >= 0 and index_value < cell_count()


func is_walkable_xy(x: int, y: int) -> bool:
	if not in_bounds(x, y):
		return false
	return walkable[index(x, y)] == 1


func is_walkable_index(index_value: int) -> bool:
	if not index_in_bounds(index_value):
		return false
	return walkable[index_value] == 1


func terrain_at(x: int, y: int) -> int:
	if not in_bounds(x, y):
		return Terrain.AGUA
	return terrain[index(x, y)]


func set_cell(x: int, y: int, terrain_type: int, is_walkable: bool) -> void:
	if not in_bounds(x, y):
		return
	var cell := index(x, y)
	terrain[cell] = terrain_type
	walkable[cell] = 1 if is_walkable else 0
	_water_mask = PackedByteArray()


## Celdas transitables para un dominio: tierra usa `walkable` (con los edificios
## ya ocupados); naval solo el agua; aéreo todo el mapa, porque vuela por encima
## del terreno y de los edificios.
func passable_mask(domain: StringName) -> PackedByteArray:
	if domain == &"naval":
		if _water_mask.size() != terrain.size():
			_water_mask = PackedByteArray()
			_water_mask.resize(terrain.size())
			for cell: int in terrain.size():
				_water_mask[cell] = 1 if terrain[cell] == Terrain.AGUA else 0
		return _water_mask
	if domain == &"aereo":
		if _open_mask.size() != cell_count():
			_open_mask = PackedByteArray()
			_open_mask.resize(cell_count())
			_open_mask.fill(1)
		return _open_mask
	return walkable


func is_water_xy(x: int, y: int) -> bool:
	if not in_bounds(x, y):
		return false
	return terrain[index(x, y)] == Terrain.AGUA


func count_walkable() -> int:
	var total := 0
	for value: int in walkable:
		if value == 1:
			total += 1
	return total


func walkable_ratio() -> int:
	## En porcentaje entero, para evitar flotantes en la validación.
	if cell_count() == 0:
		return 0
	return count_walkable() * 100 / cell_count()


func occupy_square(center_x: int, center_y: int, footprint: int) -> void:
	## Los edificios bloquean sus celdas: así el pathfinding los rodea en vez de
	## mandar unidades a atravesarlos. Solo se ocupan celdas ya transitables.
	var half := footprint / 2
	for offset_y: int in range(-half, footprint - half):
		for offset_x: int in range(-half, footprint - half):
			var x := center_x + offset_x
			var y := center_y + offset_y
			if in_bounds(x, y):
				walkable[index(x, y)] = 0


func release_square(center_x: int, center_y: int, footprint: int) -> void:
	var half := footprint / 2
	for offset_y: int in range(-half, footprint - half):
		for offset_x: int in range(-half, footprint - half):
			var x := center_x + offset_x
			var y := center_y + offset_y
			if in_bounds(x, y):
				walkable[index(x, y)] = 1


func world_center_raw(index_value: int) -> Vector2i:
	## Centro de la celda en unidades crudas del mundo.
	var x := cell_x(index_value) * CELL_SIZE_RAW + CELL_SIZE_RAW / 2
	var y := cell_y(index_value) * CELL_SIZE_RAW + CELL_SIZE_RAW / 2
	return Vector2i(x, y)


func cell_at_raw(raw_x: int, raw_y: int) -> int:
	var x := raw_x / CELL_SIZE_RAW
	var y := raw_y / CELL_SIZE_RAW
	if not in_bounds(x, y):
		return -1
	return index(x, y)


func recompute_checksum() -> void:
	var combined := terrain.duplicate()
	combined.append_array(walkable)
	checksum = Crc32.of(combined)
