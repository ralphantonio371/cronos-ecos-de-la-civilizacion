class_name EraPanel
extends VBoxContainer

## Panel de era y tecnologías. No decide nada: emite señales y el nivel
## principal las convierte en comandos que la simulación valida. El panel solo
## refleja el estado, así que jamás puede desincronizar la partida.

signal advance_requested
signal cancel_requested
signal research_requested(tech_id: StringName)

const SHORT_NAMES := {
	&"food": "C",
	&"wood": "M",
	&"stone": "P",
	&"gold": "O",
	&"knowledge": "K",
	&"faith": "Fe",
	&"energy": "E",
	&"fuel": "Co",
	&"data": "D",
}

var _state: GameState
var _player_id: int = 1
var _era_label: Label
var _advance_button: Button
var _cancel_button: Button
var _tech_title: Label
var _tech_box: VBoxContainer
var _tech_buttons: Dictionary = {}
var _signature: String = ""
var _civ: CivilizationDef = null


func setup(state: GameState, player_id: int) -> void:
	_state = state
	_player_id = player_id
	custom_minimum_size = Vector2(320, 0)
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -344
	offset_right = -16
	offset_top = 120
	add_theme_constant_override("separation", 6)

	_era_label = Label.new()
	_era_label.add_theme_font_size_override("font_size", 18)
	_era_label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.85))
	_era_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_era_label)

	_advance_button = Button.new()
	_advance_button.pressed.connect(func() -> void: advance_requested.emit())
	_advance_button.add_theme_font_size_override("font_size", 14)
	_advance_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_advance_button)

	_cancel_button = Button.new()
	_cancel_button.text = Locale.t(&"era.cancel_advance")
	_cancel_button.pressed.connect(func() -> void: cancel_requested.emit())
	_cancel_button.add_theme_font_size_override("font_size", 13)
	_cancel_button.visible = false
	add_child(_cancel_button)

	_tech_title = Label.new()
	_tech_title.text = Locale.t(&"era.techs_title")
	_tech_title.add_theme_font_size_override("font_size", 15)
	_tech_title.add_theme_color_override("font_color", Color(0.80, 0.90, 0.82))
	add_child(_tech_title)

	_tech_box = VBoxContainer.new()
	_tech_box.add_theme_constant_override("separation", 4)
	add_child(_tech_box)
	update_from()


func set_civilization(civ_id: StringName) -> void:
	_civ = GameData.civilization(civ_id)
	update_from()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.09, 0.12, 0.82), true)


func update_from() -> void:
	if _state == null:
		return
	var player := _state.get_player(_player_id)
	if player == null:
		return
	var era_def := GameData.era(player.era)
	if era_def != null:
		var label := Locale.t(&"era.label", [player.era, era_def.localized_name()])
		if _civ != null:
			label = "%s\n%s" % [_civ.localized_name(), label]
		_era_label.text = label
	_update_advance_button(player, era_def)
	_rebuild_techs_if_needed(player)


func _update_advance_button(player: PlayerState, era_def: EraDef) -> void:
	if player.is_advancing_era():
		var seconds := ceili(float(player.advance_remaining) / 20.0)
		var target_era := GameData.era(player.advance_target)
		var target_name := target_era.localized_name() if target_era != null else "?"
		_advance_button.text = Locale.t(&"era.advancing", [player.advance_target, target_name, seconds])
		_advance_button.disabled = true
		_cancel_button.visible = true
		return
	_cancel_button.visible = false
	if _civ != null and _civ.is_extinct_at(player.era):
		_advance_button.text = Locale.t(&"era.extinct", [_civ.end_era])
		_advance_button.tooltip_text = _civ.special_rule
		_advance_button.disabled = true
		return
	if era_def == null or era_def.is_final():
		_advance_button.text = Locale.t(&"era.final")
		_advance_button.disabled = true
		return
	var cost_text := format_cost(era_def.advance_cost)
	_advance_button.text = Locale.t(&"era.advance", [player.era + 1, cost_text])
	var has_power := _state.has_completed_building(_player_id, era_def.required_building)
	_advance_button.tooltip_text = CostReport.tooltip(
		era_def.advance_cost,
		player,
		Locale.t(&"era.requires_built", [era_def.power_building_name])
	)
	_advance_button.disabled = not has_power or not player.can_afford(era_def.advance_cost)


