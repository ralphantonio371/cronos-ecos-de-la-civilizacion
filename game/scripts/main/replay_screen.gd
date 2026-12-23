class_name ReplayScreen
extends MainScreen

## Reproducción de una repetición local sobre la presentación existente. No
## crea un bucle de simulación propio de la escena: `ReplayPlayer` reconstruye y
## avanza el estado, y aquí solo se muestran el mundo, el HUD y los controles.
## Ninguna orden de la interfaz puede modificar la partida reproducida.

const REPLAY_BROWSER_SCENE: String = "res://scenes/replay/replay_browser.tscn"
const SPEEDS: Array[int] = [1, 2, 4, 8]
const PANEL_COLOR := Color(0.05, 0.08, 0.11, 0.96)
const TITLE_COLOR := Color(0.96, 0.92, 0.76)
const MUTED_COLOR := Color(0.70, 0.78, 0.76)
const WARNING_COLOR := Color(0.95, 0.72, 0.45)
const OK_COLOR := Color(0.62, 0.88, 0.66)

var replay: ReplayPlayer
var final_tick: int = 0

var _playing: bool = false
var _speed: int = 1
var _accumulator: float = 0.0
var _play_button: Button
var _tick_label: Label
var _speed_select: OptionButton
var _jump_spin: SpinBox
var _perspective_button: Button
var _status_label: Label


func _ready() -> void:
	var file_path := ReplayLauncher.take()
	if file_path.is_empty():
		_show_load_error(&"replay.error.missing")
		return
	var document := ReplayDocument.load_from(file_path)
	if document.last_error != &"":
		_show_load_error(document.last_error)
		return
	replay = ReplayPlayer.new()
	if not replay.setup(document):
		_show_load_error(replay.last_error)
		return
	final_tick = document.final_tick
	human_player = int(replay.local_config.get(&"human_player", 1))
	super._ready()
	hud.set_replay_mode(true)
	if era_panel != null:
		era_panel.visible = false
		era_panel.queue_free()
		era_panel = null
	if pause_menu != null:
		pause_menu.set_replay_available(false)
	_build_controls()
	_update_controls()


func _build_world() -> void:
	map = replay.map


func _build_simulation() -> void:
	## La reproducción no crea un `GameLoop` en el árbol ni conecta entrada de
	## juego: `ReplayPlayer` es el único que avanza el estado.
	state = replay.state


func _setup_civilization() -> void:
	_civ_chosen = true
	var player := state.get_player(human_player)
	if player != null and era_panel != null:
		era_panel.set_civilization(player.civilization)


func _process(delta: float) -> void:
	if replay != null and _playing:
		_accumulator += delta * float(_speed) * float(GameLoop.TICK_RATE)
		var ticks := int(_accumulator)
		if ticks > 0:
			_accumulator -= float(ticks)
			_advance_ticks(ticks)
	super._process(delta)
	_update_controls()


func _dispatch(_command: GameCommand) -> void:
	## Una repetición es de solo lectura: la entrada de la presentación nunca
	## puede añadir órdenes al estado reproducido.
	pass


func _advance_ticks(count: int) -> void:
	if replay == null or replay.state == null:
		return
	var target := mini(replay.state.tick + count, final_tick)
	var ok := replay.advance_to(target)
	_sync_state_refs()
	if not ok:
		_playing = false
		_show_status(Locale.t(replay.last_error), true)
		return
	if replay.at_end():
		_playing = false
		if replay.hash_verified:
			_show_status(Locale.t(&"replay.playback.verified"), false)


func _seek_to(tick: int) -> void:
	_playing = false
	_accumulator = 0.0
	var ok := replay.seek_to(tick)
	_sync_state_refs(true)
	if not ok:
		_show_status(Locale.t(replay.last_error), true)
	elif replay.at_end() and replay.hash_verified:
		_show_status(Locale.t(&"replay.playback.verified"), false)
	else:
		_show_status("", false)


func _sync_state_refs(force_redraw: bool = false) -> void:
	if replay == null:
		return
	var replaced := state != replay.state
	state = replay.state
	if replaced:
		if hud != null and hud.minimap != null:
			hud.minimap.state = state
		if hud != null:
			hud.command_card.setup(state, human_player)
			hud.build_menu.setup(state, human_player)
		var player := state.get_player(human_player)
		if player != null:
			_last_era = player.era
	if (replaced or force_redraw) and fog_view != null:
		fog_view.set_human_player(human_player)


