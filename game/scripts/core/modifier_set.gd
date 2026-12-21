class_name ModifierSet
extends RefCounted

## Modificadores agregados de un jugador, calculados a partir de las
## tecnologías que ha aprendido. Cada punto guarda de qué tecnología viene, así
## que cualquier desbalance se puede rastrear hasta su origen sin instrumentar
## nada. El conjunto es inmutable una vez construido: se recalcula al aprender
## una tecnología, nunca se muta en caliente.

const ANY: StringName = &"any"

var attack_add: Dictionary = {}
var attack_percent: Dictionary = {}
var armor_add: Dictionary = {}
var armor_percent: Dictionary = {}
var gather_percent: Dictionary = {}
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


func _resolve(table: Dictionary, key: StringName) -> int:
	return int(table.get(ANY, 0)) + int(table.get(key, 0))


func is_empty() -> bool:
	return (
		attack_add.is_empty()
		and attack_percent.is_empty()
		and armor_add.is_empty()
		and armor_percent.is_empty()
		and gather_percent.is_empty()
	)


func sources_for(kind: StringName, target: StringName) -> Array:
	return sources.get("%s:%s" % [kind, target], [])
