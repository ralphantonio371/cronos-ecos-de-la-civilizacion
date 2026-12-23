class_name CampaignProgress
extends RefCounted

## Progreso de campaña guardado en `user://` con un formato versionado. Si el
## archivo falta se empieza vacío; si está dañado se aparta con extensión
## `.corrupt`, se deja un diagnóstico y el menú sigue funcionando. Una derrota o
## un abandono no llaman a `mark_completed`, así que nunca cuentan como victoria.

const VERSION: int = 1
const FILE_PATH: String = "user://campaign_progress.json"
const TUTORIAL_FILE_PATH: String = "user://tutorial_progress.json"

var completed: Array = []
var last_error: String = ""
var path: String = FILE_PATH


static func load_from(file_path: String = FILE_PATH) -> CampaignProgress:
	var progress := CampaignProgress.new()
	progress.path = file_path
	progress.reload()
	return progress


func reload() -> void:
	completed.clear()
	last_error = ""
	if not FileAccess.file_exists(path):
		return
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		_corrupt("el archivo está vacío")
		return
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_corrupt("el contenido no es un objeto JSON válido")
		return
	var data: Dictionary = parsed as Dictionary
	var version := int(data.get("version", 0))
	if version != VERSION:
		_corrupt("versión no soportada: %d" % version)
		return
	var raw_completed: Variant = data.get("completed", [])
	if typeof(raw_completed) != TYPE_ARRAY:
		_corrupt("el campo 'completed' no es una lista")
		return
	for item: Variant in raw_completed as Array:
		var mission_id := StringName(item)
		if mission_id != &"" and not completed.has(mission_id):
			completed.append(mission_id)
	completed.sort()


func is_completed(mission_id: StringName) -> bool:
	return completed.has(mission_id)


func mark_completed(mission_id: StringName) -> bool:
	if mission_id == &"" or completed.has(mission_id):
		return false
	completed.append(mission_id)
	completed.sort()
	return true


func save_to(file_path: String = "") -> bool:
	var target := path if file_path.is_empty() else file_path
	last_error = ""
	var serializable: Array = []
	for mission_id: StringName in completed:
		serializable.append(String(mission_id))
	var data := {
		"version": VERSION,
		"completed": serializable,
	}
	var file := FileAccess.open(target, FileAccess.WRITE)
	if file == null:
		last_error = "no se pudo abrir %s para escribir" % target
		push_warning("Campaña: %s" % last_error)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	path = target
	return true


func _corrupt(detail: String) -> void:
	completed.clear()
	last_error = "progreso de campaña dañado: %s" % detail
	push_warning("Campaña: %s (%s)" % [last_error, path])
	var absolute := ProjectSettings.globalize_path(path)
	var quarantine := absolute + ".corrupt"
	if FileAccess.file_exists(quarantine):
		DirAccess.remove_absolute(quarantine)
	DirAccess.rename_absolute(absolute, quarantine)
