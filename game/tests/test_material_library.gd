extends RefCounted

## Pruebas de los materiales PBR generados por código: que existan los cuatro
## mapas, que sean deterministas, que el albedo no lleve luz horneada, que las
## normales sean normales de verdad, que rugosidad y oclusión estén en rango y
## que el manifiesto real del juego cumpla la norma y quepa en presupuesto.


static func run(t: TestContext) -> void:
	_test_maps(t)
	_test_determinism(t)
	_test_albedo_without_baked_light(t)
	_test_normal_map(t)
	_test_ranges(t)
	_test_eras(t)
	_test_manifest(t)


static func _test_maps(t: TestContext) -> void:
	t.begin("Materiales: los cuatro mapas PBR existen y miden lo declarado")
	var set := MaterialLibrary.texture_set(&"piedra", 256)
	var labels := {&"albedo": "albedo", &"normal": "normal", &"roughness": "rugosidad", &"ao": "oclusión"}
	for key: StringName in labels.keys():
		t.ok(set.has(key), "el juego incluye el mapa de %s" % labels[key])
		var image := (set[key] as ImageTexture).get_image()
		t.eq(image.get_width(), 256, "el mapa de %s mide lo declarado" % labels[key])
		t.ok(image.has_mipmaps(), "el mapa de %s lleva mipmaps" % labels[key])
	t.ok(MaterialLibrary.has_material(&"madera"), "existe el material de madera")
	t.ok(not MaterialLibrary.has_material(&"unobtainium"), "un material inventado no existe")
	t.ok(MaterialLibrary.kinds().size() >= 13, "hay al menos trece materiales reales")


static func _test_determinism(t: TestContext) -> void:
	t.begin("Materiales: generación determinista y cacheada")
	MaterialLibrary.clear_cache()
	var first := MaterialLibrary.texture_set(&"madera", 128)
	var first_image := (first[&"albedo"] as ImageTexture).get_image()
	MaterialLibrary.clear_cache()
	var second := MaterialLibrary.texture_set(&"madera", 128)
	var second_image := (second[&"albedo"] as ImageTexture).get_image()
	var same := true
	for y: int in range(0, 128, 8):
		for x: int in range(0, 128, 8):
			if not first_image.get_pixel(x, y).is_equal_approx(second_image.get_pixel(x, y)):
				same = false
	t.ok(same, "dos generaciones del mismo material dan los mismos píxeles")
	var cached := MaterialLibrary.texture_set(&"madera", 128)
	t.eq(cached[&"side"], 128, "el juego cacheado conserva su tamaño")


static func _test_albedo_without_baked_light(t: TestContext) -> void:
	t.begin("Materiales: el albedo no lleva luz horneada")
	var image := (MaterialLibrary.texture_set(&"piedra", 256)[&"albedo"] as ImageTexture).get_image()
	var left := 0.0
	var right := 0.0
	var samples := 0
	for y: int in range(0, 256, 4):
		for x: int in range(0, 256, 4):
			var luminance := image.get_pixel(x, y).get_luminance()
			if x < 128:
				left += luminance
			else:
				right += luminance
			samples += 1
	var difference := absf(left - right) / float(samples / 2)
	# Una luz horneada deja un degradado direccional claro entre mitades. Un
	# material sin luz reparte su brillo de forma parecida en las dos mitades.
	t.ok(difference < 0.05, "no hay degradado direccional de luz (%.4f)" % difference)


static func _test_normal_map(t: TestContext) -> void:
	t.begin("Materiales: el mapa de normales es un mapa de normales")
	var image := (MaterialLibrary.texture_set(&"roca", 256)[&"normal"] as ImageTexture).get_image()
	var valid := true
	var tilted := 0
	for y: int in range(0, 256, 16):
		for x: int in range(0, 256, 16):
			var pixel := image.get_pixel(x, y)
			var normal := Vector3(pixel.r * 2.0 - 1.0, pixel.g * 2.0 - 1.0, pixel.b * 2.0 - 1.0)
			if absf(normal.length() - 1.0) > 0.02:
				valid = false
			if normal.z < 0.0:
				valid = false
			if absf(normal.x) + absf(normal.y) > 0.02:
				tilted += 1
	t.ok(valid, "todas las normales son unitarias y miran hacia fuera")
	t.ok(tilted > 0, "el relieve inclina normales de verdad (%d muestras)" % tilted)


static func _test_ranges(t: TestContext) -> void:
	t.begin("Materiales: rugosidad y oclusión en rango físico")
	var set := MaterialLibrary.texture_set(&"metal", 256)
	var roughness := (set[&"roughness"] as ImageTexture).get_image()
	var ao := (set[&"ao"] as ImageTexture).get_image()
	var roughness_ok := true
	var ao_ok := true
	for y: int in range(0, 256, 8):
		for x: int in range(0, 256, 8):
			var r := roughness.get_pixel(x, y).r
			var a := ao.get_pixel(x, y).r
			if r < 0.03 or r > 1.0:
				roughness_ok = false
			if a < 0.39 or a > 1.0:
				ao_ok = false
	t.ok(roughness_ok, "la rugosidad está entre 0 y 1")
	t.ok(ao_ok, "la oclusión está entre su suelo y 1")
	var spec := MaterialLibrary.spec(&"metal")
	t.ok(float(spec[&"metallic"]) > 0.5, "el metal declara metalicidad alta")
	t.ok(float(MaterialLibrary.spec(&"madera")[&"metallic"]) == 0.0, "la madera no es metálica")


static func _test_eras(t: TestContext) -> void:
	t.begin("Materiales: cada era tiene su juego PBR")
	var era_seven := MaterialLibrary.era_texture_set(7, 128)
	t.ok(era_seven.has(&"normal"), "el juego de era incluye normal")
	var image_seven := (era_seven[&"albedo"] as ImageTexture).get_image()
	var image_twelve := (MaterialLibrary.era_texture_set(12, 128)[&"albedo"] as ImageTexture).get_image()
	var differences := 0
	for y: int in range(0, 128, 2):
		for x: int in range(0, 128, 2):
			if not image_seven.get_pixel(x, y).is_equal_approx(image_twelve.get_pixel(x, y)):
				differences += 1
	t.ok(differences > 100, "dos eras no comparten albedo (%d muestras distintas)" % differences)


static func _test_manifest(t: TestContext) -> void:
	t.begin("Materiales: el manifiesto real cumple la norma y el presupuesto")
	var entries := AssetManifest.build()
	t.ok(entries.size() >= 28, "el manifiesto declara todo el arte (%d entradas)" % entries.size())
	var problems := AssetValidator.validate_manifest(entries)
	t.eq(problems.size(), 0, "ningún asset incumple la norma visual")
	for problem: String in problems.slice(0, 5):
		print("  incumplimiento: " + problem)
	var budget := AssetValidator.check_vram_budget(entries, GraphicsQuality.Preset.LOW)
	t.eq(budget.size(), 0, "las texturas caben en el presupuesto del preset Bajo")
	t.eq(AssetManifest.external().size(), 0, "no hay arte externo declarado")
