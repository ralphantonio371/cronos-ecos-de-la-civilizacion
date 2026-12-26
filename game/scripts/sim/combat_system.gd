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


func step(state: GameState) -> void:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.get_entity(entity_id)
		if entity == null or not entity.is_alive() or entity.is_building:
			continue
		if entity.task != SimEntity.Task.ATTACK:
			continue
		_step_attack(state, entity)


func _step_attack(state: GameState, entity: SimEntity) -> void:
	var target: SimEntity = state.get_entity(entity.attack_target_id)
	if target == null or not target.is_alive() or target.owner_id == entity.owner_id:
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


func _apply_hit(state: GameState, attacker: SimEntity, defender: SimEntity) -> void:
	var attacker_def := GameData.unit(attacker.type_id)
	var bonus := 0
	if attacker_def != null:
		bonus = CombatMath.bonus_percent(attacker_def.bonus_vs, defender.category)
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
