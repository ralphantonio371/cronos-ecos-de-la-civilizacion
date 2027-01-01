class_name ModifierSet
extends RefCounted

## Modificadores agregados de un jugador, calculados a partir de las
## tecnologías que ha aprendido. Cada punto guarda de qué tecnología viene, así
## que cualquier desbalance se puede rastrear hasta su origen sin instrumentar
## nada. El conjunto es inmutable una vez construido: se recalcula al aprender
## una tecnología, nunca se muta en caliente.

const ANY: StringName = &"any"
## Destino de los bonus que solo tocan a los transportes navales (docs/03, vikingos).
const TRANSPORT_TARGET: StringName = &"transporte_naval"

var attack_add: Dictionary = {}
var attack_percent: Dictionary = {}
var armor_add: Dictionary = {}
var armor_percent: Dictionary = {}
var hp_percent: Dictionary = {}
var speed_percent: Dictionary = {}
var attack_speed_percent: Dictionary = {}
var cost_percent: Dictionary = {}
var gather_percent: Dictionary = {}
var research_percent: Dictionary = {}
var vision_percent: Dictionary = {}
## Quemadura por periodo que se suma a lo que ya causa el atacante (plana).
var burn_add: Dictionary = {}
## Porcentaje sobre la quemadura que ya causa el atacante.
var burn_percent: Dictionary = {}
## Porcentaje sobre la capacidad de carga de los transportes.
var transport_capacity_percent: Dictionary = {}
## Oro por cada edificio enemigo destruido cerca de la costa (docs/03, saqueo costero).
var coastal_loot: Dictionary = {}
## Oro por cada unidad desembarcada desde un transporte naval (docs/03, comercio marítimo).
var naval_gold: Dictionary = {}
## Clave "tipo:objetivo" -> Array de ids de tecnología que aportaron.
var sources: Dictionary = {}


static func build(tech_ids: Array) -> ModifierSet:
	var modifiers := ModifierSet.new()
	var sorted_ids: Array = tech_ids.duplicate()
	sorted_ids.sort()
	for tech_id: StringName in sorted_ids:
		var tech_def := GameData.tech(tech_id)
		if tech_def == null:
			continue
		for effect: Dictionary in tech_def.effects:
			modifiers._apply_effect(tech_def.id, effect)
	return modifiers


static func build_for(player: PlayerState) -> ModifierSet:
	## Junta los bonus de la civilización, los suyos de legado y las tecnologías
	## aprendidas. El origen de cada punto queda en `sources` con el prefijo
	## `civ:` o `legacy:`, así que un desbalance siempre se puede rastrear.
	var modifiers := ModifierSet.new()
	if player == null:
		return modifiers
	if player.civilization != &"":
		var civ := GameData.civilization(player.civilization)
		if civ != null:
			for bonus: Dictionary in civ.bonuses:
				var bonus_id: StringName = bonus.get("id", &"")
				for effect: Dictionary in bonus.get("effects", []):
					modifiers._apply_effect(StringName("civ:%s:%s" % [civ.id, bonus_id]), effect)
			if player.legacy_active:
				for effect: Dictionary in civ.legacy_effects:
					modifiers._apply_effect(StringName("legacy:%s" % civ.id), effect)
	for tech_id: StringName in player.techs:
		var tech_def := GameData.tech(tech_id)
		if tech_def == null:
			continue
		for effect: Dictionary in tech_def.effects:
			modifiers._apply_effect(tech_def.id, effect)
	return modifiers


func _apply_effect(tech_id: StringName, effect: Dictionary) -> void:
	var kind: StringName = effect.get("kind", &"")
	var target: StringName = effect.get("target", ANY)
	var add := int(effect.get("add", 0))
	var percent := int(effect.get("percent", 0))
	var source_key := "%s:%s" % [kind, target]
	if not sources.has(source_key):
		sources[source_key] = []
	sources[source_key].append(tech_id)
	match kind:
		&"unit_attack":
			_accumulate(attack_add, target, add)
			_accumulate(attack_percent, target, percent)
		&"unit_armor":
			_accumulate(armor_add, target, add)
			_accumulate(armor_percent, target, percent)
		&"gather":
			_accumulate(gather_percent, target, percent)
		&"unit_hp":
			_accumulate(hp_percent, target, percent)
		&"unit_speed":
			_accumulate(speed_percent, target, percent)
		&"attack_speed":
			_accumulate(attack_speed_percent, target, percent)
		&"unit_cost":
			_accumulate(cost_percent, target, percent)
		&"research_speed":
			_accumulate(research_percent, target, percent)
		&"vision":
			_accumulate(vision_percent, target, percent)
		&"burn_add":
			_accumulate(burn_add, target, add)
		&"burn":
			_accumulate(burn_percent, target, percent)
		&"transport_capacity":
			_accumulate(transport_capacity_percent, target, percent)
		&"coastal_loot":
			_accumulate(coastal_loot, target, add)
		&"naval_gold":
			_accumulate(naval_gold, target, add)


