class_name GameCommand
extends RefCounted

## Comando serializable. Toda orden del jugador pasa por aquí.
## Los comandos se ejecutan en un tick concreto, nunca de inmediato.

enum Type {
	NONE = 0,
	MOVE_ENTITY = 1,
	STOP_ENTITY = 2,
	MOVE_TO_CELL = 3,
	GATHER = 4,
	TRAIN_UNIT = 5,
	ATTACK = 6,
	ADVANCE_ERA = 7,
	CANCEL_ERA = 8,
	RESEARCH_TECH = 9,
	BUILD = 10,
	LOAD_UNIT = 11,
	UNLOAD_UNIT = 12,
}

var type: int = Type.NONE
var player_id: int = 0
var tick: int = 0
var sequence: int = 0


func validate(_state: GameState) -> bool:
	return false


func apply(_state: GameState) -> void:
	pass


func serialize() -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	buffer.put_8(type)
	buffer.put_32(player_id)
	buffer.put_32(tick)
	buffer.put_32(sequence)
	_serialize_payload(buffer)
	return buffer.data_array


func _serialize_payload(_buffer: StreamPeerBuffer) -> void:
	pass


func _deserialize_payload(_buffer: StreamPeerBuffer) -> void:
	pass
