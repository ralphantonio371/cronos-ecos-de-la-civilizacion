class_name GameHud
extends CanvasLayer

## Interfaz mínima de la Fase 2: estado, ayuda y rectángulo de selección.

var _info: Label
var _hint: Label
var _hint_panel: PanelContainer
var _selection: Control
var _selection_start: Vector2 = Vector2.ZERO
var _selection_end: Vector2 = Vector2.ZERO
var _selection_active: bool = false
var minimap: MinimapView
var resource_bar: ResourceBar
var command_card: CommandCard
var build_menu: BuildMenu
var _selection_title: Label
var _selection_body: Label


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

	resource_bar = ResourceBar.new()
	add_child(resource_bar)

	command_card = CommandCard.new()
	add_child(command_card)

	build_menu = BuildMenu.new()
	add_child(build_menu)

	## La ayuda va sobre un panel oscuro porque debajo tiene el mundo dibujado, y
	## sobre el suelo iluminado de mediodía una letra clara suelta se queda en
	## 2,01:1 de contraste. Con el panel detrás sube por encima del mínimo. Está
	## medido en `scripts/tools/audit_hud_over_art.gd`, no corregido a ojo.
	_hint_panel = PanelContainer.new()
	_hint_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint_panel.offset_left = 8
	_hint_panel.offset_top = -50
	_hint_panel.offset_right = -8
	_hint_panel.offset_bottom = -6
	var hint_style := StyleBoxFlat.new()
	hint_style.bg_color = Color(0.05, 0.08, 0.11, 0.72)
	hint_style.set_corner_radius_all(4)
	hint_style.content_margin_left = 8.0
	hint_style.content_margin_right = 8.0
	hint_style.content_margin_top = 4.0
	hint_style.content_margin_bottom = 4.0
	_hint_panel.add_theme_stylebox_override("panel", hint_style)
	add_child(_hint_panel)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", Color(0.85, 0.85, 0.80))
	_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_hint.add_theme_constant_override("shadow_offset_x", 2)
	_hint.add_theme_constant_override("shadow_offset_y", 2)
	_hint.text = Locale.t(&"hud.hint")
	_hint_panel.add_child(_hint)

	var selection_panel := PanelContainer.new()
	selection_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	selection_panel.offset_left = 16
	selection_panel.offset_top = -196
	selection_panel.offset_right = 336
	selection_panel.offset_bottom = -52
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.05, 0.08, 0.11, 0.86)
	panel_style.border_color = Color(0.32, 0.52, 0.48, 0.7)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(6)
	panel_style.set_content_margin_all(10)
	selection_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(selection_panel)
	var selection_box := VBoxContainer.new()
	selection_box.add_theme_constant_override("separation", 4)
	selection_panel.add_child(selection_box)
	_selection_title = Label.new()
	_selection_title.text = Locale.t(&"hud.nothing_selected")
	_selection_title.add_theme_font_size_override("font_size", 15)
	_selection_title.add_theme_color_override("font_color", Color(0.95, 0.93, 0.84))
	_selection_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	selection_box.add_child(_selection_title)
	_selection_body = Label.new()
	_selection_body.text = Locale.t(&"hud.click_hint")
	_selection_body.add_theme_font_size_override("font_size", 12)
	_selection_body.add_theme_color_override("font_color", Color(0.72, 0.80, 0.78))
	_selection_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	selection_box.add_child(_selection_body)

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


func update_resources(player: PlayerState) -> void:
	if resource_bar != null:
		resource_bar.update_from(player)


func update_selection(entity_ids: Array, state: GameState) -> void:
	## Panel de selección: nombre, vida y datos de combate o de edificio. No
	## calcula nada de la simulación, solo lee el estado para mostrarlo.
	if _selection_title == null or _selection_body == null:
		return
	if state == null or entity_ids.is_empty():
		_selection_title.text = Locale.t(&"hud.nothing_selected")
		_selection_body.text = Locale.t(&"hud.click_hint")
		return
	var alive: Array = []
	for entity_id: int in entity_ids:
		if not state.entities.has(entity_id):
			continue
		var entity: SimEntity = state.entities[entity_id]
		if entity.is_alive():
			alive.append(entity)
	if alive.is_empty():
		_selection_title.text = Locale.t(&"hud.nothing_selected")
		_selection_body.text = Locale.t(&"hud.selection_gone")
		return
	if alive.size() == 1:
		var entity: SimEntity = alive[0]
		_selection_title.text = Locale.t(&"hud.unit_health", [
			_entity_name(entity),
			entity.hp,
			entity.max_hp,
		])
		_selection_body.text = _entity_detail(entity)
		return
	var counts: Dictionary = {}
	for entity: SimEntity in alive:
		var key := _entity_name(entity)
		counts[key] = int(counts.get(key, 0)) + 1
	var names: Array = counts.keys()
	names.sort()
	var parts := PackedStringArray()
	for key: String in names:
		parts.append("%s ×%d" % [key, int(counts[key])])
	_selection_title.text = Locale.t(&"hud.units_selected", [alive.size()])
	_selection_body.text = ", ".join(parts)


func _entity_name(entity: SimEntity) -> String:
	if entity.resource_kind != &"":
		return Locale.t(&"hud.resource_name", [String(entity.resource_kind)])
	if entity.is_building:
		var building := GameData.building(entity.type_id)
		if building != null:
			return building.localized_name()
		return String(entity.type_id)
	var unit := GameData.unit(entity.type_id)
	if unit != null:
		return unit.localized_name()
	return String(entity.type_id)


func _entity_detail(entity: SimEntity) -> String:
	var lines := PackedStringArray()
	if entity.resource_kind != &"":
		lines.append(Locale.t(&"hud.resource_left", [entity.resource_amount]))
	elif entity.is_building:
		lines.append(Locale.t(&"hud.building_of", [entity.owner_id]))
	else:
		lines.append(Locale.t(&"hud.combat_stats", [entity.attack, entity.armor]))
		if entity.carry_capacity > 0:
			lines.append(Locale.t(&"hud.carry", [
				entity.carry_amount,
				entity.carry_capacity,
				CostReport.display_name(entity.carry_kind) if entity.carry_kind != &"" else Locale.t(&"hud.nothing"),
			]))
	lines.append(Locale.t(&"hud.player_health", [entity.owner_id, entity.hp, entity.max_hp]))
	return "\n".join(lines)


func update_info(text: String) -> void:
	if _info != null:
		_info.text = text


func set_replay_mode(enabled: bool) -> void:
	## La reproducción reutiliza el HUD, pero oculta las ayudas y paneles que
	## emitirían órdenes de jugador. La selección y el minimapa siguen siendo
	## útiles para mirar la partida.
	if _info != null:
		_info.visible = not enabled
	if _hint_panel != null:
		_hint_panel.visible = not enabled
	if command_card != null:
		command_card.visible = not enabled
	if build_menu != null:
		build_menu.visible = not enabled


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