func _accumulate(table: Dictionary, target: StringName, amount: int) -> void:
	if amount == 0:
		return
	table[target] = int(table.get(target, 0)) + amount


func attack_bonus(category: StringName) -> int:
	return _resolve(attack_add, category)


func attack_bonus_percent(category: StringName) -> int:
	return _resolve(attack_percent, category)


func armor_bonus(category: StringName) -> int:
	return _resolve(armor_add, category)


func armor_bonus_percent(category: StringName) -> int:
	return _resolve(armor_percent, category)


func gather_bonus_percent(resource_key: StringName) -> int:
	return _resolve(gather_percent, resource_key)


func hp_bonus_percent(category: StringName) -> int:
	return _resolve(hp_percent, category)


func speed_bonus_percent(category: StringName) -> int:
	return _resolve(speed_percent, category)


func attack_speed_bonus_percent(category: StringName) -> int:
	return _resolve(attack_speed_percent, category)


func cost_reduction_percent(category: StringName) -> int:
	return _resolve(cost_percent, category)


func adjusted_unit_cost(base_cost: Dictionary, category: StringName) -> Dictionary:
	## Un porcentaje de coste positivo abarata la unidad. Se trunca hacia abajo
	## y nunca deja un recurso en negativo.
	var reduction := cost_reduction_percent(category)
	if reduction <= 0:
		return base_cost.duplicate()
	var adjusted := {}
	for key: StringName in base_cost.keys():
		var value := int(base_cost[key])
		adjusted[key] = maxi(0, value * (100 - mini(reduction, 100)) / 100)
	return adjusted


func research_speed_percent() -> int:
	return _resolve(research_percent, ANY)


func vision_bonus_percent(category: StringName) -> int:
	return _resolve(vision_percent, category)


func burn_add_bonus(category: StringName) -> int:
	return _resolve(burn_add, category)


func burn_percent_bonus(category: StringName) -> int:
	return _resolve(burn_percent, category)


## Velocidad extra solo para los transportes navales. Se lee sin sumar ANY: la
## velocidad general ya lo incluye por categoría y no debe contarse dos veces.
func transport_speed_bonus_percent() -> int:
	return int(speed_percent.get(TRANSPORT_TARGET, 0))


## Capacidad extra solo para los transportes navales (misma regla que arriba).
func transport_capacity_bonus_percent() -> int:
	return int(transport_capacity_percent.get(TRANSPORT_TARGET, 0))


func _resolve(table: Dictionary, key: StringName) -> int:
	return int(table.get(ANY, 0)) + int(table.get(key, 0))


## Oro del saqueo costero por edificio destruido (suma de todos los orígenes).
func coastal_loot_gold() -> int:
	return int(coastal_loot.get(ANY, 0))


## Oro por unidad desembarcada por mar.
func naval_gold_per_unit() -> int:
	return int(naval_gold.get(ANY, 0))


func is_empty() -> bool:
	return (
		coastal_loot.is_empty()
		and naval_gold.is_empty()
		and burn_add.is_empty()
		and burn_percent.is_empty()
		and transport_capacity_percent.is_empty()
		and attack_add.is_empty()
		and attack_percent.is_empty()
		and armor_add.is_empty()
		and armor_percent.is_empty()
		and gather_percent.is_empty()
		and hp_percent.is_empty()
		and speed_percent.is_empty()
		and attack_speed_percent.is_empty()
		and cost_percent.is_empty()
		and research_percent.is_empty()
		and vision_percent.is_empty()
	)


func sources_for(kind: StringName, target: StringName) -> Array:
	return sources.get("%s:%s" % [kind, target], [])
