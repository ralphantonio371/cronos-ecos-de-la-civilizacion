class_name CommandCard
extends PanelContainer

## Tarjeta de órdenes de la partida. Muestra lo que puede producir el edificio
## seleccionado, con su coste y su tooltip de desglose, y emite la orden para que
## el nivel principal la convierta en comando. No decide nada por su cuenta.

signal train_requested(unit_id: StringName)

const PANEL_COLOR := Color(0.05, 0.08, 0.11, 0.88)
const MUTED_COLOR := Color(0.70, 0.78, 0.76)

var _title: Label
var _row: HFlowContainer
var _buttons: Dictionary = {}
var _signature: String = ""
var _resize_wait: int = 0
var _state: GameState
var _player_id: int = 1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -330
	offset_right = 330
	offset_top = -166
	offset_bottom = -48
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = Color(0.32, 0.52, 0.48, 0.7)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	_title = Label.new()
	_title.text = Locale.t(&"orders.title")
	_title.add_theme_font_size_override("font_size", 13)
	_title.add_theme_color_override("font_color", MUTED_COLOR)
	box.add_child(_title)
	_row = HFlowContainer.new()
	_row.add_theme_constant_override("h_separation", 6)
	_row.add_theme_constant_override("v_separation", 4)
	box.add_child(_row)


func setup(state: GameState, player_id: int) -> void:
	_state = state
	_player_id = player_id


func update_from(state: GameState, selected_ids: Array) -> void:
	if _title == null or _row == null or state == null:
		return
	var building_id := _selected_building(state, selected_ids)
	## La estructura solo se rehace cuando cambia el edificio seleccionado; la
	## disponibilidad de cada botón se refresca siempre, porque cambia con los
	## recursos sin que cambie la selección.
	var signature := str(building_id)
	if signature == _signature:
		_update_states(state)
		return
	_signature = signature
	for child: Node in _row.get_children():
		child.queue_free()
	_buttons.clear()
	if building_id == 0:
		_title.text = Locale.t(&"orders.select_building")
		_resize_wait = 2
		return
	var entity: SimEntity = state.entities.get(building_id)
	var definition: BuildingDef = GameData.building(entity.type_id) if entity != null else null
	if definition == null or definition.trains.is_empty():
		_title.text = Locale.t(&"orders.no_production")
		_resize_wait = 2
		return
	_title.text = Locale.t(&"orders.produce_in", [definition.localized_name()])
	var player := state.get_player(_player_id)
	if player == null:
		return
	var modifiers := state.modifiers_for(_player_id)
	for unit_id: StringName in definition.trains:
		var unit_def := GameData.unit(unit_id)
		if unit_def == null:
			continue
		## El centro urbano declara todas las unidades únicas del juego y es el
		## comando quien comprueba la civilización; aquí se filtra igual para no
		## ofrecer al jugador unidades que no puede entrenar.
		if unit_def.civilization != &"" and unit_def.civilization != player.civilization:
			continue
		var cost := modifiers.adjusted_unit_cost(unit_def.cost, unit_def.category)
		var button := Button.new()
		button.text = "%s — %s" % [unit_def.localized_name(), CostReport.summary(cost)]
		button.tooltip_text = CostReport.tooltip(cost, player, unit_def.localized_name())
		button.add_theme_font_size_override("font_size", 12)
		button.pressed.connect(func() -> void: train_requested.emit(unit_id))
		_row.add_child(button)
		_buttons[unit_id] = button
	_resize_wait = 2
	_update_states(state)


func _update_states(state: GameState) -> void:
	var player := state.get_player(_player_id)
	if player == null:
		return
	for unit_id: StringName in _buttons.keys():
		var button: Button = _buttons[unit_id]
		if button == null or not is_instance_valid(button):
			continue
		var unit_def := GameData.unit(unit_id)
		if unit_def == null:
			continue
		var cost := state.modifiers_for(_player_id).adjusted_unit_cost(unit_def.cost, unit_def.category)
		button.disabled = not player.can_afford(cost)


func _selected_building(state: GameState, selected_ids: Array) -> int:
	for entity_id: int in selected_ids:
		if not state.entities.has(entity_id):
			continue
		var entity: SimEntity = state.entities[entity_id]
		if entity.is_building and entity.owner_id == _player_id and entity.is_alive():
			return entity_id
	return 0


func _process(_delta: float) -> void:
	## La tarjeta crece hacia arriba según cuántas órdenes tenga el edificio, así
	## que el alto se ajusta cuando cambia el contenido y no antes.
	if _resize_wait <= 0:
		return
	_resize_wait -= 1
	if _resize_wait > 0:
		return
	var needed := get_combined_minimum_size().y
	offset_top = offset_bottom - maxf(needed, 68.0)


func button_count() -> int:
	return _buttons.size()
