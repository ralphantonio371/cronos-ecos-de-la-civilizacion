class_name CommandCodec
extends RefCounted

## Codificación binaria de comandos. Sin JSON: el formato debe ser compacto y estable.


static func encode(command: GameCommand) -> PackedByteArray:
	return command.serialize()


static func decode(bytes: PackedByteArray) -> GameCommand:
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = bytes
	if buffer.get_size() < 13:
		return null
	var command_type := buffer.get_8()
	var command: GameCommand
	match command_type:
		GameCommand.Type.MOVE_ENTITY:
			command = MoveEntityCommand.new()
		GameCommand.Type.STOP_ENTITY:
			command = StopEntityCommand.new()
		GameCommand.Type.MOVE_TO_CELL:
			command = MoveToCommand.new()
		GameCommand.Type.GATHER:
			command = GatherCommand.new()
		GameCommand.Type.TRAIN_UNIT:
			command = TrainUnitCommand.new()
		GameCommand.Type.ATTACK:
			command = AttackCommand.new()
		GameCommand.Type.ADVANCE_ERA:
			command = AdvanceEraCommand.new()
		GameCommand.Type.CANCEL_ERA:
			command = CancelEraCommand.new()
		GameCommand.Type.RESEARCH_TECH:
			command = ResearchTechCommand.new()
		GameCommand.Type.BUILD:
			command = BuildCommand.new()
		GameCommand.Type.LOAD_UNIT:
			command = LoadUnitCommand.new()
		GameCommand.Type.UNLOAD_UNIT:
			command = UnloadUnitCommand.new()
		_:
			return null
	command.type = command_type
	command.player_id = buffer.get_32()
	command.tick = buffer.get_32()
	command.sequence = buffer.get_32()
	command._deserialize_payload(buffer)
	return command
