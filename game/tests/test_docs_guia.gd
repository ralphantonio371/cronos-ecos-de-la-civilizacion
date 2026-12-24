extends RefCounted

## Auditoría de la guía de jugador, red y modding (fase 13). La documentación
## solo sirve si lo que dice existe. Esta prueba lee el documento y comprueba,
## contra el código, cada ruta, cada opción de línea de comandos y cada símbolo
## que menciona; si alguien renombra algo y no actualiza la guía, la suite falla.

const GUIDE_PATH := "res://../docs/13_manual_jugador_red_modding.md"
const INDEX_PATHS := ["res://../README.md", "res://../docs/00_como_usar_este_repo.md"]
const GUIDE_LINK := "docs/13_manual_jugador_red_modding.md"


static func run(t: TestContext) -> void:
	_test_guide_exists(t)
	_test_resource_paths(t)
	_test_command_flags(t)
	_test_symbols(t)
	_test_index_links(t)


static func _read(path: String) -> String:
	var absolute := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(absolute):
		return ""
	var file := FileAccess.open(absolute, FileAccess.READ)
	if file == null:
		return ""
	var text := file.get_as_text()
	file.close()
	return text


static func _test_guide_exists(t: TestContext) -> void:
	t.begin("Guía: el documento existe y tiene las tres secciones")
	var text := _read(GUIDE_PATH)
	t.ok(not text.is_empty(), "la guía de jugador, red y modding se puede leer")
	t.ok(text.contains("## 1. Jugar"), "la guía explica cómo jugar")
	t.ok(text.contains("## 2. Red"), "la guía explica la red")
	t.ok(text.contains("## 3. Modding"), "la guía explica el modding")


static func _test_resource_paths(t: TestContext) -> void:
	t.begin("Guía: cada ruta res:// citada existe")
	var text := _read(GUIDE_PATH)
	var missing: PackedStringArray = []
	var checked := 0
	for token: String in _tokens(text, "res://"):
		checked += 1
		if not ResourceLoader.exists(token):
			missing.append(token)
	t.ok(checked >= 8, "la guía cita las rutas del proyecto (%d)" % checked)
	t.eq(missing, PackedStringArray(), "todas las rutas citadas existen en el proyecto")


static func _test_command_flags(t: TestContext) -> void:
	t.begin("Guía: cada opción de línea de comandos existe en el código")
	var text := _read(GUIDE_PATH)
	var code := _all_code()
	var missing: PackedStringArray = []
	var checked := 0
	for token: String in _tokens(text, "--"):
		## Los guiones de separación de bloques de código no son opciones.
		if token.length() < 4 or token.contains(" "):
			continue
		checked += 1
		if not code.contains(token):
			missing.append(token)
	t.ok(checked >= 10, "la guía documenta las opciones de los comandos (%d)" % checked)
	t.eq(missing, PackedStringArray(), "todas las opciones citadas existen en el código")


static func _test_symbols(t: TestContext) -> void:
	t.begin("Guía: cada símbolo citado existe en el código")
	var text := _read(GUIDE_PATH)
	var code := _all_code()
	var missing: PackedStringArray = []
	var checked := 0
	for symbol: String in [
		"validate_all", "_define_units", "_define_buildings", "_define_eras",
		"_define_techs", "_define_civilizations", "DEFAULT_PORT",
	]:
		checked += 1
		if not code.contains(symbol) or not text.contains(symbol):
			missing.append(symbol)
	t.ok(checked >= 5, "la guía cita los símbolos del juego (%d)" % checked)
	t.eq(missing, PackedStringArray(), "todos los símbolos citados existen en el código")


static func _test_index_links(t: TestContext) -> void:
	t.begin("Guía: está enlazada desde el índice del repositorio")
	for index_path: String in INDEX_PATHS:
		var text := _read(index_path)
		t.ok(not text.is_empty(), "el índice %s se puede leer" % index_path)
		t.ok(
			text.contains(GUIDE_LINK),
			"el índice %s enlaza la guía del jugador" % index_path
		)


## Extrae las palabras que empiezan por el prefijo dado y terminan en el primer
## carácter que no puede formar parte de una ruta ni de una opción.
static func _tokens(text: String, prefix: String) -> PackedStringArray:
	var result: PackedStringArray = []
	var start := text.find(prefix)
	while start >= 0:
		var end := start + prefix.length()
		while end < text.length() and _is_token_char(text[end]):
			end += 1
		var token := text.substr(start, end - start).trim_suffix(".")
		if token.length() > prefix.length():
			result.append(token)
		start = text.find(prefix, end)
	return result


static func _is_token_char(character: String) -> bool:
	return (
		(character >= "a" and character <= "z")
		or (character >= "A" and character <= "Z")
		or (character >= "0" and character <= "9")
		or character == "/" or character == "_" or character == "."
		or character == "-" or character == ":"
	)


## Todo el texto de los scripts del proyecto, para comprobar que una opción o un
## símbolo citado existe de verdad en algún sitio del código.
static func _all_code() -> String:
	var result := ""
	for path: String in _script_paths("res://scripts"):
		result += _read(path)
	return result


static func _script_paths(directory: String) -> PackedStringArray:
	var result: PackedStringArray = []
	var dir := DirAccess.open(directory)
	if dir == null:
		return result
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		var full := directory.path_join(entry)
		if dir.current_is_dir():
			result.append_array(_script_paths(full))
		elif entry.ends_with(".gd"):
			result.append(full)
		entry = dir.get_next()
	dir.list_dir_end()
	return result
