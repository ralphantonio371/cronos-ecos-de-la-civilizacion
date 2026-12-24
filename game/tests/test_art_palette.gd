extends RefCounted

## Pruebas de la paleta de arte. Comprueban que cada era y cada civilización
## tienen estilo propio, que los acentos no se confunden entre sí, que el
## acento de interfaz cumple el contraste mínimo sobre los paneles y que el
## color de unidades y edificios cambia con la era y con la civilización.


static func run(t: TestContext) -> void:
	_test_eras(t)
	_test_civs(t)
	_test_ui_contrast(t)
	_test_distinctness(t)
	_test_albedo(t)
	_test_unit_style(t)


static func _test_eras(t: TestContext) -> void:
	t.begin("Paleta de arte: una entrada por era")
	t.eq(ArtPalette.ERA_STYLES.size(), EraDef.MAX_INDEX, "hay un estilo por cada una de las 15 eras")
	var complete := true
	var colors_ok := true
	var ranges_ok := true
	var lighting_ok := true
	for era: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		if not ArtPalette.has_era(era):
			complete = false
			continue
		var entry := ArtPalette.style(era)
		for key: StringName in ArtPalette.STYLE_KEYS:
			if not entry.has(key):
				complete = false
		for key: StringName in [&"primary", &"secondary", &"accent", &"sun_color"]:
			var color: Color = entry[key]
			if color.r < 0.0 or color.r > 1.0 or color.g < 0.0 or color.g > 1.0 or color.b < 0.0 or color.b > 1.0:
				colors_ok = false
		if float(entry[&"metal"]) < 0.0 or float(entry[&"metal"]) > 1.0:
			ranges_ok = false
		if float(entry[&"roughness"]) <= 0.0 or float(entry[&"roughness"]) > 1.0:
			ranges_ok = false
		if float(entry[&"sun_energy"]) <= 0.0 or float(entry[&"sun_energy"]) > 2.0:
			ranges_ok = false
		if float(entry[&"fog_density"]) < 0.0 or float(entry[&"fog_density"]) > 0.05:
			ranges_ok = false
		if not (entry[&"sun_color"] as Color).is_equal_approx(Color(1, 1, 1)):
			lighting_ok = lighting_ok and true
		else:
			lighting_ok = false
	t.ok(complete, "todas las eras tienen el estilo completo")
	t.ok(colors_ok, "todos los colores están en el rango sRGB")
	t.ok(ranges_ok, "metal, rugosidad, energía solar y niebla están en rango")
	t.ok(lighting_ok, "cada era define un color de sol propio y no blanco puro")
	t.eq(ArtPalette.style(1)[&"primary"], ArtPalette.ERA_STYLES[1][&"primary"], "el estilo de una era se lee de la tabla")
	var copy := ArtPalette.style(1)
	copy[&"primary"] = Color(1, 1, 1)
	t.ne(
		ArtPalette.style(1)[&"primary"],
		Color(1, 1, 1),
		"modificar la copia no altera la tabla compartida"
	)


static func _test_civs(t: TestContext) -> void:
	t.begin("Paleta de arte: una entrada por civilización")
	var civ_ids: Array = GameData.civilizations().keys()
	t.eq(civ_ids.size(), 24, "el catálogo tiene 24 civilizaciones")
	t.eq(
		ArtPalette.CIV_ACCENTS.size(),
		civ_ids.size(),
		"hay exactamente un acento por civilización"
	)
	var missing: Array[String] = []
	for civ_id: StringName in civ_ids:
		if not ArtPalette.has_civ(civ_id):
			missing.append(String(civ_id))
	t.ok(missing.is_empty(), "no falta el acento de ninguna civilización: %s" % str(missing))
	var orphan: Array[String] = []
	for civ_id: StringName in ArtPalette.CIV_ACCENTS.keys():
		if not civ_ids.has(civ_id):
			orphan.append(String(civ_id))
	t.ok(orphan.is_empty(), "no sobra ningún acento sin civilización: %s" % str(orphan))


static func _test_ui_contrast(t: TestContext) -> void:
	t.begin("Paleta de arte: el acento de interfaz cumple contraste")
	var worst := 99.0
	var worst_era := 0
	var worst_hue := 0.0
	var worst_hue_era := 0
	for era: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		var accent := ArtPalette.ui_accent(era)
		var ratio := ArtPalette.contrast_ratio(accent, ArtPalette.CARD_COLOR)
		t.ok(
			ratio >= ArtPalette.MIN_CONTRAST,
			"la era %d alcanza el contraste mínimo (%.2f:1)" % [era, ratio]
		)
		t.ok(
			ArtPalette.contrast_ratio(accent, ArtPalette.PANEL_COLOR) >= ArtPalette.MIN_CONTRAST,
			"la era %d también se lee sobre el panel oscuro" % era
		)
		if ratio < worst:
			worst = ratio
			worst_era = era
		var hue := ArtPalette.hue_distance_degrees(accent, ArtPalette.style(era)[&"accent"])
		if hue > worst_hue:
			worst_hue = hue
			worst_hue_era = era
		t.ok(
			hue <= ArtPalette.MAX_HUE_SHIFT_DEGREES,
			"la era %d conserva su tono al aclararse (%.1f°)" % [era, hue]
		)
	print(
		"  peor contraste de acento: %.2f:1 en la era %d | mayor desvío de tono: %.1f° en la era %d"
		% [worst, worst_era, worst_hue, worst_hue_era]
	)
	t.eq(ArtPalette.ui_accent(5), ArtPalette.ui_accent(5), "el acento de interfaz es determinista")


