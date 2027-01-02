class_name CombatSystem
extends RefCounted

## Combate cuerpo a cuerpo y a distancia. Cuando una unidad tiene la tarea de
## atacar, se acerca hasta su alcance, espera su tiempo entre golpes y aplica
## el daño de `CombatMath`. Las bajas salen del estado en el mismo tick, así que
## el hash de la simulación refleja siempre el resultado exacto.
##
## Los proyectiles son visuales: la simulación resuelve el impacto al instante
## para no añadir estado volátil ni romper el determinismo. Se documenta como
## decisión consciente en `docs/progreso/fase_04.md`.

const CLOSING_MARGIN_RAW: int = 200
## La quemadura dura cinco periodos de 20 ticks (100 ticks). Cada periodo resta
## `burn_received` de vida. Un golpe nuevo reinicia la cuenta; no se acumula.
const BURN_TICKS: int = 100
const BURN_PERIOD_TICKS: int = 20


func step(state: GameState) -> void:
	# El fuego va antes que los golpes: el golpe que enciende no quema en su mismo tick.
	_step_burn(state)
	_step_towers(state)
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.get_entity(entity_id)
		if entity == null or not entity.is_alive() or entity.is_building or not state.is_operative(entity):
			continue
		if entity.task != SimEntity.Task.ATTACK:
			continue
		_step_attack(state, entity)


## Edificios defensivos: disparan a la unidad enemiga más cercana dentro de su
## alcance, con su cadencia. Usan el mismo cálculo de daño que las unidades.
func _step_towers(state: GameState) -> void:
	for entity_id: int in state.sorted_entity_ids():
		var tower: SimEntity = state.get_entity(entity_id)
		if tower == null or not tower.is_alive() or not tower.is_building or tower.attack <= 0:
			continue
		if tower.attack_cooldown_remaining > 0:
			tower.attack_cooldown_remaining -= 1
			continue
		var target := _nearest_enemy_unit_in_range(state, tower)
		if target == null:
			continue
		_apply_hit(state, tower, target)
		tower.attack_cooldown_remaining = tower.attack_cooldown_ticks


## Unidad viva enemiga más cercana al edificio dentro de su alcance; empate por id.
func _nearest_enemy_unit_in_range(state: GameState, tower: SimEntity) -> SimEntity:
	var best: SimEntity = null
	var best_distance := 0x7FFFFFFFFFFFFFFF
	for entity_id: int in state.sorted_entity_ids():
		var candidate: SimEntity = state.get_entity(entity_id)
		# Los nodos de recursos (owner 0) no son enemigos: la torre no los destruye.
		if candidate == null or not candidate.is_alive() or candidate.is_building:
			continue
		if candidate.resource_kind != &"" or candidate.owner_id == 0:
			continue
		if candidate.owner_id == tower.owner_id:
			continue
		if not CombatRules.can_attack(state, tower, candidate):
			continue
		var dx := candidate.position.x.raw - tower.position.x.raw
		var dy := candidate.position.y.raw - tower.position.y.raw
		var distance_squared := dx * dx + dy * dy
		var reach := tower.attack_range_raw + candidate.radius_raw
		if distance_squared > reach * reach:
			continue
		if distance_squared < best_distance:
			best_distance = distance_squared
			best = candidate
	return best


func _step_attack(state: GameState, entity: SimEntity) -> void:
	var target: SimEntity = state.get_entity(entity.attack_target_id)
	if target == null or not target.is_alive() or target.owner_id == entity.owner_id:
		entity.clear_task()
		entity.clear_path()
		return
	if not CombatRules.can_attack(state, entity, target):
		# Un naval con el objetivo tierra adentro, o un terrestre contra un avión:
		# la orden no se puede cumplir, así que se suelta.
		entity.clear_task()
		entity.clear_path()
		return
	var reach := PathHelper.attack_reach(entity, target)
	var dx := target.position.x.raw - entity.position.x.raw
	var dy := target.position.y.raw - entity.position.y.raw
	var distance_squared := dx * dx + dy * dy
	if distance_squared > reach * reach:
		if not entity.has_path():
			# Sin ruta no hay forma de llegar: se suelta la orden para que la IA
			# reasigne la unidad, en vez de esperar un camino que no existe.
			if not PathHelper.approach(
				state, entity, target, reach, PathHelper.attack_radius(target), not target.is_building
			):
				entity.clear_task()
			elif entity.path.size() <= 1:
				# Ya está en la única celda desde la que podría golpear y aun así
				# queda fuera de alcance: recalcular cada tick costaba un A* por
				# tick y unidad (medido: 16 minutos por partida). Se suelta la orden.
				entity.clear_path()
				entity.clear_task()
		return
	entity.clear_path()
	if entity.attack_cooldown_remaining > 0:
		entity.attack_cooldown_remaining -= 1
		return
	_apply_hit(state, entity, target)
	entity.attack_cooldown_remaining = entity.attack_cooldown_ticks


## Un golpe quema al objetivo si el atacante quema y el objetivo entra en el filtro:
## los dromones de fuego solo prenden en barcos, los dhows en cualquier objetivo.
static func burns(attacker: SimEntity, defender: SimEntity) -> bool:
	if attacker.burn_per_period <= 0 or not defender.is_alive():
		return false
	return not attacker.burn_naval_only or defender.domain == Domains.NAVAL


## Cada periodo de la quemadura resta vida. Si la quemadura mata, la baja se anota
## al atacante que la encendió.
func _step_burn(state: GameState) -> void:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities.get(entity_id, null)
		if entity == null or not entity.is_alive() or entity.burn_ticks_left <= 0:
			continue
		if entity.burn_ticks_left % BURN_PERIOD_TICKS == 0:
			entity.hp -= entity.burn_received
			if entity.hp <= 0:
				state.kill_entity(entity.id, entity.burn_source)
				continue
		entity.burn_ticks_left -= 1


func _apply_hit(state: GameState, attacker: SimEntity, defender: SimEntity) -> void:
	var bonus := CombatMath.bonus_percent(
		CombatRules.bonus_table(attacker), CombatRules.defender_key(defender)
	)
	var attacker_modifiers := state.modifiers_for(attacker.owner_id)
	var defender_modifiers := state.modifiers_for(defender.owner_id)
	var effective := CombatMath.attack_with_modifiers(
		attacker.attack,
		CombatMath.veteran_bonus_percent(attacker.kills),
		attacker_modifiers,
		attacker.category
	)
	var defender_armor := CombatMath.armor_with_modifiers(
		defender.armor, defender_modifiers, defender.category
	)
	var damage := CombatMath.damage_per_hit(
		effective,
		0,
		bonus,
		defender_armor
	)
	defender.hp -= damage
	if defender.hp <= 0:
		state.kill_entity(defender.id, attacker.id)
	elif burns(attacker, defender):
		defender.burn_received = attacker.burn_per_period
		defender.burn_ticks_left = BURN_TICKS
		defender.burn_source = attacker.id
