extends RefCounted

## Pruebas de los nombres de datos traducidos: unidades, edificios, eras,
## tecnologías, civilizaciones, lemas, recursos y dificultades. Comprueban que
## el español no cambia, que el inglés existe para todo y que la traducción se
## resuelve al pintar sin tocar los datos.


static func run(t: TestContext) -> void:
	_test_spanish_unchanged(t)
	_test_english(t)
	_test_coverage(t)
	_test_resources_and_difficulties(t)
	_test_screen_texts(t)


static func _test_spanish_unchanged(t: TestContext) -> void:
	t.begin("Nombres de datos: el español sigue siendo el de los datos")
	t.eq(Locale.set_language("es"), "es", "el idioma activo es el español")
	var mismatched: Array = []
	for id: StringName in GameData.units().keys():
		var unit: UnitDef = GameData.unit(id)
		if unit.localized_name() != unit.display_name:
			mismatched.append(String(id))
	t.eq(mismatched, [], "los nombres de unidad en español son los de los datos")
	for id: StringName in GameData.techs().keys():
		var tech: TechDef = GameData.tech(id)
		if tech.localized_name() != tech.display_name:
			mismatched.append(String(id))
	t.eq(mismatched, [], "los nombres de tecnología en español son los de los datos")
	for id: StringName in GameData.civilizations().keys():
		var civ: CivilizationDef = GameData.civilizations()[id]
		if civ.localized_name() != civ.display_name:
			mismatched.append(String(id))
		if civ.localized_epithet() != civ.epithet:
			mismatched.append(String(id) + ".motto")
	t.eq(mismatched, [], "los nombres y lemas de civilización en español son los de los datos")
	var era_mismatched: Array = []
	for index: int in GameData.eras().keys():
		var era: EraDef = GameData.era(index)
		if era.localized_name() != era.display_name:
			era_mismatched.append(str(index))
	t.eq(era_mismatched, [], "los nombres de era en español son los de los datos")


static func _test_english(t: TestContext) -> void:
	t.begin("Nombres de datos: el inglés se resuelve al pintar")
	t.eq(Locale.set_language("en"), "en", "se pasa al inglés")
	t.eq(GameData.unit(&"aldeano").localized_name(), "Villager", "la unidad se llama en inglés")
	t.eq(GameData.building(&"centro_urbano").localized_name(), "Town Center", "el edificio se llama en inglés")
	t.eq(GameData.era(1).localized_name(), "Paleolithic", "la primera era se llama en inglés")
	t.eq(GameData.era(15).localized_name(), "Contemporary Era", "la última era se llama en inglés")
	t.eq(GameData.tech(&"rueda").localized_name(), "Wheel", "la tecnología se llama en inglés")
	t.eq(GameData.civilizations()[&"romanos"].localized_name(), "Romans", "la civilización se llama en inglés")
	t.eq(
		GameData.civilizations()[&"romanos"].localized_epithet(),
		"The order that conquered the world",
		"el lema se traduce"
	)
	t.eq(GameData.unit(&"aldeano").display_name, "Aldeano", "los datos conservan su nombre en español")
	t.eq(Locale.set_language("es"), "es", "se vuelve al español")


static func _test_coverage(t: TestContext) -> void:
	t.begin("Nombres de datos: no falta ninguna traducción")
	var missing: Array = []
	for id: StringName in GameData.units().keys():
		var key := StringName("data.unit.%s" % String(id))
		if not Locale.has_in("es", key) or not Locale.has_in("en", key):
			missing.append(String(key))
	for id: StringName in GameData.buildings().keys():
		var key := StringName("data.building.%s" % String(id))
		if not Locale.has_in("es", key) or not Locale.has_in("en", key):
			missing.append(String(key))
	for index: int in GameData.eras().keys():
		var key := StringName("data.era.era_%d" % index)
		if not Locale.has_in("es", key) or not Locale.has_in("en", key):
			missing.append(String(key))
	for id: StringName in GameData.techs().keys():
		var key := StringName("data.tech.%s" % String(id))
		if not Locale.has_in("es", key) or not Locale.has_in("en", key):
			missing.append(String(key))
	for id: StringName in GameData.civilizations().keys():
		var key := StringName("data.civ.%s" % String(id))
		if not Locale.has_in("es", key) or not Locale.has_in("en", key):
			missing.append(String(key))
		var motto_key := StringName("data.motto.%s" % String(id))
		if not Locale.has_in("es", motto_key) or not Locale.has_in("en", motto_key):
			missing.append(String(motto_key))
	t.eq(missing, [], "todo dato visible tiene nombre y lema en los dos idiomas")
	var identical_mottos: Array = []
	for id: StringName in GameData.civilizations().keys():
		var spanish := String(Locale.STRINGS["es"][StringName("data.motto.%s" % String(id))])
		var english := String(Locale.STRINGS["en"][StringName("data.motto.%s" % String(id))])
		if spanish == english:
			identical_mottos.append(String(id))
	t.eq(identical_mottos, [], "ningún lema quedó sin traducir de verdad")


static func _test_resources_and_difficulties(t: TestContext) -> void:
	t.begin("Nombres de datos: recursos y dificultades")
	t.eq(CostReport.display_name(&"wood"), "madera", "en español el recurso se llama madera")
	t.eq(AIPlayer.difficulty_name(&"facil"), "Fácil", "en español la dificultad se llama Fácil")
	t.eq(Locale.set_language("en"), "en", "se pasa al inglés")
	t.eq(CostReport.display_name(&"wood"), "Wood", "en inglés el recurso se llama Wood")
	t.eq(CostReport.display_name(&"knowledge"), "Knowledge", "el recurso de conocimiento se traduce")
	t.eq(AIPlayer.difficulty_name(&"facil"), "Easy", "en inglés la dificultad se llama Easy")
	t.eq(AIPlayer.difficulty_name(&"legendaria"), "Legendary", "la dificultad más alta se traduce")
	t.eq(AIPlayer.difficulty_name(&"desconocida"), "Normal", "una dificultad desconocida cae en el respaldo")
	t.eq(CostReport.display_name(&"recurso_raro"), "recurso_raro", "un recurso sin traducir se muestra por su identificador")
	t.eq(Locale.set_language("es"), "es", "se vuelve al español")


static func _test_screen_texts(t: TestContext) -> void:
	t.begin("Interfaz: los textos de pantalla cambian con el idioma")
	t.eq(Locale.set_language("es"), "es", "se parte del español")
	t.eq(Locale.t(&"lobby.title"), "Sala multijugador", "el título de la sala está en español")
	t.eq(Locale.t(&"era.final"), "Era final alcanzada", "el aviso de era final está en español")
	t.eq(EraPanel.short_name(&"wood"), "M", "la abreviatura de madera es la española")
	t.eq(Locale.set_language("en"), "en", "se pasa al inglés")
	t.eq(Locale.t(&"lobby.title"), "Multiplayer room", "el título de la sala se traduce")
	t.eq(Locale.t(&"era.final"), "Final era reached", "el aviso de era final se traduce")
	t.eq(Locale.t(&"lobby.created", [27015]), "Room created on port 27015. Waiting for players.", "los avisos con datos se formatean traducidos")
	t.eq(EraPanel.short_name(&"wood"), "W", "la abreviatura de madera cambia con el idioma")
	t.eq(Locale.set_language("es"), "es", "se vuelve al español")
