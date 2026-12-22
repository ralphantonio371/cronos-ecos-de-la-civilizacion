extends RefCounted

## Pruebas del A*: validez de la ruta, esquinas, determinismo y rendimiento.


static func _path_is_valid(map: MapDef, path: PackedInt32Array, start_cell: int, goal_cell: int) -> bool:
	if path.size() < 2:
		return false
	if path[0] != start_cell or path[path.size() - 1] != goal_cell:
		return false
	for index: int in range(path.size()):
		if not map.is_walkable_index(path[index]):
			return false
		if index == 0:
			continue
		var previous := path[index - 1]
		var current := path[index]
		var dx := absi(map.cell_x(current) - map.cell_x(previous))
		var dy := absi(map.cell_y(current) - map.cell_y(previous))
		if dx > 1 or dy > 1 or (dx == 0 and dy == 0):
			return false
		if dx == 1 and dy == 1:
			# Sin cortar esquinas en diagonal.
			if not map.is_walkable_xy(map.cell_x(current), map.cell_y(previous)):
				return false
			if not map.is_walkable_xy(map.cell_x(previous), map.cell_y(current)):
				return false
	return true


static func run(t: TestContext) -> void:
	var map := MapGenerator.generate(96, 96, 1234)
	var pathfinder := Pathfinder.new(map)
	var starts := MapGenerator.start_cells(map)

	t.begin("A*: ruta válida entre zonas de inicio")
	var path := pathfinder.find_path(starts[0], starts[3])
	t.ok(not path.is_empty(), "la ruta existe")
	t.ok(_path_is_valid(map, path, starts[0], starts[3]), "la ruta es contigua y transitable")

	t.begin("A*: determinismo")
	var repeated := pathfinder.find_path(starts[0], starts[3])
	t.eq(path, repeated, "dos búsquedas idénticas dan la misma ruta")

	t.begin("A*: destinos no transitables")
	var water_cell := -1
	for cell: int in range(map.cell_count()):
		if not map.is_walkable_index(cell):
			water_cell = cell
			break
	t.ok(water_cell >= 0, "el mapa tiene celdas bloqueadas")
	t.eq(pathfinder.find_path(starts[0], water_cell).size(), 0, "no hay ruta hacia una celda bloqueada")
	t.eq(pathfinder.find_path(starts[0], -5).size(), 0, "una celda fuera del mapa devuelve ruta vacía")
	t.eq(pathfinder.find_path(starts[0], starts[0]).size(), 1, "origen y destino iguales devuelven una celda")

	t.begin("A*: coste del camino es razonable")
	t.ok(path.size() <= 96 * 2, "la ruta no da rodeos absurdos (%d celdas)" % path.size())

	t.begin("A*: rendimiento")
	var rng := DeterministicRng.new(99, 3)
	# Calentamiento: la primera búsqueda paga la creación de las estructuras
	# internas y no representa el coste de una consulta normal.
	for _warmup: int in range(3):
		pathfinder.find_path(starts[0], starts[starts.size() - 1])
	var durations: Array = []
	var queries := 60
	var found := 0
	for _i: int in range(queries):
		var from_cell := starts[rng.next_int(starts.size())]
		var goal := starts[rng.next_int(starts.size())]
		var started := Time.get_ticks_usec()
		var measured := pathfinder.find_path(from_cell, goal)
		durations.append(Time.get_ticks_usec() - started)
		if not measured.is_empty():
			found += 1
	t.eq(found, queries, "todas las búsquedas encontraron ruta")
	# Se compara la mediana y no la media: en contenedores compartidos una sola
	# consulta lenta por una pausa del sistema no debe convertir una prueba de
	# rendimiento en un fallo intermitente.
	durations.sort()
	var median: int = int(durations[queries / 2])
	t.ok(median < 4000, "mediana por búsqueda por debajo de 4 ms (%d µs)" % median)
