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
var radius_raw: int = 900
var sight_raw: int = 7000
## Civilización exclusiva del edificio (Fase 6). Vacío significa común.
var civilization: StringName = &""


func validate(unit_ids: Array) -> PackedStringArray:
	var errors := PackedStringArray()
	if civilization != &"" and not String(id).begins_with("%s_" % civilization):
		errors.append("BuildingDef '%s' no lleva el prefijo de su civilización" % id)
	if id == &"":
		errors.append("BuildingDef sin id")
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
	for resource_key: StringName in cost.keys():
		if not PlayerState.RESOURCE_KEYS.has(resource_key):
			errors.append("BuildingDef '%s' usa un recurso desconocido: %s" % [id, resource_key])
	for unit_id: StringName in trains:
		if not unit_ids.has(unit_id):
			errors.append("BuildingDef '%s' entrena una unidad inexistente: %s" % [id, unit_id])
	for kind: StringName in drop_off_kinds:
		if not PlayerState.RESOURCE_KEYS.has(kind):
			errors.append("BuildingDef '%s' acepta un recurso desconocido: %s" % [id, kind])
	return errors


func localized_name() -> String:
	return Locale.data_text(&"building", id, display_name)
