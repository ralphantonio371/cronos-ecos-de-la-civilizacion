class_name ReplayLauncher
extends RefCounted

## Traspaso de un solo uso entre el navegador de repeticiones y la pantalla de
## reproducción. Solo viaja la ruta elegida; al recogerla se borra para que una
## reproducción no herede el archivo de otra.

static var _pending: String = ""


static func offer(file_path: String) -> void:
	_pending = file_path


static func take() -> String:
	var file_path := _pending
	_pending = ""
	return file_path


static func has_pending() -> bool:
	return _pending != ""


static func clear() -> void:
	_pending = ""
