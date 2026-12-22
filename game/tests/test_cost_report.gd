extends RefCounted

## Pruebas del desglose de costes usado por los tooltips.


static func run(t: TestContext) -> void:
	t.begin("Costes: nombres y orden")
	t.eq(CostReport.display_name(&"wood"), "madera", "la madera se llama madera")
	t.eq(CostReport.display_name(&"food"), "comida", "la comida se llama comida")
	t.eq(CostReport.display_name(&"raro"), "raro", "un recurso desconocido conserva su clave")
	t.eq(
		CostReport.summary({&"wood": 50, &"food": 20}),
		"20 comida · 50 madera",
		"el resumen respeta el orden canónico de recursos"
	)
	t.eq(CostReport.summary({}), "", "un coste vacío no genera texto")

	t.begin("Costes: faltantes")
	var player := PlayerState.new(1)
	player.set_resource(&"wood", 30)
	player.set_resource(&"food", 100)
	t.eq(CostReport.affordable({&"wood": 20}, player), true, "alcanza la madera")
	t.eq(CostReport.affordable({&"wood": 60}, player), false, "no alcanza la madera")
	t.eq(
		int(CostReport.missing({&"wood": 60, &"gold": 5}, player)[&"wood"]),
		30,
		"calcula cuánta madera falta"
	)
	t.eq(
		int(CostReport.missing({&"wood": 60, &"gold": 5}, player)[&"gold"]),
		5,
		"calcula cuánto oro falta"
	)
	t.ok(CostReport.missing({&"food": 10}, player).is_empty(), "sin faltantes no hay huecos")
	t.eq(
		CostReport.missing_text({&"wood": 60, &"gold": 5}, player),
		"30 madera, 5 oro",
		"el texto de faltantes lista cada recurso"
	)
	t.ok(CostReport.missing({&"wood": 10}, null).is_empty(), "sin jugador no hay faltantes")

	t.begin("Costes: desglose y tooltip")
	var lines := CostReport.breakdown({&"wood": 60, &"food": 10}, player)
	var split := lines.split("\n")
	t.eq(split.size(), 2, "hay una línea por recurso")
	t.eq(split[0], "comida: 10 (tienes 100)", "la línea de comida muestra lo disponible")
	t.eq(split[1], "madera: 60 (tienes 30, faltan 30)", "la línea de madera marca el faltante")
	var tip := CostReport.tooltip({&"wood": 60}, player, "Centro urbano")
	t.ok(tip.begins_with("Centro urbano\n"), "el tooltip empieza por el encabezado")
	t.ok(tip.contains("Falta: 30 madera"), "el tooltip dice cuánto falta")
	var good := CostReport.tooltip({&"wood": 10}, player)
	t.ok(good.contains("Puedes pagarlo ahora."), "el tooltip confirma cuando alcanza")
	t.eq(CostReport.tooltip({}, player), "Puedes pagarlo ahora.", "un coste vacío siempre se paga")
	t.eq(CostReport.keys_of({&"zzz": 1, &"wood": 2}), [&"wood", &"zzz"], "los recursos raros van al final")
