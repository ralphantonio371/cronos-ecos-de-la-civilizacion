class_name CampaignObjectivesPanel
extends PanelContainer

## Panel de objetivos de la misión. Solo lee el estado y el evaluador; no crea
## comandos ni decide el resultado. Los textos se ajustan y el panel crece con
## su contenido para no recortar objetivos al cambiar la escala de interfaz.

const PANEL_COLOR := Color(0.05, 0.08, 0.11, 0.88)
const TEXT_COLOR := Color(0.94, 0.93, 0.86)
const MUTED_COLOR := Color(0.70, 0.78, 0.76)
const DONE_COLOR := Color(0.62, 0.88, 0.66)

var _mission: CampaignMissionDef
var _runtime: CampaignRuntime
var _rows: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	offset_left = 16
	offset_top = 120
	offset_right = 336
	custom_minimum_size = Vector2(300, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = Color(0.32, 0.52, 0.48, 0.7)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	add_theme_stylebox_override("panel", style)


func setup(mission: CampaignMissionDef, runtime: CampaignRuntime) -> void:
	_mission = mission
	_runtime = runtime
	for child: Node in get_children():
		child.queue_free()
	_rows.clear()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	var title := Label.new()
	title.text = Locale.t(&"campaign.objectives.title")
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", TEXT_COLOR)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	if mission == null:
		return
	for objective: Dictionary in mission.objectives:
		var objective_id: StringName = objective.get(&"id", &"")
		var label := Label.new()
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", MUTED_COLOR)
		box.add_child(label)
		_rows[objective_id] = label


func update_from(state: GameState) -> void:
	if _runtime == null or state == null:
		return
	var status := _runtime.objective_status(state)
	for entry: Dictionary in status:
		var objective_id: StringName = entry.get(&"id", &"")
		var label: Label = _rows.get(objective_id, null)
		if label == null:
			continue
		var text := Locale.t(entry.get(&"text_key", &""))
		if not bool(entry.get(&"required", true)):
			text += " (%s)" % Locale.t(&"campaign.objective.optional")
		if bool(entry.get(&"show_progress", false)):
			text += " — " + Locale.t(&"campaign.objective.progress", [
				int(entry.get(&"current", 0)),
				int(entry.get(&"target", 0)),
			])
		var done := bool(entry.get(&"done", false))
		label.text = "[%s] %s" % ["x" if done else " ", text]
		label.add_theme_color_override("font_color", DONE_COLOR if done else MUTED_COLOR)
		label.tooltip_text = text


func row_count() -> int:
	return _rows.size()


func text_for(objective_id: StringName) -> String:
	var label: Label = _rows.get(objective_id, null)
	return label.text if label != null else ""
