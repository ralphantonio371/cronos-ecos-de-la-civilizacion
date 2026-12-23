class_name MapEditorDocument
extends RefCounted

## Documento editable del editor de mapas. Guarda solo terreno y puntos de
## inicio, en un archivo JSON versionado dentro de `user://`. No contiene nodos
## ni presentación y convierte a `MapDef` para reutilizar la simulación y la
## vista existentes. Los datos inválidos dejan un diagnóstico y nunca cierran
## la aplicación.

const VERSION: int = 1
const DEFAULT_FILE_PATH: String = "user://map_editor.json"
const MIN_SIZE: int = 32
const MAX_SIZE: int = 256
const MIN_START_POINTS: int = 2
const MAX_START_POINTS: int = 8

var width: int = 0
var height: int = 0
var terrain: PackedByteArray = PackedByteArray()
var start_cells: PackedInt32Array = PackedInt32Array()
var last_error: String = ""
var path: String = DEFAULT_FILE_PATH


func _init(p_width: int = 0, p_height: int = 0) -> void:
	if p_width > 0 and p_height > 0:
		resize(p_width, p_height)


static func from_generated(p_width: int = 64, p_height: int = 64, seed_value: int = 1) -> MapEditorDocument:
	var document := MapEditorDocument.new()
	if p_width < MIN_SIZE or p_height < MIN_SIZE or p_width > MAX_SIZE or p_height > MAX_SIZE:
		document.last_error = "el tamaño debe estar entre %d y %d celdas" % [MIN_SIZE, MAX_SIZE]
		return document
	var map := MapGenerator.generate(p_width, p_height, seed_value)
	document._adopt_map(map, MapGenerator.start_cells(map))
	return document


func resize(p_width: int, p_height: int) -> bool:
	last_error = ""
	if p_width < MIN_SIZE or p_height < MIN_SIZE or p_width > MAX_SIZE or p_height > MAX_SIZE:
		last_error = "el tamaño debe estar entre %d y %d celdas" % [MIN_SIZE, MAX_SIZE]
		return false
	width = p_width
	height = p_height
	terrain.resize(width * height)
	terrain.fill(MapDef.Terrain.HIERBA)
	start_cells.clear()
	return true


func paint_cell(x: int, y: int, terrain_type: int) -> bool:
	if x < 0 or y < 0 or x >= width or y >= height:
		return false
	if terrain_type < 0 or terrain_type >= MapDef.TERRAIN_COUNT:
		return false
	terrain[y * width + x] = terrain_type
	return true


func fill(terrain_type: int) -> bool:
	if terrain_type < 0 or terrain_type >= MapDef.TERRAIN_COUNT:
		return false
	terrain.fill(terrain_type)
	return true


func add_start_cell(cell: int) -> bool:
	if not index_in_bounds(cell) or start_cells.has(cell) or start_cells.size() >= MAX_START_POINTS:
		return false
	start_cells.append(cell)
	return true


func remove_start_cell(cell: int) -> bool:
	var index := start_cells.find(cell)
	if index < 0:
		return false
	start_cells.remove_at(index)
	return true


func clear_start_cells() -> void:
	start_cells.clear()


func cell_x(cell: int) -> int:
	return cell % width if width > 0 else 0


func cell_y(cell: int) -> int:
	return cell / width if width > 0 else 0


func index_in_bounds(cell: int) -> bool:
	return width > 0 and height > 0 and cell >= 0 and cell < width * height


func terrain_at_cell(cell: int) -> int:
	if not index_in_bounds(cell) or cell >= terrain.size():
		return MapDef.Terrain.AGUA
	return terrain[cell]


static func terrain_is_walkable(terrain_type: int) -> bool:
	return terrain_type == MapDef.Terrain.ARENA or terrain_type == MapDef.Terrain.HIERBA


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if width < MIN_SIZE or height < MIN_SIZE or width > MAX_SIZE or height > MAX_SIZE:
		problems.append("el tamaño debe estar entre %d y %d celdas" % [MIN_SIZE, MAX_SIZE])
		return problems
	if terrain.size() != width * height:
		problems.append("el terreno no coincide con el tamaño %dx%d" % [width, height])
		return problems
	var invalid_terrain := false
	for value: int in terrain:
		if value < 0 or value >= MapDef.TERRAIN_COUNT:
			invalid_terrain = true
			break
	if invalid_terrain:
		problems.append("el terreno contiene tipos de celda desconocidos")
	if start_cells.size() < MIN_START_POINTS:
		problems.append("se necesitan al menos %d puntos de inicio" % MIN_START_POINTS)
	if start_cells.size() > MAX_START_POINTS:
		problems.append("se admiten como máximo %d puntos de inicio" % MAX_START_POINTS)
	var seen: Dictionary = {}
	for cell: int in start_cells:
		if not index_in_bounds(cell):
			problems.append("el punto de inicio %d está fuera del mapa" % cell)
			continue
		if seen.has(cell):
			problems.append("el punto de inicio %d está repetido" % cell)
			continue
		seen[cell] = true
		if not terrain_is_walkable(terrain_at_cell(cell)):
			problems.append("el punto de inicio %d no es transitable" % cell)
	return problems


