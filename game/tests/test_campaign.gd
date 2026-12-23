extends RefCounted

## Pruebas de la campaña: datos, validación, construcción determinista,
## evaluación de objetivos, prioridad de victoria y progreso guardado. No abren
## ventanas ni dependen del reloj real.

const TEST_PROGRESS := "user://test_campaign_progress.json"
const TEST_PROGRESS_CORRUPT := "user://test_campaign_progress.json.corrupt"


static func run(t: TestContext) -> void:
	_test_data(t)
	_test_tutorial(t)
	_test_validation(t)
	_test_builder(t)
	_test_runtime(t)
	_test_progress(t)
	_test_launcher(t)


static func _test_data(t: TestContext) -> void:
	t.begin("Campaña: datos válidos y ordenados")
	var missions := CampaignData.missions()
	t.eq(CampaignData.errors().size(), 0, "las misiones de campaña validan sin errores")
	t.eq(missions.size(), 8, "hay ocho misiones de campaña")
	if missions.size() < 2:
		return
	var first: CampaignMissionDef = missions[0]
	var second: CampaignMissionDef = missions[1]
	t.eq(first.id, &"primeros_pasos", "la primera misión es Primeros pasos")
	t.eq(second.id, &"valle_de_las_cosechas", "la segunda misión es El valle de las cosechas")
	t.ok(first.order < second.order, "las misiones se ordenan por su número de fase")
	t.eq(second.requires, [&"primeros_pasos"], "la segunda misión depende de la primera")
	t.eq(first.human_player_id(), 1, "la primera misión tiene un jugador humano")
	t.eq(second.human_player_id(), 1, "la segunda misión conserva el jugador humano")
	t.ok(Locale.has_in("es", first.title_key), "el título existe en español")
	t.ok(Locale.has_in("en", first.title_key), "el título existe en inglés")
	t.ok(Locale.has_in("es", second.intro_key), "la introducción existe en español")
	t.ok(Locale.has_in("en", second.intro_key), "la introducción existe en inglés")
	var expected := [&"primeros_pasos", &"valle_de_las_cosechas", &"el_paso_de_las_caravanas", &"las_minas_del_norte", &"la_puerta_de_bronce", &"la_ruta_de_las_especias", &"los_hielos_del_norte", &"la_marea_de_polvora"]
	for index: int in range(expected.size()):
		t.eq(missions[index].id, expected[index], "la misión %d conserva su orden" % index)
		if index > 0:
			t.eq(missions[index].requires, [expected[index - 1]], "la misión %d desbloquea a la siguiente" % index)


