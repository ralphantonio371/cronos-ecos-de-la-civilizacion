class_name MovementSystem
extends RefCounted

## Movimiento determinista en dos capas:
##   1. Seguimiento de ruta por waypoints con aritmética entera.
##   2. Separación de colisiones por empuje, en dos pasadas, usando un hash
##      espacial por celdas.
## Sin mapa (modo heredado de la Fase 1) solo integra velocidades, para que las
## pruebas antiguas sigan siendo válidas.

const TICK_MS: int = 50
const COLLISION_PASSES: int = 2
const BUCKET_KEY_FACTOR: int = 100000
## Unidad bloqueada: ticks sin avanzar antes de ignorar colisiones, y duración
## de esa ventana de paso.
const STUCK_TICKS: int = 12
const GHOST_TICKS: int = 24


func step(state: GameState) -> void:
	if state.map == null:
		_step_velocity_only(state)
		return
	_follow_paths(state)
	_resolve_collisions(state)
	_update_stuck(state)


func _step_velocity_only(state: GameState) -> void:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_alive():
			continue
		var velocity_x := entity.velocity.x.raw
		var velocity_y := entity.velocity.y.raw
		if velocity_x == 0 and velocity_y == 0:
			continue
		entity.position.x.raw += (velocity_x * TICK_MS) / 1000
		entity.position.y.raw += (velocity_y * TICK_MS) / 1000


func _follow_paths(state: GameState) -> void:
	var map := state.map
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_alive() or not entity.has_path() or not state.is_operative(entity):
			continue
		var target_cell := entity.path[entity.path_index]
		var center := map.world_center_raw(target_cell)
		var dx := center.x - entity.position.x.raw
		var dy := center.y - entity.position.y.raw
		var direction := FixedMath.direction(dx, dy)
		if direction == Vector3i.ZERO:
			_advance_waypoint(entity)
			continue
		var step_distance := (entity.speed_raw * TICK_MS) / 1000
		var is_last_waypoint := entity.path_index == entity.path.size() - 1
		# En el último waypoint basta con acercarse al radio de la unidad: así
		# las unidades no se empujan eternamente por querer el centro exacto.
		var arrive_threshold := step_distance
		if is_last_waypoint:
			arrive_threshold = maxi(step_distance, entity.radius_raw)
		if direction.z <= arrive_threshold:
			entity.position.x.raw = center.x
			entity.position.y.raw = center.y
			_advance_waypoint(entity)
			continue
		entity.position.x.raw += (direction.x * step_distance) / FixedMath.ONE
		entity.position.y.raw += (direction.y * step_distance) / FixedMath.ONE
		entity.velocity = FixedVec2.from_raw(
			direction.x * entity.speed_raw / FixedMath.ONE,
			direction.y * entity.speed_raw / FixedMath.ONE
		)


func _advance_waypoint(entity: SimEntity) -> void:
	entity.path_index += 1
	if entity.path_index >= entity.path.size():
		entity.clear_path()


func _resolve_collisions(state: GameState) -> void:
	for _pass: int in range(COLLISION_PASSES):
		var buckets := _build_buckets(state)
		for entity_id: int in state.sorted_entity_ids():
			var first: SimEntity = state.entities[entity_id]
			if not first.is_alive():
				continue
			var key := _bucket_key(first)
			var base_x := key % BUCKET_KEY_FACTOR
			var base_y := key / BUCKET_KEY_FACTOR
			for offset_y: int in range(-1, 2):
				for offset_x: int in range(-1, 2):
					var neighbor_key := (base_y + offset_y) * BUCKET_KEY_FACTOR + (base_x + offset_x)
					if not buckets.has(neighbor_key):
						continue
					var bucket: PackedInt32Array = buckets[neighbor_key]
					for other_id: int in bucket:
						if other_id <= first.id:
							continue
						var second: SimEntity = state.entities[other_id]
						if not second.is_alive():
							continue
						_separate(state, first, second)


func _build_buckets(state: GameState) -> Dictionary:
	var buckets := {}
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_alive():
			continue
		var key := _bucket_key(entity)
		if not buckets.has(key):
			buckets[key] = PackedInt32Array()
		var bucket: PackedInt32Array = buckets[key]
		bucket.append(entity.id)
		buckets[key] = bucket
	return buckets


