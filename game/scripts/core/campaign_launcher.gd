class_name CampaignLauncher
extends RefCounted

## Traspaso de un solo uso entre la pantalla de campaña y la partida. La escena
## de misión es la misma para todas las misiones; aquí solo viaja el id que debe
## cargar. Al recogerlo se borra para que una partida no herede otra misión.

static var _pending: StringName = &""


static func offer(mission_id: StringName) -> void:
	_pending = mission_id


static func take() -> StringName:
	var mission_id := _pending
	_pending = &""
	return mission_id


static func has_pending() -> bool:
	return _pending != &""


static func clear() -> void:
	_pending = &""
