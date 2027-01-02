class_name Spawner
extends RefCounted

## Creación de entidades a partir de las definiciones de datos. Centraliza las
## estadísticas para que no se dupliquen por el código.

const NODE_RADIUS_RAW: int = 260


## Radio máximo, en celdas, que se prueba para sacar una unidad del edificio.
const SPAWN_SEARCH_RADIUS: int = 8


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
	var hp := unit_def.hp
	var modifiers := state.modifiers_for(owner_id)
	var hp_percent := modifiers.hp_bonus_percent(unit_def.category)
	if hp_percent > 0:
		hp = hp * (100 + hp_percent) / 100
	var entity := state.spawn_entity(
		owner_id, unit_id, _free_spawn_position(state, position, unit_def.domain), FixedVec2.new(), hp
	)
	entity.domain = unit_def.domain
	entity.radius_raw = unit_def.radius_raw
	entity.speed_raw = unit_def.speed_raw
	var speed_percent := modifiers.speed_bonus_percent(unit_def.category)
	if unit_def.is_naval_transport():
		speed_percent += modifiers.transport_speed_bonus_percent()
	if speed_percent > 0:
		entity.speed_raw = entity.speed_raw * (100 + speed_percent) / 100
	entity.carry_capacity = unit_def.carry_capacity
	entity.gather_ticks_per_unit = unit_def.gather_ticks_per_unit
	entity.category = unit_def.category
	entity.attack = unit_def.attack
	entity.armor = unit_def.armor
	entity.attack_range_raw = unit_def.attack_range_raw
	entity.fuel_upkeep = unit_def.fuel_upkeep
	entity.transport_capacity = unit_def.capacity
	# Solo lo que ataca quema: un transporte sin ataque no recibe bonus de fuego.
	if unit_def.attack > 0:
		entity.burn_per_period = _burn_per_period(modifiers, unit_def.burn_damage, unit_def.category)
	entity.burn_naval_only = unit_def.burn_naval_only
	entity.attack_cooldown_ticks = unit_def.attack_cooldown_ticks
	var attack_speed := modifiers.attack_speed_bonus_percent(unit_def.category)
	if attack_speed > 0:
		entity.attack_cooldown_ticks = maxi(
			1, entity.attack_cooldown_ticks * 100 / (100 + attack_speed)
		)
	entity.projectiles_enabled = unit_def.projectile_speed_raw > 0
	var vision_percent := modifiers.vision_bonus_percent(unit_def.category)
	entity.sight_raw = unit_def.sight_raw
	if vision_percent > 0:
		entity.sight_raw = entity.sight_raw * (100 + vision_percent) / 100
	var player := state.get_player(owner_id)
	if player != null:
		player.population_used += unit_def.population_cost
	return entity


## Los edificios ocupan sus celdas, así que una unidad creada en el centro del
## edificio nace dentro de un obstáculo y no puede trazar ninguna ruta. Se busca
## el anillo más cercano con una celda transitable, en orden fijo para que el
## resultado sea determinista, y se coloca la unidad en su centro.
static func _free_spawn_position(state: GameState, position: FixedVec2, domain: StringName = &"tierra") -> FixedVec2:
	if state.map == null:
		return position
	var cell := state.map.cell_at_raw(position.x.raw, position.y.raw)
	if cell < 0:
		return position
	# Un aéreo nace sobre el edificio: no necesita celda libre.
	if domain == Domains.AEREO:
		return position
	var mask := state.map.passable_mask(domain)
	if mask[cell] == 1:
		return position
	if domain == Domains.NAVAL:
		# Un naval nace en el agua más cercana al puerto (el puerto está en la costa).
		var water := Domains.nearest_water_cell(state.map, cell, Domains.WATER_SPAWN_RADIUS)
		if water < 0:
			return position
		var water_center := state.map.world_center_raw(water)
		return FixedVec2.from_raw(water_center.x, water_center.y)
	var origin_x := state.map.cell_x(cell)
	var origin_y := state.map.cell_y(cell)
	for radius: int in range(1, SPAWN_SEARCH_RADIUS + 1):
		for offset_y: int in range(-radius, radius + 1):
			for offset_x: int in range(-radius, radius + 1):
				if maxi(absi(offset_x), absi(offset_y)) != radius:
					continue
				if not state.map.in_bounds(origin_x + offset_x, origin_y + offset_y):
					continue
				var free_cell := state.map.index(origin_x + offset_x, origin_y + offset_y)
				if mask[free_cell] != 1:
					continue
				var center := state.map.world_center_raw(free_cell)
				return FixedVec2.from_raw(center.x, center.y)
	return position


## Quemadura por periodo de un atacante: la base más los bonus plano y porcentual de
## su categoría. Entero y sin acumular: el mismo estado da siempre el mismo valor.
static func _burn_per_period(modifiers: ModifierSet, base: int, category: StringName) -> int:
	var burn := base + modifiers.burn_add_bonus(category)
	var percent := modifiers.burn_percent_bonus(category)
	if burn > 0 and percent > 0:
		burn = burn * (100 + percent) / 100
	return maxi(0, burn)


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
	entity.attack = building_def.attack
	entity.attack_range_raw = building_def.attack_range_raw
	entity.attack_cooldown_ticks = building_def.attack_cooldown_ticks
	if building_def.attack > 0:
		# Las torres de una civilización con fuego griego también queman (docs/03).
		var building_modifiers := state.modifiers_for(owner_id)
		entity.burn_per_period = _burn_per_period(building_modifiers, 0, &"torre")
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
