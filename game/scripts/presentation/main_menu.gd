class_name MainMenuScreen
extends CanvasLayer

## Menú principal del juego. Es la puerta de entrada: partida rápida, sala
## multijugador, ajustes y salida. No simula nada; solo cambia de escena o abre
## la pantalla de ajustes, igual que el resto de la interfaz.

const MENU_COLOR := Color(0.05, 0.08, 0.11, 0.94)
const TITLE_COLOR := Color(0.96, 0.92, 0.76)
const MUTED_COLOR := Color(0.70, 0.78, 0.76)
const GAME_SCENE: String = "res://scenes/main/main.tscn"
const LOBBY_SCENE: String = "res://scenes/multiplayer/lobby.tscn"
const SETTINGS_SCENE := preload("res://scripts/presentation/settings_screen.gd")

var _capture_path: String = ""
var _elapsed: float = 0.0


func _ready() -> void:
	layer = 20
	GameSettings.apply_saved()
	for argument: String in OS.get_cmdline_args():
		if argument.begins_with("--captura="):
			_capture_path = argument.trim_prefix("--captura=")
	_build_ui()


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
	panel.offset_left = -260
	panel.offset_right = 260
	panel.offset_top = -260
	panel.offset_bottom = 260
	var style := StyleBoxFlat.new()
	style.bg_color = MENU_COLOR
	style.border_color = Color(0.32, 0.52, 0.48, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	panel.add_child(layout)

	var title := Label.new()
	title.text = "CRONOS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Ecos de la Civilización"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", MUTED_COLOR)
	layout.add_child(subtitle)

	var tagline := Label.new()
	tagline.text = (
		"Quince eras, civilizaciones que se extinguen y un árbol que se detiene "
		+ "donde la historia las dejó."
	)
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 13)
	tagline.add_theme_color_override("font_color", MUTED_COLOR)
	layout.add_child(tagline)

	layout.add_child(_separator())

	layout.add_child(_menu_button(
		"Jugar",
		"Partida local contra la máquina.",
		_on_play_pressed
	))
	layout.add_child(_menu_button(
		"Multijugador",
		"Sala en red local, por IP o con servidor dedicado.",
		_on_multiplayer_pressed
	))
	layout.add_child(_menu_button(
		"Ajustes",
		"Escala, modo daltónico, audio, subtítulos y teclas.",
		_on_settings_pressed
	))
	var quit_button := _menu_button("Salir", "Cierra el juego.", _on_quit_pressed)
	layout.add_child(quit_button)

	layout.add_child(_separator())
	var version := Label.new()
	version.text = "Versión %s" % String(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version.add_theme_font_size_override("font_size", 12)
	version.add_theme_color_override("font_color", MUTED_COLOR)
	layout.add_child(version)


func _menu_button(text: String, tooltip: String, handler: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tooltip
	button.custom_minimum_size = Vector2(0, 46)
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(handler)
	return button


func _separator() -> HSeparator:
	var line := HSeparator.new()
	line.add_theme_constant_override("separation", 10)
	return line


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_multiplayer_pressed() -> void:
	get_tree().change_scene_to_file(LOBBY_SCENE)


func _on_settings_pressed() -> void:
	var screen: CanvasLayer = SETTINGS_SCENE.new()
	add_child(screen)


func _on_quit_pressed() -> void:
	get_tree().quit()


func _process(delta: float) -> void:
	if _capture_path == "":
		return
	_elapsed += delta
	if _elapsed < 1.0:
		return
	var image := get_viewport().get_texture().get_image()
	image.save_png(_capture_path)
	_capture_path = ""
	print("Captura guardada en %s" % image.get_size())
	get_tree().quit()
