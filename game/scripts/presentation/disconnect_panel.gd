class_name DisconnectPanel
extends CanvasLayer

## Aviso de conexión perdida. Aparece sobre la partida en red cuando la sesión
## falla y deja dos salidas: intentar volver a entrar o volver a la sala. No
## decide nada por su cuenta: solo informa y emite señales.

signal reconnect_requested
signal back_requested

const PANEL_COLOR := Color(0.05, 0.08, 0.11, 0.97)
const MUTED_COLOR := Color(0.70, 0.78, 0.76)
const TITLE_COLOR := Color(0.96, 0.92, 0.76)
const WARNING_COLOR := Color(0.95, 0.72, 0.45)

var _detail: Label
var _status: Label
var _reconnect_button: Button


func _init() -> void:
	## Nace oculto: solo aparece cuando la sesión avisa de que se perdió.
	visible = false


func _ready() -> void:
	layer = 60
	_build_ui()


func show_disconnect(message: String) -> void:
	## Se muestra con el detalle del fallo y los botones en estado inicial.
	visible = true
	if _detail != null:
		_detail.text = Locale.t(&"net.disconnected.detail", [message])
	if _status != null:
		_status.text = ""
	if _reconnect_button != null:
		_reconnect_button.disabled = false


func show_status(text: String, is_error: bool = false) -> void:
	if _status == null:
		return
	_status.text = text
	_status.add_theme_color_override("font_color", WARNING_COLOR if is_error else MUTED_COLOR)


func set_busy(busy: bool) -> void:
	if _reconnect_button != null:
		_reconnect_button.disabled = busy


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.01, 0.02, 0.03, 0.72)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -250
	panel.offset_right = 250
	panel.offset_top = -140
	panel.offset_bottom = 140
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = Color(0.55, 0.40, 0.28, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)

	var title := Label.new()
	title.text = Locale.t(&"net.disconnected.title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	layout.add_child(title)

	var hint := Label.new()
	hint.text = Locale.t(&"net.disconnected.hint")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", MUTED_COLOR)
	layout.add_child(hint)

	_detail = Label.new()
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail.add_theme_font_size_override("font_size", 12)
	_detail.add_theme_color_override("font_color", WARNING_COLOR)
	layout.add_child(_detail)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 12)
	_status.add_theme_color_override("font_color", MUTED_COLOR)
	layout.add_child(_status)

	_reconnect_button = _button(Locale.t(&"net.reconnect"), _on_reconnect_pressed)
	layout.add_child(_reconnect_button)
	layout.add_child(_button(Locale.t(&"net.back_to_lobby"), _on_back_pressed))


func _button(text: String, handler: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 40)
	button.add_theme_font_size_override("font_size", 17)
	button.pressed.connect(handler)
	return button


func _on_reconnect_pressed() -> void:
	reconnect_requested.emit()


func _on_back_pressed() -> void:
	back_requested.emit()
