extends RefCounted

## Pruebas del validador de assets: casos válidos y casos que deben fallar.
## Una prueba negativa que no falla es un validador roto, así que cada regla se
## comprueba provocando su incumplimiento.

## Entrada mínima que cumple la norma: sirve de base para romper una regla cada
## vez y comprobar que el validador la detecta.
static func _valid() -> Dictionary:
	return {
		&"id": "prueba_valida",
		&"kind": &"unit",
		&"channels": [&"albedo", &"normal", &"roughness", &"ao"],
		&"max_resolution": 1024,
		&"mipmaps": true,
		&"compressed": true,
		&"baked_light": false,
		&"license": "generado-por-codigo",
		&"origin": "game/tests/test_asset_validator.gd",
		&"recipe": "ruido por hash determinista",
		&"seed": 1,
		&"referenced": true,
	}


static func _with(field: StringName, value: Variant) -> Dictionary:
	var entry := _valid()
	entry[field] = value
	return entry


static func run(t: TestContext) -> void:
	_test_valid_entry(t)
	_test_license(t)
	_test_baked_light(t)
	_test_resolution(t)
	_test_channels(t)
	_test_compression_and_mipmaps(t)
	_test_manifest(t)
	_test_budget(t)
	_test_real_manifest(t)


static func _test_valid_entry(t: TestContext) -> void:
	t.begin("Validador: una entrada correcta no da problemas")
	t.eq(AssetValidator.validate_manifest([_valid()]).size(), 0, "la entrada válida pasa sin problemas")
	t.eq(AssetValidator.validate_manifest([]).size(), 0, "un manifiesto vacío es válido")


static func _test_license(t: TestContext) -> void:
	t.begin("Validador: licencia acreditada")
	var missing := AssetValidator.validate_entry(_with(&"license", ""))
	t.ok(_has(missing, "sin licencia acreditada"), "detecta la falta de licencia")
	var bad := AssetValidator.validate_entry(_with(&"license", "propietaria-sin-permiso"))
	t.ok(_has(bad, "licencia no admitida"), "rechaza una licencia no admitida")
	var external := _with(&"license", "CC0-1.0")
	external.erase(&"recipe")
	external.erase(&"seed")
	t.eq(
		AssetValidator.validate_entry(external).size(),
		0,
		"un asset CC0 no necesita receta ni semilla"
	)
	var code_without_recipe := _valid()
	code_without_recipe.erase(&"recipe")
	t.ok(
		_has(AssetValidator.validate_entry(code_without_recipe), "sin receta declarada"),
		"el arte generado por código exige receta"
	)
	var code_without_seed := _valid()
	code_without_seed.erase(&"seed")
	t.ok(
		_has(AssetValidator.validate_entry(code_without_seed), "sin semilla declarada"),
		"el arte generado por código exige semilla"
	)


static func _test_baked_light(t: TestContext) -> void:
	t.begin("Validador: albedo sin luz horneada")
	t.ok(
		_has(AssetValidator.validate_entry(_with(&"baked_light", true)), "luz horneada"),
		"detecta la luz horneada en el albedo"
	)
	var undeclared := _valid()
	undeclared.erase(&"baked_light")
	t.ok(
		_has(AssetValidator.validate_entry(undeclared), "no declara si el albedo lleva luz"),
		"exige declarar el estado de la luz horneada"
	)


static func _test_resolution(t: TestContext) -> void:
	t.begin("Validador: resolución mínima, máxima y potencia de dos")
	t.ok(
		_has(AssetValidator.validate_entry(_with(&"max_resolution", 256)), "por debajo del mínimo"),
		"rechaza 256 px en una unidad"
	)
	t.ok(
		_has(AssetValidator.validate_entry(_with(&"max_resolution", 4096)), "por encima del máximo"),
		"rechaza 4K en una unidad"
	)
	t.eq(
		AssetValidator.validate_manifest([_with(&"kind", &"singular")]).size(),
		0,
		"admite 4K en un elemento singular"
	)
	t.ok(
		_has(AssetValidator.validate_entry(_with(&"max_resolution", 1000)), "potencia de dos"),
		"rechaza resoluciones que no son potencia de dos"
	)
	var water := _with(&"kind", &"water")
	t.eq(AssetValidator.validate_entry(water).size(), 0, "un tipo conocido no da problemas")


