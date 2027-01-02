class_name TechDef
extends RefCounted

## Definición de una tecnología del árbol. Los efectos son datos puros: el
## sistema de modificadores los agrega y `ModifierSet` conserva de qué
## tecnología viene cada punto, así que un desbalance siempre es rastreable.

const EFFECT_KINDS := [
	&"unit_attack",
	&"unit_armor",
	&"unit_hp",
	&"unit_speed",
	&"attack_speed",
	&"unit_cost",
	&"gather",
	&"research_speed",
	&"vision",
	&"burn_add",
	&"burn",
	&"transport_capacity",
	&"coastal_loot",
	&"naval_gold",
]
## Categorías con las que un efecto puede apuntar. `naval` y `torre` son las del fuego
## griego (docs/03); `transporte_naval` solo cubre a los transportes navales.
const UNIT_CATEGORIES := [
	&"infanteria", &"caballeria", &"arquero", &"asedio", &"civil",
	&"naval", &"torre", &"transporte_naval",
]
const ANY_TARGET := &"any"

var id: StringName = &""
var display_name: String = ""
var era: int = 1
var cost: Dictionary = {}
var research_ticks: int = 100
## Tecnología única: solo la investiga su civilización. Vacío si es general.
var civilization: StringName = &""
## Tecnologías que deben estar aprendidas antes que esta.
var requires: Array = []
## Cada efecto es {kind, target, add, percent}. `add` es plano y `percent` es
## porcentual; ambos se acumulan entre tecnologías aprendidas.
var effects: Array = []
var description: String = ""


func validate(known_tech_ids: Array, known_building_ids: Array) -> PackedStringArray:
	var errors := PackedStringArray()
	if id == &"":
		errors.append("TechDef sin id")
	if display_name.is_empty():
		errors.append("TechDef '%s' sin nombre visible" % id)
	if era < EraDef.MIN_INDEX or era > EraDef.MAX_INDEX:
		errors.append("TechDef '%s' con era fuera de rango: %d" % [id, era])
	if research_ticks <= 0:
		errors.append("TechDef '%s' con research_ticks no positivo" % id)
	if cost.is_empty():
		errors.append("TechDef '%s' sin coste" % id)
	for resource_key: StringName in cost.keys():
		if not PlayerState.RESOURCE_KEYS.has(resource_key):
			errors.append("TechDef '%s' usa un recurso desconocido: %s" % [id, resource_key])
		if int(cost[resource_key]) <= 0:
			errors.append("TechDef '%s' tiene coste no positivo de %s" % [id, resource_key])
	for required: StringName in requires:
		if required == id:
			errors.append("TechDef '%s' se requiere a sí misma" % id)
		elif not known_tech_ids.has(required):
			errors.append("TechDef '%s' requiere una tecnología desconocida: %s" % [id, required])
	if effects.is_empty():
		errors.append("TechDef '%s' sin efectos" % id)
	for effect: Dictionary in effects:
		errors.append_array(_validate_effect(effect))
	return errors


func _validate_effect(effect: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	var kind: StringName = effect.get("kind", &"")
	var target: StringName = effect.get("target", &"")
	if not EFFECT_KINDS.has(kind):
		errors.append("TechDef '%s' con efecto de tipo desconocido: %s" % [id, kind])
		return errors
	if kind == &"gather":
		if target != ANY_TARGET and not PlayerState.RESOURCE_KEYS.has(target):
			errors.append("TechDef '%s' recolecta un recurso desconocido: %s" % [id, target])
	else:
		if target != ANY_TARGET and not UNIT_CATEGORIES.has(target):
			errors.append("TechDef '%s' apunta a una categoría desconocida: %s" % [id, target])
	var add := int(effect.get("add", 0))
	var percent := int(effect.get("percent", 0))
	if add == 0 and percent == 0:
		errors.append("TechDef '%s' tiene un efecto que no cambia nada" % id)
	if add < 0 or percent < 0:
		errors.append("TechDef '%s' tiene un efecto negativo" % id)
	return errors


func localized_name() -> String:
	return Locale.data_text(&"tech", id, display_name)
