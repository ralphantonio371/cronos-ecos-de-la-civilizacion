class_name ReplayDocument
extends RefCounted

## Documento de una repetición. Guarda la configuración inicial, el flujo de
## comandos con su tick y el hash final; nunca guarda posiciones ni entidades.
## El formato es binario, versionado y con límites defensivos para que un
## archivo dañado deje un diagnóstico en vez de cerrar el juego.

const MAGIC: String = "CRONOS_REPLAY"
const VERSION: int = 1
const MAX_SETUP_KIND_BYTES: int = 32
const MAX_SETUP_BYTES: int = 1048576
const MAX_COMMANDS: int = 1000000
const MAX_COMMAND_BYTES: int = 1024
const MAX_FILE_BYTES: int = 67108864
const DEFAULT_DIRECTORY: String = "user://replays"

var version: int = VERSION
var setup_kind: StringName = &""
var setup_bytes: PackedByteArray = PackedByteArray()
var map_checksum: int = 0
var tick_rate: int = 0
var final_tick: int = 0
var final_hash: int = 0
var commands: Array = []
var last_error: StringName = &""
var path: String = ""


static func create(
	p_setup_kind: StringName,
	p_setup_bytes: PackedByteArray,
	p_map_checksum: int,
	p_tick_rate: int,
	p_final_tick: int,
	p_final_hash: int,
	p_commands: Array
) -> ReplayDocument:
	var document := ReplayDocument.new()
	document.setup_kind = p_setup_kind
	document.setup_bytes = p_setup_bytes.duplicate()
	document.map_checksum = p_map_checksum
	document.tick_rate = p_tick_rate
	document.final_tick = p_final_tick
	document.final_hash = p_final_hash
	for command: Variant in p_commands:
		if command is GameCommand:
			document.commands.append(command)
		else:
			document.last_error = &"replay.error.command"
			document.commands.clear()
			return document
	document.commands.sort_custom(_command_before)
	if not document._validate():
		document.commands.clear()
	return document


static func decode(bytes: PackedByteArray) -> ReplayDocument:
	var document := ReplayDocument.new()
	if bytes.is_empty():
		document.last_error = &"replay.error.empty"
		return document
	if bytes.size() > MAX_FILE_BYTES:
		document.last_error = &"replay.error.too_large"
		return document
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = bytes
	if buffer.get_size() < MAGIC.to_utf8_buffer().size() + 2:
		document.last_error = &"replay.error.truncated"
		return document
	var magic_bytes: PackedByteArray = buffer.get_data(MAGIC.to_utf8_buffer().size())[1]
	if magic_bytes != MAGIC.to_utf8_buffer():
		document.last_error = &"replay.error.magic"
		return document
	if buffer.get_available_bytes() < 2:
		document.last_error = &"replay.error.truncated"
		return document
	document.version = buffer.get_16()
	if document.version != VERSION:
		document.last_error = &"replay.error.version"
		return document
	if buffer.get_available_bytes() < 2 + 8 + 4 + 8 + 4:
		document.last_error = &"replay.error.truncated"
		return document
	document.tick_rate = buffer.get_16()
	document.map_checksum = buffer.get_64()
	document.final_tick = buffer.get_32()
	document.final_hash = buffer.get_64()
	var kind_size := buffer.get_32()
	if kind_size <= 0 or kind_size > MAX_SETUP_KIND_BYTES or buffer.get_available_bytes() < kind_size:
		document.last_error = &"replay.error.setup"
		return document
	var raw_kind: PackedByteArray = buffer.get_data(kind_size)[1]
	document.setup_kind = StringName(raw_kind.get_string_from_utf8())
	if buffer.get_available_bytes() < 4:
		document.last_error = &"replay.error.truncated"
		return document
	var setup_size := buffer.get_32()
	if setup_size <= 0 or setup_size > MAX_SETUP_BYTES or buffer.get_available_bytes() < setup_size:
		document.last_error = &"replay.error.setup"
		return document
	document.setup_bytes = buffer.get_data(setup_size)[1]
	if buffer.get_available_bytes() < 4:
		document.last_error = &"replay.error.truncated"
		return document
	var command_count := buffer.get_32()
	if command_count < 0 or command_count > MAX_COMMANDS:
		document.last_error = &"replay.error.commands"
		return document
	for _index: int in range(command_count):
		if buffer.get_available_bytes() < 4:
			document.last_error = &"replay.error.truncated"
			document.commands.clear()
			return document
		var command_size := buffer.get_32()
		if command_size <= 0 or command_size > MAX_COMMAND_BYTES or buffer.get_available_bytes() < command_size:
			document.last_error = &"replay.error.commands"
			document.commands.clear()
			return document
		var raw_command: PackedByteArray = buffer.get_data(command_size)[1]
		var command := CommandCodec.decode(raw_command)
		if command == null:
			document.last_error = &"replay.error.commands"
			document.commands.clear()
			return document
		document.commands.append(command)
	if buffer.get_available_bytes() != 0:
		document.last_error = &"replay.error.trailing"
		document.commands.clear()
		return document
	if not document._validate():
		document.commands.clear()
	return document


