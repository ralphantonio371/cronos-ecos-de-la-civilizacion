class_name ReplayBrowserScreen
extends CanvasLayer

## Navegador de repeticiones locales. Lista los archivos guardados, valida cada
## uno con `ReplayDocument` y abre la reproducción sin duplicar la simulación ni
## la presentación de `MainScreen`. Un archivo dañado se muestra con su
## diagnóstico y no cierra el juego.

const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"
const REPLAY_SCENE: String = "res://scenes/replay/replay.tscn"
const PANEL_COLOR := Color(0.05, 0.08, 0.11, 0.96)
const CARD_COLOR := Color(0.09, 0.14, 0.18, 0.98)
const TITLE_COLOR := Color(0.96, 0.92, 0.76)
const MUTED_COLOR := Color(0.70, 0.78, 0.76)
const WARNING_COLOR := Color(0.95, 0.72, 0.45)
const OK_COLOR := Color(0.62, 0.88, 0.66)

var _list: VBoxContainer
var _status: Label


func _ready() -> void:
	layer = 20
	GameSettings.apply_saved()
	_build_ui()
	_refresh()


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
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 40
	panel.offset_top = 32
	panel.offset_right = -40
	panel.offset_bottom = -32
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
	layout.add_child(_build_header())

	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 8)
	var refresh := Button.new()
	refresh.text = Locale.t(&"replay.refresh")
	refresh.custom_minimum_size = Vector2(140, 38)
	refresh.add_theme_font_size_override("font_size", 14)
	refresh.pressed.connect(_refresh)
	actions.add_child(refresh)
	layout.add_child(actions)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 12)
	_status.add_theme_color_override("font_color", MUTED_COLOR)
	_status.visible = false
	layout.add_child(_status)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)


func _build_header() -> HBoxContainer:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 2)
	header.add_child(titles)
	var title := Label.new()
	title.text = Locale.t(&"replay.title")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	titles.add_child(title)
	var subtitle := Label.new()
	subtitle.text = Locale.t(&"replay.subtitle")
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", MUTED_COLOR)
	titles.add_child(subtitle)
	var back := Button.new()
	back.text = Locale.t(&"campaign.back")
	back.custom_minimum_size = Vector2(160, 40)
	back.add_theme_font_size_override("font_size", 14)
	back.pressed.connect(_on_back_pressed)
	header.add_child(back)
	return header


func _refresh() -> void:
	for child: Node in _list.get_children():
		child.queue_free()
	var files := _list_files()
	if files.is_empty():
		_show_status(Locale.t(&"replay.empty"), false)
		return
	_show_status("", false)
	for file_name: String in files:
		_list.add_child(_replay_card(file_name))


func _list_files() -> Array:
	var directory := DirAccess.open(ReplayDocument.DEFAULT_DIRECTORY)
	if directory == null:
		return []
	var files: Array = []
	directory.list_dir_begin()
	var file_name := directory.get_next()
	while file_name != "":
		if not directory.current_is_dir() and file_name.get_extension().to_lower() == "crn":
			files.append(file_name)
		file_name = directory.get_next()
	directory.list_dir_end()
	files.sort()
	return files


func _replay_card(file_name: String) -> PanelContainer:
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_COLOR
	style.border_color = Color(0.24, 0.40, 0.38, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)

	var title := Label.new()
	title.text = file_name
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	box.add_child(title)

	var file_path := ReplayDocument.DEFAULT_DIRECTORY.path_join(file_name)
	var document := ReplayDocument.load_from(file_path)
	if document.last_error != &"":
		var error := Label.new()
		error.text = document.error_text()
		error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		error.add_theme_font_size_override("font_size", 12)
		error.add_theme_color_override("font_color", WARNING_COLOR)
		box.add_child(error)
		return card

	var detail := Label.new()
	detail.text = Locale.t(&"replay.entry", [
		document.final_tick,
		document.commands.size(),
	])
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_font_size_override("font_size", 12)
	detail.add_theme_color_override("font_color", MUTED_COLOR)
	box.add_child(detail)

	var play := Button.new()
	play.text = Locale.t(&"replay.play")
	play.custom_minimum_size = Vector2(150, 38)
	play.add_theme_font_size_override("font_size", 14)
	play.pressed.connect(_on_play_pressed.bind(file_path))
	box.add_child(play)
	return card


func _on_play_pressed(file_path: String) -> void:
	ReplayLauncher.offer(file_path)
	get_tree().change_scene_to_file(REPLAY_SCENE)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _show_status(text: String, warning: bool) -> void:
	if _status == null:
		return
	_status.text = text
	_status.visible = not text.is_empty()
	_status.add_theme_color_override("font_color", WARNING_COLOR if warning else OK_COLOR)
