class_name BuildMenu
extends PanelContainer

## Menú de construcción: los edificios que el jugador puede levantar, con su
## coste y su tooltip. No construye nada por su cuenta; emite la petición y es la
## pantalla principal la que entra en modo colocación y crea el comando.

signal build_requested(building_id: StringName)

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
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -432
	offset_right = -12
	offset_top = -330
	offset_bottom = -230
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
	_title.text = Locale.t(&"build.title")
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


func update_from(state: GameState, _selected_ids: Array = []) -> void:
	if _title == null or _row == null or state == null:
		return
	var player := state.get_player(_player_id)
	if player == null:
		return
	_update_states(player)
	## La lista de edificios no cambia durante la partida, así que solo se arma
	## una vez; lo que se refresca siempre es si el jugador puede pagarlos.
	if not _signature.is_empty():
		return
	_signature = "armado"
	var sorted_ids: Array = GameData.buildings().keys()
	sorted_ids.sort()
	for building_id: StringName in sorted_ids:
		var definition := GameData.building(building_id)
		if definition == null:
			continue
		if definition.civilization != &"" and definition.civilization != player.civilization:
			continue
		var button := Button.new()
		button.text = "%s — %s" % [definition.localized_name(), CostReport.summary(definition.cost)]
		button.tooltip_text = CostReport.tooltip(definition.cost, player, definition.localized_name())
		button.add_theme_font_size_override("font_size", 12)
		button.pressed.connect(func() -> void: build_requested.emit(building_id))
		_row.add_child(button)
		_buttons[building_id] = button
	_resize_wait = 3
	_update_states(player)


func _update_states(player: PlayerState) -> void:
	for building_id: StringName in _buttons.keys():
		var button: Button = _buttons[building_id]
		if button == null or not is_instance_valid(button):
			continue
		var definition := GameData.building(building_id)
		if definition == null:
			continue
		button.visible = definition.era <= player.era
		button.disabled = not player.can_afford(definition.cost)


func button_count() -> int:
	return _buttons.size()


func _process(_delta: float) -> void:
	## El panel crece hacia arriba según cuántos edificios haya, para no recortar
	## los botones cuando la civilización añade los suyos.
	if _resize_wait <= 0:
		return
	_resize_wait -= 1
	if _resize_wait > 0:
		return
	var needed := get_combined_minimum_size().y + 16.0
	offset_top = offset_bottom - maxf(needed, 60.0)