static func load_from(file_path: String) -> ReplayDocument:
	var document := ReplayDocument.new()
	document.path = file_path
	if not FileAccess.file_exists(file_path):
		document.last_error = &"replay.error.missing"
		return document
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		document.last_error = &"replay.error.open"
		return document
	var size := file.get_length()
	if size <= 0:
		file.close()
		document.last_error = &"replay.error.empty"
		return document
	if size > MAX_FILE_BYTES:
		file.close()
		document.last_error = &"replay.error.too_large"
		return document
	var bytes := file.get_buffer(size)
	file.close()
	document = decode(bytes)
	document.path = file_path
	return document


func save_to(file_path: String) -> bool:
	last_error = &""
	if file_path.is_empty():
		last_error = &"replay.error.path"
		return false
	if not _validate():
		commands.clear()
		return false
	var directory := file_path.get_base_dir()
	if not directory.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		last_error = &"replay.error.write"
		return false
	file.store_buffer(encode())
	file.close()
	path = file_path
	return true


func encode() -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	var magic_bytes := MAGIC.to_utf8_buffer()
	buffer.put_data(magic_bytes)
	buffer.put_16(VERSION)
	buffer.put_16(tick_rate)
	buffer.put_64(map_checksum)
	buffer.put_32(final_tick)
	buffer.put_64(final_hash)
	var kind_bytes := String(setup_kind).to_utf8_buffer()
	buffer.put_32(kind_bytes.size())
	buffer.put_data(kind_bytes)
	buffer.put_32(setup_bytes.size())
	buffer.put_data(setup_bytes)
	buffer.put_32(commands.size())
	for command: GameCommand in commands:
		var command_bytes := CommandCodec.encode(command)
		buffer.put_32(command_bytes.size())
		buffer.put_data(command_bytes)
	return buffer.data_array


func error_text() -> String:
	if last_error == &"":
		return ""
	return Locale.t(last_error)


func _validate() -> bool:
	last_error = &""
	if version != VERSION:
		last_error = &"replay.error.version"
		return false
	if setup_kind == &"":
		last_error = &"replay.error.setup"
		return false
	if String(setup_kind).to_utf8_buffer().size() > MAX_SETUP_KIND_BYTES:
		last_error = &"replay.error.setup"
		return false
	if setup_bytes.is_empty() or setup_bytes.size() > MAX_SETUP_BYTES:
		last_error = &"replay.error.setup"
		return false
	if map_checksum <= 0:
		last_error = &"replay.error.map"
		return false
	if tick_rate <= 0:
		last_error = &"replay.error.tick_rate"
		return false
	if final_tick < 0 or final_hash < 0:
		last_error = &"replay.error.metadata"
		return false
	if commands.size() > MAX_COMMANDS:
		last_error = &"replay.error.commands"
		return false
	for command: Variant in commands:
		if not (command is GameCommand):
			last_error = &"replay.error.command"
			return false
		var game_command := command as GameCommand
		if game_command.type == GameCommand.Type.NONE:
			last_error = &"replay.error.command"
			return false
		if game_command.player_id <= 0 or game_command.tick < 0:
			last_error = &"replay.error.command"
			return false
		if game_command.tick >= final_tick:
			last_error = &"replay.error.command_tick"
			return false
	return true


static func _command_before(a: GameCommand, b: GameCommand) -> bool:
	if a.tick != b.tick:
		return a.tick < b.tick
	if a.player_id != b.player_id:
		return a.player_id < b.player_id
	return a.sequence < b.sequence