static func _test_tutorial(t: TestContext) -> void:
	t.begin("Tutorial: cinco escenarios encadenados y progreso propio")
	var missions := CampaignData.tutorial_missions()
	t.eq(CampaignData.tutorial_errors().size(), 0, "los escenarios del tutorial validan sin errores")
	t.eq(missions.size(), 5, "hay cinco escenarios de tutorial")
	if missions.size() != 5:
		return
	var expected := [
		&"tutorial_moverse",
		&"tutorial_recolectar",
		&"tutorial_construir",
		&"tutorial_combatir",
		&"tutorial_avanzar",
	]
	for index: int in range(expected.size()):
		t.eq(missions[index].id, expected[index], "el escenario %d conserva su orden" % index)
		t.eq(missions[index].mode, &"tutorial", "el escenario %d usa el catálogo de tutorial" % index)
		if index > 0:
			t.eq(missions[index].requires, [expected[index - 1]], "el escenario %d desbloquea al siguiente" % index)
	t.eq(CampaignData.missions().has(missions[0]), false, "el tutorial no contamina el catálogo de campaña")
	t.ok(CampaignData.mission(&"tutorial_moverse") != null, "la búsqueda compartida encuentra el tutorial")
	t.eq(CampaignProgress.TUTORIAL_FILE_PATH, "user://tutorial_progress.json", "el tutorial guarda un progreso separado")
	var combat := CampaignData.mission(&"tutorial_combatir")
	t.ok(combat != null, "el escenario de combate está disponible")
	if combat != null:
		var built := CampaignMatchBuilder.build(combat)
		t.ok(not built.is_empty(), "el escenario de combate se construye")
		if not built.is_empty():
			var combat_state_a: GameState = built[&"state"]
			var rebuilt := CampaignMatchBuilder.build(combat)
			var combat_state_b: GameState = rebuilt[&"state"]
			t.eq(
				combat_state_a.compute_hash(),
				combat_state_b.compute_hash(),
				"el escenario de combate es determinista"
			)
	var advance := CampaignData.mission(&"tutorial_avanzar")
	t.ok(advance != null, "el escenario de era está disponible")
	if advance != null:
		var built := CampaignMatchBuilder.build(advance)
		t.ok(not built.is_empty(), "el escenario de era se construye")
		if not built.is_empty():
			var state: GameState = built[&"state"]
			var runtime := CampaignRuntime.new(advance, 1)
			t.eq(runtime.evaluate(state), CampaignRuntime.NONE, "la era inicial no cumple el objetivo")
			state.get_player(1).era = 3
			t.eq(runtime.evaluate(state), CampaignRuntime.VICTORY, "alcanzar la era objetivo da la victoria")

	for scenario: CampaignMissionDef in CampaignData.tutorial_missions():
		var scenario_built := CampaignMatchBuilder.build(scenario)
		t.ok(not scenario_built.is_empty(), "el escenario %s se construye" % scenario.id)
		if scenario_built.is_empty():
			continue
		var scenario_state_a: GameState = scenario_built[&"state"]
		var scenario_rebuilt := CampaignMatchBuilder.build(scenario)
		t.ok(not scenario_rebuilt.is_empty(), "el escenario %s se reconstruye" % scenario.id)
		if scenario_rebuilt.is_empty():
			continue
		var scenario_state_b: GameState = scenario_rebuilt[&"state"]
		t.eq(
			scenario_state_a.compute_hash(),
			scenario_state_b.compute_hash(),
			"el escenario %s es determinista" % scenario.id
		)


static func _test_validation(t: TestContext) -> void:
	t.begin("Campaña: una definición inválida se diagnostica sin cerrar")
	var raw: Array = CampaignData.raw_missions()
	t.ok(raw.size() >= 1, "hay datos en bruto para validar")
	if raw.is_empty():
		return
	var broken: Dictionary = (raw[0] as Dictionary).duplicate(true)
	broken["title_key"] = &"campaign.clave.inexistente"
	var result := CampaignData.validate_definitions([broken])
	var errors: PackedStringArray = result[&"errors"]
	var valid: Array = result[&"missions"]
	t.ok(errors.size() >= 1, "la clave de traducción ausente produce un error")
	t.eq(valid.size(), 0, "la misión inválida no entra en el catálogo")
	var found := false
	for message: String in errors:
		if message.contains("title_key") and message.contains("campaign.clave.inexistente"):
			found = true
	t.ok(found, "el diagnóstico identifica el campo y la clave que falta")

	var orphan: Dictionary = (raw[1] as Dictionary).duplicate(true)
	orphan["requires"] = [&"mision_inexistente"]
	var orphan_result := CampaignData.validate_definitions([orphan])
	t.ok((orphan_result[&"errors"] as PackedStringArray).size() >= 1, "un prerrequisito inexistente se rechaza")


