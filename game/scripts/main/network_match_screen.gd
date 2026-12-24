class_name NetworkMatchScreen
extends MainScreen

## Partida en red visible. Reutiliza la presentación de la partida local, pero el
## mundo y el estado vienen de `NetworkMatch`: aquí no se simula ni se lleva el
## reloj, porque de eso se encarga la sesión de bloqueo. Esta pantalla solo
## dibuja el estado, manda las órdenes del jugador por la sesión y muestra los
## avisos del equipo.

const RECONNECT_TIMEOUT_MS: int = 30000

var session: NetworkSession
var network_match: NetworkMatch
var disconnect_panel: DisconnectPanel = null
var reconnecting_session: NetworkSession = null
var reconnect_in_progress: bool = false


func _ready() -> void:
	session = MatchHandoff.take()
	if session == null or not session.started or session.network_match == null:
		# Sin sesión válida no hay partida que mostrar: se vuelve a la sala en vez
		# de dejar una pantalla vacía.
		get_tree().change_scene_to_file("res://scenes/multiplayer/lobby.tscn")
		return
	network_match = session.network_match
	human_player = session.local_player_id
	add_child(session)
	session.chat_received.connect(_on_network_chat)
	session.mark_received.connect(_on_network_mark)
	session.session_failed.connect(_on_network_failed)
	super._ready()


func _build_world() -> void:
	map = network_match.state.map


func _build_simulation() -> void:
	## El estado ya existe y lo avanza la sesión; no se crea bucle local para no
	## ejecutar dos veces los mismos ticks.
	state = network_match.state
	game_loop = null


func _setup_civilization() -> void:
	## La civilización viene decidida desde la sala y forma parte del estado
	## compartido: no hay pantalla de elección en red.
	_civ_chosen = true
	var player := state.get_player(human_player)
	if player != null and era_panel != null:
		era_panel.set_civilization(player.civilization)


func _dispatch(command: GameCommand) -> void:
	command.player_id = human_player
	network_match.queue_command(command)


func _on_network_chat(player_id: int, text: String) -> void:
	## El chat de la partida se muestra en la línea de información, que es la que
	## el jugador ya mira para el estado.
	if hud == null:
		return
	hud.update_info(Locale.t(&"net.player_message", [player_id, text]))


func _on_network_mark(player_id: int, cell_x: int, cell_y: int, mark_type: int) -> void:
	if hud == null or hud.minimap == null:
		return
	hud.minimap.add_ping(player_id, cell_x, cell_y, mark_type)


func _on_network_failed(message: String) -> void:
	## Si la conexión cae, la partida local no puede seguir, pero el anfitrión la
	## mantiene en marcha: se ofrece volver a entrar con el mismo token antes que
	## abandonar la partida.
	if hud != null:
		hud.update_info(Locale.t(&"net.connection_lost", [message]))
	if disconnect_panel == null:
		disconnect_panel = DisconnectPanel.new()
		disconnect_panel.name = "DisconnectPanel"
		add_child(disconnect_panel)
		disconnect_panel.reconnect_requested.connect(_on_reconnect_requested)
		disconnect_panel.back_requested.connect(_on_back_to_lobby_requested)
	disconnect_panel.show_disconnect(message)


func _on_reconnect_requested() -> void:
	## Se prepara una sesión nueva con el token heredado y se repite la conexión.
	## Al arrancar, la sesión reconstruye el estado por repetición de historial y
	## la pantalla se recarga ya con la partida al día.
	if disconnect_panel == null or reconnect_in_progress:
		return
	var fresh := MatchReconnect.prepare(session)
	if fresh == null:
		disconnect_panel.show_status(Locale.t(&"net.reconnect.failed", [Locale.t(&"net.no_connection_data")]), true)
		return
	var target := MatchReconnect.target(session)
	reconnect_in_progress = true
	disconnect_panel.set_busy(true)
	disconnect_panel.show_status(Locale.t(&"net.reconnect.busy"))
	if not fresh.join(String(target[&"address"]), int(target[&"port"]), target[&"civ"] as StringName):
		reconnect_in_progress = false
		disconnect_panel.set_busy(false)
		disconnect_panel.show_status(Locale.t(&"net.reconnect.failed", [fresh.last_error]), true)
		fresh.queue_free()
		return
	reconnecting_session = fresh
	add_child(fresh)
	fresh.session_failed.connect(_on_reconnect_failed)
	var deadline := Time.get_ticks_msec() + RECONNECT_TIMEOUT_MS
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		if fresh.started:
			MatchHandoff.offer(fresh)
			get_tree().change_scene_to_file("res://scenes/multiplayer/network_match.tscn")
			return
	reconnect_in_progress = false
	if disconnect_panel != null:
		disconnect_panel.set_busy(false)
		disconnect_panel.show_status(Locale.t(&"net.reconnect.failed", [fresh.last_error]), true)
	fresh.queue_free()
	reconnecting_session = null


func _on_reconnect_failed(message: String) -> void:
	## Un fallo durante el intento no debe dejar el botón bloqueado para siempre.
	if not reconnect_in_progress:
		return
	reconnect_in_progress = false
	if disconnect_panel != null:
		disconnect_panel.set_busy(false)
		disconnect_panel.show_status(Locale.t(&"net.reconnect.failed", [message]), true)


func _on_back_to_lobby_requested() -> void:
	get_tree().change_scene_to_file("res://scenes/multiplayer/lobby.tscn")
