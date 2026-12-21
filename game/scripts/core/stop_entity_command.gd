class_name StopEntityCommand
extends GameCommand

## Detiene una entidad.

var entity_id: int = 0


func _init() -> void:
	type = Type.STOP_ENTITY


func validate(state: GameState) -> bool:
	var entity := state.get_entity(entity_id)
	return entity != null and entity.is_alive() and entity.owner_id == player_id


func apply(state: GameState) -> void:
	var entity := state.get_entity(entity_id)
	if entity != null:
		entity.clear_path()
		entity.clear_task()


func _serialize_payload(buffer: StreamPeerBuffer) -> void:
	buffer.put_32(entity_id)


func _deserialize_payload(buffer: StreamPeerBuffer) -> void:
	entity_id = buffer.get_32()
