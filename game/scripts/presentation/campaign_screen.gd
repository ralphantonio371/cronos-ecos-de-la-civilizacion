class_name CampaignScreen
extends CanvasLayer

## Selección de misión de la campaña. Lista solo misiones válidas, muestra el
## progreso guardado, bloquea las que dependen de otra y abre un briefing antes
## de entregar la misión a la escena jugable. Los datos inválidos se muestran
## como diagnóstico y nunca cierran la aplicación.

const CAMPAIGN_MISSION_SCENE: String = "res://scenes/campaign/campaign_mission.tscn"
const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"
const PANEL_COLOR := Color(0.05, 0.08, 0.11, 0.96)
const CARD_COLOR := Color(0.09, 0.14, 0.18, 0.98)
const TITLE_COLOR := Color(0.96, 0.92, 0.76)
const MUTED_COLOR := Color(0.70, 0.78, 0.76)
const WARNING_COLOR := Color(0.95, 0.72, 0.45)

@export var catalog: StringName = &"campaign"

var progress: CampaignProgress
var _mission_buttons: Dictionary = {}
var _mission_order: Array = []
var _intro_root: Control = null


func _ready() -> void:
	layer = 20
	GameSettings.apply_saved()
	var progress_path := (
		CampaignProgress.TUTORIAL_FILE_PATH
		if catalog == &"tutorial"
		else CampaignProgress.FILE_PATH
	)
	progress = CampaignProgress.load_from(progress_path)
	_build_ui()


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
	panel.offset_left = 40
	panel.offset_top = 32
	panel.offset_right = -40
	panel.offset_bottom = -32
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = Color(0.32, 0.52, 0.48, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	layout.add_child(header)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 2)
	header.add_child(titles)
	var title := Label.new()
	title.text = Locale.t(StringName("%s.title" % catalog))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	titles.add_child(title)
	var subtitle := Label.new()
	subtitle.text = Locale.t(StringName("%s.subtitle" % catalog))
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", MUTED_COLOR)
	titles.add_child(subtitle)
	var back := Button.new()
	back.text = Locale.t(&"campaign.back")
	back.custom_minimum_size = Vector2(160, 40)
	back.add_theme_font_size_override("font_size", 14)
	back.pressed.connect(_on_back_pressed)
	header.add_child(back)
	layout.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	var errors := (
		CampaignData.tutorial_errors()
		if catalog == &"tutorial"
		else CampaignData.errors()
	)
	if not errors.is_empty():
		var warning := Label.new()
		warning.text = "%s\n%s" % [Locale.t(&"campaign.load_warnings"), "\n".join(errors)]
		warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warning.add_theme_font_size_override("font_size", 12)
		warning.add_theme_color_override("font_color", WARNING_COLOR)
		list.add_child(warning)

	var missions := (
		CampaignData.tutorial_missions()
		if catalog == &"tutorial"
		else CampaignData.missions()
	)
	if missions.is_empty():
		var empty := Label.new()
		empty.text = Locale.t(&"campaign.no_missions")
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_font_size_override("font_size", 14)
		empty.add_theme_color_override("font_color", MUTED_COLOR)
		list.add_child(empty)
		return
	for mission: CampaignMissionDef in missions:
		_mission_order.append(mission.id)
		list.add_child(_mission_card(mission))


func _mission_card(mission: CampaignMissionDef) -> PanelContainer:
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_COLOR
	style.border_color = Color(0.24, 0.40, 0.38, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)

	var title := Label.new()
	title.text = Locale.t(mission.title_key)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	box.add_child(title)
	var description := Label.new()
	description.text = Locale.t(mission.description_key)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 13)
	description.add_theme_color_override("font_color", MUTED_COLOR)
	box.add_child(description)

	var completed := progress.is_completed(mission.id)
	var missing := _missing_requirements(mission)
	var locked := not missing.is_empty()
	if completed:
		var status := Label.new()
		status.text = Locale.t(&"campaign.mission.completed")
		status.add_theme_font_size_override("font_size", 12)
		status.add_theme_color_override("font_color", Color(0.62, 0.88, 0.66))
		box.add_child(status)
	elif locked:
		var status := Label.new()
		status.text = Locale.t(&"campaign.mission.locked_reason", [", ".join(missing)])
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		status.add_theme_font_size_override("font_size", 12)
		status.add_theme_color_override("font_color", WARNING_COLOR)
		box.add_child(status)

	var button := Button.new()
	var key := &"campaign.mission.replay" if completed else &"campaign.mission.play"
	button.text = Locale.t(&"campaign.mission.locked") if locked else Locale.t(key)
	button.disabled = locked
	button.custom_minimum_size = Vector2(0, 42)
	button.add_theme_font_size_override("font_size", 15)
	button.pressed.connect(_show_intro.bind(mission))
	box.add_child(button)
	_mission_buttons[mission.id] = button
	return card