func _build_controls() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	# Ocupa el ancho central y deja libre la barra de recursos de arriba y el
	# minimapa de abajo; si la escala reduce el alto, el contenido se desplaza.
	panel.offset_left = -430
	panel.offset_right = 430
	panel.offset_top = 56
	panel.offset_bottom = 256
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = Color(0.32, 0.52, 0.48, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var layout := VBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 6)
	scroll.add_child(layout)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	layout.add_child(header)
	_tick_label = Label.new()
	_tick_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tick_label.add_theme_font_size_override("font_size", 15)
	_tick_label.add_theme_color_override("font_color", TITLE_COLOR)
	header.add_child(_tick_label)
	var back := Button.new()
	back.text = Locale.t(&"replay.back")
	back.custom_minimum_size = Vector2(150, 32)
	back.add_theme_font_size_override("font_size", 12)
	back.pressed.connect(_on_back_pressed)
	header.add_child(back)

	var controls := HFlowContainer.new()
	controls.add_theme_constant_override("h_separation", 8)
	controls.add_theme_constant_override("v_separation", 6)
	layout.add_child(controls)
	_play_button = Button.new()
	_play_button.custom_minimum_size = Vector2(110, 34)
	_play_button.add_theme_font_size_override("font_size", 13)
	_play_button.pressed.connect(_on_play_pressed)
	controls.add_child(_play_button)

	var speed_label := Label.new()
	speed_label.text = Locale.t(&"replay.playback.speed")
	speed_label.add_theme_font_size_override("font_size", 12)
	speed_label.add_theme_color_override("font_color", MUTED_COLOR)
	controls.add_child(speed_label)
	_speed_select = OptionButton.new()
	_speed_select.custom_minimum_size = Vector2(82, 34)
	_speed_select.add_theme_font_size_override("font_size", 12)
	for speed: int in SPEEDS:
		_speed_select.add_item("%d×" % speed)
	_speed_select.select(0)
	_speed_select.item_selected.connect(_on_speed_selected)
	controls.add_child(_speed_select)

	var jump_label := Label.new()
	jump_label.text = Locale.t(&"replay.playback.jump")
	jump_label.add_theme_font_size_override("font_size", 12)
	jump_label.add_theme_color_override("font_color", MUTED_COLOR)
	controls.add_child(jump_label)
	_jump_spin = SpinBox.new()
	_jump_spin.custom_minimum_size = Vector2(110, 34)
	_jump_spin.min_value = 0
	_jump_spin.max_value = float(final_tick)
	_jump_spin.step = 1
	_jump_spin.rounded = true
	_jump_spin.value = 0
	_jump_spin.add_theme_font_size_override("font_size", 12)
	controls.add_child(_jump_spin)
	var jump_button := Button.new()
	jump_button.text = Locale.t(&"replay.playback.go")
	jump_button.custom_minimum_size = Vector2(54, 34)
	jump_button.add_theme_font_size_override("font_size", 12)
	jump_button.pressed.connect(_on_jump_pressed)
	controls.add_child(jump_button)

	_perspective_button = Button.new()
	_perspective_button.custom_minimum_size = Vector2(210, 34)
	_perspective_button.add_theme_font_size_override("font_size", 12)
	_perspective_button.pressed.connect(_cycle_perspective)
	controls.add_child(_perspective_button)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", MUTED_COLOR)
	_status_label.visible = false
	layout.add_child(_status_label)


func _update_controls() -> void:
	if _tick_label == null or replay == null or state == null:
		return
	_tick_label.text = Locale.t(&"replay.playback.tick", [state.tick, final_tick])
	if _play_button != null:
		_play_button.text = Locale.t(
			&"replay.playback.pause" if _playing else &"replay.playback.play"
		)
	if _jump_spin != null:
		_jump_spin.max_value = float(final_tick)
		if not _jump_spin.has_focus():
			_jump_spin.value = float(state.tick)
	if _perspective_button != null:
		_perspective_button.text = Locale.t(&"replay.playback.perspective", [human_player])


func _on_play_pressed() -> void:
	if replay == null:
		return
	if replay.at_end():
		_seek_to(0)
	if _playing:
		_playing = false
	else:
		_playing = true
		_accumulator = 0.0
		_show_status("", false)
	_update_controls()


func _on_speed_selected(index: int) -> void:
	if index < 0 or index >= SPEEDS.size():
		return
	_speed = SPEEDS[index]
	_accumulator = 0.0


func _on_jump_pressed() -> void:
	if _jump_spin == null:
		return
	_seek_to(int(_jump_spin.value))
	_update_controls()


func _cycle_perspective() -> void:
	if state == null:
		return
	var ids := state.sorted_player_ids()
	if ids.is_empty():
		return
	var index := ids.find(human_player)
	var next_index := (index + 1) % ids.size() if index >= 0 else 0
	human_player = int(ids[next_index])
	_selected.clear()
	if units_view != null:
		units_view.human_player = human_player
		units_view.set_selection(_selected)
	if fog_view != null:
		fog_view.set_human_player(human_player)
	if hud != null and hud.minimap != null:
		hud.minimap.human_player = human_player
	if hud != null:
		hud.update_resources(state.get_player(human_player))
	_update_controls()


func _show_status(text: String, warning: bool) -> void:
	if _status_label == null:
		return
	_status_label.text = text
	_status_label.visible = not text.is_empty()
	_status_label.add_theme_color_override("font_color", WARNING_COLOR if warning else OK_COLOR)


func _unhandled_input(event: InputEvent) -> void:
	if replay == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if InputMap.has_action(&"pause_menu") and event.is_action_pressed(&"pause_menu"):
			_on_play_pressed()
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(REPLAY_BROWSER_SCENE)


func _on_menu_requested() -> void:
	get_tree().change_scene_to_file(REPLAY_BROWSER_SCENE)


func _show_load_error(error: StringName) -> void:
	GameSettings.apply_saved()
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(root)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.03, 0.05, 0.92)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 260)
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = Color(0.32, 0.52, 0.48, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)
	var title := Label.new()
	title.text = Locale.t(&"replay.title")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	layout.add_child(title)
	var message := Label.new()
	message.text = Locale.t(error if error != &"" else &"replay.error.load")
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_font_size_override("font_size", 14)
	message.add_theme_color_override("font_color", WARNING_COLOR)
	layout.add_child(message)
	var back := Button.new()
	back.text = Locale.t(&"replay.back")
	back.custom_minimum_size = Vector2(0, 40)
	back.add_theme_font_size_override("font_size", 14)
	back.pressed.connect(_on_back_pressed)
	layout.add_child(back)
