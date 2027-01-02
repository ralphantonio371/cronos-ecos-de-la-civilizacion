class_name CombatRules
extends RefCounted

## Quién puede atacar a quién (docs/04 §2.1). Las reglas son:
##   1. Un objetivo aéreo o naval solo lo ataca quien declara esa categoría en su
##      tabla de bonus (antiaéreo para los aéreos; buques para los navales). El
##      resto no lo ve: las unidades terrestres no pueden golpear aviones.
##   2. Una tabla con -100 o menos contra una categoría bloquea el ataque.
##   3. Un atacante naval solo golpea desde el agua o la costa adyacente.
## Las bonificaciones de daño ya no viven aquí: CombatMath las aplica.

## Categoría con la que se mide el defensor en las tablas. Los edificios no tienen
## categoría de combate propia; se tratan como «edificio» solo en las tablas.
const BUILDING_KEY: StringName = &"edificio"


## Tabla de bonus del atacante: la de su unidad o la de su edificio.
static func bonus_table(attacker: SimEntity) -> Dictionary:
	if attacker == null:
		return {}
	if attacker.is_building:
		var building_def := GameData.building(attacker.type_id)
		return building_def.bonus_vs if building_def != null else {}
	var unit_def := GameData.unit(attacker.type_id)
	return unit_def.bonus_vs if unit_def != null else {}


static func defender_key(target: SimEntity) -> StringName:
	return BUILDING_KEY if target.is_building else target.category


static func can_attack(state: GameState, attacker: SimEntity, target: SimEntity) -> bool:
	if attacker == null or target == null:
		return false
	var table := bonus_table(attacker)
	var key := defender_key(target)
	if CombatMath.is_blocked(table, key):
		return false
	# Regla 1: los dominios aéreo y naval exigen declaración explícita.
	if not target.is_building and target.domain != Domains.TIERRA:
		if not CombatMath.declares(table, key):
			return false
	# Regla 3: el naval golpea desde el agua o la costa.
	if attacker.domain == Domains.NAVAL and state != null and state.map != null:
		if target.is_building:
			var footprint := 1
			var building_def := GameData.building(target.type_id)
			if building_def != null:
				footprint = building_def.footprint
			var cell := state.map.cell_at_raw(target.position.x.raw, target.position.y.raw)
			if cell < 0:
				return false
			if not Domains.is_coastal_target(
				state.map, state.map.cell_x(cell), state.map.cell_y(cell), footprint
			):
				return false
		else:
			var cell := state.map.cell_at_raw(target.position.x.raw, target.position.y.raw)
			if cell < 0:
				return false
			if not Domains.is_coastal_target(state.map, state.map.cell_x(cell), state.map.cell_y(cell), 1):
				return false
	return true
