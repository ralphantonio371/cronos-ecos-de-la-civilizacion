class_name CombatMath
extends RefCounted

## Fórmula de daño pura y entera. Vive aparte del sistema para poder probarla
## sin montar una partida, y para que cualquier cambio de balance sea visible
## en un único sitio.
##
## Daño por golpe = max(1, (ataque_efectivo - armadura)) * (100 + bonus) / 100
## donde ataque_efectivo ya incluye la veteranía y el bonus es el porcentaje
## contra la categoría del defensor. Todo con división entera truncada, así que
## el resultado es idéntico en cualquier máquina.

const MINIMUM_DAMAGE: int = 1


static func effective_attack(attack: int, veteran_bonus_percent: int) -> int:
	return attack * (100 + maxi(veteran_bonus_percent, 0)) / 100


static func bonus_percent(bonus_vs: Dictionary, defender_category: StringName) -> int:
	## Solo se aplica el mejor bonus contra la categoría: los bonus no se suman
	## entre sí para que el balance sea predecible.
	var best := 0
	for category: StringName in bonus_vs.keys():
		if category != defender_category:
			continue
		best = maxi(best, int(bonus_vs[category]))
	return best


## -100 o menos en la tabla bloquea el ataque contra esa categoría.
static func is_blocked(bonus_vs: Dictionary, defender_key: StringName) -> bool:
	return bonus_vs.has(defender_key) and int(bonus_vs[defender_key]) <= -100


## La tabla declara capacidad contra esa categoría (un valor por encima de -100).
## Los objetivos aéreos y navales solo los golpea quien lo declara.
static func declares(bonus_vs: Dictionary, defender_key: StringName) -> bool:
	return bonus_vs.has(defender_key) and int(bonus_vs[defender_key]) > -100


static func damage_per_hit(
	attack: int,
	veteran_bonus_percent: int,
	bonus_percent_value: int,
	defender_armor: int
) -> int:
	var attack_value := effective_attack(attack, veteran_bonus_percent)
	var raw := attack_value - defender_armor
	if raw < MINIMUM_DAMAGE:
		raw = MINIMUM_DAMAGE
	var scaled := raw * (100 + maxi(bonus_percent_value, 0)) / 100
	return maxi(scaled, MINIMUM_DAMAGE)


static func attack_with_modifiers(
	attack: int,
	veteran_bonus_percent_value: int,
	modifiers: ModifierSet,
	category: StringName
) -> int:
	## El bono plano de las tecnologías se suma antes de los porcentajes; los
	## porcentajes de veterania y de tecnología se acumulan y se aplican juntos.
	if modifiers == null:
		return effective_attack(attack, veteran_bonus_percent_value)
	var with_flat := attack + modifiers.attack_bonus(category)
	var total_percent := veteran_bonus_percent_value + modifiers.attack_bonus_percent(category)
	return with_flat * (100 + maxi(total_percent, 0)) / 100


static func armor_with_modifiers(armor: int, modifiers: ModifierSet, category: StringName) -> int:
	if modifiers == null:
		return armor
	var with_flat := armor + modifiers.armor_bonus(category)
	var total_percent := modifiers.armor_bonus_percent(category)
	return with_flat * (100 + maxi(total_percent, 0)) / 100


static func veteran_bonus_percent(kills: int) -> int:
	## Cada tres bajas suben un grado, con un máximo de tres grados y un diez
	## por ciento de ataque por grado.
	var rank := mini(kills / 3, 3)
	return rank * 10


static func rank_of(kills: int) -> int:
	return mini(kills / 3, 3)
