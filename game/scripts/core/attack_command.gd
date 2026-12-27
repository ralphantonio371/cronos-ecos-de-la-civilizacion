class_name AttackCommand
extends GameCommand

## Orden de atacar una entidad concreta. La validación ocurre dentro de la
## simulación: el cliente no decide si un ataque es legal.

var entity_id: int = 0
var target_id: int = 0


func _init() -> void:
	type = Type.ATTACK


func validate(state: GameState) -> bool:
	var entity := state.get_entity(entity_id)
	if entity == null or not entity.is_alive() or entity.is_building:
		return false
	if entity.owner_id != player_id:
		return false
	if entity.attack <= 0:
		return false
	var target := state.get_entity(target_id)
	if target == null or not target.is_alive():
		return false
	if target.owner_id == player_id:
		return false
	return CombatRules.can_attack(state, entity, target)


func apply(state: GameState) -> void:
	var entity := state.get_entity(entity_id)
	if entity == null:
		return
	entity.clear_path()
	entity.task = SimEntity.Task.ATTACK
	entity.attack_target_id = target_id
	entity.attack_cooldown_remaining = 0
	entity.gather_target_id = 0


func _serialize_payload(buffer: StreamPeerBuffer) -> void:
	buffer.put_32(entity_id)
	buffer.put_32(target_id)


func _deserialize_payload(buffer: StreamPeerBuffer) -> void:
	entity_id = buffer.get_32()
	target_id = buffer.get_32()
