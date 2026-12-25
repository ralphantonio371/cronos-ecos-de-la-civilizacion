class_name GameSettings
extends RefCounted

## Ajustes del jugador: escala de interfaz, accesibilidad visual, subtítulos,
## volúmenes y teclas. Se guardan en `user://settings.cfg`. Nada de esto entra en
## la simulación: son preferencias del cliente y no cambian el estado de la
## partida ni el determinismo.

const FILE_PATH: String = "user://settings.cfg"
const MIN_SCALE: float = 0.75
const MAX_SCALE: float = 2.0
const COLORBLIND_OFF: StringName = &"ninguno"
const COLORBLIND_MODES := [&"ninguno", &"deuteranopia", &"protanopia", &"tritanopia"]
const GRAPHICS_PRESET_DEFAULT: StringName = &"medium"
const GRAPHICS_PRESETS := [&"low", &"medium", &"high", &"ultra"]
const WINDOW_MODE_DEFAULT: StringName = &"windowed"
const WINDOW_MODES := [&"windowed", &"borderless", &"fullscreen"]
const RESOLUTION_DEFAULT: Vector2i = Vector2i(1920, 1080)
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

## Teclas por defecto de cada acción reasignable. El orden importa para la
## interfaz: se muestra tal cual.
const DEFAULT_BINDINGS := {
	&"camera_left": KEY_LEFT,
	&"camera_right": KEY_RIGHT,
	&"camera_up": KEY_UP,
	&"camera_down": KEY_DOWN,
	&"select": KEY_ENTER,
	&"command": KEY_SPACE,
	&"center_town": KEY_H,
	&"idle_villager": KEY_PERIOD,
	&"mark": KEY_G,
	&"advance_era": KEY_F4,
	&"network_diagnostics": KEY_F9,
	&"pause_menu": KEY_ESCAPE,
}

## Paletas accesibles. Cada modo mantiene el significado de los colores pero
## separa los tonos que se confunden entre sí; el modo normal es el habitual.
const PALETTES := {
	&"ninguno": {
		&"ok": Color(0.62, 0.88, 0.66),
		&"warn": Color(0.96, 0.78, 0.48),
		&"danger": Color(0.92, 0.42, 0.38),
		&"info": Color(0.58, 0.76, 0.94),
		&"ally": Color(0.48, 0.72, 0.98),
		&"enemy": Color(0.94, 0.44, 0.36),
	},
	&"deuteranopia": {
		&"ok": Color(0.56, 0.82, 0.96),
		&"warn": Color(0.98, 0.80, 0.35),
		&"danger": Color(0.86, 0.44, 0.72),
		&"info": Color(0.70, 0.86, 0.98),
		&"ally": Color(0.30, 0.66, 0.98),
		&"enemy": Color(0.90, 0.36, 0.62),
	},
	&"protanopia": {
		&"ok": Color(0.52, 0.80, 0.98),
		&"warn": Color(0.99, 0.84, 0.40),
		&"danger": Color(0.82, 0.40, 0.78),
		&"info": Color(0.74, 0.88, 0.98),
		&"ally": Color(0.28, 0.62, 0.96),
		&"enemy": Color(0.86, 0.32, 0.68),
	},
	&"tritanopia": {
		&"ok": Color(0.62, 0.90, 0.72),
		&"warn": Color(0.98, 0.66, 0.62),
		&"danger": Color(0.94, 0.40, 0.44),
		&"info": Color(0.64, 0.86, 0.96),
		&"ally": Color(0.42, 0.74, 0.90),
		&"enemy": Color(0.92, 0.30, 0.40),
	},
}

const OK: int = 0
const ERR_UNKNOWN_ACTION: int = -1
const ERR_KEY_IN_USE: int = -2
const ERR_INVALID_KEY: int = -3

## Modo daltónico vigente para toda la aplicación. Las pantallas lo consultan al
## dibujar, así que se guarda lo último aplicado y no lo que tenga abierto la
## pantalla de ajustes, que puede estar a medio editar.
static var _active_colorblind_mode: StringName = COLORBLIND_OFF
static var _active_graphics_preset: StringName = GRAPHICS_PRESET_DEFAULT

var ui_scale: float = 1.0
var colorblind_mode: StringName = COLORBLIND_OFF
var graphics_preset: StringName = GRAPHICS_PRESET_DEFAULT
var window_mode: StringName = WINDOW_MODE_DEFAULT
var resolution: Vector2i = RESOLUTION_DEFAULT
var subtitles: bool = true
var master_volume: int = 80
var music_volume: int = 70
var sfx_volume: int = 80
var language: String = Locale.DEFAULT_LANGUAGE
var bindings: Dictionary = {}


