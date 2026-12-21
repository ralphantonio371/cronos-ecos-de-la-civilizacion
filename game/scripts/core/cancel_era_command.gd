class_name CancelEraCommand
extends GameCommand

## Cancela el avance de era en curso y devuelve la mitad de lo pagado, con
## división entera hacia abajo para no crear recursos de la nada.


func _init() -> void:
	type = Type.CANCEL_ERA


func validate(state: GameState) -> bool:
	var player := state.get_player(player_id)
	if player == null or not player.alive:
		return false
	return player.is_advancing_era()


func apply(state: GameState) -> void:
	var player := state.get_player(player_id)
	if player == null:
		return
	for key: StringName in player.advance_paid.keys():
		player.add_resource(key, int(player.advance_paid[key]) / 2)
	player.advance_paid.clear()
	player.advance_target = 0
	player.advance_remaining = 0


func _serialize_payload(_buffer: StreamPeerBuffer) -> void:
	pass


func _deserialize_payload(_buffer: StreamPeerBuffer) -> void:
	pass
