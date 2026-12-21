class_name Spawner
extends RefCounted

## Creación de entidades a partir de las definiciones de datos. Centraliza las
## estadísticas para que no se dupliquen por el código.

const NODE_RADIUS_RAW: int = 260


static func spawn_unit(
	state: GameState,
	owner_id: int,
	unit_id: StringName,
	position: FixedVec2
) -> SimEntity:
	var unit_def := GameData.unit(unit_id)
	if unit_def == null:
		push_error("Spawner: unidad desconocida %s" % unit_id)
		return null
	var entity := state.spawn_entity(owner_id, unit_id, position, FixedVec2.new(), unit_def.hp)
	entity.radius_raw = unit_def.radius_raw
	entity.speed_raw = unit_def.speed_raw
	entity.carry_capacity = unit_def.carry_capacity
	entity.gather_ticks_per_unit = unit_def.gather_ticks_per_unit
	entity.category = unit_def.category
	entity.attack = unit_def.attack
	entity.armor = unit_def.armor
	entity.attack_range_raw = unit_def.attack_range_raw
	entity.attack_cooldown_ticks = unit_def.attack_cooldown_ticks
	entity.projectiles_enabled = unit_def.projectile_speed_raw > 0
	entity.sight_raw = unit_def.sight_raw
	var player := state.get_player(owner_id)
	if player != null:
		player.population_used += unit_def.population_cost
	return entity


static func spawn_building(
	state: GameState,
	owner_id: int,
	building_id: StringName,
	position: FixedVec2
) -> SimEntity:
	var building_def := GameData.building(building_id)
	if building_def == null:
		push_error("Spawner: edificio desconocido %s" % building_id)
		return null
	var entity := state.spawn_entity(owner_id, building_id, position, FixedVec2.new(), building_def.hp)
	entity.radius_raw = building_def.radius_raw
	entity.speed_raw = 0
	entity.immovable = true
	entity.is_building = true
	entity.sight_raw = building_def.sight_raw
	if state.map != null:
		var cell := state.map.cell_at_raw(position.x.raw, position.y.raw)
		if cell >= 0:
			state.map.occupy_square(
				state.map.cell_x(cell), state.map.cell_y(cell), building_def.footprint
			)
	var player := state.get_player(owner_id)
	if player != null:
		player.population_capacity += building_def.population_provided
	return entity


static func spawn_resource_node(
	state: GameState,
	resource_kind: StringName,
	position: FixedVec2,
	amount: int
) -> SimEntity:
	var entity := state.spawn_entity(0, &"nodo_recurso", position, FixedVec2.new(), 1)
	entity.radius_raw = NODE_RADIUS_RAW
	entity.speed_raw = 0
	entity.immovable = true
	entity.resource_kind = resource_kind
	entity.resource_amount = amount
	return entity
