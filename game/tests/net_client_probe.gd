extends SceneTree

## Sonda de cliente para la prueba ENet real. Se conecta al anfitrión local,
## confirma la sala, espera el arranque y avanza hasta el mismo tick que la
## sonda de anfitrión para comparar el hash.

const PORT: int = 27991
const TARGET_TICK: int = 160


func _initialize() -> void:
	_run()


func _run() -> void:
	var session := NetworkSession.new()
	session.name = "NetworkSession"
	root.add_child(session)
	await process_frame
	session.session_failed.connect(func(message: String) -> void: print("SESION: %s" % message))
	session.match_started.connect(func() -> void: print("MATCH INICIADO jugador=%d" % session.local_player_id))
	if not session.join("127.0.0.1", PORT, &"romanos"):
		print("FALLO cliente: %s" % session.last_error)
		quit(1)
		return
	var deadline := Time.get_ticks_msec() + 60000
	var ready_sent := false
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if not ready_sent and session.local_player_id != 0 and not session.started:
			ready_sent = true
			session.set_ready(true)
		if session.started and session.network_match.state.tick >= TARGET_TICK:
			break
	if not session.started:
		print("FALLO cliente: la partida no arranco (%s) id=%d" % [session.last_error, session.local_player_id])
		quit(1)
		return
	var state := session.network_match.state
	print("CLIENTE tick=%d hash=%d jugador=%d desyncs=%d" % [state.tick, state.compute_hash(), session.local_player_id, session.network_match.desync_ticks.size()])
	session.link.close()
	quit(0)
