class_name GatherCommand
extends GameCommand

## Orden de recolectar un nodo de recurso concreto.

var entity_id: int = 0
var target_id: int = 0


func _init() -> void:
	type = Type.GATHER


func validate(state: GameState) -> bool:
	var entity := state.get_entity(entity_id)
	if entity == null or not entity.is_alive() or entity.is_building:
		return false
	if entity.owner_id != player_id:
		return false
	if entity.carry_capacity <= 0 or entity.gather_ticks_per_unit <= 0:
		return false
	var target := state.get_entity(target_id)
	if target == null or not target.is_alive():
		return false
	return target.resource_amount > 0 and target.resource_kind != &""


func apply(state: GameState) -> void:
	var entity := state.get_entity(entity_id)
	if entity == null:
		return
	entity.clear_path()
	entity.gather_target_id = target_id
	entity.gather_progress = 0
	entity.task = SimEntity.Task.GATHER


func _serialize_payload(buffer: StreamPeerBuffer) -> void:
	buffer.put_32(entity_id)
	buffer.put_32(target_id)


func _deserialize_payload(buffer: StreamPeerBuffer) -> void:
	entity_id = buffer.get_32()
	target_id = buffer.get_32()
