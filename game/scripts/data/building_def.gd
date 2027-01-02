class_name BuildingDef
extends RefCounted

## Definición de edificio. Incluye lo que produce, lo que acepta como punto de
## entrega y cuánta población aporta.

var id: StringName = &""
var display_name: String = ""
var cost: Dictionary = {}
var build_ticks: int = 200
var hp: int = 500
var footprint: int = 3
var drop_off_kinds: Array = []
var trains: Array = []
var population_provided: int = 0
## Velocidad extra de entrenamiento de las unidades de este edificio, en porcentaje
## (30 = el tiempo baja a 100/130). Lo usa el astillero vikingo (docs/03).
var train_speed_percent: int = 0
var radius_raw: int = 900
var sight_raw: int = 7000
## Civilización exclusiva del edificio (Fase 6). Vacío significa común.
var civilization: StringName = &""
## Era mínima para construirlo, según el diseño (docs/02 y docs/03). Los edificios
## iniciales del juego son de era 1.
var era: int = 1
## Ataque a distancia de los edificios defensivos (torres, castillos, fuertes). 0 = no dispara.
var attack: int = 0
var attack_range_raw: int = 0
var attack_cooldown_ticks: int = 40
## Tabla de bonificaciones del ataque del edificio (igual que UnitDef.bonus_vs).
## El búnker la lleva para disparar a aéreos.
var bonus_vs: Dictionary = {}
## Los edificios que entrenan unidades navales (puertos, astilleros) deben tocar el
## agua: sin ella no hay dónde botar el barco.
var requires_water: bool = false


func validate(unit_ids: Array) -> PackedStringArray:
	var errors := PackedStringArray()
	if civilization != &"" and not String(id).begins_with("%s_" % civilization):
		errors.append("BuildingDef '%s' no lleva el prefijo de su civilización" % id)
	if id == &"":
		errors.append("BuildingDef sin id")
	if attack < 0:
		errors.append("BuildingDef '%s' con ataque negativo" % id)
	if attack > 0 and (attack_range_raw <= 0 or attack_cooldown_ticks <= 0):
		errors.append("BuildingDef '%s' dispara sin alcance o cadencia" % id)
	if era < 1 or era > 15:
		errors.append("BuildingDef '%s' con era fuera de rango: %d" % [id, era])
	if display_name.is_empty():
		errors.append("BuildingDef '%s' sin nombre visible" % id)
	if hp <= 0:
		errors.append("BuildingDef '%s' con hp no positivo" % id)
	if build_ticks <= 0:
		errors.append("BuildingDef '%s' con build_ticks no positivo" % id)
	if footprint <= 0:
		errors.append("BuildingDef '%s' con huella no positiva" % id)
	if population_provided < 0:
		errors.append("BuildingDef '%s' con población negativa" % id)
	if train_speed_percent < 0 or train_speed_percent > 100:
		errors.append("BuildingDef '%s' con velocidad de entrenamiento fuera de rango" % id)
	for resource_key: StringName in cost.keys():
		if not PlayerState.RESOURCE_KEYS.has(resource_key):
			errors.append("BuildingDef '%s' usa un recurso desconocido: %s" % [id, resource_key])
	for unit_id: StringName in trains:
		if not unit_ids.has(unit_id):
			errors.append("BuildingDef '%s' entrena una unidad inexistente: %s" % [id, unit_id])
	for kind: StringName in drop_off_kinds:
		if not PlayerState.is_gather_kind(kind):
			errors.append("BuildingDef '%s' acepta un recurso desconocido: %s" % [id, kind])
	return errors


func localized_name() -> String:
	return Locale.data_text(&"building", id, display_name)
