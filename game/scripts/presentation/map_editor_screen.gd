class_name MapEditorScreen
extends CanvasLayer

## Pantalla del editor de mapas. Pinta sobre `MapEditorDocument`, muestra los
## puntos de inicio y guarda o carga el JSON versionado. Reutiliza los colores
## de la vista de terreno y la localización existentes; no abre una partida ni
## duplica el controlador de `MainScreen`.

const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"
const DEFAULT_WIDTH: int = 64
const DEFAULT_HEIGHT: int = 64
const DEFAULT_SEED: int = 20261221
const PANEL_COLOR := Color(0.05, 0.08, 0.11, 0.96)
const TOOLBAR_COLOR := Color(0.09, 0.14, 0.18, 0.98)
const TITLE_COLOR := Color(0.96, 0.92, 0.76)
const MUTED_COLOR := Color(0.70, 0.78, 0.76)
const WARNING_COLOR := Color(0.95, 0.72, 0.45)
const OK_COLOR := Color(0.62, 0.88, 0.66)
const TERRAIN_TYPES := [
	MapDef.Terrain.AGUA,
	MapDef.Terrain.ARENA,
	MapDef.Terrain.HIERBA,
	MapDef.Terrain.BOSQUE,
	MapDef.Terrain.ROCA,
	MapDef.Terrain.ORO,
]

var document: MapEditorDocument
var _view: MapEditorView
var _status_label: Label
var _selected_terrain: int = MapDef.Terrain.HIERBA
var _start_mode: bool = false


func _ready() -> void:
	layer = 20
	GameSettings.apply_saved()
	document = MapEditorDocument.load_from()
	if document.width <= 0 and document.last_error.is_empty():
		document = MapEditorDocument.from_generated(DEFAULT_WIDTH, DEFAULT_HEIGHT, DEFAULT_SEED)
	_build_ui()
	_view.set_document(document)
	if document.width <= 0:
		_set_status(document.last_error, true)
	elif document.last_error.is_empty():
		_set_status(Locale.t(&"editor.status.loaded"))
	else:
		_set_status(document.last_error, true)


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
	panel.offset_left = 32
	panel.offset_top = 24
	panel.offset_right = -32
	panel.offset_bottom = -24
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = Color(0.32, 0.52, 0.48, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)
	layout.add_child(_build_header())
	layout.add_child(_build_toolbar())
	_view = MapEditorView.new()
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view.cell_clicked.connect(_on_cell_clicked)
	layout.add_child(_view)
	layout.add_child(_build_status())


func _build_header() -> HBoxContainer:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 2)
	header.add_child(titles)
	var title := Label.new()
	title.text = Locale.t(&"editor.title")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	titles.add_child(title)
	var subtitle := Label.new()
	subtitle.text = Locale.t(&"editor.subtitle")
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", MUTED_COLOR)
	titles.add_child(subtitle)
	var back := Button.new()
	back.text = Locale.t(&"campaign.back")
	back.custom_minimum_size = Vector2(150, 40)
	back.add_theme_font_size_override("font_size", 13)
	back.pressed.connect(_on_back_pressed)
	header.add_child(back)
	return header


func _build_toolbar() -> VBoxContainer:
	var toolbar := VBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 8)
	var palette := HFlowContainer.new()
	palette.add_theme_constant_override("h_separation", 8)
	palette.add_theme_constant_override("v_separation", 8)
	var group := ButtonGroup.new()
	for terrain_type: int in TERRAIN_TYPES:
		var button := _tool_button(_terrain_label(terrain_type))
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = terrain_type == _selected_terrain
		button.pressed.connect(_select_terrain.bind(terrain_type))
		palette.add_child(button)
	var start_button := _tool_button(Locale.t(&"editor.start_mode"))
	start_button.toggle_mode = true
	start_button.button_group = group
	start_button.pressed.connect(_select_start_mode)
	palette.add_child(start_button)
	toolbar.add_child(palette)

	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 8)
	actions.add_child(_action_button(Locale.t(&"editor.new"), _on_new_pressed))
	actions.add_child(_action_button(Locale.t(&"editor.load"), _on_load_pressed))
	actions.add_child(_action_button(Locale.t(&"editor.save"), _on_save_pressed))
	actions.add_child(_action_button(Locale.t(&"editor.validate"), _on_validate_pressed))
	toolbar.add_child(actions)
	return toolbar


