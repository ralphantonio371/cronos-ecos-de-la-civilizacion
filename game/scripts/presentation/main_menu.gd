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
const CAMPAIGN_SCENE: String = "res://scenes/campaign/campaign.tscn"
const TUTORIAL_SCENE: String = "res://scenes/tutorial/tutorial.tscn"
const EDITOR_SCENE: String = "res://scenes/editor/map_editor.tscn"
const REPLAY_SCENE: String = "res://scenes/replay/replay_browser.tscn"
const SETTINGS_SCENE := preload("res://scripts/presentation/settings_screen.gd")

var _capture_path: String = ""
var _elapsed: float = 0.0
var _menu_panel: PanelContainer


func _ready() -> void:
	layer = 20
	GameSettings.apply_saved()
	for argument: String in OS.get_cmdline_args():
		if argument.begins_with("--captura="):
			_capture_path = argument.trim_prefix("--captura=")
	_build_ui()
	get_viewport().size_changed.connect(_fit_menu_panel)
	_fit_menu_panel()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.03, 0.05, 0.92)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 24
	center.offset_top = 24
	center.offset_right = -24
	center.offset_bottom = -24
	root.add_child(center)

	var panel := PanelContainer.new()
	## El alto se limita al espacio disponible y el contenido se desplaza: así
	## ninguna escala de interfaz deja botones fuera de la pantalla.
	panel.custom_minimum_size = Vector2(520, 620)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_menu_panel = panel
	var style := StyleBoxFlat.new()
	style.bg_color = MENU_COLOR
	style.border_color = Color(0.32, 0.52, 0.48, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)

	var layout := VBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 12)
	scroll.add_child(layout)

	var title := Label.new()
	title.text = "CRONOS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = Locale.t(&"menu.subtitle")
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", MUTED_COLOR)
	layout.add_child(subtitle)

	var tagline := Label.new()
	tagline.text = Locale.t(&"menu.tagline")
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 13)
	tagline.add_theme_color_override("font_color", MUTED_COLOR)
	layout.add_child(tagline)

	layout.add_child(_separator())

	layout.add_child(_menu_button(
		Locale.t(&"menu.play"),
		Locale.t(&"menu.play_tooltip"),
		_on_play_pressed
	))
	layout.add_child(_menu_button(
		Locale.t(&"menu.tutorial"),
		Locale.t(&"menu.tutorial_tooltip"),
		_on_tutorial_pressed
	))
	layout.add_child(_menu_button(
		Locale.t(&"menu.campaign"),
		Locale.t(&"menu.campaign_tooltip"),
		_on_campaign_pressed
	))
	layout.add_child(_menu_button(
		Locale.t(&"menu.editor"),
		Locale.t(&"menu.editor_tooltip"),
		_on_editor_pressed
	))
	layout.add_child(_menu_button(
		Locale.t(&"menu.replays"),
		Locale.t(&"menu.replays_tooltip"),
		_on_replays_pressed
	))
	layout.add_child(_menu_button(
		Locale.t(&"menu.multiplayer"),
		Locale.t(&"menu.multiplayer_tooltip"),
		_on_multiplayer_pressed
	))
	layout.add_child(_menu_button(
		Locale.t(&"menu.settings"),
		Locale.t(&"menu.settings_tooltip"),
		_on_settings_pressed
	))
	var quit_button := _menu_button(Locale.t(&"menu.quit"), Locale.t(&"menu.quit_tooltip"), _on_quit_pressed)
	layout.add_child(quit_button)

	layout.add_child(_separator())
	var version := Label.new()
	version.text = Locale.t(&"menu.version", [String(ProjectSettings.get_setting("application/config/version", "0.1.0"))])
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version.add_theme_font_size_override("font_size", 12)
	version.add_theme_color_override("font_color", MUTED_COLOR)
	layout.add_child(version)


func _fit_menu_panel() -> void:
	if _menu_panel == null or not is_instance_valid(_menu_panel):
		return
	var available := get_viewport().get_visible_rect().size
	_menu_panel.custom_minimum_size = Vector2(
		clampf(available.x - 48.0, 280.0, 520.0),
		clampf(available.y - 48.0, 240.0, 620.0)
	)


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


func _on_tutorial_pressed() -> void:
	get_tree().change_scene_to_file(TUTORIAL_SCENE)


func _on_campaign_pressed() -> void:
	get_tree().change_scene_to_file(CAMPAIGN_SCENE)


func _on_editor_pressed() -> void:
	get_tree().change_scene_to_file(EDITOR_SCENE)


func _on_replays_pressed() -> void:
	get_tree().change_scene_to_file(REPLAY_SCENE)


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