func _bucket_key(entity: SimEntity) -> int:
	var cell_x := entity.position.x.raw / MapDef.CELL_SIZE_RAW
	var cell_y := entity.position.y.raw / MapDef.CELL_SIZE_RAW
	return cell_y * BUCKET_KEY_FACTOR + cell_x


func _separate(state: GameState, first: SimEntity, second: SimEntity) -> void:
	if first.immovable and second.immovable:
		return
	if first.ghost_ticks > 0 or second.ghost_ticks > 0:
		# Una unidad en ventana anti-atasco atraviesa a las demás; los
		# edificios siguen siendo sólidos porque son inamovibles.
		return
	var dx := second.position.x.raw - first.position.x.raw
	var dy := second.position.y.raw - first.position.y.raw
	var minimum_distance := first.radius_raw + second.radius_raw
	var distance_squared := dx * dx + dy * dy
	if distance_squared >= minimum_distance * minimum_distance:
		return
	var distance := FixedMath.integer_sqrt(distance_squared)
	if distance == 0:
		# Empuje determinista cuando dos entidades comparten posición exacta.
		dx = 1 if (first.id + second.id) % 2 == 0 else -1
		dy = 1 if first.id % 2 == 0 else -1
		distance = FixedMath.integer_sqrt(dx * dx + dy * dy)
	var overlap := minimum_distance - distance
	if overlap <= 0:
		return

	if first.immovable:
		_push(state, second, dx * overlap / distance, dy * overlap / distance)
		return
	if second.immovable:
		_push(state, first, -dx * overlap / distance, -dy * overlap / distance)
		return

	var first_share := overlap / 2
	var second_share := overlap - first_share
	_push(state, first, -dx * first_share / distance, -dy * first_share / distance)
	_push(state, second, dx * second_share / distance, dy * second_share / distance)


func _push(state: GameState, entity: SimEntity, delta_x: int, delta_y: int) -> void:
	if delta_x == 0 and delta_y == 0:
		return
	var new_x := entity.position.x.raw + delta_x
	var new_y := entity.position.y.raw + delta_y
	if state.map != null:
		# Cada dominio tiene sus celdas: el agua no empuja a tierra ni al revés.
		var mask := state.map.passable_mask(entity.domain)
		var cell := state.map.cell_at_raw(new_x, new_y)
		if cell < 0 or mask[cell] != 1:
			# Empujar contra un obstáculo no debe meter unidades en la pared:
			# se intenta deslizar por cada eje antes de rendirse.
			var slide_x := state.map.cell_at_raw(new_x, entity.position.y.raw)
			if slide_x >= 0 and mask[slide_x] == 1:
				entity.position.x.raw = new_x
				return
			var slide_y := state.map.cell_at_raw(entity.position.x.raw, new_y)
			if slide_y >= 0 and mask[slide_y] == 1:
				entity.position.y.raw = new_y
			return
	entity.position.x.raw = new_x
	entity.position.y.raw = new_y


func _update_stuck(state: GameState) -> void:
	## Detecta unidades que tienen ruta pero no avanzan y les concede una
	## ventana sin colisión entre unidades. Es determinista porque solo depende
	## de posiciones y contadores enteros, procesados en orden de id.
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_alive():
			continue
		if entity.ghost_ticks > 0:
			entity.ghost_ticks -= 1
		var delta_x := entity.position.x.raw - entity.last_position_x_raw
		var delta_y := entity.position.y.raw - entity.last_position_y_raw
		entity.last_position_x_raw = entity.position.x.raw
		entity.last_position_y_raw = entity.position.y.raw
		if not entity.has_path() or entity.immovable:
			entity.stuck_ticks = 0
			continue
		var threshold := (entity.speed_raw * TICK_MS) / 1000
		threshold = threshold / 2
		if delta_x * delta_x + delta_y * delta_y >= threshold * threshold:
			entity.stuck_ticks = 0
			continue
		entity.stuck_ticks += 1
		if entity.stuck_ticks >= STUCK_TICKS:
			entity.stuck_ticks = 0
			entity.ghost_ticks = GHOST_TICKS
