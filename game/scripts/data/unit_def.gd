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

## Combate (Fase 4). Todos los valores son enteros: el daño se calcula sin coma
## flotante para que la simulación sea reproducible bit a bit.
var category: StringName = &"civil"
## Dominio de movimiento: tierra, naval (solo agua) o aereo (vuela). Ver Domains.
var domain: StringName = &"tierra"
## Era mínima para entrenarla, según el diseño (docs/02): aunque el edificio exista,
## la unidad de una era posterior no sale antes de tiempo.
var era: int = 1
var attack: int = 0
var armor: int = 0
var attack_range_raw: int = 900
var attack_cooldown_ticks: int = 30
var projectile_speed_raw: int = 0
var bonus_vs: Dictionary = {}
var sight_raw: int = 6000
## Plazas de transporte que ocupa la unidad (0 si no transporta). Ver docs/31 §6.
var capacity: int = 0
## Dominio de las unidades que transporta: tierra (infantería, caballería, etc.) o
## aéreo (aeronaves en un portaaviones). Solo importa si capacity > 0. Ver docs/31 §8.
var cargo_domain: StringName = &"tierra"
## Combustible que consume por periodo de 200 ticks mientras existe (0 si no usa
## combustible). Ver docs/31 §9.
var fuel_upkeep: int = 0
## Daño de quemadura por periodo de 20 ticks que deja en el objetivo al golpear
## (0 si no quema). Ver CombatSystem.BURN_TICKS (docs/03).
var burn_damage: int = 0
## true: la quemadura solo prende en barcos; false: en cualquier objetivo.
var burn_naval_only: bool = false


## Transporte naval: lleva tropas sobre el agua (docs/31 §10).
func is_naval_transport() -> bool:
	return domain == Domains.NAVAL and capacity > 0
## Civilización exclusiva de la unidad (Fase 6). Vacío significa que cualquier
## civilización puede entrenarla.
var civilization: StringName = &""


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if civilization != &"" and not String(id).begins_with("%s_" % civilization):
		errors.append("UnitDef '%s' no lleva el prefijo de su civilización" % id)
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
	if category == &"":
		errors.append("UnitDef '%s' sin categoría de combate" % id)
	if era < 1 or era > 15:
		errors.append("UnitDef '%s' con era fuera de rango: %d" % [id, era])
	if not Domains.is_valid(domain):
		errors.append("UnitDef '%s' con dominio desconocido: %s" % [id, domain])
	if (domain == Domains.NAVAL) != (category == &"naval") or (domain == Domains.AEREO) != (category == &"aereo"):
		errors.append("UnitDef '%s': el dominio %s no coincide con la categoría %s" % [id, domain, category])
	if attack < 0:
		errors.append("UnitDef '%s' con ataque negativo" % id)
	if armor < 0:
		errors.append("UnitDef '%s' con armadura negativa" % id)
	if attack_range_raw <= 0:
		errors.append("UnitDef '%s' con alcance no positivo" % id)
	if attack_cooldown_ticks <= 0:
		errors.append("UnitDef '%s' con tiempo entre ataques no positivo" % id)
	if projectile_speed_raw < 0:
		errors.append("UnitDef '%s' con velocidad de proyectil negativa" % id)
	if sight_raw <= 0:
		errors.append("UnitDef '%s' con visión no positiva" % id)
	if capacity < 0 or fuel_upkeep < 0:
		errors.append("UnitDef '%s' con transporte o combustible negativos" % id)
	if burn_damage < 0:
		errors.append("UnitDef '%s' con quemadura negativa" % id)
	if capacity > 0 and domain == Domains.TIERRA:
		errors.append("UnitDef '%s' transporta pero su dominio es tierra" % id)
	if not Domains.is_valid(cargo_domain):
		errors.append("UnitDef '%s' con dominio de carga desconocido: %s" % [id, cargo_domain])
	if capacity > 0 and cargo_domain == Domains.NAVAL:
		errors.append("UnitDef '%s' transporta navíos: solo lleva tierra o aeronaves" % id)
	if cargo_domain == Domains.AEREO and not (capacity > 0 and domain == Domains.NAVAL):
		errors.append("UnitDef '%s' lleva aeronaves: solo puede hacerlo un barco" % id)
	for target_category: StringName in bonus_vs.keys():
		if target_category == &"":
			errors.append("UnitDef '%s' tiene un bonus sin categoría" % id)
		# Porcentaje de daño: -100 bloquea el ataque (no puede golpear a esa categoría),
		# entre -99 y 0 es castigo, por encima de 0 es ventaja.
		var value := int(bonus_vs[target_category])
		if value < -100 or value > 400:
			errors.append("UnitDef '%s' tiene un bonus fuera de rango contra %s: %d" % [id, target_category, value])
	return errors


func localized_name() -> String:
	## Nombre para la interfaz. Se resuelve al pintar, así que cambiar de idioma
	## no toca los datos ni la simulación.
	return Locale.data_text(&"unit", id, display_name)
