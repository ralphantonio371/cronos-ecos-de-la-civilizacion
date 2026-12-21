class_name GameHud
extends CanvasLayer

## Interfaz mínima de la Fase 2: estado, ayuda y rectángulo de selección.

var _info: Label
var _hint: Label
var _selection: Control
var _selection_start: Vector2 = Vector2.ZERO
var _selection_end: Vector2 = Vector2.ZERO
var _selection_active: bool = false
var minimap: MinimapView


func _ready() -> void:
	layer = 10
	_info = Label.new()
	_info.position = Vector2(16, 12)
	_info.add_theme_font_size_override("font_size", 18)
	_info.add_theme_color_override("font_color", Color(0.95, 0.95, 0.90))
	_info.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_info.add_theme_constant_override("shadow_offset_x", 2)
	_info.add_theme_constant_override("shadow_offset_y", 2)
	add_child(_info)

	_hint = Label.new()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_left = 16
	_hint.offset_top = -42
	_hint.offset_bottom = -10
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", Color(0.85, 0.85, 0.80))
	_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_hint.add_theme_constant_override("shadow_offset_x", 2)
	_hint.add_theme_constant_override("shadow_offset_y", 2)
	_hint.text = "Clic izquierdo: seleccionar  |  Clic derecho: mover, recolectar o atacar  |  A/S/D/F: aldeano, guerrero, arquero, lancero  |  WASD: cámara  |  Rueda: zoom"
	add_child(_hint)

	_selection = Control.new()
	_selection.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_selection.set_anchors_preset(Control.PRESET_FULL_RECT)
	_selection.draw.connect(_draw_selection)
	add_child(_selection)


func setup_minimap(p_map: MapDef, p_state: GameState, human_player: int, camera: RtsCamera) -> void:
	minimap = MinimapView.new()
	add_child(minimap)
	minimap.setup(p_map, p_state, human_player, camera)
	minimap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	minimap.offset_left = -MinimapView.SIZE.x - 12
	minimap.offset_top = -MinimapView.SIZE.y - 12
	minimap.offset_right = -12
	minimap.offset_bottom = -12


func update_info(text: String) -> void:
	if _info != null:
		_info.text = text


func set_selection_rect(start: Vector2, end_point: Vector2, active: bool) -> void:
	_selection_start = start
	_selection_end = end_point
	_selection_active = active
	if _selection != null:
		_selection.queue_redraw()


func _draw_selection() -> void:
	if not _selection_active:
		return
	var rectangle := Rect2(_selection_start, _selection_end - _selection_start).abs()
	_selection.draw_rect(rectangle, Color(0.35, 0.85, 0.55, 0.12), true)
	_selection.draw_rect(rectangle, Color(0.45, 0.95, 0.65, 0.9), false, 1.5)
