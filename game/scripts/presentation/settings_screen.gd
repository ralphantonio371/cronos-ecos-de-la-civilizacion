class_name SettingsScreen
extends CanvasLayer

## Pantalla de ajustes: escala de interfaz, modo daltónico, subtítulos, volúmenes
## y reasignación de teclas. Aplica y guarda al confirmar; no toca la partida ni
## la simulación, solo preferencias del cliente.

signal closed

const TITLE_COLOR := Color(0.94, 0.94, 0.88)
const MUTED_COLOR := Color(0.70, 0.78, 0.76)
const OK_COLOR := Color(0.62, 0.88, 0.66)
const WARN_COLOR := Color(0.96, 0.78, 0.48)
const PANEL_COLOR := Color(0.05, 0.08, 0.11, 0.98)

const SCALES := [0.75, 1.0, 1.25, 1.5, 2.0]

var settings: GameSettings

var _scale_option: OptionButton
var _colorblind_option: OptionButton
var _graphics_option: OptionButton
var _resolution_option: OptionButton
var _window_mode_option: OptionButton
var _language_option: OptionButton
var _subtitles_check: CheckBox
var _master_slider: HSlider
var _music_slider: HSlider
var _sfx_slider: HSlider
var _key_buttons: Dictionary = {}
var _status: Label
var _capturing: StringName = &""
var _capture_button: Button
var _elapsed: float = 0.0
var _capture_path: String = ""


