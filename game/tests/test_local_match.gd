extends RefCounted

## Pruebas del constructor de la partida local rápida: configuración versionada,
## mundo determinista y rechazo de datos inválidos sin cerrar el juego.

static func run(t: TestContext) -> void:
	_test_build(t)
	_test_config(t)


static func _test_build(t: TestContext) -> void:
	t.begin("Partida local: mundo determinista")
	var config := LocalMatchBuilder.default_config()
	t.eq(LocalMatchBuilder.validate_config(config).size(), 0, "la configuración inicial es válida")
	var first := LocalMatchBuilder.build(config)
	var second := LocalMatchBuilder.build(config)
	t.ok(not first.is_empty(), "el constructor devuelve el mundo")
	t.ok(not second.is_empty(), "el constructor se puede repetir")
	if first.is_empty() or second.is_empty():
		return
	var state_a: GameState = first[&"state"]
	var state_b: GameState = second[&"state"]
	var map_a: MapDef = first[&"map"]
	var map_b: MapDef = second[&"map"]
	t.eq(state_a.compute_hash(), state_b.compute_hash(), "dos mundos iguales tienen el mismo hash")
	t.eq(map_a.checksum, map_b.checksum, "el mapa es idéntico")
	## 28 = 2 centros, 12 aldeanos y 14 nodos del plan local (7 por base), más 8
	## neutrales (oro y piedra por base y en el centro, ver ResourceLayout).
	t.eq(state_a.entities.size(), 36, "cada partida local coloca sus entidades iniciales")
	t.eq(state_a.players.size(), 2, "la partida local tiene dos jugadores")
	t.eq(state_a.get_player(1).get_resource(&"food"), 300, "el jugador empieza con comida")
	t.eq(state_a.get_player(2).get_resource(&"wood"), 300, "el rival también tiene recursos")

	var changed := config.duplicate()
	changed[&"seed_value"] = int(config[&"seed_value"]) + 1
	var other := LocalMatchBuilder.build(changed)
	t.ok(not other.is_empty(), "otra semilla también construye")
	if not other.is_empty():
		t.ne(
			(state_a.compute_hash()),
			((other[&"state"] as GameState).compute_hash()),
			"cambiar la semilla cambia el estado"
		)


static func _test_config(t: TestContext) -> void:
	t.begin("Partida local: configuración versionada")
	var config := LocalMatchBuilder.default_config()
	config[&"human_civ"] = &"egipcios"
	config[&"human_tech_version"] = 1
	var bytes := LocalMatchBuilder.encode_config(config)
	t.ok(not bytes.is_empty(), "la configuración válida se serializa")
	t.eq(bytes, LocalMatchBuilder.encode_config(config), "la serialización es estable")
	var decoded := LocalMatchBuilder.decode_config(bytes)
	t.eq(decoded, config, "la configuración sobrevive al viaje")
	t.eq(
		LocalMatchBuilder.encode_config(decoded),
		bytes,
		"decodificar y volver a codificar no cambia los bytes"
	)
	var first := LocalMatchBuilder.build(config)
	var second := LocalMatchBuilder.build(decoded)
	if not first.is_empty() and not second.is_empty():
		t.eq(
			(first[&"state"] as GameState).compute_hash(),
			(second[&"state"] as GameState).compute_hash(),
			"la configuración decodificada reconstruye el mismo mundo"
		)

	t.ok(LocalMatchBuilder.decode_config(PackedByteArray()).is_empty(), "los bytes vacíos se rechazan")
	t.ok(
		LocalMatchBuilder.decode_config(bytes.slice(0, bytes.size() - 1)).is_empty(),
		"la configuración truncada se rechaza"
	)
	var trailing := bytes.duplicate()
	trailing.append(1)
	t.ok(LocalMatchBuilder.decode_config(trailing).is_empty(), "los bytes sobrantes se rechazan")
	var future := bytes.duplicate()
	future[0] = 99
	t.ok(LocalMatchBuilder.decode_config(future).is_empty(), "una versión futura se rechaza")

	var repeated := config.duplicate()
	repeated[&"rival_player"] = repeated[&"human_player"]
	t.ok(
		not LocalMatchBuilder.validate_config(repeated).is_empty(),
		"dos jugadores con el mismo identificador se rechazan"
	)
	var missing_civ := config.duplicate()
	missing_civ[&"human_civ"] = &"inexistente"
	t.ok(
		not LocalMatchBuilder.validate_config(missing_civ).is_empty(),
		"una civilización inexistente se rechaza"
	)
	t.ok(
		LocalMatchBuilder.build(repeated).is_empty(),
		"una configuración inválida no construye un mundo"
	)