static func _test_builder(t: TestContext) -> void:
	t.begin("Campaña: el mundo inicial es determinista")
	var mission := CampaignData.mission(&"primeros_pasos")
	t.ok(mission != null, "la primera misión está disponible")
	if mission == null:
		return
	var first := CampaignMatchBuilder.build(mission)
	var second := CampaignMatchBuilder.build(mission)
	t.ok(not first.is_empty(), "la primera construcción funciona")
	t.ok(not second.is_empty(), "la segunda construcción funciona")
	if first.is_empty() or second.is_empty():
		return
	var state_a: GameState = first[&"state"]
	var state_b: GameState = second[&"state"]
	t.eq(state_a.compute_hash(), state_b.compute_hash(), "dos construcciones producen el mismo hash")
	t.eq(int(first[&"human_player"]), 1, "el constructor devuelve el jugador humano")
	var human := state_a.get_player(1)
	t.ok(human != null, "el jugador humano existe")
	if human != null:
		t.eq(human.civilization, &"mayas", "el jugador humano conserva su civilización")
		t.eq(human.era, 1, "el jugador humano empieza en su era")
		t.eq(human.get_resource(&"food"), 100, "la comida inicial viene de la misión")
		t.eq(human.get_resource(&"wood"), 80, "la madera inicial viene de la misión")
		t.eq(_count_owned(state_a, 1, true), 1, "el jugador empieza con un edificio")
		t.eq(_count_owned(state_a, 1, false), 3, "el jugador empieza con tres unidades")
	var rival := state_a.get_player(2)
	t.ok(rival != null, "el rival de la misión existe")
	t.eq(_count_owned(state_a, 2, true), 1, "el rival empieza con su centro urbano")

	var second_mission := CampaignData.mission(&"valle_de_las_cosechas")
	t.ok(second_mission != null, "la segunda misión está disponible")
	if second_mission != null:
		var second_world := CampaignMatchBuilder.build(second_mission)
		t.ok(not second_world.is_empty(), "la segunda misión también se construye")
		if not second_world.is_empty():
			var second_state: GameState = second_world[&"state"]
			t.eq(second_state.get_player(1).civilization, &"egipcios", "la segunda misión usa su civilización")

	for mission_def: CampaignMissionDef in CampaignData.missions():
		var mission_built := CampaignMatchBuilder.build(mission_def)
		t.ok(not mission_built.is_empty(), "la misión %s se construye" % mission_def.id)
		if mission_built.is_empty():
			continue
		var mission_state_a: GameState = mission_built[&"state"]
		var mission_rebuilt := CampaignMatchBuilder.build(mission_def)
		t.ok(not mission_rebuilt.is_empty(), "la misión %s se reconstruye" % mission_def.id)
		if mission_rebuilt.is_empty():
			continue
		var mission_state_b: GameState = mission_rebuilt[&"state"]
		t.eq(
			mission_state_a.compute_hash(),
			mission_state_b.compute_hash(),
			"la misión %s es determinista" % mission_def.id
		)
		var mission_runtime := CampaignRuntime.new(mission_def, mission_def.human_player_id())
		t.eq(
			mission_runtime.objective_status(mission_state_a).size(),
			mission_def.objectives.size(),
			"la misión %s expone todos sus objetivos" % mission_def.id
		)


static func _test_runtime(t: TestContext) -> void:
	t.begin("Campaña: objetivos deterministas y prioridad de victoria")
	var mission := CampaignData.mission(&"primeros_pasos")
	if mission == null:
		return
	var built := CampaignMatchBuilder.build(mission)
	var state: GameState = built[&"state"]
	var runtime := CampaignRuntime.new(mission, 1)
	t.eq(runtime.evaluate(state), CampaignRuntime.NONE, "al empezar la misión sigue en curso")
	t.ok(runtime.objective_status(state).size() == mission.objectives.size(), "el panel recibe todos los objetivos")
	_complete_economy(state, 1)
	t.eq(runtime.evaluate(state), CampaignRuntime.VICTORY, "cumplir todos los objetivos da la victoria")

	var priority_built := CampaignMatchBuilder.build(mission)
	var priority_state: GameState = priority_built[&"state"]
	var priority_runtime := CampaignRuntime.new(mission, 1)
	_complete_economy(priority_state, 1)
	_kill_town_center(priority_state, 1)
	t.eq(
		priority_runtime.evaluate(priority_state),
		CampaignRuntime.VICTORY,
		"si victoria y derrota coinciden en un tick, gana la victoria"
	)

	var defeat_built := CampaignMatchBuilder.build(mission)
	var defeat_state: GameState = defeat_built[&"state"]
	var defeat_runtime := CampaignRuntime.new(mission, 1)
	_kill_town_center(defeat_state, 1)
	t.eq(defeat_runtime.evaluate(defeat_state), CampaignRuntime.DEFEAT, "perder el centro urbano da la derrota")
	t.eq(
		defeat_runtime.defeat_reason_key,
		&"campaign.mission.primeros_pasos.defeat.center",
		"la derrota conserva el motivo localizado"
	)


