extends RefCounted

## Pruebas de modelos, materiales, texturas, siluetas y animación. Miden la
## geometría real generada (superficies, vértices, triángulos y caja envolvente),
## comprueban que el material usa los valores de la paleta, que las texturas
## tienen contenido y que las siluetas de eras distintas no se confunden.


static func run(t: TestContext) -> void:
	_test_unit_meshes(t)
	_test_building_meshes(t)
	_test_resource_meshes(t)
	_test_materials(t)
	_test_textures(t)
	_test_silhouettes(t)
	_test_animation(t)


static func _test_unit_meshes(t: TestContext) -> void:
	t.begin("Modelos: unidades por era")
	var all_ok := true
	var heights_grow := true
	var previous_height := 0.0
	var details: Array[String] = []
	for era: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		var mesh := ModelLibrary.unit_mesh(era)
		var measured := ModelLibrary.metrics(mesh)
		all_ok = all_ok and int(measured[&"surfaces"]) >= 1
		all_ok = all_ok and int(measured[&"vertices"]) > 0
		all_ok = all_ok and int(measured[&"triangles"]) > 0
		var expected := ModelLibrary.unit_height(era)
		var height := (measured[&"size"] as Vector3).y
		all_ok = all_ok and absf(height - expected) <= expected * 0.35
		if previous_height > 0.0:
			heights_grow = heights_grow and height >= previous_height
		previous_height = height
		if era in [1, 8, 15]:
			details.append(
				"era %d: %d vértices, %d triángulos, alto %.2f"
				% [era, int(measured[&"vertices"]), int(measured[&"triangles"]), height]
			)
	t.ok(all_ok, "cada era genera una unidad con geometría real y altura coherente")
	t.ok(heights_grow, "la altura de la unidad no baja al avanzar de era")
	print("  " + " | ".join(details))
	var first := ModelLibrary.metrics(ModelLibrary.unit_mesh(5))
	var second := ModelLibrary.metrics(ModelLibrary.unit_mesh(5))
	t.eq(first[&"vertices"], second[&"vertices"], "la misma era da el mismo número de vértices")
	t.eq(first[&"size"], second[&"size"], "la misma era da la misma caja envolvente")
	t.ok(
		int(ModelLibrary.metrics(ModelLibrary.unit_mesh(6))[&"vertices"])
			> int(ModelLibrary.metrics(ModelLibrary.unit_mesh(1))[&"vertices"]),
		"una era con más equipo tiene más geometría"
	)


static func _test_building_meshes(t: TestContext) -> void:
	t.begin("Modelos: edificios por era")
	var all_ok := true
	var previous_height := 0.0
	var heights_grow := true
	var details: Array[String] = []
	for era: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		var measured := ModelLibrary.metrics(ModelLibrary.building_mesh(era))
		all_ok = all_ok and int(measured[&"surfaces"]) >= 1
		all_ok = all_ok and int(measured[&"triangles"]) > 0
		var height := (measured[&"size"] as Vector3).y
		all_ok = all_ok and height > 1.0
		if previous_height > 0.0:
			heights_grow = heights_grow and height >= previous_height
		previous_height = height
		if era in [1, 10]:
			details.append(
				"era %d: %d vértices, %d triángulos, alto %.2f"
				% [era, int(measured[&"vertices"]), int(measured[&"triangles"]), height]
			)
	t.ok(all_ok, "cada era genera un edificio con geometría real")
	t.ok(heights_grow, "el edificio no baja de altura al avanzar de era")
	t.ok(
		int(ModelLibrary.metrics(ModelLibrary.building_mesh(10))[&"vertices"])
			> int(ModelLibrary.metrics(ModelLibrary.building_mesh(1))[&"vertices"]),
		"la era industrial añade la torre a la silueta del edificio"
	)
	print("  " + " | ".join(details))


