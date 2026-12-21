extends RefCounted

## Pruebas del mapa procedural: determinismo, conectividad y validación.


static func run(t: TestContext) -> void:
	t.begin("Mapa: misma semilla, mismo mapa")
	var first := MapGenerator.generate(96, 96, 777)
	var second := MapGenerator.generate(96, 96, 777)
	t.eq(first.checksum, second.checksum, "el checksum coincide")
	t.eq(first.terrain, second.terrain, "el terreno coincide byte a byte")
	t.eq(first.walkable, second.walkable, "la transitabilidad coincide")

	t.begin("Mapa: semillas distintas divergen")
	var third := MapGenerator.generate(96, 96, 778)
	t.ne(first.checksum, third.checksum, "otra semilla produce otro mapa")

	t.begin("Mapa: proporción transitable")
	t.ok(first.walkable_ratio() >= MapGenerator.MIN_WALKABLE_PERCENT,
		"al menos el %d%% del mapa es transitable (obtenido %d%%)" % [MapGenerator.MIN_WALKABLE_PERCENT, first.walkable_ratio()])

	t.begin("Mapa: las cuatro zonas de inicio están conectadas")
	var starts := MapGenerator.start_cells(first)
	t.eq(starts.size(), 4, "hay cuatro zonas de inicio")
	var pathfinder := Pathfinder.new(first)
	for start_cell: int in starts:
		t.ok(first.is_walkable_index(start_cell), "la celda de inicio %d es transitable" % start_cell)
	for index: int in range(1, starts.size()):
		var path := pathfinder.find_path(starts[0], starts[index])
		t.ok(not path.is_empty(), "hay ruta entre la zona 0 y la zona %d" % index)

	t.begin("Mapa: el checksum detecta cambios")
	var copy := MapGenerator.generate(96, 96, 777)
	var before := copy.checksum
	copy.set_cell(10, 10, MapDef.Terrain.ROCA, false)
	copy.recompute_checksum()
	t.ne(copy.checksum, before, "modificar una celda cambia el checksum")
