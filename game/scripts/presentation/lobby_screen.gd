class_name LobbyScreen
extends CanvasLayer

## Sala de espera multijugador. Cubre el flujo completo de la Fase 7: crear una
## sala, descubrir salas en la red local, unirse por IP, elegir civilización,
## marcar listo y arrancar. La interfaz no simula nada: delega en NetworkSession
## y solo muestra su estado, igual que el resto de pantallas.

signal closed

const TITLE_COLOR := Color(0.94, 0.94, 0.88)
const MUTED_COLOR := Color(0.70, 0.78, 0.76)
const OK_COLOR := Color(0.62, 0.88, 0.66)
const WARN_COLOR := Color(0.96, 0.78, 0.48)
const PANEL_COLOR := Color(0.05, 0.08, 0.11, 0.96)

var session: NetworkSession
var discovery: LanDiscovery

var _name_edit: LineEdit
var _civ_option: OptionButton
var _civ_ids: Array = []
var _port_spin: SpinBox
var _ip_edit: LineEdit
var _room_name_edit: LineEdit
var _room_list: ItemList
var _rooms: Array = []
var _player_list: VBoxContainer
var _status: Label
var _ready_check: CheckBox
var _start_button: Button
var _create_button: Button
var _join_button: Button
var _leave_button: Button
var _tick_label: Label
var _capture_path: String = ""
var _elapsed: float = 0.0


func _ready() -> void:
	layer = 40
	for argument: String in OS.get_cmdline_args():
		if argument.begins_with("--captura="):
			_capture_path = argument.trim_prefix("--captura=")
	_build_ui()
	discovery = LanDiscovery.new()
	if not discovery.listen():
		_set_status("No se pudo escuchar la red local; usa la IP del anfitrión.", WARN_COLOR)
	if "--sala-demo" in OS.get_cmdline_args():
		_name_edit.text = "Anfitrión"
		call_deferred("_on_create_pressed")


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.03, 0.05, 0.88)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -600
	panel.offset_right = 600
	panel.offset_top = -380
	panel.offset_bottom = 380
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

	var title := Label.new()
	title.text = "Sala multijugador"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = (
		"Crea una sala en tu red, únete por IP o elige una sala descubierta. "
		+ "La partida usa bloqueo determinista: todos avanzan con los mismos comandos."
	)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", MUTED_COLOR)
	layout.add_child(subtitle)

	var config_row := HBoxContainer.new()
	config_row.add_theme_constant_override("separation", 8)
	layout.add_child(config_row)
	config_row.add_child(_label("Nombre"))
	_name_edit = LineEdit.new()
	_name_edit.text = "Jugador"
	_name_edit.custom_minimum_size = Vector2(150, 0)
	config_row.add_child(_name_edit)
	config_row.add_child(_label("Civilización"))
	_civ_option = OptionButton.new()
	_civ_option.custom_minimum_size = Vector2(220, 0)
	config_row.add_child(_civ_option)
	_fill_civilizations()
	config_row.add_child(_label("Puerto"))
	_port_spin = SpinBox.new()
	_port_spin.min_value = 1024
	_port_spin.max_value = 65535
	_port_spin.value = NetworkSession.DEFAULT_PORT
	_port_spin.custom_minimum_size = Vector2(120, 0)
	config_row.add_child(_port_spin)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 12)
	layout.add_child(action_row)
	_create_button = Button.new()
	_create_button.text = "Crear sala"
	_create_button.pressed.connect(_on_create_pressed)
	action_row.add_child(_create_button)
	action_row.add_child(_label("Sala"))
	_room_name_edit = LineEdit.new()
	_room_name_edit.text = "Sala CRONOS"
	_room_name_edit.custom_minimum_size = Vector2(180, 0)
	action_row.add_child(_room_name_edit)
	action_row.add_child(_label("IP"))
	_ip_edit = LineEdit.new()
	_ip_edit.text = "127.0.0.1"
	_ip_edit.custom_minimum_size = Vector2(150, 0)
	action_row.add_child(_ip_edit)
	_join_button = Button.new()
	_join_button.text = "Unirse"
	_join_button.pressed.connect(_on_join_pressed)
	action_row.add_child(_join_button)
	var back := Button.new()
	back.text = "Volver"
	back.pressed.connect(_on_back_pressed)
	action_row.add_child(back)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	layout.add_child(body)

	var rooms_box := VBoxContainer.new()
	rooms_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(rooms_box)
	rooms_box.add_child(_label("Salas en la red local"))
	_room_list = ItemList.new()
	_room_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_room_list.custom_minimum_size = Vector2(420, 260)
	_room_list.item_activated.connect(_on_room_activated)
	rooms_box.add_child(_room_list)
	var hint := Label.new()
	hint.text = "Doble clic para unirte. Si no aparece, escribe la IP del anfitrión."
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", MUTED_COLOR)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rooms_box.add_child(hint)

	var players_box := VBoxContainer.new()
	players_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	players_box.add_theme_constant_override("separation", 8)
	body.add_child(players_box)
	players_box.add_child(_label("Jugadores"))
	_player_list = VBoxContainer.new()
	_player_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_player_list.add_theme_constant_override("separation", 6)
	players_box.add_child(_player_list)
	_tick_label = Label.new()
	_tick_label.add_theme_font_size_override("font_size", 13)
	_tick_label.add_theme_color_override("font_color", MUTED_COLOR)
	players_box.add_child(_tick_label)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	layout.add_child(footer)
	_ready_check = CheckBox.new()
	_ready_check.text = "Listo"
	_ready_check.toggled.connect(_on_ready_toggled)
	footer.add_child(_ready_check)
	_start_button = Button.new()
	_start_button.text = "Iniciar partida"
	_start_button.pressed.connect(_on_start_pressed)
	footer.add_child(_start_button)
	_leave_button = Button.new()
	_leave_button.text = "Salir de la sala"
	_leave_button.pressed.connect(_on_leave_pressed)
	footer.add_child(_leave_button)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 14)
	_status.add_theme_color_override("font_color", MUTED_COLOR)
	layout.add_child(_status)

	_set_session_controls(false)


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", MUTED_COLOR)
	return label


