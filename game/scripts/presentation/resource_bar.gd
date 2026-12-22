class_name ResourceBar
extends PanelContainer

## Barra de recursos de la partida. Muestra los recursos del jugador con su
## nombre completo y la población, y solo aparece el recurso cuando el jugador
## tiene algo o lo está usando, para no llenar la pantalla de ceros. Es lectura
## pura del estado: no toca la simulación.

const BAR_COLOR := Color(0.05, 0.08, 0.11, 0.86)
const LABEL_COLOR := Color(0.94, 0.93, 0.86)
const MUTED_COLOR := Color(0.70, 0.78, 0.76)

var _labels: Dictionary = {}
var _population: Label
var _last_signature: String = ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_WIDE)
	offset_left = 360
	offset_right = -360
	offset_top = 8
	offset_bottom = 44
	var style := StyleBoxFlat.new()
	style.bg_color = BAR_COLOR
	style.border_color = Color(0.32, 0.52, 0.48, 0.7)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	for key: StringName in PlayerState.RESOURCE_KEYS:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 13)
		label.add_theme_color_override("font_color", LABEL_COLOR)
		label.visible = false
		row.add_child(label)
		_labels[key] = label
	_population = Label.new()
	_population.add_theme_font_size_override("font_size", 13)
	_population.add_theme_color_override("font_color", MUTED_COLOR)
	row.add_child(_population)


func update_from(player: PlayerState) -> void:
	if player == null:
		return
	var signature := ""
	for key: StringName in PlayerState.RESOURCE_KEYS:
		var amount := player.get_resource(key)
		var label: Label = _labels.get(key)
		if label == null:
			continue
		var visible := amount > 0
		if label.visible != visible:
			label.visible = visible
		if visible:
			label.text = "%s %d" % [CostReport.display_name(key), amount]
			signature += "%s=%d;" % [String(key), amount]
	if _population != null:
		_population.text = Locale.t(&"hud.population", [player.population_used, player.population_capacity])
	_last_signature = signature + str(player.population_used) + "/" + str(player.population_capacity)


func signature() -> String:
	return _last_signature
