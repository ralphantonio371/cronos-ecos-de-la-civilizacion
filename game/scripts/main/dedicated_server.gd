extends SceneTree

## Servidor dedicado sin interfaz. Arranca una sala ENet y mantiene el bucle de
## simulación del anfitrión, que es también quien produce los lotes de la IA.
## Se lanza con:
##
##   godot --headless --path game --script res://scripts/main/dedicated_server.gd -- \
##     --port 27015 --max-players 8 --log-level info
##
## En un binario exportado el mismo script se usa como escena de arranque o se
## invoca con `--script`. No dibuja nada y no depende de una ventana.

var config: DedicatedServerConfig = null
var log: ServerLog = null
var session: NetworkSession = null


func _initialize() -> void:
	var parsed := DedicatedServerConfig.parse(OS.get_cmdline_user_args())
	config = parsed[&"config"] as DedicatedServerConfig
	var errors: PackedStringArray = parsed[&"errors"]
	if config.show_version:
		print("CRONOS servidor %s" % String(ProjectSettings.get_setting("application/config/version", "0.0.0")))
		quit(0)
		return
	if config.show_help:
		print(DedicatedServerConfig.usage())
		quit(0)
		return
	if not errors.is_empty():
		for message: String in errors:
			printerr("Error de configuración: %s" % message)
		printerr("Usa --help para ver las opciones.")
		quit(1)
		return
	var validation := config.validate()
	if not validation.is_empty():
		for message: String in validation:
			printerr("Error de configuración: %s" % message)
		quit(1)
		return
	log = ServerLog.new()
	log.setup(ProjectSettings.globalize_path("user://logs"), "server.log", config.log_level)
	log.info("Iniciando CRONOS servidor dedicado %s" % String(ProjectSettings.get_setting("application/config/version", "0.0.0")))
	log.info("Configuración: %s" % JSON.stringify(config.to_dictionary()))
	session = NetworkSession.new()
	session.name = "NetworkSession"
	root.add_child(session)
	session.player_joined.connect(_on_player_joined)
	session.player_left.connect(_on_player_left)
	session.session_failed.connect(_on_session_failed)
	if not session.host(
		config.port,
		"Servidor CRONOS",
		&"egipcios",
		config.max_players,
		config.password,
		false
	):
		log.error("No se pudo abrir el puerto %d: %s" % [config.port, session.last_error])
		quit(1)
		return
	log.info("Sala abierta en UDP %d, máximo %d jugadores, contraseña: %s" % [
		config.port, config.max_players, "sí" if not config.password.is_empty() else "no",
	])
	if not config.map_id.is_empty():
		log.info("Mapa solicitado: %s (la generación sigue siendo determinista por semilla)" % config.map_id)
	log.info("Esperando clientes. Cierra el proceso para detener el servidor.")


func _on_player_joined(player_id: int) -> void:
	if log != null:
		log.info("Jugador %d conectado" % player_id)


func _on_player_left(player_id: int) -> void:
	if log != null:
		log.warn("Jugador %d desconectado" % player_id)


func _on_session_failed(message: String) -> void:
	if log != null:
		log.error("Fallo de sesión: %s" % message)


func _finalize() -> void:
	if log != null:
		log.info("Servidor detenido")
	if session != null and session.upnp_mapper != null:
		session.upnp_mapper.unmap()