static func _test_channels(t: TestContext) -> void:
	t.begin("Validador: canales PBR obligatorios")
	var only_albedo := _with(&"channels", [&"albedo"])
	var problems := AssetValidator.validate_entry(only_albedo)
	t.ok(_has(problems, "falta el canal normal"), "detecta la falta del canal normal")
	t.ok(_has(problems, "falta el canal roughness"), "detecta la falta de rugosidad")
	t.ok(_has(problems, "falta el canal ao"), "detecta la falta de oclusión")


static func _test_compression_and_mipmaps(t: TestContext) -> void:
	t.begin("Validador: compresión por encima de 1K y mipmaps")
	var uncompressed_big := _with(&"compressed", false)
	uncompressed_big[&"max_resolution"] = 2048
	t.ok(
		_has(AssetValidator.validate_entry(uncompressed_big), "sin compresión para GPU"),
		"exige compresión a 2K"
	)
	var small := _valid()
	small[&"max_resolution"] = 512
	small[&"compressed"] = false
	t.eq(
		AssetValidator.validate_entry(small).size(),
		0,
		"512 px no exige compresión"
	)
	t.ok(
		_has(AssetValidator.validate_entry(_with(&"mipmaps", false)), "sin mipmaps"),
		"exige mipmaps"
	)


static func _test_manifest(t: TestContext) -> void:
	t.begin("Validador: manifiesto, identificadores y referencias")
	var duplicated := [_valid(), _valid()]
	t.ok(
		_has(AssetValidator.validate_manifest(duplicated), "id repetido"),
		"detecta identificadores repetidos"
	)
	var unreferenced := _with(&"referenced", false)
	t.ok(
		_has(AssetValidator.validate_entry(unreferenced), "no está referenciado"),
		"detecta arte que nadie usa"
	)
	var unknown_kind := _with(&"kind", &"decorado_inventado")
	t.ok(
		_has(AssetValidator.validate_entry(unknown_kind), "tipo desconocido"),
		"detecta tipos de elemento desconocidos"
	)
	var no_origin := _valid()
	no_origin.erase(&"origin")
	t.ok(
		_has(AssetValidator.validate_entry(no_origin), "sin origen declarado"),
		"exige declarar el origen"
	)
	t.eq(AssetValidator.validate_manifest([]).size(), 0, "el manifiesto vacío sigue siendo válido")


static func _test_budget(t: TestContext) -> void:
	t.begin("Validador: presupuesto de VRAM por preset")
	var entries: Array = []
	for index: int in 20:
		var entry := _valid()
		entry[&"id"] = "presupuesto_%d" % index
		entry[&"max_resolution"] = 2048
		entry[&"kind"] = &"terrain"
		entries.append(entry)
	var estimated := AssetValidator.estimate_vram_mb(entries)
	t.ok(estimated > 0.0, "la estimación de VRAM es positiva")
	t.ok(
		estimated > float(GraphicsQuality.preset_spec(GraphicsQuality.Preset.LOW)[&"vram_budget_mb"]),
		"veinte texturas de 2K con cuatro canales superan el presupuesto de Bajo"
	)
	var problems := AssetValidator.check_vram_budget(entries, GraphicsQuality.Preset.LOW)
	t.ok(
		_has(problems, "admite"),
		"el validador de presupuesto informa del exceso"
	)
	var light_entries := [_with(&"max_resolution", 512)]
	t.eq(
		AssetValidator.check_vram_budget(light_entries, GraphicsQuality.Preset.LOW).size(),
		0,
		"una textura ligera cabe en el presupuesto de Bajo"
	)


static func _test_real_manifest(t: TestContext) -> void:
	## El manifiesto real del juego es la razón de ser del validador: si el arte
	## del proyecto deja de cumplir la norma, la suite tiene que fallar aquí.
	t.begin("Validador: el arte real del proyecto cumple la norma")
	var entries := AssetManifest.build()
	t.eq(entries.size(), 28, "el manifiesto declara 28 piezas de arte")
	t.eq(AssetValidator.validate_manifest(entries).size(), 0, "ninguna pieza real incumple la norma")
	t.eq(
		AssetValidator.check_vram_budget(entries, GraphicsQuality.Preset.HIGH).size(),
		0,
		"el arte real cabe en el presupuesto de VRAM de Alto"
	)
	for entry: Dictionary in entries:
		t.eq(entry[&"channels"].size(), 4, "cada pieza real lleva los cuatro canales PBR")
		t.ok(
			int(entry[&"max_resolution"]) >= MaterialLibrary.BASE_RESOLUTION,
			"ninguna pieza real baja de la resolución base"
		)


static func _has(problems: Array[String], fragment: String) -> bool:
	for problem: String in problems:
		if problem.contains(fragment):
			return true
	return false
