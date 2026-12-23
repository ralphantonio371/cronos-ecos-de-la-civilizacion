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
		&"menu.campaign": "Campaña",
		&"menu.campaign_tooltip": "Misiones con objetivos y progreso guardado.",
		# Campaña
		&"campaign.title": "Campaña",
		&"campaign.subtitle": "Crónicas jugables con objetivos, briefing y progreso guardado.",
		&"campaign.back": "Volver al menú",
		&"campaign.no_missions": "No hay misiones válidas para mostrar.",
		&"campaign.load_warnings": "Algunas misiones no se pudieron cargar:",
		&"campaign.mission.play": "Ver introducción",
		&"campaign.mission.replay": "Repetir misión",
		&"campaign.mission.locked": "Bloqueada",
		&"campaign.mission.locked_reason": "Requiere completar: %s",
		&"campaign.mission.completed": "Completada",
		&"campaign.mission.objectives_title": "Objetivos",
		&"campaign.mission.defeat_title": "Derrota si",
		&"campaign.mission.briefing_title": "Introducción",
		&"campaign.mission.start": "Comenzar misión",
		&"campaign.mission.cancel": "Cancelar",
		&"campaign.objectives.title": "Objetivos de la misión",
		&"campaign.objective.progress": "%d/%d",
		&"campaign.objective.optional": "opcional",
		&"campaign.objective.done": "completado",
		&"campaign.objective.pending": "pendiente",
		&"campaign.result.victory_title": "Misión completada",
		&"campaign.result.defeat_title": "Misión fallida",
		&"campaign.result.victory_body": "Has cumplido todos los objetivos de «%s».",
		&"campaign.result.defeat_body": "La misión ha terminado: %s",
		&"campaign.result.retry": "Reintentar",
		&"campaign.result.back": "Volver a la campaña",
		&"campaign.result.save_failed": "La victoria no se pudo guardar en este equipo.",
		&"campaign.mission.primeros_pasos.title": "Primeros pasos",
		&"campaign.mission.primeros_pasos.description": "Una aldea maya debe asegurar comida y refugio antes de que llegue el invierno.",
		&"campaign.mission.primeros_pasos.intro": "El consejo te entrega tres familias y un centro urbano. Recolecta comida y madera, construye una casa y forma una aldea de cinco personas. Si el centro urbano cae, la misión termina.",
		&"campaign.mission.primeros_pasos.objective.food": "Acumula 200 de comida.",
		&"campaign.mission.primeros_pasos.objective.wood": "Acumula 100 de madera.",
		&"campaign.mission.primeros_pasos.objective.house": "Construye una casa.",
		&"campaign.mission.primeros_pasos.objective.villagers": "Ten 5 aldeanos.",
		&"campaign.mission.primeros_pasos.defeat.center": "Pierdes el centro urbano.",
		&"campaign.mission.valle_de_las_cosechas.title": "El valle de las cosechas",
		&"campaign.mission.valle_de_las_cosechas.description": "Los egipcios llegan a un valle fértil, pero una aldea china reclama las mismas tierras.",
		&"campaign.mission.valle_de_las_cosechas.intro": "La cosecha debe sostener a una aldea más grande. Reúne comida y madera, levanta dos casas y forma seis aldeanos mientras la aldea rival observa el valle. Si el centro urbano cae, la misión termina.",
		&"campaign.mission.valle_de_las_cosechas.objective.food": "Acumula 350 de comida.",
		&"campaign.mission.valle_de_las_cosechas.objective.wood": "Acumula 220 de madera.",
		&"campaign.mission.valle_de_las_cosechas.objective.houses": "Construye dos casas.",
		&"campaign.mission.valle_de_las_cosechas.objective.villagers": "Ten 6 aldeanos.",
		&"campaign.mission.valle_de_las_cosechas.defeat.center": "Pierdes el centro urbano.",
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
		&"menu.campaign": "Campaign",
		&"menu.campaign_tooltip": "Missions with objectives and saved progress.",
		# Campaign
		&"campaign.title": "Campaign",
		&"campaign.subtitle": "Playable chronicles with objectives, briefings and saved progress.",
		&"campaign.back": "Back to menu",
		&"campaign.no_missions": "There are no valid missions to show.",
		&"campaign.load_warnings": "Some missions could not be loaded:",
		&"campaign.mission.play": "View briefing",
		&"campaign.mission.replay": "Replay mission",
		&"campaign.mission.locked": "Locked",
		&"campaign.mission.locked_reason": "Requires completing: %s",
		&"campaign.mission.completed": "Completed",
		&"campaign.mission.objectives_title": "Objectives",
		&"campaign.mission.defeat_title": "Defeat if",
		&"campaign.mission.briefing_title": "Briefing",
		&"campaign.mission.start": "Start mission",
		&"campaign.mission.cancel": "Cancel",
		&"campaign.objectives.title": "Mission objectives",
		&"campaign.objective.progress": "%d/%d",
		&"campaign.objective.optional": "optional",
		&"campaign.objective.done": "completed",
		&"campaign.objective.pending": "pending",
		&"campaign.result.victory_title": "Mission complete",
		&"campaign.result.defeat_title": "Mission failed",
		&"campaign.result.victory_body": "You completed every objective in “%s”.",
		&"campaign.result.defeat_body": "The mission ended: %s",
		&"campaign.result.retry": "Retry",
		&"campaign.result.back": "Back to campaign",
		&"campaign.result.save_failed": "The victory could not be saved on this device.",
		&"campaign.mission.primeros_pasos.title": "First Steps",
		&"campaign.mission.primeros_pasos.description": "A Maya village must secure food and shelter before winter arrives.",
		&"campaign.mission.primeros_pasos.intro": "The council gives you three families and a town center. Gather food and wood, build a house and grow the village to five people. If the town center falls, the mission ends.",
		&"campaign.mission.primeros_pasos.objective.food": "Stockpile 200 food.",
		&"campaign.mission.primeros_pasos.objective.wood": "Stockpile 100 wood.",
		&"campaign.mission.primeros_pasos.objective.house": "Build one house.",
		&"campaign.mission.primeros_pasos.objective.villagers": "Have 5 villagers.",
		&"campaign.mission.primeros_pasos.defeat.center": "You lose the town center.",
		&"campaign.mission.valle_de_las_cosechas.title": "The Harvest Valley",
		&"campaign.mission.valle_de_las_cosechas.description": "The Egyptians reach a fertile valley, but a Chinese village claims the same land.",
		&"campaign.mission.valle_de_las_cosechas.intro": "The harvest must support a larger village. Gather food and wood, raise two houses and grow to six villagers while the rival village watches the valley. If the town center falls, the mission ends.",
		&"campaign.mission.valle_de_las_cosechas.objective.food": "Stockpile 350 food.",
		&"campaign.mission.valle_de_las_cosechas.objective.wood": "Stockpile 220 wood.",
		&"campaign.mission.valle_de_las_cosechas.objective.houses": "Build two houses.",
		&"campaign.mission.valle_de_las_cosechas.objective.villagers": "Have 6 villagers.",
		&"campaign.mission.valle_de_las_cosechas.defeat.center": "You lose the town center.",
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


static func has_in(language: String, key: StringName) -> bool:
	## Comprueba una traducción concreta. El validador de campaña lo usa para no
	## aceptar una misión que solo esté escrita en uno de los dos idiomas.
	var table: Dictionary = STRINGS.get(language, {})
	return table.has(key)
