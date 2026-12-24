class_name CivSelectScreen
extends CanvasLayer

## Selector de civilización de la Fase 6. Se muestra antes de que arranque la
## simulación: la partida queda en pausa hasta que el jugador elige, porque la
## civilización cambia bonificaciones, unidades y el límite de eras. Como el
## resto de la interfaz, no toca el estado: solo emite la señal y el nivel
## principal la aplica.

signal civ_selected(civ_id: StringName)

const COLUMNS: int = 4
const PANEL_COLOR := Color(0.05, 0.08, 0.11, 0.94)
const CARD_COLOR := Color(0.10, 0.15, 0.20, 1.0)
const CARD_HOVER := Color(0.16, 0.24, 0.30, 1.0)
const TEXT_COLOR := Color(0.94, 0.94, 0.88)
const MUTED_COLOR := Color(0.70, 0.78, 0.76)

var _root: Control
var _grid: GridContainer
var _detail_title: Label
var _detail_body: Label
var _cards: Dictionary = {}
var _order: Array = []


func _ready() -> void:
	layer = 30
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.03, 0.05, 0.86)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -640
	panel.offset_right = 640
	panel.offset_top = -420
	panel.offset_bottom = 420
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = Color(0.32, 0.52, 0.48, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	_root.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)

	var title := Label.new()
	title.text = Locale.t(&"civ_select.title")
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", TEXT_COLOR)
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = Locale.t(&"civ_select.subtitle")
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", MUTED_COLOR)
	layout.add_child(subtitle)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	layout.add_child(body)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_grid)

	var detail := VBoxContainer.new()
	detail.custom_minimum_size = Vector2(260, 0)
	detail.add_theme_constant_override("separation", 8)
	body.add_child(detail)

	_detail_title = Label.new()
	_detail_title.text = Locale.t(&"civ_select.details")
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_title.add_theme_font_size_override("font_size", 18)
	_detail_title.add_theme_color_override("font_color", TEXT_COLOR)
	detail.add_child(_detail_title)

	_detail_body = Label.new()
	_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_body.add_theme_font_size_override("font_size", 13)
	_detail_body.add_theme_color_override("font_color", MUTED_COLOR)
	detail.add_child(_detail_body)

	_build_cards()
	_show_detail(_order[0])
	FitPanel.apply(panel, Vector2(1280, 840))


func _build_cards() -> void:
	_order = GameData.civilizations().keys()
	# Se ordena por el nombre visible y no por la clave StringName, que no
	# garantiza un orden alfabético legible en el selector.
	_order.sort_custom(func(a: StringName, b: StringName) -> bool:
		return String(a) < String(b)
	)
	for civ_id: StringName in _order:
		var civ: CivilizationDef = GameData.civilization(civ_id)
		if civ == null:
			continue
		var card := Button.new()
		card.custom_minimum_size = Vector2(210, 96)
		card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var subtitle := civ.localized_epithet()
		if civ.unique_units.size() > 0:
			subtitle = _unit_name(civ.unique_units[0])
		card.text = Locale.t(&"civ_select.card", [
			civ.localized_name(),
			subtitle,
			civ.start_era,
			civ.end_era,
		])
		card.add_theme_font_size_override("font_size", 14)
		card.tooltip_text = "%s\n%s" % [civ.localized_epithet(), _bonus_summary(civ)]
		card.mouse_entered.connect(_show_detail.bind(civ_id))
		card.focus_entered.connect(_show_detail.bind(civ_id))
		card.pressed.connect(_choose.bind(civ_id))
		_grid.add_child(card)
		_cards[civ_id] = card


func _unit_name(unit_id: StringName) -> String:
	var unit := GameData.unit(unit_id)
	if unit == null:
		return String(unit_id)
	return unit.localized_name()


func _building_name(building_id: StringName) -> String:
	var building := GameData.building(building_id)
	if building == null:
		return String(building_id)
	return building.localized_name()


func _bonus_summary(civ: CivilizationDef) -> String:
	var lines := PackedStringArray()
	for bonus: Dictionary in civ.bonuses:
		lines.append("· %s" % String(bonus.get("name", "")))
	return "\n".join(lines)


func _show_detail(civ_id: StringName) -> void:
	var civ: CivilizationDef = GameData.civilization(civ_id)
	if civ == null or _detail_body == null:
		return
	var lines := PackedStringArray()
	lines.append(civ.localized_epithet())
	lines.append(Locale.t(&"civ_select.eras", [civ.start_era, civ.end_era]))
	if civ.unique_units.size() > 0:
		lines.append(Locale.t(&"civ_select.unique_unit", [_unit_name(civ.unique_units[0])]))
	if civ.unique_buildings.size() > 0:
		lines.append(Locale.t(&"civ_select.unique_building", [_building_name(civ.unique_buildings[0])]))
	if civ.legacy_unit != &"":
		lines.append(Locale.t(&"civ_select.legacy", [_unit_name(civ.legacy_unit)]))
	lines.append("")
	lines.append(_bonus_summary(civ))
	if not civ.special_rule.is_empty():
		lines.append("")
		lines.append(civ.special_rule)
	_detail_title.text = civ.localized_name()
	_detail_body.text = "\n".join(lines)


func _choose(civ_id: StringName) -> void:
	visible = false
	civ_selected.emit(civ_id)


func card_ids() -> Array:
	## Expuesto para las comprobaciones automatizadas de la interfaz.
	return _order.duplicate()


func card_for(civ_id: StringName) -> Button:
	return _cards.get(civ_id, null)
