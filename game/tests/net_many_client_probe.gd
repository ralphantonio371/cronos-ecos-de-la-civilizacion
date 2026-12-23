extends SceneTree

## Sonda de cliente para la prueba de ocho jugadores. Se conecta a la sala del
## anfitrión, confirma que está listo y avanza hasta el mismo tick para comparar
## el hash. La civilización se elige por índice para no repetir siempre la misma.

var target_tick: int = 160
const CIVILIZATIONS: Array[StringName] = [
	&"romanos", &"griegos", &"persas", &"cartagineses", &"chinos", &"indios", &"mayas", &"aztecas"
]


func _initialize() -> void:
	_run()


func _run() -> void:
	var target_text := OS.get_environment("CRONOS_TARGET_TICK")
	target_tick = int(target_text) if not target_text.is_empty() else 160
	var port := int(OS.get_environment("CRONOS_PORT"))
	if port <= 0:
		port = 27993
	var index := clampi(int(OS.get_environment("CRONOS_CLIENT_INDEX")), 0, CIVILIZATIONS.size() - 1)
	var session := NetworkSession.new()
	session.name = "NetworkSession"
	root.add_child(session)
	await process_frame
	session.session_failed.connect(func(message: String) -> void: print("SESION: %s" % message))
	if not session.join("127.0.0.1", port, CIVILIZATIONS[index]):
		print("FALLO cliente %d: %s" % [index, session.last_error])
		quit(1)
		return
	var deadline := Time.get_ticks_msec() + 120000
	var ready_sent := false
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if not ready_sent and session.local_player_id != 0 and not session.started:
			ready_sent = true
			session.set_ready(true)
		if session.started and session.network_match.state.tick >= target_tick:
			break
	if not session.started:
		print("FALLO cliente %d: la partida no arranco (%s)" % [index, session.last_error])
		quit(1)
		return
	var state := session.network_match.state
	print("PARTIDA tick=%d hash=%d jugadores=%d desyncs=%d" % [state.tick, state.compute_hash(), state.players.size(), session.network_match.desync_ticks.size()])
	session.link.close()
	quit(0)
