class_name MoveEntityCommand
extends GameCommand

## Orden de mover una entidad hacia un objetivo. En la Fase 1 aproxima
## con una velocidad proporcional al vector restante, sin raíces cuadradas.

const APPROACH_FACTOR_RAW: int = 100

var entity_id: int = 0
var target: FixedVec2


func _init() -> void:
	type = Type.MOVE_ENTITY
	target = FixedVec2.new()


func validate(state: GameState) -> bool:
	var entity := state.get_entity(entity_id)
	if entity == null:
		return false
	if not entity.is_alive():
		return false
	return entity.owner_id == player_id


func apply(state: GameState) -> void:
	var entity := state.get_entity(entity_id)
	if entity == null:
		return
	var delta := target.sub(entity.position)
	entity.velocity = delta.mul_scalar(Fixed.from_raw(APPROACH_FACTOR_RAW))


func _serialize_payload(buffer: StreamPeerBuffer) -> void:
	buffer.put_32(entity_id)
	buffer.put_64(target.x.raw)
	buffer.put_64(target.y.raw)


func _deserialize_payload(buffer: StreamPeerBuffer) -> void:
	entity_id = buffer.get_32()
	var raw_x := buffer.get_64()
	var raw_y := buffer.get_64()
	target = FixedVec2.from_raw(raw_x, raw_y)
