class_name PauseMenu
extends CanvasLayer

## Menú de pausa dentro de la partida. Congela el bucle de simulación mientras
## está abierto, pero no toca el estado: al cerrar, la partida sigue exactamente
## donde estaba. Como el resto de la interfaz, solo emite señales.

signal resume_requested
signal menu_requested

const SETTINGS_SCENE := preload("res://scripts/presentation/settings_screen.gd")
const PANEL_COLOR := Color(0.05, 0.08, 0.11, 0.96)
const MUTED_COLOR := Color(0.70, 0.78, 0.76)
const TITLE_COLOR := Color(0.96, 0.92, 0.76)

var _settings: CanvasLayer = null


func _ready() -> void:
	layer = 50
	_build_ui()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.01, 0.02, 0.03, 0.7)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -220
	panel.offset_right = 220
	panel.offset_top = -170
	panel.offset_bottom = 170
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = Color(0.32, 0.52, 0.48, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)

	var title := Label.new()
	title.text = Locale.t(&"pause.title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	layout.add_child(title)

	var hint := Label.new()
	hint.text = Locale.t(&"pause.hint")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", MUTED_COLOR)
	layout.add_child(hint)

	layout.add_child(_button(Locale.t(&"pause.resume"), _on_resume_pressed))
	layout.add_child(_button(Locale.t(&"pause.settings"), _on_settings_pressed))
	layout.add_child(_button(Locale.t(&"pause.menu"), _on_menu_pressed))


func _button(text: String, handler: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 42)
	button.add_theme_font_size_override("font_size", 17)
	button.pressed.connect(handler)
	return button


func _unhandled_input(event: InputEvent) -> void:
	if _settings != null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key_event := event as InputEventKey
		if key_event.keycode == KEY_ESCAPE:
			_on_resume_pressed()
			get_viewport().set_input_as_handled()


func _on_resume_pressed() -> void:
	resume_requested.emit()


func _on_settings_pressed() -> void:
	if _settings != null:
		return
	_settings = SETTINGS_SCENE.new()
	add_child(_settings)
	_settings.closed.connect(_on_settings_closed)


func _on_settings_closed() -> void:
	if _settings != null and is_instance_valid(_settings):
		_settings.queue_free()
	_settings = null


func _on_menu_pressed() -> void:
	menu_requested.emit()
