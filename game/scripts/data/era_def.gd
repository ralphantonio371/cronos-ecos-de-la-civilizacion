class_name EraDef
extends RefCounted

## Definición de una era. El coste y el tiempo que guarda son los de avanzar
## desde esta era a la siguiente; la era 15 no tiene avance. La tabla normativa
## vive en `docs/02_las_15_eras.md` (anexo A).

const MIN_INDEX: int = 1
const MAX_INDEX: int = 15

var index: int = 1
var display_name: String = ""
var advance_cost: Dictionary = {}
var advance_ticks: int = 0
## Edificio de poder que debe estar terminado para poder avanzar. Mientras no
## existan los edificios únicos de cada era, todas apuntan al centro urbano.
var required_building: StringName = &"centro_urbano"
## Nombre del edificio de poder según la especificación, para la interfaz.
var power_building_name: String = ""
var summary: String = ""


func is_final() -> bool:
	return index >= MAX_INDEX


func validate(building_ids: Array) -> PackedStringArray:
	var errors := PackedStringArray()
	if index < MIN_INDEX or index > MAX_INDEX:
		errors.append("EraDef con índice fuera de rango: %d" % index)
	if display_name.is_empty():
		errors.append("EraDef %d sin nombre visible" % index)
	if power_building_name.is_empty():
		errors.append("EraDef %d sin nombre de edificio de poder" % index)
	if required_building == &"":
		errors.append("EraDef %d sin edificio requerido" % index)
	elif not building_ids.has(required_building):
		errors.append(
			"EraDef %d requiere un edificio desconocido: %s" % [index, required_building]
		)
	if is_final():
		if not advance_cost.is_empty():
			errors.append("EraDef final %d no debe tener coste de avance" % index)
		if advance_ticks != 0:
			errors.append("EraDef final %d no debe tener tiempo de avance" % index)
		return errors
	if advance_cost.is_empty():
		errors.append("EraDef %d sin coste de avance" % index)
	if advance_ticks <= 0:
		errors.append("EraDef %d con tiempo de avance no positivo" % index)
	for resource_key: StringName in advance_cost.keys():
		if not PlayerState.RESOURCE_KEYS.has(resource_key):
			errors.append("EraDef %d usa un recurso desconocido: %s" % [index, resource_key])
		if int(advance_cost[resource_key]) <= 0:
			errors.append("EraDef %d tiene coste no positivo de %s" % [index, resource_key])
	return errors


func localized_name() -> String:
	## Las eras se identifican por índice, no por identificador de texto.
	return Locale.data_text(&"era", StringName("era_%d" % index), display_name)