static func _test_resource_meshes(t: TestContext) -> void:
	t.begin("Modelos: nodos de recurso")
	var wood := ModelLibrary.metrics(ModelLibrary.resource_mesh(&"wood"))
	var stone := ModelLibrary.metrics(ModelLibrary.resource_mesh(&"stone"))
	var gold := ModelLibrary.metrics(ModelLibrary.resource_mesh(&"gold"))
	t.ok(int(wood[&"triangles"]) > 0, "el nodo de madera tiene geometría")
	t.ok(int(stone[&"triangles"]) > 0, "el nodo de piedra tiene geometría")
	var wood_silhouette := Silhouette.rasterize(ModelLibrary.resource_mesh(&"wood"))
	var stone_silhouette := Silhouette.rasterize(ModelLibrary.resource_mesh(&"stone"))
	t.ok(
		Silhouette.iou(wood_silhouette, stone_silhouette) < 0.99,
		"madera y piedra no tienen la misma silueta"
	)
	t.eq(stone[&"vertices"], gold[&"vertices"], "piedra y oro comparten forma y cambian de color")


static func _test_materials(t: TestContext) -> void:
	t.begin("Modelos: materiales por era y civilización")
	var all_ok := true
	var distinct := {}
	for era: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		var material := ModelLibrary.material(era, &"romanos")
		var style := ArtPalette.style(era)
		all_ok = all_ok and material.albedo_color == ArtPalette.unit_albedo(era, &"romanos")
		all_ok = all_ok and is_equal_approx(material.metallic, float(style[&"metal"]))
		all_ok = all_ok and is_equal_approx(material.roughness, float(style[&"roughness"]))
		all_ok = all_ok and material.albedo_texture != null
		distinct[material.albedo_color] = true
	t.ok(all_ok, "cada material usa el color, el metal, la rugosidad y la textura de su era")
	t.ok(distinct.size() >= 12, "los materiales de las eras no se repiten (%d de 15)" % distinct.size())
	var building := ModelLibrary.material(5, &"romanos", true)
	t.eq(
		building.albedo_color,
		ArtPalette.building_albedo(5, &"romanos"),
		"el material de edificio usa el color de edificio"
	)
	t.ne(
		ModelLibrary.material(5, &"romanos").albedo_color,
		ModelLibrary.material(5, &"griegos").albedo_color,
		"dos civilizaciones no comparten material en la misma era"
	)
	t.eq(
		ModelLibrary.material(5, &"romanos").albedo_color,
		ModelLibrary.material(5, &"romanos").albedo_color,
		"el material es determinista"
	)


static func _test_textures(t: TestContext) -> void:
	t.begin("Modelos: texturas procedurales por era")
	var texture := ModelLibrary.texture(7)
	var image := texture.get_image()
	t.eq(image.get_width(), ModelLibrary.TEXTURE_SIZE, "la textura mide lo declarado de ancho")
	t.eq(image.get_height(), ModelLibrary.TEXTURE_SIZE, "la textura mide lo declarado de alto")
	var distinct_colors := {}
	for y: int in image.get_height():
		for x: int in image.get_width():
			distinct_colors[image.get_pixel(x, y)] = true
	t.ok(distinct_colors.size() > 8, "la textura tiene variación real (%d colores)" % distinct_colors.size())
	var other := ModelLibrary.texture(12).get_image()
	var differences := 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			if not image.get_pixel(x, y).is_equal_approx(other.get_pixel(x, y)):
				differences += 1
	t.ok(differences > 100, "dos eras no comparten textura (%d píxeles distintos)" % differences)
	var again := ModelLibrary.texture(7).get_image()
	t.ok(
		image.get_pixel(4, 4).is_equal_approx(again.get_pixel(4, 4)),
		"la textura de una era es determinista"
	)