func _rebuild_techs_if_needed(player: PlayerState) -> void:
	var signature := "%d|%s|%s|%d" % [
		player.era,
		String(player.researching_id),
		",".join(player.techs.map(func(value: Variant) -> String: return String(value))),
		tech_count_for_era(player.era),
	]
	if signature == _signature:
		_update_tech_states(player)
		return
	_signature = signature
	for child: Node in _tech_box.get_children():
		child.queue_free()
	_tech_buttons.clear()
	var era_techs := available_techs(player)
	if era_techs.is_empty():
		var empty := Label.new()
		empty.text = Locale.t(&"era.techs_empty")
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_font_size_override("font_size", 13)
		_tech_box.add_child(empty)
		return
	for tech_id: StringName in era_techs:
		var tech_def := GameData.tech(tech_id)
		if tech_def == null:
			continue
		var button := Button.new()
		button.text = "%s — %s" % [tech_def.localized_name(), format_cost(tech_def.cost)]
		button.tooltip_text = _tech_tooltip(tech_def)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_font_size_override("font_size", 13)
		button.pressed.connect(func() -> void: research_requested.emit(tech_id))
		_tech_box.add_child(button)
		_tech_buttons[tech_id] = button
	_update_tech_states(player)


func _update_tech_states(player: PlayerState) -> void:
	for tech_id: StringName in _tech_buttons.keys():
		var button: Button = _tech_buttons[tech_id]
		if button == null or not is_instance_valid(button):
			continue
		var tech_def := GameData.tech(tech_id)
		if tech_def == null:
			continue
		var blocked := player.is_researching() or not _requirements_met(player, tech_def)
		button.disabled = blocked or not player.can_afford(tech_def.cost)


func available_techs(player: PlayerState) -> Array:
	var result: Array = []
	var tech_ids: Array = GameData.techs().keys()
	tech_ids.sort()
	for tech_id: StringName in tech_ids:
		var tech_def := GameData.tech(tech_id)
		if tech_def == null:
			continue
		if tech_def.era != player.era:
			continue
		if player.has_tech(tech_id):
			continue
		result.append(tech_id)
	return result


func tech_count_for_era(era: int) -> int:
	var total := 0
	for tech_def: TechDef in GameData.techs().values():
		if tech_def.era == era:
			total += 1
	return total


func _requirements_met(player: PlayerState, tech_def: TechDef) -> bool:
	for required: StringName in tech_def.requires:
		if not player.has_tech(required):
			return false
	return true


func _tech_tooltip(tech_def: TechDef) -> String:
	var parts := PackedStringArray()
	if not tech_def.description.is_empty():
		parts.append(tech_def.description)
	for required: StringName in tech_def.requires:
		var required_def := GameData.tech(required)
		if required_def != null:
			parts.append(Locale.t(&"era.requires", [required_def.localized_name()]))
	var seconds := ceili(float(tech_def.research_ticks) / 20.0)
	parts.append(Locale.t(&"era.research_time", [seconds]))
	var player := _state.get_player(_player_id) if _state != null else null
	var costs := CostReport.breakdown(tech_def.cost, player)
	if not costs.is_empty():
		parts.append(costs)
	return "\n".join(parts)


static func short_name(key: StringName) -> String:
	## Abreviatura del recurso para los costes compactos. Cambia con el idioma y,
	## si un recurso nuevo no tiene traducción, se queda con la tabla interna.
	var locale_key := StringName("abbr.%s" % String(key))
	if Locale.has(locale_key):
		return Locale.t(locale_key)
	return String(SHORT_NAMES.get(key, String(key)))


static func format_cost(cost: Dictionary) -> String:
	var parts := PackedStringArray()
	for key: StringName in PlayerState.RESOURCE_KEYS:
		if not cost.has(key):
			continue
		parts.append("%d %s" % [int(cost[key]), short_name(key)])
	return " · ".join(parts)
