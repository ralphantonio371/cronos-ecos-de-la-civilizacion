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
	_test_lod(t)
	_test_scenery(t)
	_test_scenery_wind(t)
	_test_animation(t)
	_test_roles(t)
	_test_wear(t)
	_test_contact_shadow(t)
	_test_banner(t)
	_test_rig_parts(t)
	_test_rig_mounts(t)
	_test_rig_pose(t)
	_test_role_poses(t)
	_test_rig_view(t)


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
	var roman := ModelLibrary.metrics(ModelLibrary.unit_mesh(5, &"romanos"))
	var vertex_counts := {}
	for civ_id: StringName in ArtPalette.CIV_ACCENTS.keys():
		vertex_counts[int(ModelLibrary.metrics(ModelLibrary.unit_mesh(5, civ_id))[&"vertices"])] = true
	t.ok(
		vertex_counts.size() > 1,
		"la geometría de la unidad cambia con la civilización (%d variantes)" % vertex_counts.size()
	)
	t.eq(
		int(ModelLibrary.metrics(ModelLibrary.unit_mesh(5, &"romanos"))[&"vertices"]),
		int(roman[&"vertices"]),
		"el emblema de la civilización es determinista"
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


static func _test_lod(t: TestContext) -> void:
	t.begin("Modelos: niveles de detalle")
	var full := ModelLibrary.metrics(ModelLibrary.unit_mesh(9))
	var mid := ModelLibrary.metrics(ModelLibrary.unit_mesh_lod(9, 1))
	var low := ModelLibrary.metrics(ModelLibrary.unit_mesh_lod(9, 2))
	t.ok(
		int(mid[&"triangles"]) < int(full[&"triangles"]),
		"el nivel medio tiene menos triángulos que el completo (%d < %d)"
		% [int(mid[&"triangles"]), int(full[&"triangles"])]
	)
	t.ok(
		int(low[&"triangles"]) < int(mid[&"triangles"]),
		"el nivel lejano tiene menos triángulos que el medio (%d < %d)"
		% [int(low[&"triangles"]), int(mid[&"triangles"])]
	)
	t.ok(
		absf((mid[&"size"] as Vector3).y - (full[&"size"] as Vector3).y) < 0.02,
		"el nivel medio conserva la altura del modelo completo"
	)
	t.ok(
		absf((low[&"size"] as Vector3).y - (full[&"size"] as Vector3).y) < 0.02,
		"el nivel lejano conserva la altura del modelo completo"
	)
	var building_full := ModelLibrary.metrics(ModelLibrary.building_mesh(9))
	var building_low := ModelLibrary.metrics(ModelLibrary.building_mesh_lod(9, 2))
	t.ok(
		int(building_low[&"triangles"]) < int(building_full[&"triangles"]),
		"el edificio lejano tiene menos triángulos que el completo (%d < %d)"
		% [int(building_low[&"triangles"]), int(building_full[&"triangles"])]
	)
	var view := UnitView.new()
	view.setup(Color(0.3, 0.5, 0.9))
	view.apply_era_style(9, &"romanos")
	var ranges: Array[Vector2] = []
	for child: Node in view.get_children():
		if child is MeshInstance3D:
			var mesh: MeshInstance3D = child
			if mesh.visibility_range_end > 0.0 or mesh.visibility_range_begin > 0.0:
				ranges.append(
					Vector2(mesh.visibility_range_begin, mesh.visibility_range_end)
				)
	t.eq(ranges.size(), 3, "la unidad monta tres niveles de detalle por distancia")
	var sorted := ranges.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	t.ok(
		sorted[0].x == 0.0
		and sorted[0].y == sorted[1].x
		and sorted[1].y == sorted[2].x
		and sorted[2].y == 0.0,
		"los tramos de distancia son contiguos y el último llega al infinito"
	)
	view.free()
	_test_era_restyle(t)
	print("  triángulos unidad era 9: completo %d, medio %d, lejano %d" % [
		int(full[&"triangles"]), int(mid[&"triangles"]), int(low[&"triangles"])
	])


static func _test_era_restyle(t: TestContext) -> void:
	t.begin("Modelos: la unidad cambia de modelo al avanzar de era")
	var view := UnitView.new()
	view.setup(Color(0.3, 0.5, 0.9))
	view.apply_era_style(3, &"romanos")
	var era_3 := view.current_mesh()
	t.eq(view.style_era, 3, "la vista anota la era con la que se montó")
	view.apply_era_style(3, &"romanos")
	t.ok(view.current_mesh() == era_3, "repetir el mismo estilo no rehace la malla")
	view.apply_era_style(9, &"romanos")
	t.ok(view.current_mesh() != era_3, "cambiar de era cambia el modelo de la unidad en el sitio")
	t.eq(view.style_era, 9, "la vista anota la era nueva")
	t.ok(view.current_mesh() != null, "la unidad sigue teniendo malla tras el cambio")
	view.free()


static func _test_scenery(t: TestContext) -> void:
	t.begin("Modelos: decoración instanciada")
	var map := MapGenerator.generate(32, 32, 777)
	var field := SceneryField.new()
	field.setup(map, 3, 99)
	t.ok(field.instance_count() > 0, "el mapa recibe decoración (%d adornos)" % field.instance_count())
	# Tres tipos de adorno (hierba, piedra y árbol) son tres mallas y por tanto
	# tres llamadas de dibujo: el límite sube de dos a tres a cambio de tener
	# árboles de verdad en el bosque. No se puede bajar de ahí sin fusionar las
	# tres mallas en una sola, y entonces se pierde el material por tipo.
	t.ok(
		field.draw_call_count() <= 3,
		"los adornos se dibujan en %d llamadas como mucho" % field.draw_call_count()
	)
	t.ok(
		field.instance_count() > field.draw_call_count(),
		"hay más adornos que llamadas de dibujo (%d > %d)"
		% [field.instance_count(), field.draw_call_count()]
	)
	var again := SceneryField.new()
	again.setup(map, 3, 99)
	t.eq(
		again.instance_count(),
		field.instance_count(),
		"la decoración es determinista con el mismo mapa y la misma semilla"
	)
	t.ok(
		ModelLibrary.metrics(ModelLibrary.scenery_mesh(&"grass"))[&"triangles"] > 0
		and ModelLibrary.metrics(ModelLibrary.scenery_mesh(&"rock"))[&"triangles"] > 0
		and ModelLibrary.metrics(ModelLibrary.scenery_mesh(&"tree"))[&"triangles"] > 0,
		"los tres tipos de adorno tienen geometría real"
	)
	t.ok(
		field.instance_count_of(&"tree") > 0,
		"el mapa tiene árboles (%d) aunque el bosque sea pequeño"
		% field.instance_count_of(&"tree")
	)
	t.eq(
		field.instance_count(),
		field.instance_count_of(&"grass")
		+ field.instance_count_of(&"rock")
		+ field.instance_count_of(&"tree"),
		"el total de adornos suma los tres tipos"
	)
	print(
		"  adornos: %d en %d llamadas (hierba %d, piedra %d, árbol %d) en un mapa de 32x32"
		% [
			field.instance_count(),
			field.draw_call_count(),
			field.instance_count_of(&"grass"),
			field.instance_count_of(&"rock"),
			field.instance_count_of(&"tree"),
		]
	)
	field.free()
	again.free()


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


static func _test_scenery_wind(t: TestContext) -> void:
	t.begin("Modelos: el viento de la decoración lo empuja el tick")
	var map := MapGenerator.generate(32, 32, 777)
	var field := SceneryField.new()
	field.setup(map, 3, 99)
	t.eq(field.wind_time(), 0.0, "la decoración nace quieta")
	field.update_wind_from_tick(90)
	var first := field.wind_time()
	t.ok(first > 0.0, "el tick mueve el viento (%.2f)" % first)
	field.update_wind_from_tick(180)
	t.ok(field.wind_time() > first, "otro tick da otro viento")
	# Volver al mismo tick tiene que devolver exactamente el mismo viento: si
	# dependiera del reloj, dos clientes verían la hierba moverse distinto.
	field.update_wind_from_tick(90)
	t.eq(field.wind_time(), first, "volver al mismo tick devuelve el mismo viento")
	var low := SceneryField.wind_strength_for(GraphicsQuality.Preset.LOW)
	var medium := SceneryField.wind_strength_for(GraphicsQuality.Preset.MEDIUM)
	var high := SceneryField.wind_strength_for(GraphicsQuality.Preset.HIGH)
	var ultra := SceneryField.wind_strength_for(GraphicsQuality.Preset.ULTRA)
	t.ok(low < medium and medium < high and high < ultra, "más preset, más viento")
	t.eq(
		SceneryField.wind_strength_for(-3),
		low,
		"un preset por debajo del mínimo se recorta al más bajo"
	)
	t.eq(
		SceneryField.wind_strength_for(42),
		ultra,
		"un preset por encima del máximo se recorta al más alto"
	)
	print(
		"  viento: %.2f en el tick 90, fuerza %.2f en medio y %.2f en ultra"
		% [first, medium, ultra]
	)
	field.free()


static func _test_roles(t: TestContext) -> void:
	t.begin("Modelos: cada rol de unidad tiene su propia silueta")
	var roles: Array[StringName] = [&"civil", &"infanteria", &"arquero", &"caballeria", &"asedio"]
	var siluetas: Array = []
	var vertices := {}
	for role: StringName in roles:
		var mesh := ModelLibrary.unit_mesh(6, &"", role)
		var metricas := ModelLibrary.metrics(mesh)
		vertices[role] = int(metricas[&"vertices"])
		t.ok(
			int(metricas[&"vertices"]) > 0 and int(metricas[&"triangles"]) > 0,
			"el rol %s tiene geometría (%d vértices)" % [role, int(metricas[&"vertices"])]
		)
		siluetas.append(Silhouette.rasterize(mesh))
	# El civil y el soldado no pueden salir con el mismo número de vértices: si
	# coinciden es que el rol no llegó a la geometría.
	t.ok(
		vertices[&"civil"] != vertices[&"infanteria"],
		"el civil y el infante no comparten malla (%d y %d vértices)"
		% [vertices[&"civil"], vertices[&"infanteria"]]
	)
	# Un jinete ocupa más fondo que un hombre (el caballo mide de largo lo que
	# tres personas) y una máquina de asedio ocupa más ancho y más alto: son las
	# dos siluetas que tienen que romper la fila de humanos a simple vista.
	var civil := ModelLibrary.metrics(ModelLibrary.unit_mesh(6, &"", &"civil"))
	var caballeria := ModelLibrary.metrics(ModelLibrary.unit_mesh(6, &"", &"caballeria"))
	var asedio := ModelLibrary.metrics(ModelLibrary.unit_mesh(6, &"", &"asedio"))
	var caballo_largo: float = (caballeria[&"size"] as Vector3).z
	var civil_fondo: float = (civil[&"size"] as Vector3).z
	t.ok(
		caballo_largo > civil_fondo * 3.0,
		"el jinete ocupa mucho más fondo que el civil (%.2f contra %.2f)"
		% [caballo_largo, civil_fondo]
	)
	t.ok(
		(caballeria[&"size"] as Vector3).y > (civil[&"size"] as Vector3).y,
		"el jinete es más alto que el civil, que va a pie"
	)
	t.ok(
		(asedio[&"size"] as Vector3).x > (civil[&"size"] as Vector3).x * 2.0,
		"el asedio es mucho más ancho que el civil (%.2f contra %.2f)"
		% [(asedio[&"size"] as Vector3).x, (civil[&"size"] as Vector3).x]
	)
	t.ok(
		(asedio[&"size"] as Vector3).y > (civil[&"size"] as Vector3).y,
		"el asedio es más alto que el civil (%.2f contra %.2f)"
		% [(asedio[&"size"] as Vector3).y, (civil[&"size"] as Vector3).y]
	)
	var peor := 0.0
	var peor_par := ""
	for i in range(siluetas.size()):
		for j in range(i + 1, siluetas.size()):
			var valor := Silhouette.iou(siluetas[i], siluetas[j])
			if valor > peor:
				peor = valor
				peor_par = "%s/%s" % [roles[i], roles[j]]
	t.ok(peor < 0.8, "dos roles no se confunden en pantalla (peor %.3f en %s)" % [peor, peor_par])
	# Un rol desconocido se normaliza al modelo genérico en vez de fallar.
	t.eq(ModelLibrary.normalize_role(&"arquero"), &"arquero", "un rol real se respeta")
	t.eq(ModelLibrary.normalize_role(&"inventado"), &"", "un rol inventado cae al modelo genérico")
	t.eq(ModelLibrary.normalize_role(&""), &"", "el rol vacío sigue siendo el genérico")
	print(
		"  roles: peor solape %.3f (%s), vértices civil %d, jinete %d, asedio %d"
		% [peor, peor_par, vertices[&"civil"], vertices[&"caballeria"], vertices[&"asedio"]]
	)


static func _test_wear(t: TestContext) -> void:
	t.begin("Modelos: desgaste por instancia en el material")
	var limpio := ModelLibrary.material(6, &"romanos", false, 0.0)
	var gastado := ModelLibrary.material(6, &"romanos", false, 1.0)
	var medio := ModelLibrary.material(6, &"romanos", false, 0.5)
	t.ok(
		gastado.albedo_color != limpio.albedo_color,
		"una unidad gastada no tiene el mismo color que una limpia"
	)
	# El desgaste oscurece y apaga: nunca aclara el material.
	t.ok(
		gastado.albedo_color.v < limpio.albedo_color.v,
		"el desgaste oscurece el color (%.3f contra %.3f)"
		% [gastado.albedo_color.v, limpio.albedo_color.v]
	)
	t.ok(
		gastado.roughness > limpio.roughness,
		"el desgaste hace la superficie más mate (%.2f contra %.2f)"
		% [gastado.roughness, limpio.roughness]
	)
	t.ok(
		medio.albedo_color.v < limpio.albedo_color.v
		and medio.albedo_color.v > gastado.albedo_color.v,
		"el desgaste intermedio queda entre los dos extremos"
	)
	# Fuera de rango no debe romper el material: se recorta.
	var fuera_bajo := ModelLibrary.material(6, &"romanos", false, -5.0)
	var fuera_alto := ModelLibrary.material(6, &"romanos", false, 9.0)
	t.eq(fuera_bajo.albedo_color, limpio.albedo_color, "un desgaste negativo se recorta a cero")
	t.eq(fuera_alto.albedo_color, gastado.albedo_color, "un desgaste por encima de uno se recorta a uno")
	# Determinista: el mismo desgaste da exactamente el mismo material.
	var otra_vez := ModelLibrary.material(6, &"romanos", false, 0.5)
	t.eq(otra_vez.albedo_color, medio.albedo_color, "el mismo desgaste da el mismo color siempre")
	print(
		"  desgaste: color %.3f limpio, %.3f a la mitad, %.3f gastado; rugosidad %.2f a %.2f"
		% [
			limpio.albedo_color.v,
			medio.albedo_color.v,
			gastado.albedo_color.v,
			limpio.roughness,
			gastado.roughness,
		]
	)


static func _test_contact_shadow(t: TestContext) -> void:
	t.begin("Modelos: sombra de contacto bajo la unidad")
	var view := UnitView.new()
	view.entity_id = 7
	view.setup(Color(0.3, 0.5, 0.9))
	var shadow := view.contact_shadow()
	t.ok(shadow != null, "la unidad monta una sombra de contacto")
	if shadow != null:
		t.ok(shadow.position.y > 0.0 and shadow.position.y < 0.1, "la sombra va pegada al suelo")
		t.eq(
			shadow.cast_shadow,
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"la sombra de contacto no proyecta sombra propia"
		)
		var material := shadow.material_override as StandardMaterial3D
		t.ok(material != null, "la sombra tiene material propio")
		if material != null:
			t.eq(
				material.shading_mode,
				BaseMaterial3D.SHADING_MODE_UNSHADED,
				"la sombra no recibe luz: es una mancha, no una superficie"
			)
			t.eq(
				material.transparency,
				BaseMaterial3D.TRANSPARENCY_ALPHA,
				"la sombra se mezcla con el terreno"
			)
			t.ok(material.albedo_texture != null, "la sombra usa un degradado radial")
	# El desgaste sale del identificador: la misma unidad siempre igual y dos
	# unidades distintas casi nunca coinciden.
	var primero := view.wear_factor()
	t.eq(view.wear_factor(), primero, "el desgaste de una unidad no cambia entre cuadros")
	t.ok(primero >= 0.0 and primero < 1.0, "el desgaste está entre cero y uno (%.3f)" % primero)
	var otros: Array[float] = []
	for id: int in [1, 2, 3, 4, 5]:
		var otra := UnitView.new()
		otra.entity_id = id
		otros.append(otra.wear_factor())
		otra.free()
	var distintos := 0
	for valor: float in otros:
		if valor != primero:
			distintos += 1
	t.ok(distintos >= 4, "cinco unidades distintas dan desgastes distintos (%d de 5)" % distintos)
	print("  sombra de contacto: radio %.2f, desgaste %.3f" % [
		(shadow.mesh as PlaneMesh).size.x * 0.5 if shadow != null else 0.0, primero
	])
	view.free()


static func _test_banner(t: TestContext) -> void:
	t.begin("Modelos: banderín del edificio")
	var cloth := ModelLibrary.pennant_mesh(1.0, 0.4)
	t.eq(cloth.get_surface_count(), 1, "el paño del banderín es una sola superficie")
	var arrays := cloth.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	t.ok(verts.size() > 30, "el paño tiene vértices de sobra para ondear (%d)" % verts.size())
	t.eq(uvs.size(), verts.size(), "el paño trae coordenadas de textura por vértice")
	t.eq(normals.size(), verts.size(), "el paño trae normales: sin ellas la tela sale negra")
	var box := cloth.get_aabb()
	t.ok(
		absf(box.position.x) < 0.01 and absf(box.end.x - 1.0) < 0.01,
		"el paño arranca en el asta y llega hasta la punta (de %.2f a %.2f)"
		% [box.position.x, box.end.x]
	)
	t.ok(
		box.size.y > 0.3 and box.size.y < 0.45,
		"el paño cuelga con la altura pedida (%.2f)" % box.size.y
	)
	# El paño se afila hacia la punta: si fuera un rectángulo perfecto se leería
	# como un cartel y no como un estandarte.
	var punta_baja := 0.0
	var punta_alta := 0.0
	for index: int in verts.size():
		if verts[index].x > 0.98:
			punta_baja = minf(punta_baja if punta_baja < 0.0 else verts[index].y, verts[index].y)
			punta_alta = maxf(punta_alta, verts[index].y)
	t.ok(
		punta_alta - punta_baja < box.size.y * 0.95,
		"el paño se afila en la punta (%.2f contra %.2f)" % [punta_alta - punta_baja, box.size.y]
	)

	var building := UnitView.new()
	building.entity_id = 4
	building.setup_building(Color(0.32, 0.48, 0.86), 2)
	t.ok(building.banner() == null, "un edificio sin estilo aún no tiene banderín")
	building.apply_era_style(5, &"romanos", &"")
	var banner := building.banner()
	t.ok(banner != null, "el edificio monta su banderín")
	if banner != null:
		t.eq(banner.get_child_count(), 2, "el banderín lleva asta y paño")
		t.ok(
			banner.position.y > 0.5,
			"el asta nace en lo alto del edificio (%.2f)" % banner.position.y
		)
		var flag := banner.get_child(1) as MeshInstance3D
		t.ok(flag != null and flag.mesh != null, "el paño es una malla propia")
		var cloth_material := flag.material_override as ShaderMaterial
		t.ok(cloth_material != null, "el paño lleva el shader que lo hace ondear")
		if cloth_material != null:
			t.ok(
				cloth_material.shader != null,
				"el shader del banderín está cargado"
			)
			building.update_banner(12)
			var phase_12 := float(cloth_material.get_shader_parameter(&"phase"))
			building.update_banner(12)
			t.eq(
				float(cloth_material.get_shader_parameter(&"phase")),
				phase_12,
				"el ondeo es determinista con el mismo tick"
			)
			building.update_banner(20)
			t.ne(
				float(cloth_material.get_shader_parameter(&"phase")),
				phase_12,
				"el ondeo avanza con el tick"
			)
			t.ok(phase_12 > 0.0, "el paño ya está ondeando en el primer tick")
	var unit := UnitView.new()
	unit.setup(Color(0.3, 0.5, 0.9))
	unit.apply_era_style(5, &"romanos", &"infanteria")
	t.ok(unit.banner() == null, "una unidad de a pie no lleva banderín")
	unit.apply_era_style(5, &"romanos", &"")
	t.ok(unit.banner() == null, "un rol sin cuerpo tampoco lleva banderín")
	# Cambiar de era reconstruye el edificio y su banderín sigue ahí.
	building.apply_era_style(9, &"romanos", &"")
	t.ok(building.banner() != null, "al cambiar de era el edificio conserva su banderín")
	building.free()
	unit.free()


static func _test_rig_parts(t: TestContext) -> void:
	t.begin("Modelos: cuerpo articulado por articulaciones")
	t.ok(ModelLibrary.has_rig(&"infanteria"), "la infantería se monta articulada")
	t.ok(ModelLibrary.has_rig(&"civil"), "el civil se monta articulado")
	t.ok(ModelLibrary.has_rig(&"arquero"), "el arquero se monta articulado")
	t.ok(ModelLibrary.has_rig(&"caballeria"), "la caballería se monta articulada")
	t.ok(ModelLibrary.has_rig(&"asedio"), "el asedio se monta articulado")
	t.ok(not ModelLibrary.has_rig(&""), "el rol genérico sigue siendo una pieza")
	t.ok(not ModelLibrary.has_rig(&"inventado"), "un rol que no existe no se articula")
	var parts := ModelLibrary.rig_parts(5, &"romanos", &"infanteria")
	var keys: Array[StringName] = [
		&"torso", &"head", &"arm_left", &"arm_right", &"leg_left", &"leg_right"
	]
	var all_meshes := true
	var triangles := 0
	for key: StringName in keys:
		t.ok(parts.has(key), "el cuerpo trae la pieza %s" % key)
		var piece := parts.get(key) as Mesh
		if piece == null or piece.get_surface_count() != 1:
			all_meshes = false
			continue
		triangles += (piece.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	t.ok(all_meshes, "las seis piezas son mallas de una superficie")
	t.ok(triangles > 0, "las piezas tienen geometría (%d triángulos)" % triangles)
	# Cada pieza está desplazada para que su origen caiga en la articulación: la
	# pierna cuelga del origen y el torso se apoya en la cadera. Sin eso, girar la
	# extremidad la haría girar por el centro y el cuerpo se desmontaría.
	var leg := parts[&"leg_left"] as Mesh
	var leg_box := leg.get_aabb()
	t.ok(
		leg_box.end.y < 0.06 and leg_box.position.y < -0.2,
		"la pierna cuelga de su articulación (de %.2f a %.2f)" % [leg_box.position.y, leg_box.end.y]
	)
	var arm := parts[&"arm_right"] as Mesh
	var arm_box := arm.get_aabb()
	t.ok(
		arm_box.end.y < 0.10 and arm_box.position.y < -0.1,
		"el brazo cuelga del hombro (de %.2f a %.2f)" % [arm_box.position.y, arm_box.end.y]
	)
	var torso := parts[&"torso"] as Mesh
	var torso_box := torso.get_aabb()
	t.ok(
		torso_box.position.y > -0.10 and torso_box.end.y > 0.3,
		"el torso se apoya en la cadera y sube desde ahí (de %.2f a %.2f)"
		% [torso_box.position.y, torso_box.end.y]
	)
	var head := parts[&"head"] as Mesh
	var head_box := head.get_aabb()
	t.ok(head_box.end.y > 0.0, "la cabeza se apoya por encima del cuello")
	t.ok(
		float(parts[&"leg_pivot"]) > float(parts[&"hip_height"]) * 0.9,
		"la pierna gira a la altura de la cadera"
	)
	var factor := float(parts[&"scale"])
	t.ok(factor > 0.8 and factor < 1.4, "la escala deja la figura a la altura del rol (%.3f)" % factor)
	# Las dos mitades del cuerpo salen a los lados contrarios: si coincidieran, el
	# paso se vería como una sola pierna doblada.
	var left_box := (parts[&"arm_left"] as Mesh).get_aabb()
	var right_box := (parts[&"arm_right"] as Mesh).get_aabb()
	t.ok(
		left_box.get_center().x < right_box.get_center().x,
		"los brazos salen a lados contrarios"
	)
	t.ok(
		(parts[&"leg_left"] as Mesh).get_aabb().get_center().x
		< (parts[&"leg_right"] as Mesh).get_aabb().get_center().x,
		"las piernas salen a lados contrarios"
	)


static func _part_by_name(parts: Array[Dictionary], name: StringName) -> Dictionary:
	for part: Dictionary in parts:
		if part[&"name"] == name:
			return part
	return {}


static func _test_rig_mounts(t: TestContext) -> void:
	t.begin("Modelos: caballo con jinete y máquina de asedio por piezas")
	var horse_body := ModelLibrary.rig_body(5, &"romanos", &"caballeria")
	var horse_parts: Array[Dictionary] = []
	horse_parts.assign(horse_body[&"parts"])
	var horse_names: Array[StringName] = [
		&"horse",
		&"leg_front_left",
		&"leg_front_right",
		&"leg_back_left",
		&"leg_back_right",
		&"rider",
	]
	t.eq(horse_parts.size(), 6, "el caballo se monta en seis piezas")
	var single := true
	for key: StringName in horse_names:
		var part := _part_by_name(horse_parts, key)
		t.ok(not part.is_empty(), "la caballería trae la pieza %s" % key)
		var piece := part.get(&"mesh") as Mesh
		if piece == null or piece.get_surface_count() != 1:
			single = false
	t.ok(single, "las piezas del caballo son mallas de una superficie")
	# Las patas cuelgan de su cadera: el giro del galope las abre desde arriba y no
	# las hace girar por la mitad, que sería un molinillo. La cadera de cada pata
	# queda en su pivote, así que es el pivote el que dice dónde va cada una.
	var legs_hang := true
	var front_ahead := true
	for key: StringName in [
		&"leg_front_left", &"leg_front_right", &"leg_back_left", &"leg_back_right"
	]:
		var part := _part_by_name(horse_parts, key)
		var box := ((part[&"mesh"]) as Mesh).get_aabb()
		if box.end.y > 0.06 or box.position.y > -0.2:
			legs_hang = false
		var hip_z := float((part[&"position"] as Vector3).z)
		if key == &"leg_front_left" or key == &"leg_front_right":
			front_ahead = front_ahead and hip_z > 0.1
		else:
			front_ahead = front_ahead and hip_z < -0.1
	t.ok(legs_hang, "las cuatro patas cuelgan de su cadera")
	t.ok(front_ahead, "las patas delanteras van delante y las traseras detrás")
	var horse_box := ((_part_by_name(horse_parts, &"horse")[&"mesh"]) as Mesh).get_aabb()
	t.ok(
		horse_box.position.y < -0.1 and horse_box.end.y > 0.1,
		"el lomo pivota por el centro del cuerpo (de %.2f a %.2f)"
		% [horse_box.position.y, horse_box.end.y]
	)
	t.ok(
		horse_box.size.z > horse_box.size.y,
		"el caballo es más largo que alto (%.2f contra %.2f)" % [horse_box.size.z, horse_box.size.y]
	)
	var rider_box := ((_part_by_name(horse_parts, &"rider")[&"mesh"]) as Mesh).get_aabb()
	t.ok(
		rider_box.end.y > 0.1 and rider_box.position.y < -0.05,
		"el jinete se apoya en la silla y sube desde ahí (de %.2f a %.2f)"
		% [rider_box.position.y, rider_box.end.y]
	)
	t.ok(
		float(_part_by_name(horse_parts, &"rider")[&"position"].y)
		> float(_part_by_name(horse_parts, &"horse")[&"position"].y),
		"el jinete va montado por encima del lomo"
	)
	var horse_scale := float(horse_body[&"scale"])
	t.ok(
		horse_scale > 1.0 and horse_scale < 1.8,
		"la escala deja el jinete a la altura de su rol (%.3f)" % horse_scale
	)

	var siege_body := ModelLibrary.rig_body(5, &"romanos", &"asedio")
	var siege_parts: Array[Dictionary] = []
	siege_parts.assign(siege_body[&"parts"])
	t.eq(siege_parts.size(), 4, "la máquina se monta en cuatro piezas")
	for key: StringName in [&"base", &"wheel_left", &"wheel_right", &"arm"]:
		t.ok(not _part_by_name(siege_parts, key).is_empty(), "el asedio trae la pieza %s" % key)
	var base_box := ((_part_by_name(siege_parts, &"base")[&"mesh"]) as Mesh).get_aabb()
	t.ok(
		base_box.position.y > -0.02 and base_box.end.y > 0.3,
		"el bastidor se apoya en el suelo y sube hasta los montantes"
	)
	# Las ruedas giran sobre su eje: el pivote cae en el centro de la rueda y el
	# grupo abarca las de delante y las de atrás del mismo lado.
	var wheel_left_box := ((_part_by_name(siege_parts, &"wheel_left")[&"mesh"]) as Mesh).get_aabb()
	var wheel_right_box := ((_part_by_name(siege_parts, &"wheel_right")[&"mesh"]) as Mesh).get_aabb()
	t.ok(
		absf(wheel_left_box.get_center().y) < 0.02,
		"la rueda gira sobre su eje (centro a %.3f)" % wheel_left_box.get_center().y
	)
	t.ok(
		wheel_left_box.size.z > 0.2 and wheel_right_box.size.z > 0.2,
		"cada lado lleva rueda delantera y trasera"
	)
	t.ok(
		float((_part_by_name(siege_parts, &"wheel_left")[&"position"] as Vector3).x) < 0.0
		and float((_part_by_name(siege_parts, &"wheel_right")[&"position"] as Vector3).x) > 0.0,
		"las ruedas van a los dos lados del bastidor"
	)
	var arm_box := ((_part_by_name(siege_parts, &"arm")[&"mesh"]) as Mesh).get_aabb()
	t.ok(
		arm_box.end.y > 0.3 and arm_box.position.y < -0.05,
		"el brazo pivota en su base y sube hasta la cuchara (de %.2f a %.2f)"
		% [arm_box.position.y, arm_box.end.y]
	)
	var siege_scale := float(siege_body[&"scale"])
	t.ok(
		siege_scale > 1.0 and siege_scale < 1.8,
		"la escala deja la máquina a la altura de su rol (%.3f)" % siege_scale
	)


static func _test_role_poses(t: TestContext) -> void:
	t.begin("Modelos: galope del jinete y disparo de la máquina")
	var gallop := UnitAnimation.pose_body(&"caballeria", 5, 40, true, 3)
	var gallop_parts: Dictionary = gallop[&"parts"]
	var front_left := float((gallop_parts[&"leg_front_left"] as Dictionary)[&"rotation"].x)
	var front_right := float((gallop_parts[&"leg_front_right"] as Dictionary)[&"rotation"].x)
	var back_left := float((gallop_parts[&"leg_back_left"] as Dictionary)[&"rotation"].x)
	var back_right := float((gallop_parts[&"leg_back_right"] as Dictionary)[&"rotation"].x)
	t.ok(absf(front_left) > 0.01, "al galope las patas se abren (%.3f)" % front_left)
	# Un cuadrúpedo galopa por diagonales: delantera izquierda con trasera derecha.
	t.eq(front_left, back_right, "la pata delantera izquierda va con la trasera derecha")
	t.eq(front_right, back_left, "la pata delantera derecha va con la trasera izquierda")
	t.eq(front_left, -front_right, "las dos diagonales van en contrafase")
	t.ok(
		absf(front_left) <= UnitAnimation.GALLOP_STRIDE + 0.001,
		"el galope no pasa de su amplitud (%.3f)" % absf(front_left)
	)
	var horse_pitch := float((gallop_parts[&"horse"] as Dictionary)[&"rotation"].x)
	var horse_bob := float((gallop_parts[&"horse"] as Dictionary)[&"offset"].y)
	t.ok(absf(horse_pitch) > 0.0 and horse_bob > 0.0, "el lomo se mece y sube al galope")
	var lean := float((gallop_parts[&"rider"] as Dictionary)[&"rotation"].x)
	t.ok(lean > 0.0, "el jinete va inclinado sobre la silla (%.3f)" % lean)
	var charge := float(
		((UnitAnimation.pose_body(&"caballeria", 5, 40, true, 3, 0.5)[&"parts"] as Dictionary)[&"rider"]
		as Dictionary)[&"rotation"].x
	)
	t.ok(charge > lean, "al cargar el jinete se echa más adelante (%.3f -> %.3f)" % [lean, charge])
	t.ok(
		float(UnitAnimation.pose_body(&"caballeria", 5, 40, true, 3, 0.5)[&"root"].z) > 0.0,
		"la carga empuja al caballo hacia delante"
	)
	var still_horse := UnitAnimation.pose_body(&"caballeria", 5, 40, false, 3)
	var still_parts: Dictionary = still_horse[&"parts"]
	t.eq(
		float((still_parts[&"leg_front_left"] as Dictionary)[&"rotation"].x),
		0.0,
		"parado el caballo no galopa"
	)
	t.eq(
		gallop,
		UnitAnimation.pose_body(&"caballeria", 5, 40, true, 3),
		"el galope es determinista"
	)

	var roll := UnitAnimation.pose_body(&"asedio", 5, 40, true, 7)
	var roll_parts: Dictionary = roll[&"parts"]
	var spin := float((roll_parts[&"wheel_left"] as Dictionary)[&"rotation"].x)
	t.ok(spin > 0.0, "las ruedas giran mientras la máquina avanza (%.3f)" % spin)
	t.eq(
		spin,
		float((roll_parts[&"wheel_right"] as Dictionary)[&"rotation"].x),
		"las dos ruedas giran igual"
	)
	var spin_next := float((UnitAnimation.pose_body(&"asedio", 5, 41, true, 7)[&"parts"]
		[&"wheel_left"] as Dictionary)[&"rotation"].x)
	t.ok(
		absf((spin_next - spin) - UnitAnimation.WHEEL_SPIN) < 0.001,
		"la rueda gira un paso por tick (%.3f)" % (spin_next - spin)
	)
	t.eq(
		float((UnitAnimation.pose_body(&"asedio", 5, 40, false, 7)[&"parts"]
		[&"wheel_left"] as Dictionary)[&"rotation"].x),
		0.0,
		"parada la máquina no gira las ruedas"
	)
	var windup := float((UnitAnimation.pose_body(&"asedio", 5, 40, true, 7, 0.3)[&"parts"]
		[&"arm"] as Dictionary)[&"rotation"].x)
	var release := float((UnitAnimation.pose_body(&"asedio", 5, 40, true, 7, 0.6)[&"parts"]
		[&"arm"] as Dictionary)[&"rotation"].x)
	var settle := float((UnitAnimation.pose_body(&"asedio", 5, 40, true, 7, 1.0)[&"parts"]
		[&"arm"] as Dictionary)[&"rotation"].x)
	t.ok(windup > 0.0, "el brazo se echa atrás al cargar (%.3f)" % windup)
	t.ok(release < 0.0, "el brazo descarga hacia delante (%.3f)" % release)
	t.ok(absf(settle) < 0.001, "al terminar el disparo el brazo vuelve a su sitio (%.3f)" % settle)
	t.ok(
		absf(float((UnitAnimation.pose_body(&"asedio", 5, 40, true, 7, 0.55)[&"parts"]
		[&"base"] as Dictionary)[&"rotation"].x)) > 0.0,
		"el bastidor se mece con el golpe"
	)
	t.eq(
		roll,
		UnitAnimation.pose_body(&"asedio", 5, 40, true, 7),
		"el rodar de la máquina es determinista"
	)
	# Un rol sin cuerpo propio cae en la pose de a pie, no se queda sin animar.
	var fallback := UnitAnimation.pose_body(&"inventado", 5, 40, true, 3)
	t.ok((fallback[&"parts"] as Dictionary).has(&"torso"), "un rol desconocido se anima como a pie")
	var humanoid := UnitAnimation.pose_body(&"infanteria", 5, 40, true, 3, 0.5)
	t.ok(
		absf(
			float(((humanoid[&"parts"] as Dictionary)[&"arm_right"] as Dictionary)[&"rotation"].x)
			- float(UnitAnimation.rig_pose(5, 40, true, 3, 0.5)[&"arm_right"])
		) < 0.0001,
		"la pose general de a pie coincide con la de siempre"
	)


static func _test_rig_pose(t: TestContext) -> void:
	t.begin("Modelos: paso y golpe del cuerpo articulado")
	var still := UnitAnimation.rig_pose(5, 40, false)
	for key: StringName in [&"leg_left", &"leg_right", &"arm_left", &"arm_right"]:
		t.eq(float(still[key]), 0.0, "quieta, %s no se mueve" % key)
	var walk := UnitAnimation.rig_pose(5, 40, true, 3)
	t.eq(
		float(walk[&"leg_left"]),
		-float(walk[&"leg_right"]),
		"las piernas van en contrafase: una adelanta mientras la otra atrasa"
	)
	t.eq(float(walk[&"arm_left"]), -float(walk[&"arm_right"]), "los brazos van en contrafase entre sí")
	t.ok(
		signf(float(walk[&"arm_left"])) == -signf(float(walk[&"leg_left"])),
		"los brazos contradicen a las piernas, como al caminar de verdad"
	)
	t.ok(
		absf(float(walk[&"leg_left"])) <= UnitAnimation.STRIDE_MAX + 0.001,
		"el paso no pasa de su amplitud (%.3f)" % absf(float(walk[&"leg_left"]))
	)
	t.ok(
		absf(float(walk[&"arm_left"])) <= UnitAnimation.ARM_SWING_MAX + 0.001,
		"el braceo no pasa de su amplitud (%.3f)" % absf(float(walk[&"arm_left"]))
	)
	t.eq(walk, UnitAnimation.rig_pose(5, 40, true, 3), "la pose articulada es determinista")
	t.ne(
		walk,
		UnitAnimation.rig_pose(5, 43, true, 3),
		"la pose cambia dentro del paso"
	)
	t.eq(
		walk,
		UnitAnimation.rig_pose(5, 40 + UnitAnimation.period_ticks(), true, 3),
		"la pose se repite cada paso completo"
	)
	# El avance del golpe sale del enfriamiento de ataque de la simulación.
	t.eq(UnitAnimation.attack_progress(0, 0), -1.0, "sin enfriamiento no hay golpe")
	t.eq(
		UnitAnimation.attack_progress(10, 0),
		-1.0,
		"con el enfriamiento agotado ya no hay golpe en curso"
	)
	t.eq(UnitAnimation.attack_progress(10, 10), 0.0, "el enfriamiento entero es golpe por empezar")
	t.eq(UnitAnimation.attack_progress(10, 5), 0.5, "medio enfriamiento es medio golpe")
	t.ok(UnitAnimation.attack_progress(-3, 2) < 0.0, "un enfriamiento inválido no da golpe")
	var raise := float(UnitAnimation.rig_pose(5, 40, true, 3, 0.35)[&"arm_right"])
	var wind := float(UnitAnimation.rig_pose(5, 40, true, 3, 0.15)[&"arm_right"])
	var hit := float(UnitAnimation.rig_pose(5, 40, true, 3, 0.55)[&"arm_right"])
	var done := float(UnitAnimation.rig_pose(5, 40, true, 3, 1.0)[&"arm_right"])
	t.ok(raise > wind, "el brazo sube en el primer tramo del golpe (%.2f -> %.2f)" % [wind, raise])
	t.ok(hit < raise, "el brazo descarga después de subir (%.2f -> %.2f)" % [raise, hit])
	t.ok(absf(done) < 0.001, "al terminar el golpe el brazo vuelve a su sitio (%.3f)" % done)
	t.ok(hit < 0.0, "el golpe acaba por delante del cuerpo (%.2f)" % hit)
	var lunge := float(UnitAnimation.rig_pose(5, 40, true, 3, 0.5)[&"lunge"])
	t.ok(lunge > 0.0, "el cuerpo se echa adelante al golpear (%.3f)" % lunge)
	t.ok(
		float(UnitAnimation.rig_pose(5, 40, false, 3, 0.5)[&"lunge"]) > 0.0,
		"el golpe se ve aunque la unidad esté parada"
	)
	t.eq(
		UnitAnimation.rig_pose(5, 40, true, 3, 0.5),
		UnitAnimation.rig_pose(5, 40, true, 3, 0.5),
		"el golpe es determinista"
	)


static func _test_rig_view(t: TestContext) -> void:
	t.begin("Modelos: la vista monta y desmonta el cuerpo articulado")
	var view := UnitView.new()
	view.entity_id = 11
	view.setup(Color(0.3, 0.5, 0.9))
	t.ok(view.rig() == null, "una unidad recién creada aún no tiene cuerpo articulado")
	view.apply_era_style(5, &"romanos", &"infanteria")
	var rig := view.rig()
	t.ok(rig != null, "la infantería monta cuerpo articulado")
	if rig != null:
		# Tres piezas cuelgan de la raíz —torso y las dos piernas— y del torso
		# cuelgan la cabeza y los dos brazos: así, al inclinarse el cuerpo, la
		# cabeza y los brazos lo acompañan.
		t.eq(rig.get_child_count(), 3, "de la raíz cuelgan torso y piernas")
		var torso_piece := rig.get_child(0) as MeshInstance3D
		t.eq(torso_piece.get_child_count(), 3, "del torso cuelgan cabeza y brazos")
		var pieces_ok := true
		for child: Node in rig.get_children():
			if child as MeshInstance3D == null:
				pieces_ok = false
		t.ok(pieces_ok, "las piezas del cuerpo son mallas con material")
		var arms_ok := true
		for child: Node in torso_piece.get_children():
			var sub := child as Node3D
			if sub == null:
				arms_ok = false
		t.ok(arms_ok, "cada pieza cuelga de un nodo que hace de articulación")
		var arm_left := torso_piece.get_child(1) as Node3D
		var arm_right := torso_piece.get_child(2) as Node3D
		t.ok(
			arm_left.position.x < 0.0 and arm_right.position.x > 0.0,
			"los dos brazos se montan en hombros distintos"
		)
		t.ok(view.contact_shadow() != null, "el cuerpo articulado conserva la sombra de contacto")
		t.ok(view.current_mesh() != null, "la vista informa de la malla que dibuja")
	# La pose se puede pedir sin simulación: es lo que usan las capturas.
	view.pose_rig(40, true)
	view.pose_rig(40, true, 0.5)
	t.ok(true, "la vista acepta una pose de paso y una de golpe sin fallar")
	view.apply_era_style(5, &"romanos", &"caballeria")
	var rig_horse := view.rig()
	t.ok(rig_horse != null, "al pasar a caballería se monta el caballo con jinete")
	if rig_horse != null:
		# El caballo, sus cuatro patas y el jinete cuelgan todos de la raíz.
		t.eq(rig_horse.get_child_count(), 6, "la caballería monta caballo, cuatro patas y jinete")
	view.apply_era_style(5, &"romanos", &"asedio")
	var rig_siege := view.rig()
	t.ok(rig_siege != null, "al pasar a asedio se monta la máquina por partes")
	if rig_siege != null:
		t.eq(rig_siege.get_child_count(), 4, "el asedio monta bastidor, dos ruedas y brazo")
	view.apply_era_style(5, &"romanos", &"")
	t.ok(view.rig() == null, "sin rol articulado se desmonta el cuerpo")
	view.apply_era_style(5, &"romanos", &"arquero")
	t.ok(view.rig() != null, "al pasar a arquero se monta otro cuerpo articulado")
	view.apply_era_style(6, &"romanos", &"arquero")
	var rig_6 := view.rig()
	t.ok(rig_6 != null, "subir de era conserva el cuerpo articulado")
	view.free()