## Carga los ajustes guardados de este equipo y los aplica al árbol activo.
## Devuelve los ajustes aplicados para que la interfaz pueda mostrarlos.
static func apply_saved(path: String = FILE_PATH) -> GameSettings:
	var settings := GameSettings.new()
	settings.load_from(path)
	settings.apply()
	return settings


func _init() -> void:
	reset()


func reset() -> void:
	ui_scale = 1.0
	colorblind_mode = COLORBLIND_OFF
	graphics_preset = GRAPHICS_PRESET_DEFAULT
	window_mode = WINDOW_MODE_DEFAULT
	resolution = RESOLUTION_DEFAULT
	subtitles = true
	master_volume = 80
	music_volume = 70
	sfx_volume = 80
	language = Locale.DEFAULT_LANGUAGE
	bindings = DEFAULT_BINDINGS.duplicate()


static func clamp_volume(value: int) -> int:
	return clampi(value, 0, 100)


static func clamp_scale(value: float) -> float:
	return clampf(value, MIN_SCALE, MAX_SCALE)


func apply() -> void:
	## Aplica lo que tiene efecto inmediato: escala de interfaz, volúmenes y
	## teclas. El modo daltónico lo consulta cada pantalla al dibujar.
	var window := Engine.get_main_loop() as SceneTree
	if window != null and window.root != null:
		window.root.content_scale_factor = ui_scale
	_apply_volume(&"Master", master_volume)
	_apply_volume(&"Music", music_volume)
	_apply_volume(&"SFX", sfx_volume)
	Locale.set_language(language)
	_active_colorblind_mode = colorblind_mode
	_active_graphics_preset = graphics_preset
	apply_bindings()
	_apply_display()


func _apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	match window_mode:
		&"fullscreen":
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		&"borderless":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			DisplayServer.window_set_size(resolution)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_size(resolution)


func _apply_volume(bus_name: StringName, value: int) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	if value <= 0:
		AudioServer.set_bus_mute(index, true)
		return
	AudioServer.set_bus_mute(index, false)
	AudioServer.set_bus_volume_db(index, linear_to_db(float(value) / 100.0))


func apply_bindings() -> void:
	## Reemplaza los eventos de cada acción reasignable. Se borran antes para no
	## acumular teclas viejas cada vez que se aplican los ajustes.
	for action: StringName in bindings.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var event := InputEventKey.new()
		event.physical_keycode = int(bindings[action])
		InputMap.action_add_event(action, event)


func set_binding(action: StringName, keycode: int) -> int:
	## Cambia una tecla. Rechaza acciones desconocidas, teclas nulas y teclas ya
	## usadas por otra acción, para que no queden dos órdenes con la misma tecla.
	if not bindings.has(action):
		return ERR_UNKNOWN_ACTION
	if keycode <= 0:
		return ERR_INVALID_KEY
	for other: StringName in bindings.keys():
		if other != action and int(bindings[other]) == keycode:
			return ERR_KEY_IN_USE
	bindings[action] = keycode
	return OK


## Claves del catálogo para el nombre de cada tecla. Se guardan las claves y no
## los textos para que el nombre cambie con el idioma de la interfaz.
const KEY_NAME_KEYS := {
	KEY_LEFT: &"keys.left",
	KEY_RIGHT: &"keys.right",
	KEY_UP: &"keys.up",
	KEY_DOWN: &"keys.down",
	KEY_ENTER: &"keys.enter",
	KEY_SPACE: &"keys.space",
	KEY_ESCAPE: &"keys.escape",
	KEY_PERIOD: &"keys.period",
	KEY_TAB: &"keys.tab",
	KEY_BACKSPACE: &"keys.backspace",
}


static func describe_key(keycode: int) -> String:
	## Nombre legible de una tecla para la interfaz. Las teclas sin nombre se
	## muestran por su código para no dejar huecos.
	var locale_key: StringName = KEY_NAME_KEYS.get(keycode, &"")
	if locale_key != &"" and Locale.has(locale_key):
		return Locale.t(locale_key)
	var text := OS.get_keycode_string(keycode)
	if text.is_empty():
		return Locale.t(&"keys.unnamed", [keycode])
	return text


static func active_colorblind_mode() -> StringName:
	## Modo daltónico que deben usar las pantallas. Sin ajustes aplicados es el
	## normal, que es el mismo valor por defecto de los ajustes.
	return _active_colorblind_mode