func _ready() -> void:
	layer = 60
	for argument: String in OS.get_cmdline_args():
		if argument.begins_with("--captura="):
			_capture_path = argument.trim_prefix("--captura=")
	settings = GameSettings.new()
	settings.load_from()
	_build_ui()
	_sync_from_settings()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.03, 0.05, 0.92)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -520
	panel.offset_right = 520
	panel.offset_top = -330
	panel.offset_bottom = 330
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = Color(0.32, 0.52, 0.48, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)

	var title := Label.new()
	title.text = Locale.t(&"settings.title")
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = Locale.t(&"settings.subtitle")
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", MUTED_COLOR)
	layout.add_child(subtitle)

	var language_row := _row()
	layout.add_child(language_row)
	language_row.add_child(_label(Locale.t(&"settings.language")))
	_language_option = OptionButton.new()
	for code: String in Locale.LANGUAGES:
		_language_option.add_item(String(Locale.LANGUAGE_NAMES[code]))
	_language_option.tooltip_text = Locale.t(&"settings.language_tooltip")
	_language_option.custom_minimum_size = Vector2(140, 0)
	_language_option.item_selected.connect(func(_index: int) -> void: _on_language_changed())
	language_row.add_child(_language_option)

	layout.add_child(_section(Locale.t(&"settings.section.display")))
	var scale_row := _row()
	layout.add_child(scale_row)
	scale_row.add_child(_label(Locale.t(&"settings.scale")))
	_scale_option = OptionButton.new()
	for value: float in SCALES:
		_scale_option.add_item("%d %%" % int(round(value * 100.0)))
	_scale_option.tooltip_text = Locale.t(&"settings.scale_tooltip")
	_scale_option.custom_minimum_size = Vector2(140, 0)
	_scale_option.item_selected.connect(func(_index: int) -> void: _on_scale_changed())
	scale_row.add_child(_scale_option)
	scale_row.add_child(_label(Locale.t(&"settings.colorblind")))
	_colorblind_option = OptionButton.new()
	for mode: StringName in GameSettings.COLORBLIND_MODES:
		_colorblind_option.add_item(_colorblind_name(mode))
	_colorblind_option.tooltip_text = Locale.t(&"settings.colorblind_tooltip")
	_colorblind_option.custom_minimum_size = Vector2(180, 0)
	_colorblind_option.item_selected.connect(func(_index: int) -> void: _on_colorblind_changed())
	scale_row.add_child(_colorblind_option)
	var graphics_row := HBoxContainer.new()
	graphics_row.add_theme_constant_override("separation", 10)
	graphics_row.add_child(_label("Calidad gráfica"))
	_graphics_option = OptionButton.new()
	for preset_name: StringName in GameSettings.GRAPHICS_PRESETS:
		_graphics_option.add_item(_graphics_preset_label(preset_name))
	_graphics_option.custom_minimum_size = Vector2(180, 0)
	_graphics_option.item_selected.connect(func(_index: int) -> void: _on_graphics_preset_changed())
	graphics_row.add_child(_graphics_option)
	layout.add_child(graphics_row)
	var display_row := _row()
	layout.add_child(display_row)
	display_row.add_child(_label("Resolución"))
	_resolution_option = OptionButton.new()
	for res: Vector2i in GameSettings.RESOLUTIONS:
		_resolution_option.add_item(GameSettings.format_resolution(res))
	_resolution_option.custom_minimum_size = Vector2(140, 0)
	_resolution_option.item_selected.connect(func(_index: int) -> void: _on_resolution_changed())
	display_row.add_child(_resolution_option)
	display_row.add_child(_label("Modo de ventana"))
	_window_mode_option = OptionButton.new()
	for mode_w: StringName in GameSettings.WINDOW_MODES:
		_window_mode_option.add_item(_window_mode_label(mode_w))
	_window_mode_option.custom_minimum_size = Vector2(180, 0)
	_window_mode_option.item_selected.connect(func(_index: int) -> void: _on_window_mode_changed())
	display_row.add_child(_window_mode_option)

	layout.add_child(_section(Locale.t(&"settings.section.audio")))
	var audio_row := _row()
	layout.add_child(audio_row)
	audio_row.add_child(_label(Locale.t(&"settings.master")))
	_master_slider = _slider()
	audio_row.add_child(_master_slider)
	audio_row.add_child(_label(Locale.t(&"settings.music")))
	_music_slider = _slider()
	audio_row.add_child(_music_slider)
	audio_row.add_child(_label(Locale.t(&"settings.sfx")))
	_sfx_slider = _slider()
	audio_row.add_child(_sfx_slider)

	var text_row := _row()
	layout.add_child(text_row)
	_subtitles_check = CheckBox.new()
	_subtitles_check.text = Locale.t(&"settings.subtitles")
	_subtitles_check.tooltip_text = Locale.t(&"settings.subtitles_tooltip")
	text_row.add_child(_subtitles_check)
	var reset_button := Button.new()
	reset_button.text = Locale.t(&"settings.reset")
	reset_button.pressed.connect(_on_reset_pressed)
	text_row.add_child(reset_button)

	layout.add_child(_section(Locale.t(&"settings.section.keys")))
	var hint := Label.new()
	hint.text = Locale.t(&"settings.keys_hint")
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", MUTED_COLOR)
	layout.add_child(hint)
	var keys_grid := GridContainer.new()
	keys_grid.columns = 4
	keys_grid.add_theme_constant_override("h_separation", 10)
	keys_grid.add_theme_constant_override("v_separation", 6)
	layout.add_child(keys_grid)
	for action: StringName in GameSettings.DEFAULT_BINDINGS.keys():
		var action_label := Label.new()
		action_label.text = _action_name(action)
		action_label.add_theme_font_size_override("font_size", 13)
		action_label.add_theme_color_override("font_color", MUTED_COLOR)
		keys_grid.add_child(action_label)
		var key_button := Button.new()
		key_button.custom_minimum_size = Vector2(120, 0)
		key_button.pressed.connect(func() -> void: _begin_capture(action, key_button))
		keys_grid.add_child(key_button)
		_key_buttons[action] = key_button

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	layout.add_child(footer)
	var save_button := Button.new()
	save_button.text = Locale.t(&"settings.save")
	save_button.pressed.connect(_on_save_pressed)
	footer.add_child(save_button)
	var cancel_button := Button.new()
	cancel_button.text = Locale.t(&"settings.close_without_saving")
	cancel_button.pressed.connect(_on_cancel_pressed)
	footer.add_child(cancel_button)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 13)
	_status.add_theme_color_override("font_color", MUTED_COLOR)
	layout.add_child(_status)
	FitPanel.apply(panel, Vector2(1040, 660))