func _build_status() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 78)
	var style := StyleBoxFlat.new()
	style.bg_color = TOOLBAR_COLOR
	style.border_color = Color(0.24, 0.40, 0.38, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", MUTED_COLOR)
	scroll.add_child(_status_label)
	return panel


func _tool_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 34)
	button.add_theme_font_size_override("font_size", 12)
	return button


func _action_button(text: String, handler: Callable) -> Button:
	var button := _tool_button(text)
	button.custom_minimum_size = Vector2(104, 34)
	button.pressed.connect(handler)
	return button


func _terrain_label(terrain_type: int) -> String:
	match terrain_type:
		MapDef.Terrain.AGUA:
			return Locale.t(&"editor.terrain.agua")
		MapDef.Terrain.ARENA:
			return Locale.t(&"editor.terrain.arena")
		MapDef.Terrain.HIERBA:
			return Locale.t(&"editor.terrain.hierba")
		MapDef.Terrain.BOSQUE:
			return Locale.t(&"editor.terrain.bosque")
		MapDef.Terrain.ROCA:
			return Locale.t(&"editor.terrain.roca")
		MapDef.Terrain.ORO:
			return Locale.t(&"editor.terrain.oro")
	return str(terrain_type)


func _select_terrain(terrain_type: int) -> void:
	_selected_terrain = terrain_type
	_start_mode = false


func _select_start_mode() -> void:
	_start_mode = true


func _on_cell_clicked(cell: int, button: int) -> void:
	if document == null or document.width <= 0:
		_set_status(Locale.t(&"editor.status.no_document"), true)
		return
	if _start_mode:
		if button == MOUSE_BUTTON_RIGHT or document.start_cells.has(cell):
			document.remove_start_cell(cell)
		elif not document.add_start_cell(cell):
			_set_status(Locale.t(&"editor.status.max_starts"), true)
			return
	else:
		if button != MOUSE_BUTTON_LEFT:
			return
		if not document.paint_cell(document.cell_x(cell), document.cell_y(cell), _selected_terrain):
			return
	_set_status(Locale.t(&"editor.status.edited"))
	_view.refresh()


func _on_new_pressed() -> void:
	document = MapEditorDocument.from_generated(DEFAULT_WIDTH, DEFAULT_HEIGHT, DEFAULT_SEED)
	_view.set_document(document)
	if document.width <= 0:
		_set_status(document.last_error, true)
	else:
		_set_status(Locale.t(&"editor.status.new"))


func _on_load_pressed() -> void:
	var loaded := MapEditorDocument.load_from()
	if loaded.width <= 0:
		if loaded.last_error.is_empty():
			_set_status(Locale.t(&"editor.status.no_file"), true)
		else:
			_set_status(loaded.last_error, true)
		return
	document = loaded
	_view.set_document(document)
	if document.last_error.is_empty():
		_set_status(Locale.t(&"editor.status.loaded"))
	else:
		_set_status(document.last_error, true)


func _on_save_pressed() -> void:
	if document == null or document.width <= 0:
		_set_status(Locale.t(&"editor.status.no_document"), true)
		return
	if document.save_to():
		_set_status(Locale.t(&"editor.status.saved"))
	else:
		_set_status(document.last_error, true)


func _on_validate_pressed() -> void:
	if document == null or document.width <= 0:
		_set_status(Locale.t(&"editor.status.no_document"), true)
		return
	var problems := document.validate()
	if problems.is_empty():
		_set_status(Locale.t(&"editor.status.valid"))
	else:
		_set_status("\n".join(problems), true)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _set_status(text: String, warning: bool = false) -> void:
	if _status_label == null:
		return
	_status_label.text = text
	_status_label.add_theme_color_override("font_color", WARNING_COLOR if warning else OK_COLOR)