static func _test_distinctness(t: TestContext) -> void:
	t.begin("Paleta de arte: acentos distinguibles")
	var era_keys: Array = ArtPalette.ERA_STYLES.keys()
	era_keys.sort()
	var min_era := 99.0
	var min_pair := ""
	for i: int in era_keys.size():
		for j: int in range(i + 1, era_keys.size()):
			var a: Color = ArtPalette.ERA_STYLES[era_keys[i]][&"accent"]
			var b: Color = ArtPalette.ERA_STYLES[era_keys[j]][&"accent"]
			var distance := ArtPalette.color_distance(a, b)
			if distance < min_era:
				min_era = distance
				min_pair = "%d-%d" % [era_keys[i], era_keys[j]]
	t.ok(min_era >= 0.05, "los acentos de era no se confunden (mínimo %.3f en %s)" % [min_era, min_pair])
	var civ_keys: Array = ArtPalette.CIV_ACCENTS.keys()
	var min_civ := 99.0
	var min_civ_pair := ""
	for i: int in civ_keys.size():
		for j: int in range(i + 1, civ_keys.size()):
			var distance := ArtPalette.color_distance(
				ArtPalette.CIV_ACCENTS[civ_keys[i]],
				ArtPalette.CIV_ACCENTS[civ_keys[j]]
			)
			if distance < min_civ:
				min_civ = distance
				min_civ_pair = "%s-%s" % [civ_keys[i], civ_keys[j]]
	t.ok(
		min_civ >= 0.05,
		"los acentos de civilización no se confunden (mínimo %.3f en %s)" % [min_civ, min_civ_pair]
	)
	print("  distancia mínima entre acentos de era: %.3f (%s)" % [min_era, min_pair])
	print("  distancia mínima entre acentos de civilización: %.3f (%s)" % [min_civ, min_civ_pair])


static func _test_albedo(t: TestContext) -> void:
	t.begin("Paleta de arte: unidades y edificios por era y civilización")
	var distinct_eras := true
	var previous := Color(0, 0, 0)
	for era: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		var albedo := ArtPalette.unit_albedo(era, &"romanos")
		if era > EraDef.MIN_INDEX and ArtPalette.color_distance(albedo, previous) < 0.01:
			distinct_eras = false
		previous = albedo
	t.ok(distinct_eras, "el color de unidad cambia de una era a la siguiente")
	t.ne(
		ArtPalette.unit_albedo(5, &"romanos"),
		ArtPalette.unit_albedo(5, &"griegos"),
		"en la misma era, dos civilizaciones no comparten color de unidad"
	)
	t.ne(
		ArtPalette.building_albedo(5, &"romanos"),
		ArtPalette.unit_albedo(5, &"romanos"),
		"el edificio no comparte color con la unidad de su era"
	)
	t.ok(
		ArtPalette.building_albedo(5, &"romanos").v
			< ArtPalette.style(5)[&"secondary"].v,
		"el edificio es más oscuro que el secundario de su era"
	)
	t.eq(
		ArtPalette.unit_albedo(5, &"romanos"),
		ArtPalette.unit_albedo(5, &"romanos"),
		"el color de unidad es determinista"
	)


static func _test_unit_style(t: TestContext) -> void:
	t.begin("Paleta de arte: la era tiñe la unidad sin ocultar el bando")
	var team := Color(0.30, 0.52, 0.95)
	var view := UnitView.new()
	view.setup(team)
	t.ok(view.albedo_color().is_equal_approx(team), "sin estilo, la unidad lleva su color de bando")
	view.apply_era_style(5, &"romanos")
	var styled := view.albedo_color()
	t.ok(
		ArtPalette.color_distance(styled, team) > 0.01,
		"aplicar el estilo cambia el color de la unidad"
	)
	var nearest_other := 99.0
	for other_team: int in [2, 3, 4]:
		var candidate: Color = UnitsView.TEAM_COLORS[other_team]
		nearest_other = minf(nearest_other, ArtPalette.color_distance(styled, candidate))
	t.ok(
		ArtPalette.color_distance(styled, team) < nearest_other,
		"con estilo, la unidad sigue más cerca de su bando que de otro"
	)
	view.apply_era_style(0, &"romanos")
	t.ok(
		view.albedo_color().is_equal_approx(styled),
		"una era inexistente no cambia el color ya aplicado"
	)
	var before := view.albedo_color()
	view.apply_era_style(5, &"")
	t.ok(
		ArtPalette.color_distance(view.albedo_color(), before) > 0.0,
		"sin civilización el matiz de era sigue aplicándose"
	)
	var resource := UnitView.new()
	resource.setup_resource(&"wood")
	var resource_mesh := resource.current_mesh()
	resource.apply_era_style(5, &"romanos")
	t.ok(resource.current_mesh() == resource_mesh, "el nodo de recurso conserva su modelo al aplicar el estilo de era")
	view.free()
	resource.free()
