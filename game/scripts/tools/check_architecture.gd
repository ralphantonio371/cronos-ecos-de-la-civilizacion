extends SceneTree

## Verifica las restricciones arquitectónicas del anexo D sobre scripts/sim/.
## Uso: godot --headless --path game --script res://scripts/tools/check_architecture.gd

const SIM_PATH: String = "res://scripts/sim"

const FORBIDDEN_TOKENS := [
	"Node3D",
	"Camera3D",
	"AnimationPlayer",
	"AudioStreamPlayer",
	"res://scripts/presentation",
	"randf(",
	"randi(",
	"OS.get_ticks_msec",
	"Engine.get_frames_per_second",
]

var _failures: int = 0


func _initialize() -> void:
	var files: Array = []
	_collect(SIM_PATH, files)
	files.sort()
	print("Comprobando %d archivos en %s" % [files.size(), SIM_PATH])
	for path: String in files:
		var content := FileAccess.get_file_as_string(path)
		for token: String in FORBIDDEN_TOKENS:
			if content.contains(token):
				_failures += 1
				print("[FALLO] %s contiene el patrón prohibido: %s" % [path, token])
	if _failures == 0:
		print("RESULTADO: OK — sin violaciones arquitectónicas")
		quit(0)
	else:
		print("RESULTADO: %d violaciones" % _failures)
		quit(1)


func _collect(directory: String, files: Array) -> void:
	var dir := DirAccess.open(directory)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not entry.begins_with("."):
			var full_path := directory.path_join(entry)
			if dir.current_is_dir():
				_collect(full_path, files)
			elif entry.ends_with(".gd"):
				files.append(full_path)
		entry = dir.get_next()
	dir.list_dir_end()
