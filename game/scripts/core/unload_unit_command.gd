class_name UnloadUnitCommand
extends GameCommand

## Orden de bajar unidades de un transporte a tierra firme cercana (docs/31 §8).
## entity_id es el transporte. target_id es la unidad que baja, o 0 para bajar
## todas las que tengan sitio alrededor.

var entity_id: int = 0
var target_id: int = 0


func _init() -> void:
	type = Type.UNLOAD_UNIT


func validate(state: GameState) -> bool:
	var transport := state.get_entity(entity_id)
	if transport == null or not transport.is_alive() or transport.is_building:
		return false
	if transport.owner_id != player_id or transport.transport_capacity <= 0:
		return false
	if target_id != 0:
		var cargo: SimEntity = state.embarked.get(target_id, null)
		if cargo == null or cargo.embarked_in != transport.id or cargo.owner_id != player_id:
			return false
	return not TransportRules.plan_unload(state, transport, target_id).is_empty()


func apply(state: GameState) -> void:
	var transport := state.get_entity(entity_id)
	if transport == null:
		return
	var steps := TransportRules.plan_unload(state, transport, target_id)
	# Comercio marítimo (docs/03): cada unidad desembarcada desde el mar da oro.
	if transport.domain == Domains.NAVAL and not steps.is_empty():
		var owner := state.get_player(transport.owner_id)
		var per_unit := state.modifiers_for(transport.owner_id).naval_gold_per_unit()
		if owner != null and per_unit > 0:
			owner.add_resource(&"gold", per_unit * steps.size())
			owner.gold_from_naval += per_unit * steps.size()
	for step: Array in steps:
		state.disembark_entity(int(step[0]), int(step[1]))


func _serialize_payload(buffer: StreamPeerBuffer) -> void:
	buffer.put_32(entity_id)
	buffer.put_32(target_id)


func _deserialize_payload(buffer: StreamPeerBuffer) -> void:
	entity_id = buffer.get_32()
	target_id = buffer.get_32()