static func _test_progress(t: TestContext) -> void:
	t.begin("Campaña: progreso versionado, recuperable y sin derrotas")
	_cleanup_progress()
	var missing := CampaignProgress.load_from(TEST_PROGRESS)
	t.eq(missing.completed.size(), 0, "un archivo ausente empieza vacío")
	t.eq(missing.last_error, "", "la ausencia no se considera corrupción")
	t.ok(missing.mark_completed(&"primeros_pasos"), "una victoria nueva se marca")
	t.ok(not missing.mark_completed(&"primeros_pasos"), "marcar dos veces no duplica")
	t.ok(missing.save_to(), "el progreso se guarda")
	var loaded := CampaignProgress.load_from(TEST_PROGRESS)
	t.ok(loaded.is_completed(&"primeros_pasos"), "el progreso guardado se recupera")
	t.eq(loaded.completed.size(), 1, "solo se guarda la misión completada")
	t.eq(loaded.last_error, "", "el archivo guardado se lee sin errores")
	var raw := FileAccess.open(TEST_PROGRESS, FileAccess.WRITE)
	if raw != null:
		raw.store_string("{ esto no es json")
		raw.close()
	var corrupt := CampaignProgress.load_from(TEST_PROGRESS)
	t.eq(corrupt.completed.size(), 0, "un archivo dañado no aporta misiones")
	t.ok(not corrupt.last_error.is_empty(), "el archivo dañado deja un diagnóstico")
	t.ok(FileAccess.file_exists(ProjectSettings.globalize_path(TEST_PROGRESS) + ".corrupt"), "el archivo dañado se aparta")
	_cleanup_progress()


static func _test_launcher(t: TestContext) -> void:
	t.begin("Campaña: el traspaso de misión es de un solo uso")
	CampaignLauncher.clear()
	CampaignLauncher.offer(&"primeros_pasos")
	t.ok(CampaignLauncher.has_pending(), "la selección deja la misión preparada")
	t.eq(CampaignLauncher.take(), &"primeros_pasos", "la partida recoge la misión")
	t.eq(CampaignLauncher.take(), &"", "el traspaso se consume al recogerlo")
	t.ok(not CampaignLauncher.has_pending(), "no queda una misión pendiente")


static func _complete_economy(state: GameState, player_id: int) -> void:
	var player := state.get_player(player_id)
	player.set_resource(&"food", 200)
	player.set_resource(&"wood", 100)
	var house := state.spawn_entity(
		player_id,
		&"casa",
		FixedVec2.from_ints(8, 8),
		FixedVec2.new(),
		100
	)
	house.is_building = true
	var existing := _count_units(state, player_id, &"aldeano")
	for index: int in range(existing, 5):
		state.spawn_entity(
			player_id,
			&"aldeano",
			FixedVec2.from_ints(10 + index, 10),
			FixedVec2.new(),
			40
		)


static func _kill_town_center(state: GameState, player_id: int) -> void:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id == player_id and entity.is_building and entity.type_id == &"centro_urbano":
			state.kill_entity(entity_id)
			return


static func _count_owned(state: GameState, player_id: int, buildings: bool) -> int:
	var total := 0
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id == player_id and entity.is_alive() and entity.is_building == buildings:
			total += 1
	return total


static func _count_units(state: GameState, player_id: int, unit_id: StringName) -> int:
	var total := 0
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id == player_id and entity.is_alive() and not entity.is_building and entity.type_id == unit_id:
			total += 1
	return total


static func _cleanup_progress() -> void:
	for path: String in [TEST_PROGRESS, TEST_PROGRESS_CORRUPT]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
