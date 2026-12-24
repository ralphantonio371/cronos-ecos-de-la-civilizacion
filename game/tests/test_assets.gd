extends RefCounted

## Comprobación de recursos y huérfanos. Busca referencias `res://` que no
## existen, archivos de arte que nadie usa y huecos de arte: una era sin
## modelo o sin paleta, una civilización sin acento o un efecto de sonido que
## se pide y no está definido. Todo el arte del juego se genera por código, así
## que esta prueba es la que demuestra que no falta ni sobra nada.

const TEXT_EXTENSIONS := ["gd", "tscn", "cfg", "godot", "tres"]
const ASSET_EXTENSIONS := [
	"png", "jpg", "jpeg", "webp", "wav", "ogg", "mp3", "ttf", "otf", "glb", "gltf", "obj", "tres", "res"
]
const PATH_PATTERN := "res://[A-Za-z0-9_./-]+"


static func run(t: TestContext) -> void:
	_test_references(t)
	_test_orphan_assets(t)
	_test_art_coverage(t)
	_test_audio_coverage(t)


static func _test_references(t: TestContext) -> void:
	t.begin("Recursos: ninguna referencia rota")
	var files := _collect_extensions(TEXT_EXTENSIONS)
	var broken: Array[String] = []
	var checked := 0
	for path: String in files:
		var text := _read_text(path)
		for match: String in _find_paths(text):
			checked += 1
			if not FileAccess.file_exists(match) and not DirAccess.dir_exists_absolute(match):
				broken.append("%s -> %s" % [path, match])
	t.ok(broken.is_empty(), "toda referencia res:// apunta a un archivo real (%d revisadas)" % checked)
	for item: String in broken.slice(0, 5):
		print("  referencia rota: " + item)
	print("  %d archivos de texto, %d referencias revisadas" % [files.size(), checked])


static func _test_orphan_assets(t: TestContext) -> void:
	t.begin("Recursos: sin archivos de arte huérfanos")
	var assets := _collect_extensions(ASSET_EXTENSIONS)
	var references := {}
	for path: String in _collect_extensions(TEXT_EXTENSIONS):
		for match: String in _find_paths(_read_text(path)):
			references[match] = true
	var orphans: Array[String] = []
	for asset: String in assets:
		if not references.has(asset):
			orphans.append(asset)
	t.ok(orphans.is_empty(), "ningún archivo de arte queda sin usar (%d archivos)" % assets.size())
	for item: String in orphans.slice(0, 5):
		print("  huérfano: " + item)
	print("  arte externo: %d archivos; todo lo demás se genera por código" % assets.size())


static func _test_art_coverage(t: TestContext) -> void:
	t.begin("Arte: cobertura de eras y civilizaciones")
	var eras_without_art: Array[int] = []
	var geometry_missing: Array[int] = []
	var textures_bad: Array[int] = []
	for era: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		if not ArtPalette.has_era(era):
			eras_without_art.append(era)
			continue
		var unit := ModelLibrary.metrics(ModelLibrary.unit_mesh(era))
		var building := ModelLibrary.metrics(ModelLibrary.building_mesh(era))
		if int(unit[&"triangles"]) <= 0 or int(building[&"triangles"]) <= 0:
			geometry_missing.append(era)
		var image := ModelLibrary.texture(era).get_image()
		if (
			image == null
			or image.get_width() != ModelLibrary.TEXTURE_SIZE
			or image.get_height() != ModelLibrary.TEXTURE_SIZE
		):
			textures_bad.append(era)
	t.ok(eras_without_art.is_empty(), "ninguna era se queda sin paleta de arte (%d eras)" % (EraDef.MAX_INDEX - EraDef.MIN_INDEX + 1))
	t.ok(geometry_missing.is_empty(), "ninguna era se queda sin modelos de unidad y edificio")
	t.ok(textures_bad.is_empty(), "ninguna era se queda sin textura propia")
	var civ_ids: Array = GameData.civilizations().keys()
	var civ_without_accent: Array[String] = []
	for civ_id: StringName in civ_ids:
		if not ArtPalette.has_civ(civ_id):
			civ_without_accent.append(String(civ_id))
	t.ok(civ_without_accent.is_empty(), "ninguna civilización se queda sin acento (%d civilizaciones)" % civ_ids.size())
	t.eq(
		ArtPalette.CIV_ACCENTS.size(),
		civ_ids.size(),
		"no hay acentos de civilización de más ni de menos"
	)


static func _test_audio_coverage(t: TestContext) -> void:
	t.begin("Audio: cada sonido definido y cada llamada existen")
	var missing_defs: Array[String] = []
	var unusable: Array[String] = []
	for id: StringName in AudioLibrary.SFX_DEFS.keys():
		var stream: AudioStreamWAV = AudioLibrary.sfx(id)
		if stream == null or stream.data.size() <= 0:
			unusable.append(String(id))
	var requested := {}
	var regex := RegEx.new()
	regex.compile("play_sfx\\(&\"([A-Za-z_]+)\"\\)")
	for path: String in _collect_extensions(["gd"]):
		if not path.begins_with("res://scripts/"):
			continue
		for match: RegExMatch in regex.search_all(_read_text(path)):
			requested[match.get_string(1)] = true
	for id: String in requested.keys():
		if not AudioLibrary.SFX_DEFS.has(StringName(id)):
			missing_defs.append(id)
	t.ok(unusable.is_empty(), "cada efecto de sonido definido produce muestras (%d efectos)" % AudioLibrary.SFX_DEFS.size())
	t.ok(missing_defs.is_empty(), "cada efecto de sonido que pide el juego está definido (%d pedidos)" % requested.size())
	var layers_ok := true
	for layer: StringName in AudioMixer.LAYERS:
		var music: AudioStreamWAV = AudioLibrary.music_layer(1, layer)
		if music == null or music.data.size() <= 0:
			layers_ok = false
	t.ok(layers_ok, "cada capa de la mezcla tiene música generada")


static func _collect_extensions(extensions: Array) -> Array[String]:
	## Archivos del proyecto con alguna de las extensiones pedidas, en orden
	## estable para que la prueba sea reproducible.
	var result: Array[String] = []
	_walk("res://", extensions, result)
	result.sort()
	return result


static func _walk(dir_path: String, extensions: Array, result: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name.begins_with("."):
			name = dir.get_next()
			continue
		var full := dir_path.path_join(name)
		if dir.current_is_dir():
			_walk(full, extensions, result)
		else:
			if extensions.has(full.get_extension()):
				result.append(full)
		name = dir.get_next()
	dir.list_dir_end()


static func _read_text(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var text := file.get_as_text()
	file.close()
	return text


static func _find_paths(text: String) -> Array[String]:
	## Rutas res:// completas que aparecen en el texto, sin duplicados.
	var found: Array[String] = []
	var regex := RegEx.new()
	if regex.compile(PATH_PATTERN) != OK:
		return found
	var seen := {}
	for match: RegExMatch in regex.search_all(text):
		var value := match.get_string()
		if seen.has(value):
			continue
		seen[value] = true
		found.append(value)
	return found
