extends SceneTree

## Relay de CRONOS sin interfaz. Abre una o varias salas, reenvía el tráfico
## entre jugadores y anfitrión y aplica un límite de ancho de banda por jugador.
## Uso:
##
##   godot --headless --path game --script res://scripts/main/relay_server.gd -- \
##     --port 27016 --rooms 2 --bandwidth 65536
##
## El anfitrión se registra con `res://scripts/tools/relay_register.gd` y los
## jugadores se conectan a la dirección del relay y al puerto de la sala.

var engine: RelayEngine = null
var _last_stats_ms: int = 0
var _info_every_ms: int = 30000


func _initialize() -> void:
	var port := 27016
	var rooms := 1
	var max_peers := RelayCore.MAX_PEERS
	var bandwidth := RelayCore.DEFAULT_BANDWIDTH
	var arguments := OS.get_cmdline_user_args()
	var index := 0
	while index < arguments.size():
		var argument := arguments[index]
		index += 1
		match argument:
			"--help", "-h":
				print(_usage())
				quit(0)
				return
			"--version":
				print("CRONOS relay %s" % String(ProjectSettings.get_setting("application/config/version", "0.0.0")))
				quit(0)
				return
			"--port", "--rooms", "--max-peers", "--bandwidth":
				if index >= arguments.size() or not arguments[index].is_valid_int():
					printerr("Falta un número después de %s" % argument)
					quit(1)
					return
				var value := int(arguments[index])
				index += 1
				match argument:
					"--port":
						port = value
					"--rooms":
						rooms = value
					"--max-peers":
						max_peers = value
					"--bandwidth":
						bandwidth = value
			_:
				printerr("Opción desconocida: %s" % argument)
				printerr("Usa --help para ver las opciones.")
				quit(1)
				return
	if port < 1 or port + rooms - 1 > 65535 or rooms < 1:
		printerr("El rango de puertos no es válido")
		quit(1)
		return
	engine = RelayEngine.new()
	var started := engine.start(port, rooms, max_peers, bandwidth)
	if not bool(started[&"ok"]):
		printerr("No se pudo arrancar el relay: %s" % String(started[&"error"]))
		quit(1)
		return
	print("CRONOS relay en marcha")
	var codes: PackedStringArray = started[&"codes"]
	var ports: PackedInt32Array = started[&"ports"]
	for room_index in range(codes.size()):
		print("  sala %s en UDP %d (máximo %d jugadores)" % [codes[room_index], ports[room_index], max_peers])
	print("Ancho de banda por jugador: %d bytes/s" % RelayCore.clamp_bandwidth(bandwidth))
	print("Registra al anfitrión con --codigo y --puerto-anfitrion; cierra con Ctrl+C.")
	_last_stats_ms = Time.get_ticks_msec()


func _process(_delta: float) -> bool:
	if engine == null:
		return true
	engine.poll(Time.get_ticks_msec())
	var now := Time.get_ticks_msec()
	if now - _last_stats_ms >= _info_every_ms:
		_last_stats_ms = now
		print("Relay: %d paquetes reenviados, %d descartados, %d sesiones" % [
			int(engine.stats[&"packets_forwarded"]),
			int(engine.stats[&"packets_dropped"]),
			int(engine.stats[&"sessions"]),
		])
	return false


func _finalize() -> void:
	if engine != null:
		engine.stop()


func _usage() -> String:
	return """CRONOS — relay UDP

Uso:
  cronos_relay [--port 27016] [--rooms 1] [--max-peers 8] [--bandwidth 65536]

Opciones:
  --port N        Primer puerto UDP de escucha (cada sala usa uno consecutivo).
  --rooms N       Cantidad de salas simultáneas (1-8).
  --max-peers N   Jugadores por sala (2-8).
  --bandwidth N   Bytes por segundo y jugador (4096-1048576).
  --version       Muestra la versión y termina.
  --help          Muestra esta ayuda y termina.

El relay reenvía al puerto del anfitrión, así que este debe ser alcanzable desde
el relay. Para un anfitrión con NAT cerrado hace falta abrir el puerto o alojar
la partida en un servidor con dirección pública.
"""
