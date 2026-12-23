extends RefCounted

## Pruebas del documento del editor de mapas: generación determinista,
## edición, validación, guardado versionado y diagnóstico de datos inválidos.
## No abren ventanas ni dependen del reloj real.

const TEST_MAP := "user://test_map_editor.json"


static func run(t: TestContext) -> void:
	_test_generated(t)
	_test_editing(t)
	_test_starts(t)
	_test_roundtrip(t)
	_test_invalid_data(t)


static func _test_generated(t: TestContext) -> void:
	t.begin("Editor de mapas: documento generado y determinista")
	var document := MapEditorDocument.from_generated(48, 48, 4242)
	t.eq(document.last_error, "", "el mapa generado no deja errores")
	t.eq(document.width, 48, "el documento conserva el ancho")
	t.eq(document.height, 48, "el documento conserva el alto")
	t.eq(document.terrain.size(), 48 * 48, "el terreno tiene una celda por posición")
	t.eq(document.start_cells.size(), 4, "el mapa generado aporta cuatro puntos de inicio")
	t.eq(document.validate().size(), 0, "el documento generado valida sin errores")
	var map_a := document.to_map_def()
	var map_b := document.to_map_def()
	t.ok(map_a != null, "el documento se convierte a MapDef")
	t.ok(map_b != null, "la conversión se puede repetir")
	if map_a != null and map_b != null:
		t.eq(map_a.checksum, map_b.checksum, "la misma edición produce el mismo MapDef")
	var invalid := MapEditorDocument.from_generated(8, 8, 1)
	t.ok(not invalid.last_error.is_empty(), "un tamaño inválido deja diagnóstico sin cerrar")


static func _test_editing(t: TestContext) -> void:
	t.begin("Editor de mapas: pintar terreno y validar transitabilidad")
	var document := MapEditorDocument.from_generated(40, 40, 77)
	var start := document.start_cells[0]
	var start_x := document.cell_x(start)
	var start_y := document.cell_y(start)
	t.eq(document.terrain_at_cell(start), MapDef.Terrain.HIERBA, "el inicio empieza en hierba")
	t.ok(document.paint_cell(start_x, start_y, MapDef.Terrain.BOSQUE), "se pinta una celda")
	t.eq(document.terrain_at_cell(start), MapDef.Terrain.BOSQUE, "la celda conserva el cambio")
	t.ok(document.validate().size() >= 1, "un inicio bloqueado se diagnostica")
	t.ok(document.to_map_def() == null, "un mapa inválido no se convierte")
	t.ok(not document.last_error.is_empty(), "la conversión fallida deja diagnóstico")
	t.ok(not document.paint_cell(-1, 0, MapDef.Terrain.HIERBA), "no se pinta fuera del mapa")
	t.ok(not document.paint_cell(0, 0, 99), "no se acepta un terreno desconocido")
	t.ok(document.paint_cell(start_x, start_y, MapDef.Terrain.HIERBA), "se corrige la celda")
	t.eq(document.validate().size(), 0, "el mapa vuelve a validar")
	t.ok(document.fill(MapDef.Terrain.ARENA), "se puede rellenar el mapa")
	t.eq(document.terrain_at_cell(start), MapDef.Terrain.ARENA, "el relleno alcanza todo el terreno")


static func _test_starts(t: TestContext) -> void:
	t.begin("Editor de mapas: puntos de inicio acotados")
	var document := MapEditorDocument.from_generated(40, 40, 88)
	var first := document.start_cells[0]
	var second := document.start_cells[1]
	document.clear_start_cells()
	t.eq(document.start_cells.size(), 0, "se pueden borrar los puntos de inicio")
	t.ok(document.validate().size() >= 1, "faltan puntos de inicio")
	t.ok(document.add_start_cell(first), "se añade el primer inicio")
	t.ok(not document.add_start_cell(first), "un inicio repetido se rechaza")
	t.ok(document.add_start_cell(second), "se añade el segundo inicio")
	t.eq(document.start_cells.size(), 2, "quedan dos puntos de inicio")
	t.ok(not document.add_start_cell(-1), "un inicio fuera del mapa se rechaza")
	t.eq(document.validate().size(), 0, "dos inicios transitables validan")
	t.ok(document.remove_start_cell(second), "se puede quitar un inicio")
	t.eq(document.start_cells.size(), 1, "queda un solo inicio")


