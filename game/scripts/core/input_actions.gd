class_name InputActions
extends RefCounted

## Registro de acciones de entrada en tiempo de ejecución.
## Evita editar a mano el bloque [input] de project.godot, que es frágil.

const CAMERA_LEFT: StringName = &"camera_left"
const CAMERA_RIGHT: StringName = &"camera_right"
const CAMERA_UP: StringName = &"camera_up"
const CAMERA_DOWN: StringName = &"camera_down"
const SELECT: StringName = &"select"
const COMMAND: StringName = &"command"
const CENTER_TOWN: StringName = &"center_town"
const IDLE_VILLAGER: StringName = &"idle_villager"
const ADVANCE_ERA: StringName = &"advance_era"
const NETWORK_DIAGNOSTICS: StringName = &"network_diagnostics"
const PAUSE_MENU: StringName = &"pause_menu"


static func register_all() -> void:
	_add(CAMERA_LEFT, [KEY_LEFT])
	_add(CAMERA_RIGHT, [KEY_RIGHT])
	_add(CAMERA_UP, [KEY_UP])
	_add(CAMERA_DOWN, [KEY_DOWN])
	_add(SELECT, [KEY_ENTER])
	_add(COMMAND, [KEY_SPACE])
	_add(CENTER_TOWN, [KEY_H])
	_add(IDLE_VILLAGER, [KEY_PERIOD])
	_add(ADVANCE_ERA, [KEY_F4])
	_add(NETWORK_DIAGNOSTICS, [KEY_F9])
	_add(PAUSE_MENU, [KEY_ESCAPE])


static func _add(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for keycode: int in keys:
		var event := InputEventKey.new()
		event.physical_keycode = keycode
		InputMap.action_add_event(action, event)
