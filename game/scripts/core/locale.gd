class_name Locale
extends RefCounted

## Textos de la interfaz en español e inglés. Vive en `core` porque lo usan las
## pantallas y los ajustes, pero no toca la simulación: cambiar de idioma no
## altera el estado de la partida ni el determinismo. El idioma por defecto es el
## español, que es el que esperan las pruebas y los textos del juego.
##
## Las claves son estables y en inglés para que no dependan del idioma mostrado.
## Si falta una traducción se usa el español y, si tampoco existe, se devuelve la
## propia clave: así un texto sin traducir se ve, no desaparece.

const DEFAULT_LANGUAGE: String = "es"
const LANGUAGES: Array[String] = ["es", "en"]

const LANGUAGE_NAMES := {
	"es": "Español",
	"en": "English",
}

const STRINGS := {
	"es": {
		# Menú principal
		&"menu.play": "Jugar",
		&"menu.play_tooltip": "Partida local contra la máquina.",
		&"menu.multiplayer": "Multijugador",
		&"menu.multiplayer_tooltip": "Sala en red local, por IP o con servidor dedicado.",
		&"menu.settings": "Ajustes",
		&"menu.settings_tooltip": "Escala, modo daltónico, audio, subtítulos y teclas.",
		&"menu.quit": "Salir",
		&"menu.quit_tooltip": "Cierra el juego.",
		&"menu.tagline": "Quince eras, civilizaciones que se extinguen y un árbol que se detiene donde la historia las dejó.",
		&"menu.version": "Versión %s",
		# Pausa
		&"pause.title": "Pausa",
		&"pause.hint": "La partida está detenida. Nada avanza mientras este menú esté abierto.",
		&"pause.resume": "Continuar",
		&"pause.settings": "Ajustes",
		&"pause.menu": "Volver al menú",
		# Conexión perdida
		&"net.disconnected.title": "Conexión perdida",
		&"net.disconnected.hint": "La partida sigue en el anfitrión. Puedes volver a entrar y recuperar tu lugar.",
		&"net.disconnected.detail": "Detalle: %s",
		&"net.reconnect": "Reconectar",
		&"net.reconnect.busy": "Reconectando…",
		&"net.reconnect.failed": "No se pudo reconectar: %s",
		&"net.back_to_lobby": "Volver a la sala",
		# Interfaz de partida
		&"hud.hint": "Clic izquierdo: seleccionar  |  Clic derecho: mover, recolectar o atacar  |  A/S/D/F: aldeano, guerrero, arquero, lancero  |  WASD: cámara  |  Rueda: zoom",
		&"hud.nothing_selected": "Nada seleccionado",
		&"hud.click_hint": "Haz clic en una unidad o edificio para ver sus datos.",
		&"hud.selection_gone": "Las unidades seleccionadas ya no están en el mapa.",
		&"hud.unit_health": "%s — %d/%d PV",
		&"hud.units_selected": "%d unidades seleccionadas",
		&"hud.population": "población %d/%d",
		# Órdenes de edificio
		&"orders.title": "Órdenes",
		&"orders.select_building": "Selecciona un edificio para ver sus órdenes",
		&"orders.no_production": "Este edificio no produce unidades",
		&"orders.produce_in": "Producir en %s",
		# Construcción
		&"build.title": "Construir",
		&"build.place_hint": "Coloca %s: clic izquierdo para construir, clic derecho para cancelar.",
		&"build.started": "Obra iniciada: %s.",
		&"build.blocked": "No se puede construir ahí: el terreno está ocupado o no es válido.",
		# Ajustes
		&"settings.title": "Ajustes",
		&"settings.language": "Idioma",
		&"settings.language_tooltip": "Idioma de los textos de la interfaz.",
		# Comunes
		&"common.accept": "Aceptar",
		&"common.cancel": "Cancelar",
		&"common.close": "Cerrar",
		&"common.back": "Volver",
	},
	"en": {
		# Main menu
		&"menu.play": "Play",
		&"menu.play_tooltip": "Local match against the machine.",
		&"menu.multiplayer": "Multiplayer",
		&"menu.multiplayer_tooltip": "Local network room, by IP or with a dedicated server.",
		&"menu.settings": "Settings",
		&"menu.settings_tooltip": "Scale, colorblind mode, audio, subtitles and keys.",
		&"menu.quit": "Quit",
		&"menu.quit_tooltip": "Closes the game.",
		&"menu.tagline": "Fifteen eras, civilizations that die out and a tree that stops where history left them.",
		&"menu.version": "Version %s",
		# Pause
		&"pause.title": "Paused",
		&"pause.hint": "The match is stopped. Nothing advances while this menu is open.",
		&"pause.resume": "Resume",
		&"pause.settings": "Settings",
		&"pause.menu": "Back to menu",
		# Connection lost
		&"net.disconnected.title": "Connection lost",
		&"net.disconnected.hint": "The match is still running on the host. You can come back and reclaim your place.",
		&"net.disconnected.detail": "Detail: %s",
		&"net.reconnect": "Reconnect",
		&"net.reconnect.busy": "Reconnecting…",
		&"net.reconnect.failed": "Could not reconnect: %s",
		&"net.back_to_lobby": "Back to lobby",
		# Match interface
		&"hud.hint": "Left click: select  |  Right click: move, gather or attack  |  A/S/D/F: villager, warrior, archer, spearman  |  WASD: camera  |  Wheel: zoom",
		&"hud.nothing_selected": "Nothing selected",
		&"hud.click_hint": "Click a unit or building to see its details.",
		&"hud.selection_gone": "The selected units are no longer on the map.",
		&"hud.unit_health": "%s — %d/%d HP",
		&"hud.units_selected": "%d units selected",
		&"hud.population": "population %d/%d",
		# Building orders
		&"orders.title": "Orders",
		&"orders.select_building": "Select a building to see its orders",
		&"orders.no_production": "This building does not produce units",
		&"orders.produce_in": "Train at %s",
		# Building
		&"build.title": "Build",
		&"build.place_hint": "Place %s: left click to build, right click to cancel.",
		&"build.started": "Construction started: %s.",
		&"build.blocked": "Cannot build there: the ground is taken or not valid.",
		# Settings
		&"settings.title": "Settings",
		&"settings.language": "Language",
		&"settings.language_tooltip": "Language of the interface texts.",
		# Common
		&"common.accept": "Accept",
		&"common.cancel": "Cancel",
		&"common.close": "Close",
		&"common.back": "Back",
	},
}

static var _language: String = DEFAULT_LANGUAGE


static func set_language(code: String) -> String:
	## Cambia el idioma activo. Un código desconocido vuelve al español en vez de
	## dejar la interfaz sin textos.
	_language = code if STRINGS.has(code) else DEFAULT_LANGUAGE
	return _language


static func language() -> String:
	return _language


static func is_supported(code: String) -> bool:
	return STRINGS.has(code)


static func t(key: StringName, args: Array = []) -> String:
	## Texto traducido de una clave. Con argumentos se formatea como plantilla,
	## igual que `%` en el resto del proyecto.
	var table: Dictionary = STRINGS.get(_language, STRINGS[DEFAULT_LANGUAGE])
	var text: String = String(table.get(key, ""))
	if text.is_empty():
		text = String((STRINGS[DEFAULT_LANGUAGE] as Dictionary).get(key, String(key)))
	if args.is_empty():
		return text
	return text % args


static func has(key: StringName) -> bool:
	return (STRINGS[DEFAULT_LANGUAGE] as Dictionary).has(key)
