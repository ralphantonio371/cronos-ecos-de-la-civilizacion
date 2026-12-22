extends RefCounted

## Pruebas de la localización: claves, idiomas, formato y paridad entre el
## español y el inglés. La paridad es lo que evita que una pantalla quede con
## textos sin traducir al cambiar de idioma.

static func run(t: TestContext) -> void:
	t.begin("Localización: idioma por defecto y catálogo")
	t.eq(Locale.language(), "es", "el idioma por defecto es el español")
	t.ok(Locale.is_supported("es") and Locale.is_supported("en"), "español e inglés están disponibles")
	t.ok(not Locale.is_supported("fr"), "un idioma no traducido no se anuncia como disponible")
	t.eq(Locale.LANGUAGES.size(), 2, "hay dos idiomas")
	t.ok(Locale.has(&"menu.play"), "la clave del botón de jugar existe")
	t.eq(Locale.t(&"menu.play"), "Jugar", "en español el botón dice Jugar")
	t.eq(Locale.t(&"pause.title"), "Pausa", "el título de la pausa está traducido")

	t.begin("Localización: cambio de idioma")
	t.eq(Locale.set_language("en"), "en", "se puede pasar al inglés")
	t.eq(Locale.language(), "en", "el idioma activo queda en inglés")
	t.eq(Locale.t(&"menu.play"), "Play", "en inglés el botón dice Play")
	t.eq(Locale.t(&"hud.nothing_selected"), "Nothing selected", "los textos del HUD cambian de idioma")
	t.eq(Locale.set_language("fr"), "es", "un idioma desconocido vuelve al español")
	t.eq(Locale.language(), "es", "el idioma activo vuelve al español")
	t.eq(Locale.t(&"menu.play"), "Jugar", "los textos vuelven al español")

	t.begin("Localización: formato y claves ausentes")
	t.eq(Locale.t(&"hud.population", [3, 10]), "población 3/10", "los argumentos se formatean")
	t.eq(Locale.t(&"hud.unit_health", ["Aldeano", 40, 50]), "Aldeano — 40/50 PV", "el nombre y la vida entran en la plantilla")
	t.eq(Locale.t(&"clave.inventada"), "clave.inventada", "una clave sin texto devuelve la clave")
	t.ok(not Locale.has(&"clave.inventada"), "una clave inventada no figura en el catálogo")

	t.begin("Localización: paridad entre idiomas")
	var spanish: Dictionary = Locale.STRINGS["es"]
	var english: Dictionary = Locale.STRINGS["en"]
	var missing_english: Array = []
	for key: StringName in spanish.keys():
		if not english.has(key):
			missing_english.append(String(key))
	t.eq(missing_english, [], "todas las claves españolas tienen inglés")
	var missing_spanish: Array = []
	for key: StringName in english.keys():
		if not spanish.has(key):
			missing_spanish.append(String(key))
	t.eq(missing_spanish, [], "no sobran claves inglesas sin español")
	t.eq(Locale.STRINGS["en"].size(), spanish.size(), "los dos idiomas tienen el mismo número de textos")
	var empty: Array = []
	for key: StringName in english.keys():
		if String(english[key]).is_empty():
			empty.append(String(key))
	t.eq(empty, [], "ningún texto inglés está vacío")
	t.eq(Locale.LANGUAGE_NAMES["es"], "Español", "el nombre del idioma español es legible")
	t.eq(Locale.LANGUAGE_NAMES["en"], "English", "el nombre del idioma inglés es legible")
