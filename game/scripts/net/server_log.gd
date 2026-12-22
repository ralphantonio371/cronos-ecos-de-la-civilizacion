class_name ServerLog
extends RefCounted

## Registro del servidor dedicado: consola y archivo con rotación simple. No
## interviene en la simulación ni en la red; solo deja rastro de arranque,
## conexiones, errores y cierre para el administrador.

const MAX_BYTES: int = 1048576
const MAX_BACKUPS: int = 3
const LEVEL_ORDER := {&"debug": 0, &"info": 1, &"warn": 2, &"error": 3}

var path: String = ""
var level: StringName = &"info"
var lines_written: int = 0


func setup(directory: String, file_name: String = "server.log", p_level: StringName = &"info") -> void:
	path = directory.path_join(file_name)
	level = p_level if LEVEL_ORDER.has(p_level) else &"info"
	DirAccess.make_dir_recursive_absolute(directory)
	_rotate_if_needed()


func info(message: String) -> void:
	write(&"info", message)


func warn(message: String) -> void:
	write(&"warn", message)


func error(message: String) -> void:
	write(&"error", message)


func debug(message: String) -> void:
	write(&"debug", message)


func write(message_level: StringName, message: String) -> void:
	if int(LEVEL_ORDER.get(message_level, 1)) < int(LEVEL_ORDER.get(level, 1)):
		return
	var stamp := Time.get_datetime_string_from_system(true)
	var line := "%s [%s] %s" % [stamp, String(message_level).to_upper(), message]
	print(line)
	if path.is_empty():
		return
	_rotate_if_needed()
	# READ_WRITE falla si el archivo no existe todavía; WRITE lo crea.
	var file: FileAccess
	if FileAccess.file_exists(path):
		file = FileAccess.open(path, FileAccess.READ_WRITE)
	else:
		file = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.seek_end()
	file.store_line(line)
	file.close()
	lines_written += 1


func _rotate_if_needed() -> void:
	if path.is_empty() or not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var size := file.get_length()
	file.close()
	if size < MAX_BYTES:
		return
	var oldest := "%s.%d" % [path, MAX_BACKUPS]
	if FileAccess.file_exists(oldest):
		DirAccess.remove_absolute(oldest)
	for index: int in range(MAX_BACKUPS - 1, 0, -1):
		var source := "%s.%d" % [path, index]
		if FileAccess.file_exists(source):
			DirAccess.rename_absolute(source, "%s.%d" % [path, index + 1])
	DirAccess.rename_absolute(path, "%s.1" % path)
