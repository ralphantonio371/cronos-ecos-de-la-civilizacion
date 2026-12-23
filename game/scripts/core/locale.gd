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
		&"campaign.mission.el_paso_de_las_caravanas.title": "El paso de las caravanas",
		&"campaign.mission.el_paso_de_las_caravanas.description": "Las caravanas persas necesitan un puesto seguro antes de cruzar el desierto.",
		&"campaign.mission.el_paso_de_las_caravanas.intro": "Asegura agua, madera y oro mientras una avanzada griega observa el paso. Si cae tu centro urbano, la caravana se pierde.",
		&"campaign.mission.el_paso_de_las_caravanas.objective.food": "Acumula 450 de comida.",
		&"campaign.mission.el_paso_de_las_caravanas.objective.wood": "Acumula 300 de madera.",
		&"campaign.mission.el_paso_de_las_caravanas.objective.gold": "Acumula 150 de oro.",
		&"campaign.mission.el_paso_de_las_caravanas.objective.houses": "Construye dos casas.",
		&"campaign.mission.el_paso_de_las_caravanas.objective.villagers": "Ten 7 aldeanos.",
		&"campaign.mission.el_paso_de_las_caravanas.defeat.center": "Pierdes el centro urbano.",
		&"campaign.mission.las_minas_del_norte.title": "Las minas del norte",
		&"campaign.mission.las_minas_del_norte.description": "Roma busca metales para sus talleres, pero Cartago también reclama las vetas.",
		&"campaign.mission.las_minas_del_norte.intro": "Explota las minas del norte y prepara una aldea capaz de sostener la extracción. Si pierdes el centro urbano, la ruta queda cortada.",
		&"campaign.mission.las_minas_del_norte.objective.food": "Acumula 550 de comida.",
		&"campaign.mission.las_minas_del_norte.objective.wood": "Acumula 400 de madera.",
		&"campaign.mission.las_minas_del_norte.objective.piedra": "Acumula 250 de piedra.",
		&"campaign.mission.las_minas_del_norte.objective.houses": "Construye tres casas.",
		&"campaign.mission.las_minas_del_norte.objective.villagers": "Ten 8 aldeanos.",
		&"campaign.mission.las_minas_del_norte.defeat.center": "Pierdes el centro urbano.",
		&"campaign.mission.la_puerta_de_bronce.title": "La puerta de bronce",
		&"campaign.mission.la_puerta_de_bronce.description": "Bizancio defiende el acceso a las ciudades del este frente a una incursión árabe.",
		&"campaign.mission.la_puerta_de_bronce.intro": "Refuerza la aldea y reúne los recursos necesarios para resistir. Si el centro urbano cae, la puerta queda abierta.",
		&"campaign.mission.la_puerta_de_bronce.objective.food": "Acumula 650 de comida.",
		&"campaign.mission.la_puerta_de_bronce.objective.wood": "Acumula 450 de madera.",
		&"campaign.mission.la_puerta_de_bronce.objective.gold": "Acumula 250 de oro.",
		&"campaign.mission.la_puerta_de_bronce.objective.houses": "Construye tres casas.",
		&"campaign.mission.la_puerta_de_bronce.objective.villagers": "Ten 9 aldeanos.",
		&"campaign.mission.la_puerta_de_bronce.defeat.center": "Pierdes el centro urbano.",
		&"campaign.mission.la_ruta_de_las_especias.title": "La ruta de las especias",
		&"campaign.mission.la_ruta_de_las_especias.description": "Los mercaderes árabes buscan asegurar el paso de las especias frente a la vigilancia bizantina.",
		&"campaign.mission.la_ruta_de_las_especias.intro": "Organiza el campamento y reúne lo necesario para sostener la ruta. Si cae tu centro urbano, el comercio se interrumpe.",
		&"campaign.mission.la_ruta_de_las_especias.objective.food": "Acumula 450 de comida.",
		&"campaign.mission.la_ruta_de_las_especias.objective.wood": "Acumula 300 de madera.",
		&"campaign.mission.la_ruta_de_las_especias.objective.gold": "Acumula 150 de oro.",
		&"campaign.mission.la_ruta_de_las_especias.objective.houses": "Construye dos casas.",
		&"campaign.mission.la_ruta_de_las_especias.objective.villagers": "Ten 7 aldeanos.",
		&"campaign.mission.la_ruta_de_las_especias.defeat.center": "Pierdes el centro urbano.",
		&"campaign.mission.los_hielos_del_norte.title": "Los hielos del norte",
		&"campaign.mission.los_hielos_del_norte.description": "Los vikingos preparan una incursión desde sus refugios del norte mientras los británicos defienden sus costas.",
		&"campaign.mission.los_hielos_del_norte.intro": "Asegura víveres y madera antes de que cambie la marea. Si pierdes el centro urbano, la incursión queda abandonada.",
		&"campaign.mission.los_hielos_del_norte.objective.food": "Acumula 450 de comida.",
		&"campaign.mission.los_hielos_del_norte.objective.wood": "Acumula 300 de madera.",
		&"campaign.mission.los_hielos_del_norte.objective.gold": "Acumula 150 de oro.",
		&"campaign.mission.los_hielos_del_norte.objective.houses": "Construye dos casas.",
		&"campaign.mission.los_hielos_del_norte.objective.villagers": "Ten 7 aldeanos.",
		&"campaign.mission.los_hielos_del_norte.defeat.center": "Pierdes el centro urbano.",
		&"campaign.mission.la_marea_de_polvora.title": "La marea de pólvora",
		&"campaign.mission.la_marea_de_polvora.description": "Los otomanos avanzan con artillería temprana hacia las defensas bizantinas.",
		&"campaign.mission.la_marea_de_polvora.intro": "Reúne recursos y refuerza la aldea para sostener el avance. Si cae el centro urbano, la ofensiva se detiene.",
		&"campaign.mission.la_marea_de_polvora.objective.food": "Acumula 450 de comida.",
		&"campaign.mission.la_marea_de_polvora.objective.wood": "Acumula 300 de madera.",
		&"campaign.mission.la_marea_de_polvora.objective.gold": "Acumula 150 de oro.",
		&"campaign.mission.la_marea_de_polvora.objective.houses": "Construye dos casas.",
		&"campaign.mission.la_marea_de_polvora.objective.villagers": "Ten 7 aldeanos.",
		&"campaign.mission.la_marea_de_polvora.defeat.center": "Pierdes el centro urbano.",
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
		&"campaign.mission.el_paso_de_las_caravanas.title": "The Caravan Pass",
		&"campaign.mission.el_paso_de_las_caravanas.description": "Persian caravans need a safe post before crossing the desert.",
		&"campaign.mission.el_paso_de_las_caravanas.intro": "Secure water, wood and gold while a Greek advance watches the pass. If your town center falls, the caravan is lost.",
		&"campaign.mission.el_paso_de_las_caravanas.objective.food": "Stockpile 450 food.",
		&"campaign.mission.el_paso_de_las_caravanas.objective.wood": "Stockpile 300 wood.",
		&"campaign.mission.el_paso_de_las_caravanas.objective.gold": "Stockpile 150 gold.",
		&"campaign.mission.el_paso_de_las_caravanas.objective.houses": "Build two houses.",
		&"campaign.mission.el_paso_de_las_caravanas.objective.villagers": "Have 7 villagers.",
		&"campaign.mission.el_paso_de_las_caravanas.defeat.center": "You lose the town center.",
		&"campaign.mission.las_minas_del_norte.title": "The Northern Mines",
		&"campaign.mission.las_minas_del_norte.description": "Rome needs metal for its workshops, but Carthage also claims the veins.",
		&"campaign.mission.las_minas_del_norte.intro": "Work the northern mines and build a village that can sustain the extraction. If you lose the town center, the route is cut.",
		&"campaign.mission.las_minas_del_norte.objective.food": "Stockpile 550 food.",
		&"campaign.mission.las_minas_del_norte.objective.wood": "Stockpile 400 wood.",
		&"campaign.mission.las_minas_del_norte.objective.piedra": "Stockpile 250 stone.",
		&"campaign.mission.las_minas_del_norte.objective.houses": "Build three houses.",
		&"campaign.mission.las_minas_del_norte.objective.villagers": "Have 8 villagers.",
		&"campaign.mission.las_minas_del_norte.defeat.center": "You lose the town center.",
		&"campaign.mission.la_puerta_de_bronce.title": "The Bronze Gate",
		&"campaign.mission.la_puerta_de_bronce.description": "Byzantium guards the road to the eastern cities against an Arab raid.",
		&"campaign.mission.la_puerta_de_bronce.intro": "Reinforce the village and gather what is needed to hold. If the town center falls, the gate is open.",
		&"campaign.mission.la_puerta_de_bronce.objective.food": "Stockpile 650 food.",
		&"campaign.mission.la_puerta_de_bronce.objective.wood": "Stockpile 450 wood.",
		&"campaign.mission.la_puerta_de_bronce.objective.gold": "Stockpile 250 gold.",
		&"campaign.mission.la_puerta_de_bronce.objective.houses": "Build three houses.",
		&"campaign.mission.la_puerta_de_bronce.objective.villagers": "Have 9 villagers.",
		&"campaign.mission.la_puerta_de_bronce.defeat.center": "You lose the town center.",
		&"campaign.mission.la_ruta_de_las_especias.title": "The Spice Road",
		&"campaign.mission.la_ruta_de_las_especias.description": "Arab merchants seek to secure the spice passage against Byzantine watchfulness.",
		&"campaign.mission.la_ruta_de_las_especias.intro": "Organize the camp and gather what is needed to sustain the road. If your town center falls, trade is cut.",
		&"campaign.mission.la_ruta_de_las_especias.objective.food": "Stockpile 450 food.",
		&"campaign.mission.la_ruta_de_las_especias.objective.wood": "Stockpile 300 wood.",
		&"campaign.mission.la_ruta_de_las_especias.objective.gold": "Stockpile 150 gold.",
		&"campaign.mission.la_ruta_de_las_especias.objective.houses": "Build two houses.",
		&"campaign.mission.la_ruta_de_las_especias.objective.villagers": "Have 7 villagers.",
		&"campaign.mission.la_ruta_de_las_especias.defeat.center": "You lose the town center.",
		&"campaign.mission.los_hielos_del_norte.title": "The Northern Ice",
		&"campaign.mission.los_hielos_del_norte.description": "Vikings prepare a raid from their northern refuges while the Britons defend their coasts.",
		&"campaign.mission.los_hielos_del_norte.intro": "Secure food and wood before the tide turns. If you lose the town center, the raid is abandoned.",
		&"campaign.mission.los_hielos_del_norte.objective.food": "Stockpile 450 food.",
		&"campaign.mission.los_hielos_del_norte.objective.wood": "Stockpile 300 wood.",
		&"campaign.mission.los_hielos_del_norte.objective.gold": "Stockpile 150 gold.",
		&"campaign.mission.los_hielos_del_norte.objective.houses": "Build two houses.",
		&"campaign.mission.los_hielos_del_norte.objective.villagers": "Have 7 villagers.",
		&"campaign.mission.los_hielos_del_norte.defeat.center": "You lose the town center.",
		&"campaign.mission.la_marea_de_polvora.title": "The Tide of Powder",
		&"campaign.mission.la_marea_de_polvora.description": "The Ottomans advance with early artillery toward Byzantine defenses.",
		&"campaign.mission.la_marea_de_polvora.intro": "Gather resources and reinforce the village to sustain the advance. If the town center falls, the offensive stops.",
		&"campaign.mission.la_marea_de_polvora.objective.food": "Stockpile 450 food.",
		&"campaign.mission.la_marea_de_polvora.objective.wood": "Stockpile 300 wood.",
		&"campaign.mission.la_marea_de_polvora.objective.gold": "Stockpile 150 gold.",
		&"campaign.mission.la_marea_de_polvora.objective.houses": "Build two houses.",
		&"campaign.mission.la_marea_de_polvora.objective.villagers": "Have 7 villagers.",
		&"campaign.mission.la_marea_de_polvora.defeat.center": "You lose the town center.",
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
