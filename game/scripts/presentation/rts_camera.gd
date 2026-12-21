class_name RtsCamera
extends Camera3D

## Cámara de RTS: desplazamiento con teclado y bordes, zoom con la rueda y
## giro con el botón central. No toca la simulación.

const PAN_SPEED: float = 26.0
const ZOOM_STEP: float = 3.5
const ZOOM_MIN: float = 12.0
const ZOOM_MAX: float = 70.0

var focus: Vector3 = Vector3.ZERO
var distance: float = 34.0
var yaw: float = 0.0
var pitch: float = -55.0
var map_bounds: float = 96.0

var _rotating: bool = false


func _ready() -> void:
	fov = 55.0
	near = 0.5
	far = 260.0
	_apply_transform()


func _process(delta: float) -> void:
	var direction := Vector3.ZERO
	if Input.is_action_pressed(InputActions.CAMERA_LEFT) or Input.is_key_pressed(KEY_A):
		direction.x -= 1.0
	if Input.is_action_pressed(InputActions.CAMERA_RIGHT) or Input.is_key_pressed(KEY_D):
		direction.x += 1.0
	if Input.is_action_pressed(InputActions.CAMERA_UP) or Input.is_key_pressed(KEY_W):
		direction.z -= 1.0
	if Input.is_action_pressed(InputActions.CAMERA_DOWN) or Input.is_key_pressed(KEY_S):
		direction.z += 1.0
	if direction != Vector3.ZERO:
		var rotated := direction.rotated(Vector3.UP, yaw)
		focus += rotated.normalized() * PAN_SPEED * delta * (distance / 34.0)
		_clamp_focus()
		_apply_transform()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(ZOOM_MIN, distance - ZOOM_STEP)
			_apply_transform()
		elif mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(ZOOM_MAX, distance + ZOOM_STEP)
			_apply_transform()
		elif mouse_button.button_index == MOUSE_BUTTON_MIDDLE:
			_rotating = mouse_button.pressed
	elif event is InputEventMouseMotion and _rotating:
		var motion := event as InputEventMouseMotion
		yaw -= motion.relative.x * 0.005
		pitch = clampf(pitch - motion.relative.y * 0.25, -80.0, -25.0)
		_apply_transform()


func _apply_transform() -> void:
	var yaw_radians := deg_to_rad(yaw)
	var pitch_radians := deg_to_rad(pitch)
	var offset := Vector3(
		sin(yaw_radians) * cos(pitch_radians),
		-sin(pitch_radians),
		cos(yaw_radians) * cos(pitch_radians)
	) * distance
	position = focus + offset
	look_at(focus, Vector3.UP)


func _clamp_focus() -> void:
	# Margen para que la cámara no enseñe el vacío exterior del mapa.
	focus.x = clampf(focus.x, 8.0, map_bounds - 8.0)
	focus.z = clampf(focus.z, 8.0, map_bounds - 8.0)
	focus.y = 0.0