func _section(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", TITLE_COLOR)
	return label


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	return row


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", MUTED_COLOR)
	return label


func _slider() -> HSlider:
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.custom_minimum_size = Vector2(120, 0)
	slider.value_changed.connect(func(_value: float) -> void: _on_volume_changed())
	return slider


func _colorblind_name(mode: StringName) -> String:
	## Los nombres de los modos son términos clínicos y no se traducen, pero
	## pasan por el catálogo para que no queden textos fijos en la pantalla.
	var key := StringName("settings.colorblind.%s" % String(mode)) if mode != GameSettings.COLORBLIND_OFF else &"settings.colorblind.normal"
	if Locale.has(key):
		return Locale.t(key)
	return String(mode)


func _graphics_preset_label(preset: StringName) -> String:
	match preset:
		&"low":
			return "Bajo (8 GB RAM / 1.5 GB VRAM)"
		&"medium":
			return "Medio (8 GB RAM / 2 GB VRAM)"
		&"high":
			return "Alto (16 GB RAM / 3.5 GB VRAM)"
		&"ultra":
			return "Ultra (16 GB RAM / 4 GB VRAM)"
		_:
			return String(preset)


func _window_mode_label(mode: StringName) -> String:
	match mode:
		&"windowed":
			return "Ventana"
		&"borderless":
			return "Sin bordes"
		&"fullscreen":
			return "Pantalla completa"
		_:
			return String(mode)


func _action_name(action: StringName) -> String:
	## El nombre de cada acción vive en el catálogo; si una acción nueva no
	## tuviera texto, se muestra su identificador para no dejar el hueco vacío.
	var key := StringName("settings.action.%s" % String(action))
	if Locale.has(key):
		return Locale.t(key)
	return String(action)


func _sync_from_settings() -> void:
	var scale_index := 0
	for index in range(SCALES.size()):
		if is_equal_approx(float(SCALES[index]), settings.ui_scale):
			scale_index = index
	_scale_option.select(scale_index)
	_colorblind_option.select(maxi(0, GameSettings.COLORBLIND_MODES.find(settings.colorblind_mode)))
	_language_option.select(maxi(0, Locale.LANGUAGES.find(settings.language)))
	if _graphics_option != null:
		_graphics_option.select(maxi(0, GameSettings.GRAPHICS_PRESETS.find(settings.graphics_preset)))
	if _resolution_option != null:
		var res_index := maxi(0, GameSettings.RESOLUTIONS.find(settings.resolution))
		_resolution_option.select(res_index)
	if _window_mode_option != null:
		_window_mode_option.select(maxi(0, GameSettings.WINDOW_MODES.find(settings.window_mode)))
	_subtitles_check.button_pressed = settings.subtitles
	_master_slider.set_value_no_signal(settings.master_volume)
	_music_slider.set_value_no_signal(settings.music_volume)
	_sfx_slider.set_value_no_signal(settings.sfx_volume)
	for action: StringName in _key_buttons.keys():
		var button: Button = _key_buttons[action]
		button.text = GameSettings.describe_key(int(settings.bindings[action]))
	_capturing = &""
	_capture_button = null


func _on_scale_changed() -> void:
	settings.ui_scale = float(SCALES[_scale_option.selected])
	settings.apply()
	_set_status(Locale.t(&"settings.status.scale", [int(round(settings.ui_scale * 100.0))]), OK_COLOR)


func _on_language_changed() -> void:
	## El idioma se guarda al confirmar, como el resto de ajustes; el cambio se
	## aplica en el acto y las pantallas que ya están abiertas lo toman al
	## reconstruirse.
	settings.language = String(Locale.LANGUAGES[_language_option.selected])
	settings.apply()
	_set_status(Locale.t(&"settings.status.language", [String(Locale.LANGUAGE_NAMES[settings.language])]), OK_COLOR)


func _on_colorblind_changed() -> void:
	settings.colorblind_mode = GameSettings.COLORBLIND_MODES[_colorblind_option.selected]
	_set_status(Locale.t(&"settings.status.colorblind", [_colorblind_name(settings.colorblind_mode)]), OK_COLOR)


func _on_graphics_preset_changed() -> void:
	settings.graphics_preset = GameSettings.GRAPHICS_PRESETS[_graphics_option.selected]
	GraphicsQuality.apply_to_viewport(get_viewport(), GameSettings.graphics_preset_index(settings.graphics_preset))
	_set_status("Calidad gráfica: %s" % _graphics_preset_label(settings.graphics_preset), OK_COLOR)


func _on_resolution_changed() -> void:
	settings.resolution = GameSettings.RESOLUTIONS[_resolution_option.selected]
	settings.apply()
	_set_status("Resolución: %s" % GameSettings.format_resolution(settings.resolution), OK_COLOR)


func _on_window_mode_changed() -> void:
	settings.window_mode = GameSettings.WINDOW_MODES[_window_mode_option.selected]
	settings.apply()
	_set_status("Modo de ventana: %s" % _window_mode_label(settings.window_mode), OK_COLOR)


func _on_volume_changed() -> void:
	settings.master_volume = int(_master_slider.value)
	settings.music_volume = int(_music_slider.value)
	settings.sfx_volume = int(_sfx_slider.value)
	settings.apply()
	_set_status(Locale.t(&"settings.status.volumes"), OK_COLOR)


func _begin_capture(action: StringName, button: Button) -> void:
	_capturing = action
	_capture_button = button
	button.text = Locale.t(&"settings.capture")
	_set_status(Locale.t(&"settings.status.capture_waiting", [_action_name(action)]), MUTED_COLOR)


func _input(event: InputEvent) -> void:
	if _capturing == &"":
		return
	var key_event := event as InputEventKey
	if key_event == null or not key_event.pressed:
		return
	if key_event.physical_keycode == KEY_ESCAPE:
		_capturing = &""
		_sync_from_settings()
		_set_status(Locale.t(&"settings.status.capture_cancelled"), MUTED_COLOR)
		get_viewport().set_input_as_handled()
		return
	var result := settings.set_binding(_capturing, int(key_event.physical_keycode))
	match result:
		GameSettings.OK:
			_set_status(Locale.t(&"settings.status.key_assigned", [_action_name(_capturing)]), OK_COLOR)
		GameSettings.ERR_KEY_IN_USE:
			_set_status(Locale.t(&"settings.status.key_in_use"), WARN_COLOR)
		_:
			_set_status(Locale.t(&"settings.status.key_invalid"), WARN_COLOR)
	_capturing = &""
	_sync_from_settings()
	get_viewport().set_input_as_handled()


func _on_reset_pressed() -> void:
	settings.reset()
	_sync_from_settings()
	settings.apply()
	_set_status(Locale.t(&"settings.status.reset"), OK_COLOR)


func _on_save_pressed() -> void:
	settings.subtitles = _subtitles_check.button_pressed
	settings.apply()
	if settings.save_to():
		_set_status(Locale.t(&"settings.status.saved"), OK_COLOR)
	else:
		_set_status(Locale.t(&"settings.status.save_failed"), WARN_COLOR)
		return
	_close()


func _on_cancel_pressed() -> void:
	# Al cerrar sin guardar se vuelven a cargar los ajustes del disco para no
	# dejar la interfaz con cambios a medias.
	settings.load_from()
	settings.apply()
	_close()


func _close() -> void:
	closed.emit()
	queue_free()


func _set_status(text: String, color: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)


func _process(delta: float) -> void:
	if _capture_path == "":
		return
	_elapsed += delta
	if _elapsed >= 2.0:
		var image := get_viewport().get_texture().get_image()
		image.save_png(_capture_path)
		_capture_path = ""
		get_tree().quit()