func _fill_civilizations() -> void:
	var civs: Array = GameData.civilizations().values()
	civs.sort_custom(func(a: CivilizationDef, b: CivilizationDef) -> bool:
		return a.display_name < b.display_name
	)
	for civ: CivilizationDef in civs:
		_civ_ids.append(civ.id)
		_civ_option.add_item(civ.display_name)
	if _civ_option.item_count > 0:
		_civ_option.select(0)


func _selected_civ() -> StringName:
	var index := _civ_option.selected
	if index < 0 or index >= _civ_ids.size():
		return &"egipcios"
	return _civ_ids[index] as StringName


func _process(delta: float) -> void:
	_elapsed += delta
	if _capture_path != "" and _elapsed >= 2.5:
		var image := get_viewport().get_texture().get_image()
		image.save_png(_capture_path)
		_capture_path = ""
		get_tree().quit()
	if session == null and discovery != null:
		_rooms = discovery.poll(int(delta * 1000.0))
		_refresh_rooms()
	if session != null and session.started and session.network_match != null:
		var state := session.network_match.state
		_tick_label.text = "Partida en curso — tick %d, era máxima alcanzada %d" % [state.tick, _max_era(state)]


func _max_era(state: GameState) -> int:
	var best := 0
	for player_id: int in state.players.keys():
		var player: PlayerState = state.players[player_id]
		best = maxi(best, player.era)
	return best


func _refresh_rooms() -> void:
	_room_list.clear()
	for room: Dictionary in _rooms:
		var index := _room_list.add_item("%s — %s:%d (%d/%d)" % [
			String(room[&"name"]), String(room[&"ip"]), int(room[&"port"]),
			int(room[&"players"]), int(room[&"max_players"]),
		])
		_room_list.set_item_metadata(index, room)


func _on_room_activated(index: int) -> void:
	var room: Dictionary = _room_list.get_item_metadata(index)
	if room.is_empty():
		return
	_ip_edit.text = String(room[&"ip"])
	_port_spin.value = int(room[&"port"])
	_on_join_pressed()


