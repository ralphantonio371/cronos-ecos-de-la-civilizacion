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

	t.begin("Localización: la pantalla de ajustes no deja textos fijos")
	var settings_keys: Array = [
		&"settings.subtitle", &"settings.section.display", &"settings.scale",
		&"settings.scale_tooltip", &"settings.colorblind", &"settings.colorblind_tooltip",
		&"settings.section.audio", &"settings.master", &"settings.music", &"settings.sfx",
		&"settings.subtitles", &"settings.subtitles_tooltip", &"settings.reset",
		&"settings.section.keys", &"settings.keys_hint", &"settings.capture",
		&"settings.save", &"settings.close_without_saving",
	]
	var missing_settings: Array = []
	for key: StringName in settings_keys:
		if not Locale.has_in("es", key) or not Locale.has_in("en", key):
			missing_settings.append(String(key))
	t.eq(missing_settings, [], "los textos fijos de la pantalla existen en los dos idiomas")
	var missing_actions: Array = []
	for action: StringName in GameSettings.DEFAULT_BINDINGS.keys():
		var action_key := StringName("settings.action.%s" % String(action))
		if not Locale.has_in("es", action_key) or not Locale.has_in("en", action_key):
			missing_actions.append(String(action_key))
	t.eq(missing_actions, [], "cada acción reasignable tiene nombre en los dos idiomas")
	var missing_teclas: Array = []
	for keycode: int in GameSettings.KEY_NAME_KEYS.keys():
		var tecla_key: StringName = GameSettings.KEY_NAME_KEYS[keycode]
		if not Locale.has_in("es", tecla_key) or not Locale.has_in("en", tecla_key):
			missing_teclas.append(String(tecla_key))
	t.eq(missing_teclas, [], "cada tecla con nombre tiene texto en los dos idiomas")
	for mode: StringName in GameSettings.COLORBLIND_MODES:
		var mode_key := &"settings.colorblind.normal" if mode == GameSettings.COLORBLIND_OFF else StringName("settings.colorblind.%s" % String(mode))
		t.ok(Locale.has_in("es", mode_key) and Locale.has_in("en", mode_key), "el modo %s tiene nombre en los dos idiomas" % String(mode))
	var status_keys: Array = [
		&"settings.status.scale", &"settings.status.language", &"settings.status.colorblind",
		&"settings.status.volumes", &"settings.status.capture_waiting",
		&"settings.status.capture_cancelled", &"settings.status.key_assigned",
		&"settings.status.key_in_use", &"settings.status.key_invalid",
		&"settings.status.reset", &"settings.status.saved", &"settings.status.save_failed",
	]
	var missing_status: Array = []
	for key: StringName in status_keys:
		if not Locale.has_in("es", key) or not Locale.has_in("en", key):
			missing_status.append(String(key))
	t.eq(missing_status, [], "los avisos de la pantalla existen en los dos idiomas")
	t.ne(
		String(Locale.STRINGS["en"][&"settings.subtitles"]),
		String(Locale.STRINGS["es"][&"settings.subtitles"]),
		"el texto de la pantalla cambia de idioma de verdad"
	)
	t.eq(Locale.t(&"settings.status.scale", [150]), "Escala aplicada: 150 %.", "el aviso de escala se formatea con el valor")
	t.eq(Locale.t(&"settings.colorblind.deuteranopia"), "Deuteranopia", "el nombre del modo daltónico se lee del catálogo")
	t.eq(Locale.set_language("en"), "en", "se puede pasar al inglés para revisar los nombres de tecla")
	t.eq(GameSettings.describe_key(KEY_LEFT), "Left", "el nombre de la tecla cambia con el idioma")
	t.eq(GameSettings.describe_key(KEY_ESCAPE), "Escape", "las teclas con nombre propio se mantienen legibles")
	t.eq(Locale.set_language("es"), "es", "se vuelve al español")
	t.eq(GameSettings.describe_key(KEY_LEFT), "Izquierda", "en español la tecla vuelve a su nombre")