static func active_graphics_preset() -> StringName:
	return _active_graphics_preset


static func graphics_preset_index(preset_name: StringName = _active_graphics_preset) -> int:
	var idx := GRAPHICS_PRESETS.find(preset_name)
	return idx if idx >= 0 else 1


static func format_resolution(res: Vector2i) -> String:
	return "%dx%d" % [res.x, res.y]


static func parse_resolution(text: String) -> Vector2i:
	var parts := text.to_lower().split("x")
	if parts.size() != 2:
		return RESOLUTION_DEFAULT
	var w := int(parts[0].strip_edges())
	var h := int(parts[1].strip_edges())
	if w < 640 or h < 360:
		return RESOLUTION_DEFAULT
	return Vector2i(w, h)


static func palette(mode: StringName) -> Dictionary:
	return (PALETTES.get(mode, PALETTES[COLORBLIND_OFF]) as Dictionary).duplicate()


func to_dictionary() -> Dictionary:
	var key_names := {}
	for action: StringName in bindings.keys():
		key_names[String(action)] = int(bindings[action])
	return {
		&"ui_scale": ui_scale,
		&"colorblind_mode": String(colorblind_mode),
		&"graphics_preset": String(graphics_preset),
		&"window_mode": String(window_mode),
		&"resolution": format_resolution(resolution),
		&"subtitles": subtitles,
		&"master_volume": master_volume,
		&"music_volume": music_volume,
		&"sfx_volume": sfx_volume,
		&"language": language,
		&"bindings": key_names,
	}


func save_to(path: String = FILE_PATH) -> bool:
	var config := ConfigFile.new()
	config.set_value("video", "ui_scale", ui_scale)
	config.set_value("video", "colorblind_mode", String(colorblind_mode))
	config.set_value("video", "graphics_preset", String(graphics_preset))
	config.set_value("video", "window_mode", String(window_mode))
	config.set_value("video", "resolution", format_resolution(resolution))
	config.set_value("audio", "subtitles", subtitles)
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("interfaz", "language", language)
	for action: StringName in bindings.keys():
		config.set_value("teclas", String(action), int(bindings[action]))
	return config.save(path) == OK


func load_from(path: String = FILE_PATH) -> bool:
	## Carga sin confiar en el archivo: cualquier valor fuera de rango se acota y
	## cualquier tecla inválida se queda con la de por defecto.
	reset()
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return false
	ui_scale = clamp_scale(float(config.get_value("video", "ui_scale", ui_scale)))
	var mode := StringName(config.get_value("video", "colorblind_mode", String(colorblind_mode)))
	colorblind_mode = mode if COLORBLIND_MODES.has(mode) else COLORBLIND_OFF
	var preset := StringName(config.get_value("video", "graphics_preset", String(graphics_preset)))
	graphics_preset = preset if GRAPHICS_PRESETS.has(preset) else GRAPHICS_PRESET_DEFAULT
	var mode_w := StringName(config.get_value("video", "window_mode", String(window_mode)))
	window_mode = mode_w if WINDOW_MODES.has(mode_w) else WINDOW_MODE_DEFAULT
	var raw_res := String(config.get_value("video", "resolution", format_resolution(resolution)))
	resolution = parse_resolution(raw_res)
	subtitles = bool(config.get_value("audio", "subtitles", subtitles))
	master_volume = clamp_volume(int(config.get_value("audio", "master_volume", master_volume)))
	music_volume = clamp_volume(int(config.get_value("audio", "music_volume", music_volume)))
	sfx_volume = clamp_volume(int(config.get_value("audio", "sfx_volume", sfx_volume)))
	var saved_language := String(config.get_value("interfaz", "language", language))
	language = saved_language if Locale.is_supported(saved_language) else Locale.DEFAULT_LANGUAGE
	var loaded := {}
	for action: StringName in DEFAULT_BINDINGS.keys():
		var value := int(config.get_value("teclas", String(action), int(DEFAULT_BINDINGS[action])))
		if value > 0:
			loaded[action] = value
	# Se validan los conflictos del archivo: el primero gana y el resto vuelve a
	# su tecla por defecto.
	var used := {}
	for action: StringName in DEFAULT_BINDINGS.keys():
		var candidate := int(loaded.get(action, int(DEFAULT_BINDINGS[action])))
		if used.has(candidate):
			candidate = int(DEFAULT_BINDINGS[action])
		used[candidate] = true
		bindings[action] = candidate
	return true