static func _test_silhouettes(t: TestContext) -> void:
	t.begin("Modelos: prueba de silueta")
	var unit_one := Silhouette.rasterize(ModelLibrary.unit_mesh(1))
	var coverage := Silhouette.coverage(unit_one)
	t.ok(
		coverage > 0.03 and coverage < 0.85,
		"la silueta de la unidad ocupa un área razonable (%.3f)" % coverage
	)
	t.eq(Silhouette.iou(unit_one, unit_one), 1.0, "una silueta comparada consigo misma da 1")
	var worst := 0.0
	var worst_pair := ""
	for era_a: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		for era_b: int in range(era_a + 1, EraDef.MAX_INDEX + 1):
			var overlap := Silhouette.iou(
				Silhouette.rasterize(ModelLibrary.unit_mesh(era_a)),
				Silhouette.rasterize(ModelLibrary.unit_mesh(era_b))
			)
			if overlap > worst:
				worst = overlap
				worst_pair = "%d-%d" % [era_a, era_b]
	t.ok(
		worst < 0.90,
		"las siluetas de unidad de las 15 eras se distinguen (peor %.3f en %s)"
		% [worst, worst_pair]
	)
	var building_worst := 0.0
	var building_pair := ""
	for era_a: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		for era_b: int in range(era_a + 1, EraDef.MAX_INDEX + 1):
			var overlap := Silhouette.iou(
				Silhouette.rasterize(ModelLibrary.building_mesh(era_a)),
				Silhouette.rasterize(ModelLibrary.building_mesh(era_b))
			)
			if overlap > building_worst:
				building_worst = overlap
				building_pair = "%d-%d" % [era_a, era_b]
	t.ok(
		building_worst < 0.90,
		"las siluetas de edificio de las 15 eras se distinguen (peor %.3f en %s)"
		% [building_worst, building_pair]
	)
	print(
		"  silueta de unidad: cobertura %.3f, peor solape entre eras %.3f (%s) | edificio: peor %.3f (%s)"
		% [coverage, worst, worst_pair, building_worst, building_pair]
	)
	t.eq(Silhouette.filled_pixels(PackedByteArray()), 0, "una silueta vacía no tiene píxeles")
	t.eq(
		Silhouette.rasterize(null).size(),
		Silhouette.SIZE * Silhouette.SIZE,
		"una malla nula da una rejilla vacía"
	)


static func _test_animation(t: TestContext) -> void:
	t.begin("Modelos: animación determinista por tick")
	var idle := UnitAnimation.pose(5, 100, false)
	t.eq(float(idle[&"bob"]), 0.0, "quieta, la unidad no se balancea")
	t.eq(float(idle[&"lean"]), 0.0, "quieta, la unidad no se inclina")
	var moving := UnitAnimation.pose(5, 100, true, 3)
	t.ok(float(moving[&"bob"]) >= 0.0, "en movimiento, el balanceo vertical no es negativo")
	t.ok(
		float(moving[&"bob"]) <= UnitAnimation.BOB_AMPLITUDE,
		"el balanceo vertical no pasa de su amplitud"
	)
	t.ok(absf(float(moving[&"lean"])) <= UnitAnimation.LEAN_MAX, "la inclinación no pasa de su límite")
	t.ok(absf(float(moving[&"swing"])) <= UnitAnimation.SWING_MAX, "el balanceo lateral no pasa de su límite")
	t.eq(moving, UnitAnimation.pose(5, 100, true, 3), "la pose es determinista")
	var period := UnitAnimation.period_ticks()
	t.eq(
		UnitAnimation.pose(5, 100, true, 3),
		UnitAnimation.pose(5, 100 + period, true, 3),
		"la pose se repite cada paso completo"
	)
	t.ne(
		UnitAnimation.pose(5, 100, true, 3),
		UnitAnimation.pose(5, 100, true, 4),
		"dos entidades no se mueven exactamente igual"
	)
	t.ne(
		UnitAnimation.pose(5, 100, true, 3)[&"bob"],
		UnitAnimation.pose(5, 103, true, 3)[&"bob"],
		"la pose cambia dentro del paso"
	)
	var source := FileAccess.get_file_as_string("res://scripts/presentation/unit_animation.gd")
	t.ok(not source.contains("Time."), "la animación no consulta el reloj del sistema")
	t.ok(not source.contains("randf("), "la animación no usa azar global")