func _missing_requirements(mission: CampaignMissionDef) -> Array:
	var missing: Array = []
	for required_id: StringName in mission.requires:
		if progress.is_completed(required_id):
			continue
		var required := CampaignData.mission(required_id)
		missing.append(Locale.t(required.title_key) if required != null else String(required_id))
	return missing


func _show_intro(mission: CampaignMissionDef) -> void:
	if mission == null:
		return
	if _intro_root != null and is_instance_valid(_intro_root):
		_intro_root.queue_free()
	_intro_root = Control.new()
	_intro_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_intro_root)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.01, 0.02, 0.03, 0.78)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro_root.add_child(backdrop)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 56
	panel.offset_top = 44
	panel.offset_right = -56
	panel.offset_bottom = -44
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = Color(0.32, 0.52, 0.48, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", style)
	_intro_root.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)

	var title := Label.new()
	title.text = Locale.t(mission.title_key)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	layout.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)
	var heading := Label.new()
	heading.text = Locale.t(&"campaign.mission.briefing_title")
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_theme_font_size_override("font_size", 15)
	heading.add_theme_color_override("font_color", Color(0.80, 0.90, 0.82))
	content.add_child(heading)
	var intro := Label.new()
	intro.text = Locale.t(mission.intro_key)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_font_size_override("font_size", 14)
	intro.add_theme_color_override("font_color", MUTED_COLOR)
	content.add_child(intro)
	content.add_child(_intro_list(
		&"campaign.mission.objectives_title",
		mission.objectives,
		&"text_key"
	))
	content.add_child(_intro_list(
		&"campaign.mission.defeat_title",
		mission.defeat,
		&"text_key"
	))

	var buttons := HFlowContainer.new()
	buttons.alignment = FlowContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("h_separation", 10)
	buttons.add_theme_constant_override("v_separation", 8)
	layout.add_child(buttons)
	var cancel := Button.new()
	cancel.text = Locale.t(&"campaign.mission.cancel")
	cancel.custom_minimum_size = Vector2(160, 44)
	cancel.add_theme_font_size_override("font_size", 15)
	cancel.pressed.connect(_close_intro)
	buttons.add_child(cancel)
	var start := Button.new()
	start.text = Locale.t(&"campaign.mission.start")
	start.custom_minimum_size = Vector2(200, 44)
	start.add_theme_font_size_override("font_size", 15)
	start.pressed.connect(_start_mission.bind(mission))
	buttons.add_child(start)


func _intro_list(title_key: StringName, entries: Array, text_field: StringName) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	var title := Label.new()
	title.text = Locale.t(title_key)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	box.add_child(title)
	for entry: Dictionary in entries:
		var line := Label.new()
		line.text = "· %s" % Locale.t(entry.get(text_field, &""))
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_size_override("font_size", 13)
		line.add_theme_color_override("font_color", MUTED_COLOR)
		box.add_child(line)
	return box


func _start_mission(mission: CampaignMissionDef) -> void:
	CampaignLauncher.offer(mission.id)
	get_tree().change_scene_to_file(CAMPAIGN_MISSION_SCENE)


func _close_intro() -> void:
	if _intro_root != null and is_instance_valid(_intro_root):
		_intro_root.queue_free()
	_intro_root = null


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func button_for(mission_id: StringName) -> Button:
	return _mission_buttons.get(mission_id, null)


func mission_ids() -> Array:
	return _mission_order.duplicate()


func intro_visible() -> bool:
	return _intro_root != null and is_instance_valid(_intro_root)
