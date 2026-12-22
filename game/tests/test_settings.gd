extends RefCounted

## Pruebas de los ajustes del jugador: valores por defecto, límites, teclas sin
## conflictos, paletas accesibles, guardado y carga tolerante a archivos malos.
## No tocan la simulación: son preferencias del cliente.


const TEST_DIR := "user://test_settings"


static func run(t: TestContext) -> void:
	t.begin("Ajustes: los valores por defecto son razonables")
	var settings := GameSettings.new()
	t.eq(settings.ui_scale, 1.0, "la escala empieza en uno")
	t.eq(settings.colorblind_mode, GameSettings.COLORBLIND_OFF, "el modo daltónico empieza apagado")
	t.ok(settings.subtitles, "los subtítulos vienen activados")
	t.eq(settings.master_volume, 80, "el volumen general tiene un valor medio")
	t.eq(settings.bindings.size(), GameSettings.DEFAULT_BINDINGS.size(), "todas las acciones tienen tecla")
	t.eq(int(settings.bindings[&"pause_menu"]), KEY_ESCAPE, "la pausa usa escape por defecto")
	t.eq(GameSettings.clamp_volume(-5), 0, "el volumen no baja de cero")
	t.eq(GameSettings.clamp_volume(500), 100, "el volumen no pasa de cien")
	t.eq(GameSettings.clamp_volume(45), 45, "un volumen válido se conserva")
	t.eq(GameSettings.clamp_scale(0.1), GameSettings.MIN_SCALE, "la escala mínima se respeta")
	t.eq(GameSettings.clamp_scale(9.0), GameSettings.MAX_SCALE, "la escala máxima se respeta")
	t.eq(GameSettings.clamp_scale(1.25), 1.25, "una escala intermedia se conserva")

	t.begin("Ajustes: las teclas no se pisan")
	t.eq(settings.set_binding(&"center_town", KEY_J), GameSettings.OK, "una tecla libre se acepta")
	t.eq(int(settings.bindings[&"center_town"]), KEY_J, "la tecla nueva queda guardada")
	t.eq(settings.set_binding(&"center_town", KEY_LEFT), GameSettings.ERR_KEY_IN_USE, "una tecla usada se rechaza")
	t.eq(settings.set_binding(&"no_existe", KEY_K), GameSettings.ERR_UNKNOWN_ACTION, "una acción desconocida se rechaza")
	t.eq(settings.set_binding(&"center_town", 0), GameSettings.ERR_INVALID_KEY, "una tecla nula se rechaza")
	t.eq(settings.set_binding(&"center_town", KEY_H), GameSettings.OK, "volver a su tecla original se acepta")
	t.ok(not GameSettings.describe_key(KEY_ESCAPE).is_empty(), "la tecla tiene nombre legible")
	t.ok(not GameSettings.describe_key(999999).is_empty(), "una tecla sin nombre también se describe")

	t.begin("Ajustes: las paletas accesibles son distintas")
	var normal := GameSettings.palette(&"ninguno")
	t.eq(normal.size(), 6, "la paleta normal tiene seis papeles")
	for mode: StringName in GameSettings.COLORBLIND_MODES:
		var palette := GameSettings.palette(mode)
		t.eq(palette.size(), 6, "el modo %s tiene seis papeles" % mode)
		t.ok(palette[&"ok"] != palette[&"danger"], "en %s el éxito y el peligro se distinguen" % mode)
		t.ok(palette[&"ally"] != palette[&"enemy"], "en %s el aliado y el enemigo se distinguen" % mode)
	t.ok(GameSettings.palette(&"deuteranopia")[&"danger"] != normal[&"danger"], "deuteranopia cambia el rojo")
	t.eq(GameSettings.palette(&"inventado").size(), 6, "un modo desconocido cae en el normal")
	var copy := GameSettings.palette(&"ninguno")
	copy[&"ok"] = Color.BLACK
	t.ok(GameSettings.palette(&"ninguno")[&"ok"] != Color.BLACK, "la paleta devuelta es una copia")

	t.begin("Ajustes: guardar y cargar conserva lo elegido")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEST_DIR))
	var path := TEST_DIR.path_join("settings.cfg")
	settings.ui_scale = 1.5
	settings.colorblind_mode = &"deuteranopia"
	settings.subtitles = false
	settings.master_volume = 55
	settings.music_volume = 0
	settings.sfx_volume = 100
	settings.set_binding(&"idle_villager", KEY_I)
	t.ok(settings.save_to(path), "los ajustes se guardan")
	var loaded := GameSettings.new()
	t.ok(loaded.load_from(path), "los ajustes se cargan")
	t.eq(loaded.ui_scale, 1.5, "la escala se conserva")
	t.eq(loaded.colorblind_mode, &"deuteranopia", "el modo daltónico se conserva")
	t.eq(loaded.subtitles, false, "los subtítulos se conservan")
	t.eq(loaded.master_volume, 55, "el volumen general se conserva")
	t.eq(loaded.music_volume, 0, "el silencio se conserva")
	t.eq(loaded.sfx_volume, 100, "el volumen máximo se conserva")
	t.eq(int(loaded.bindings[&"idle_villager"]), KEY_I, "la tecla reasignada se conserva")
	t.eq(loaded.to_dictionary()[&"colorblind_mode"], "deuteranopia", "el resumen informa del modo")

	t.begin("Ajustes: un archivo malo no rompe nada")
	var missing := GameSettings.new()
	t.eq(missing.load_from(TEST_DIR.path_join("no_existe.cfg")), false, "un archivo inexistente se rechaza")
	t.eq(missing.ui_scale, 1.0, "sin archivo quedan los valores por defecto")
	var corrupted_path := TEST_DIR.path_join("corrupto.cfg")
	var corrupted := ConfigFile.new()
	corrupted.set_value("video", "ui_scale", 99.0)
	corrupted.set_value("video", "colorblind_mode", "inventado")
	corrupted.set_value("audio", "master_volume", 900)
	corrupted.set_value("audio", "music_volume", -20)
	corrupted.set_value("teclas", "select", KEY_LEFT)
	t.ok(corrupted.save(corrupted_path) == OK, "se puede escribir el archivo corrupto")
	var repaired := GameSettings.new()
	t.ok(repaired.load_from(corrupted_path), "un archivo con valores fuera de rango se carga igual")
	t.eq(repaired.ui_scale, GameSettings.MAX_SCALE, "la escala exagerada se acota")
	t.eq(repaired.colorblind_mode, GameSettings.COLORBLIND_OFF, "un modo desconocido cae en normal")
	t.eq(repaired.master_volume, 100, "el volumen exagerado se acota")
	t.eq(repaired.music_volume, 0, "el volumen negativo se acota")
	t.eq(int(repaired.bindings[&"select"]), int(GameSettings.DEFAULT_BINDINGS[&"select"]), "una tecla en conflicto vuelve a su valor")
	t.eq(int(repaired.bindings[&"camera_left"]), KEY_LEFT, "la tecla original conserva su dueño")
	t.eq(GameSettings.new().save_to("user://sin_carpeta/ajustes.cfg"), false, "guardar sin carpeta falla sin romper")

	t.begin("Ajustes: aplicar escribe las teclas en el mapa de entrada")
	settings.apply_bindings()
	t.ok(InputMap.has_action(&"idle_villager"), "la acción existe en el mapa")
	var events := InputMap.action_get_events(&"idle_villager")
	t.eq(events.size(), 1, "la acción tiene una sola tecla, sin duplicados")
	if events.size() == 1:
		t.eq((events[0] as InputEventKey).physical_keycode, KEY_I, "la tecla aplicada es la elegida")
	settings.apply_bindings()
	t.eq(InputMap.action_get_events(&"idle_villager").size(), 1, "aplicar dos veces no acumula teclas")
	InputActions.register_all()
	GameSettings.new().apply_bindings()
	t.eq(InputMap.action_get_events(&"camera_left").size(), 1, "los valores por defecto dejan una tecla por acción")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(corrupted_path))