func _new_session() -> NetworkSession:
	var created := NetworkSession.new()
	created.name = "NetworkSession"
	add_child(created)
	created.lobby_changed.connect(_refresh_players)
	created.match_started.connect(_on_match_started)
	created.session_failed.connect(_on_session_failed)
	created.player_joined.connect(func(_id: int) -> void: _refresh_players())
	created.player_left.connect(func(_id: int) -> void: _refresh_players())
	return created


func _on_create_pressed() -> void:
	if session != null:
		return
	session = _new_session()
	session.auto_start = false
	var room_name := _room_name_edit.text.strip_edges()
	if room_name.is_empty():
		room_name = "Sala CRONOS"
	if not session.host(int(_port_spin.value), room_name, _selected_civ()):
		_set_status(session.last_error, WARN_COLOR)
		session.queue_free()
		session = null
		return
	_set_session_controls(true)
	_refresh_players()
	_set_status("Sala creada en el puerto %d. Esperando jugadores." % int(_port_spin.value), OK_COLOR)


func _on_join_pressed() -> void:
	if session != null:
		return
	var address := _ip_edit.text.strip_edges()
	if address.is_empty():
		address = "127.0.0.1"
	session = _new_session()
	session.auto_start = false
	if not session.join(address, int(_port_spin.value), _selected_civ()):
		_set_status(session.last_error, WARN_COLOR)
		session.queue_free()
		session = null
		return
	_set_session_controls(true)
	_set_status("Conectando con %s:%d..." % [address, int(_port_spin.value)], MUTED_COLOR)


func _refresh_players() -> void:
	for child: Node in _player_list.get_children():
		child.queue_free()
	if session == null or session.lobby == null:
		return
	for player_id: int in session.lobby.player_ids():
		var civ_id := session.lobby.civilization_of(player_id)
		var civ := GameData.civilization(civ_id)
		var civ_name := civ.display_name if civ != null else String(civ_id)
		var ready := session.lobby.is_ready(player_id)
		var you := " (tú)" if player_id == session.local_player_id else ""
		var row := Label.new()
		row.text = "Jugador %d%s — %s — %s" % [
			player_id, you, civ_name, "Listo" if ready else "Esperando",
		]
		row.add_theme_font_size_override("font_size", 15)
		row.add_theme_color_override("font_color", OK_COLOR if ready else TITLE_COLOR)
		_player_list.add_child(row)
	_start_button.disabled = not session.is_host


func _on_ready_toggled(pressed: bool) -> void:
	if session == null:
		return
	session.set_ready(pressed)
	_set_status("Listo. El anfitrión puede iniciar." if pressed else "Ya no estás listo.", MUTED_COLOR)


func _on_start_pressed() -> void:
	if session == null:
		return
	if not session.start_match():
		var reason := session.lobby.start_block_reason() if session.lobby != null else "Sala no disponible"
		_set_status("No se puede iniciar: %s" % reason, WARN_COLOR)


func _on_match_started() -> void:
	_ready_check.disabled = true
	_start_button.disabled = true
	_create_button.disabled = true
	_join_button.disabled = true
	_set_status("Partida iniciada. Todos los clientes comparten el mismo estado.", OK_COLOR)


func _on_session_failed(message: String) -> void:
	_set_status("Error de red: %s" % message, WARN_COLOR)


func _on_leave_pressed() -> void:
	if session == null:
		return
	if session.link != null:
		session.link.close()
	session.queue_free()
	session = null
	_set_session_controls(false)
	_ready_check.button_pressed = false
	_ready_check.disabled = false
	_create_button.disabled = false
	_join_button.disabled = false
	_tick_label.text = ""
	_refresh_players()
	_set_status("Has salido de la sala.", MUTED_COLOR)


func _set_session_controls(active: bool) -> void:
	_create_button.disabled = active
	_join_button.disabled = active
	_ready_check.disabled = not active
	_start_button.disabled = not active
	_leave_button.disabled = not active
	_name_edit.editable = not active
	_civ_option.disabled = active
	_port_spin.editable = not active


func _set_status(text: String, color: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)


func _on_back_pressed() -> void:
	closed.emit()
	if get_parent() == get_tree().root:
		get_tree().quit()
