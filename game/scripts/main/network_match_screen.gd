class_name NetworkMatchScreen
extends MainScreen

## Partida en red visible. Reutiliza la presentación de la partida local, pero el
## mundo y el estado vienen de `NetworkMatch`: aquí no se simula ni se lleva el
## reloj, porque de eso se encarga la sesión de bloqueo. Esta pantalla solo
## dibuja el estado, manda las órdenes del jugador por la sesión y muestra los
## avisos del equipo.

var session: NetworkSession
var network_match: NetworkMatch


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
	hud.update_info("Jugador %d: %s" % [player_id, text])


func _on_network_mark(player_id: int, cell_x: int, cell_y: int, mark_type: int) -> void:
	if hud == null or hud.minimap == null:
		return
	hud.minimap.add_ping(player_id, cell_x, cell_y, mark_type)


func _on_network_failed(message: String) -> void:
	## Si la conexión cae, la partida no puede seguir: se avisa y se vuelve a la
	## sala para poder reconectar.
	if hud != null:
		hud.update_info("Conexión perdida: %s" % message)
	get_tree().change_scene_to_file("res://scenes/multiplayer/lobby.tscn")
