class_name LoadUnitCommand
extends GameCommand

## Orden de subir una unidad a un transporte pegado a ella (docs/31 §8).
## entity_id es el transporte y target_id la unidad que sube.

var entity_id: int = 0
var target_id: int = 0


func _init() -> void:
	type = Type.LOAD_UNIT


func validate(state: GameState) -> bool:
	var transport := state.get_entity(entity_id)
	if transport == null or not transport.is_alive() or transport.is_building:
		return false
	if transport.owner_id != player_id:
		return false
	var cargo := state.get_entity(target_id)
	if cargo == null or not cargo.is_alive() or cargo.is_building:
		return false
	if cargo.owner_id != player_id or cargo.id == transport.id:
		return false
	return TransportRules.can_load(state, transport, cargo)


func apply(state: GameState) -> void:
	var cargo := state.get_entity(target_id)
	if cargo == null:
		return
	cargo.clear_path()
	cargo.clear_task()
	state.embark_entity(target_id, entity_id)


func _serialize_payload(buffer: StreamPeerBuffer) -> void:
	buffer.put_32(entity_id)
	buffer.put_32(target_id)


func _deserialize_payload(buffer: StreamPeerBuffer) -> void:
	entity_id = buffer.get_32()
	target_id = buffer.get_32()