func to_map_def() -> MapDef:
	last_error = ""
	var problems := validate()
	if not problems.is_empty():
		last_error = "\n".join(problems)
		return null
	var map := MapDef.new(width, height)
	for y: int in range(height):
		for x: int in range(width):
			var terrain_type := terrain[y * width + x]
			map.set_cell(x, y, terrain_type, terrain_is_walkable(terrain_type))
	map.recompute_checksum()
	return map


func to_dict() -> Dictionary:
	var cells: Array = []
	cells.resize(terrain.size())
	for index: int in range(terrain.size()):
		cells[index] = int(terrain[index])
	var starts: Array = []
	for cell: int in start_cells:
		starts.append(cell)
	return {
		"version": VERSION,
		"width": width,
		"height": height,
		"terrain": cells,
		"start_cells": starts,
	}


func save_to(file_path: String = "") -> bool:
	var target := path if file_path.is_empty() else file_path
	last_error = ""
	var problems := validate()
	if not problems.is_empty():
		last_error = "no se puede guardar el mapa:\n%s" % "\n".join(problems)
		push_warning("Editor de mapas: %s" % last_error)
		return false
	var file := FileAccess.open(target, FileAccess.WRITE)
	if file == null:
		last_error = "no se pudo abrir %s para escribir" % target
		push_warning("Editor de mapas: %s" % last_error)
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	path = target
	return true


static func load_from(file_path: String = DEFAULT_FILE_PATH) -> MapEditorDocument:
	var document := MapEditorDocument.new()
	document.path = file_path
	if not FileAccess.file_exists(file_path):
		return document
	var text := FileAccess.get_file_as_string(file_path)
	if text.is_empty():
		document.last_error = "el archivo del mapa está vacío"
		push_warning("Editor de mapas: %s" % document.last_error)
		return document
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		document.last_error = "el contenido no es un objeto JSON válido"
		push_warning("Editor de mapas: %s" % document.last_error)
		return document
	document._load_dict(parsed as Dictionary)
	return document


func _load_dict(data: Dictionary) -> void:
	var version := _integer_value(data.get("version", -1))
	if version != VERSION:
		last_error = "versión no soportada: %d" % version
		push_warning("Editor de mapas: %s" % last_error)
		return
	var loaded_width := _integer_value(data.get("width", -1))
	var loaded_height := _integer_value(data.get("height", -1))
	if loaded_width < MIN_SIZE or loaded_height < MIN_SIZE or loaded_width > MAX_SIZE or loaded_height > MAX_SIZE:
		last_error = "el tamaño guardado no es válido"
		push_warning("Editor de mapas: %s" % last_error)
		return
	var raw_terrain: Variant = data.get("terrain")
	if typeof(raw_terrain) != TYPE_ARRAY:
		last_error = "el campo 'terrain' no es una lista"
		push_warning("Editor de mapas: %s" % last_error)
		return
	var raw_cells: Array = raw_terrain as Array
	if raw_cells.size() != loaded_width * loaded_height:
		last_error = "el terreno guardado no coincide con el tamaño"
		push_warning("Editor de mapas: %s" % last_error)
		return
	var loaded_terrain := PackedByteArray()
	loaded_terrain.resize(raw_cells.size())
	for index: int in range(raw_cells.size()):
		var cell_value := _integer_value(raw_cells[index])
		if cell_value < 0 or cell_value >= MapDef.TERRAIN_COUNT:
			last_error = "el terreno guardado contiene tipos de celda desconocidos"
			push_warning("Editor de mapas: %s" % last_error)
			return
		loaded_terrain[index] = cell_value
	var raw_starts: Variant = data.get("start_cells")
	if typeof(raw_starts) != TYPE_ARRAY:
		last_error = "el campo 'start_cells' no es una lista"
		push_warning("Editor de mapas: %s" % last_error)
		return
	var loaded_starts := PackedInt32Array()
	for raw_start: Variant in raw_starts as Array:
		var cell := _integer_value(raw_start)
		if cell < 0 or cell >= loaded_width * loaded_height:
			last_error = "un punto de inicio guardado está fuera del mapa"
			push_warning("Editor de mapas: %s" % last_error)
			return
		loaded_starts.append(cell)
	width = loaded_width
	height = loaded_height
	terrain = loaded_terrain
	start_cells = loaded_starts
	last_error = ""
	var problems := validate()
	if not problems.is_empty():
		last_error = "\n".join(problems)
		push_warning("Editor de mapas: %s" % last_error)


func _adopt_map(map: MapDef, starts: PackedInt32Array) -> void:
	width = map.width
	height = map.height
	terrain = map.terrain.duplicate()
	start_cells = starts.duplicate()
	last_error = ""


static func _integer_value(value: Variant) -> int:
	if typeof(value) == TYPE_INT:
		return int(value)
	if typeof(value) == TYPE_FLOAT:
		var number := float(value)
		if is_finite(number) and is_equal_approx(number, floor(number)):
			return int(number)
	return -1
