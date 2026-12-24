class_name CivilizationDef
extends RefCounted

## Identidad mecánica de una civilización del anexo B. La regla de extinción es
## estructural: `end_era` es el techo duro de progresión, no una recomendación.
## Al alcanzarlo se activa la Condición de Legado, que añade sus bonus.

const MIN_ERA: int = 1
const MAX_ERA: int = 15

var id: StringName = &""
var display_name: String = ""
var epithet: String = ""
var start_era: int = 1
var end_era: int = 15
## Cada bonificación es {id, name, description, effects}. `effects` usa el mismo
## esquema que las tecnologías, así que el sistema de modificadores las agrega
## igual y conserva su origen.
var bonuses: Array = []
var unique_units: Array = []
var unique_buildings: Array = []
var unique_techs: Array = []
var legacy_unit: StringName = &""
var legacy_description: String = ""
var legacy_effects: Array = []
var special_rule: String = ""


func is_extinct_at(era: int) -> bool:
	return era >= end_era


func validate(unit_ids: Array, building_ids: Array, tech_ids: Array) -> PackedStringArray:
	var errors := PackedStringArray()
	if id == &"":
		errors.append("CivilizationDef sin id")
	if display_name.is_empty():
		errors.append("CivilizationDef '%s' sin nombre visible" % id)
	if epithet.is_empty():
		errors.append("CivilizationDef '%s' sin epíteto" % id)
	if start_era < MIN_ERA or start_era > MAX_ERA:
		errors.append("CivilizationDef '%s' con era de inicio fuera de rango" % id)
	if end_era < MIN_ERA or end_era > MAX_ERA:
		errors.append("CivilizationDef '%s' con era final fuera de rango" % id)
	if end_era < start_era:
		errors.append("CivilizationDef '%s' termina antes de empezar" % id)
	if special_rule.is_empty():
		errors.append("CivilizationDef '%s' sin regla especial" % id)
	if legacy_unit == &"":
		errors.append("CivilizationDef '%s' sin unidad de legado" % id)
	elif not unit_ids.has(legacy_unit):
		errors.append("CivilizationDef '%s' apunta a una unidad de legado inexistente" % id)
	elif not String(legacy_unit).begins_with("%s_" % id):
		errors.append("CivilizationDef '%s' tiene una unidad de legado sin su prefijo" % id)
	if legacy_description.is_empty():
		errors.append("CivilizationDef '%s' sin descripción de legado" % id)
	if legacy_effects.is_empty():
		errors.append("CivilizationDef '%s' sin efectos de legado" % id)
	errors.append_array(_validate_effects(legacy_effects, "legado"))
	var seen_bonuses: Dictionary = {}
	for index: int in range(bonuses.size()):
		var bonus: Dictionary = bonuses[index]
		var bonus_id: StringName = bonus.get("id", &"")
		var bonus_name: String = bonus.get("name", "")
		if bonus_id == &"":
			errors.append("CivilizationDef '%s' con bonificación sin id" % id)
		elif seen_bonuses.has(bonus_id):
			errors.append("CivilizationDef '%s' repite la bonificación %s" % [id, bonus_id])
		else:
			seen_bonuses[bonus_id] = true
		if bonus_name.is_empty():
			errors.append("CivilizationDef '%s' con bonificación sin nombre" % id)
		var effects: Array = bonus.get("effects", [])
		var pending := bool(bonus.get("pending", false))
		if effects.is_empty() and not pending:
			errors.append(
				"CivilizationDef '%s' con la bonificación '%s' sin efectos ni marca de pendiente"
				% [id, bonus_id]
			)
		elif not effects.is_empty() and pending:
			errors.append(
				"CivilizationDef '%s' marca como pendiente una bonificación con efectos: %s"
				% [id, bonus_id]
			)
		errors.append_array(_validate_effects(effects, String(bonus_id)))
	for unique_id: StringName in unique_units:
		if not unit_ids.has(unique_id):
			errors.append("CivilizationDef '%s' apunta a una unidad inexistente: %s" % [id, unique_id])
		elif not String(unique_id).begins_with("%s_" % id):
			errors.append("CivilizationDef '%s' tiene una unidad sin su prefijo: %s" % [id, unique_id])
	for unique_building: StringName in unique_buildings:
		if not building_ids.has(unique_building):
			errors.append(
				"CivilizationDef '%s' apunta a un edificio inexistente: %s" % [id, unique_building]
			)
		elif not String(unique_building).begins_with("%s_" % id):
			errors.append(
				"CivilizationDef '%s' tiene un edificio sin su prefijo: %s" % [id, unique_building]
			)
	for unique_tech: StringName in unique_techs:
		if not tech_ids.has(unique_tech):
			errors.append(
				"CivilizationDef '%s' apunta a una tecnología inexistente: %s" % [id, unique_tech]
			)
		elif not String(unique_tech).begins_with("%s_" % id):
			errors.append(
				"CivilizationDef '%s' tiene una tecnología sin su prefijo: %s" % [id, unique_tech]
			)
	return errors


func _validate_effects(effects: Array, context: String) -> PackedStringArray:
	var errors := PackedStringArray()
	for effect: Dictionary in effects:
		var kind: StringName = effect.get("kind", &"")
		var target: StringName = effect.get("target", &"")
		if not TechDef.EFFECT_KINDS.has(kind):
			errors.append(
				"CivilizationDef '%s' usa un efecto desconocido en %s: %s" % [id, context, kind]
			)
			continue
		if kind == &"gather":
			if target != TechDef.ANY_TARGET and not PlayerState.RESOURCE_KEYS.has(target):
				errors.append(
					"CivilizationDef '%s' recolecta un recurso desconocido en %s: %s"
					% [id, context, target]
				)
		elif target != TechDef.ANY_TARGET and not TechDef.UNIT_CATEGORIES.has(target):
			errors.append(
				"CivilizationDef '%s' apunta a una categoría desconocida en %s: %s"
				% [id, context, target]
			)
		if int(effect.get("add", 0)) == 0 and int(effect.get("percent", 0)) == 0:
			errors.append(
				"CivilizationDef '%s' tiene un efecto vacío en %s" % [id, context]
			)
	return errors


func localized_name() -> String:
	return Locale.data_text(&"civ", id, display_name)


func localized_epithet() -> String:
	## Lema de la civilización, que la pantalla de resultado muestra junto al
	## nombre. También se resuelve al pintar.
	return Locale.data_text(&"motto", id, epithet)
