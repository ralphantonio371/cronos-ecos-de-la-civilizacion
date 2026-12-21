class_name UnitDef
extends RefCounted

## Definición de unidad, fuente única de verdad para costes y estadísticas.
## El validador existe para que un dato mal escrito falle al cargar y no en
## mitad de una partida.

var id: StringName = &""
var display_name: String = ""
var cost: Dictionary = {}
var build_ticks: int = 100
var hp: int = 100
var speed_raw: int = 2500
var radius_raw: int = 300
var population_cost: int = 1
var can_gather: bool = false
var gather_kinds: Array = []
var gather_ticks_per_unit: int = 20
var carry_capacity: int = 10
var can_build: bool = false


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id == &"":
		errors.append("UnitDef sin id")
	if display_name.is_empty():
		errors.append("UnitDef '%s' sin nombre visible" % id)
	if hp <= 0:
		errors.append("UnitDef '%s' con hp no positivo" % id)
	if build_ticks <= 0:
		errors.append("UnitDef '%s' con build_ticks no positivo" % id)
	if speed_raw < 0:
		errors.append("UnitDef '%s' con velocidad negativa" % id)
	if radius_raw <= 0:
		errors.append("UnitDef '%s' con radio no positivo" % id)
	if population_cost < 0:
		errors.append("UnitDef '%s' con coste de población negativo" % id)
	for resource_key: StringName in cost.keys():
		if not PlayerState.RESOURCE_KEYS.has(resource_key):
			errors.append("UnitDef '%s' usa un recurso desconocido: %s" % [id, resource_key])
		if int(cost[resource_key]) < 0:
			errors.append("UnitDef '%s' tiene coste negativo de %s" % [id, resource_key])
	if can_gather and gather_kinds.is_empty():
		errors.append("UnitDef '%s' puede recolectar pero no declara gather_kinds" % id)
	if can_gather and carry_capacity <= 0:
		errors.append("UnitDef '%s' puede recolectar con capacidad de carga no positiva" % id)
	if can_gather and gather_ticks_per_unit <= 0:
		errors.append("UnitDef '%s' con gather_ticks_per_unit no positivo" % id)
	return errors