static func _test_roundtrip(t: TestContext) -> void:
	t.begin("Editor de mapas: guardado versionado y carga")
	_cleanup()
	var document := MapEditorDocument.from_generated(40, 40, 999)
	var original_map := document.to_map_def()
	t.ok(document.save_to(TEST_MAP), "el mapa válido se guarda")
	t.eq(document.last_error, "", "el guardado no deja errores")
	var loaded := MapEditorDocument.load_from(TEST_MAP)
	t.eq(loaded.last_error, "", "el mapa guardado se carga sin diagnóstico")
	t.eq(loaded.width, document.width, "se conserva el ancho")
	t.eq(loaded.height, document.height, "se conserva el alto")
	t.eq(loaded.terrain, document.terrain, "se conserva todo el terreno")
	t.eq(loaded.start_cells, document.start_cells, "se conservan los puntos de inicio")
	var loaded_map := loaded.to_map_def()
	t.ok(loaded_map != null, "el mapa cargado se convierte a MapDef")
	if original_map != null and loaded_map != null:
		t.eq(loaded_map.checksum, original_map.checksum, "la carga reproduce el mismo mapa")
	var first_text := FileAccess.get_file_as_string(TEST_MAP)
	t.ok(document.save_to(TEST_MAP), "el mismo documento se vuelve a guardar")
	t.eq(FileAccess.get_file_as_string(TEST_MAP), first_text, "el guardado es determinista")
	_cleanup()


static func _test_invalid_data(t: TestContext) -> void:
	t.begin("Editor de mapas: datos inválidos con diagnóstico")
	_cleanup()
	var missing := MapEditorDocument.load_from(TEST_MAP)
	t.eq(missing.last_error, "", "un archivo ausente no se considera corrupción")
	t.eq(missing.width, 0, "un archivo ausente no inventa un mapa")

	var broken := FileAccess.open(TEST_MAP, FileAccess.WRITE)
	if broken != null:
		broken.store_string("{ esto no es json")
		broken.close()
	var corrupt := MapEditorDocument.load_from(TEST_MAP)
	t.ok(not corrupt.last_error.is_empty(), "un JSON dañado deja diagnóstico")
	t.eq(corrupt.width, 0, "un JSON dañado no deja un mapa parcial")

	var document := MapEditorDocument.from_generated(32, 32, 5)
	var wrong_version := document.to_dict()
	wrong_version["version"] = 999
	var version_file := FileAccess.open(TEST_MAP, FileAccess.WRITE)
	if version_file != null:
		version_file.store_string(JSON.stringify(wrong_version))
		version_file.close()
	var unsupported := MapEditorDocument.load_from(TEST_MAP)
	t.ok(not unsupported.last_error.is_empty(), "una versión desconocida deja diagnóstico")
	t.eq(unsupported.width, 0, "una versión desconocida no deja un mapa parcial")

	var wrong_terrain := document.to_dict()
	(wrong_terrain["terrain"] as Array)[0] = 99
	var terrain_file := FileAccess.open(TEST_MAP, FileAccess.WRITE)
	if terrain_file != null:
		terrain_file.store_string(JSON.stringify(wrong_terrain))
		terrain_file.close()
	var invalid_terrain := MapEditorDocument.load_from(TEST_MAP)
	t.ok(not invalid_terrain.last_error.is_empty(), "un terreno desconocido deja diagnóstico")
	t.eq(invalid_terrain.width, 0, "un terreno desconocido no deja un mapa parcial")

	document.clear_start_cells()
	t.ok(not document.save_to(TEST_MAP), "un mapa incompleto no se guarda")
	t.ok(not document.last_error.is_empty(), "el guardado rechazado deja diagnóstico")
	_cleanup()


static func _cleanup() -> void:
	if FileAccess.file_exists(TEST_MAP):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_MAP))
