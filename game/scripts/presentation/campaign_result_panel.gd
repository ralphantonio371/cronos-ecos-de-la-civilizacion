class_name CampaignResultPanel
extends CanvasLayer

## Resultado de una misión. Detiene la partida desde la pantalla de misión y
## ofrece volver a la campaña o reconstruirla desde cero. No guarda progreso por
## su cuenta: la pantalla de misión solo lo hace al recibir una victoria.

signal retry_requested
signal campaign_requested

const PANEL_COLOR := Color(0.05, 0.08, 0.11, 0.97)
const TITLE_COLOR := Color(0.96, 0.92, 0.76)
const MUTED_COLOR := Color(0.70, 0.78, 0.76)
const WARNING_COLOR := Color(0.95, 0.72, 0.45)


func _ready() -> void:
	layer = 60


func setup(
	result: int,
	mission: CampaignMissionDef,
	runtime: CampaignRuntime,
	save_failed: bool
) -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.01, 0.02, 0.03, 0.74)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 48
	panel.offset_top = 48
	panel.offset_right = -48
	panel.offset_bottom = -48
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = Color(0.32, 0.52, 0.48, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	panel.add_child(layout)

	var victory := result == CampaignRuntime.VICTORY
	var title := Label.new()
	title.text = Locale.t(
		&"campaign.result.victory_title" if victory else &"campaign.result.defeat_title"
	)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	layout.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)

	var mission_title := Label.new()
	var mission_title_text := Locale.t(mission.title_key) if mission != null else ""
	mission_title.text = mission_title_text
	mission_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mission_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission_title.add_theme_font_size_override("font_size", 19)
	mission_title.add_theme_color_override("font_color", TITLE_COLOR)
	body.add_child(mission_title)

	var detail := Label.new()
	if victory:
		detail.text = Locale.t(&"campaign.result.victory_body", [mission_title_text])
	else:
		var reason := Locale.t(runtime.defeat_reason_key) if runtime != null else ""
		detail.text = Locale.t(&"campaign.result.defeat_body", [reason])
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_font_size_override("font_size", 14)
	detail.add_theme_color_override("font_color", MUTED_COLOR)
	body.add_child(detail)

	if save_failed:
		var warning := Label.new()
		warning.text = Locale.t(&"campaign.result.save_failed")
		warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warning.add_theme_font_size_override("font_size", 13)
		warning.add_theme_color_override("font_color", WARNING_COLOR)
		body.add_child(warning)

	var buttons := HFlowContainer.new()
	buttons.alignment = FlowContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("h_separation", 10)
	buttons.add_theme_constant_override("v_separation", 8)
	layout.add_child(buttons)
	var retry := _button(Locale.t(&"campaign.result.retry"), _on_retry_pressed)
	buttons.add_child(retry)
	var back_key := (
		&"tutorial.result.back"
		if mission != null and mission.mode == &"tutorial"
		else &"campaign.result.back"
	)
	var back := _button(Locale.t(back_key), _on_campaign_pressed)
	buttons.add_child(back)


func _button(text: String, handler: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(180, 44)
	button.add_theme_font_size_override("font_size", 16)
	button.pressed.connect(handler)
	return button


func _on_retry_pressed() -> void:
	retry_requested.emit()


func _on_campaign_pressed() -> void:
	campaign_requested.emit()
