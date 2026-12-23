extends SceneTree

## Cliente de la prueba de reconexión: juega hasta el tick 40, se desconecta,
## vuelve con el mismo token y debe reconstruir el estado por repetición hasta
## el mismo hash, para luego terminar junto al anfitrión en el tick 120.

const PORT: int = 27992
const TOKEN: String = "reconexion-de-prueba"
const DROP_TICK: int = 40
const TARGET_TICK: int = 120


func _initialize() -> void:
	_run()


func _run() -> void:
	var first := await _play_until(DROP_TICK)
	if first == null:
		quit(1)
		return
	print("FASE: desconexión en el tick %d" % first.network_match.state.tick)
	# La vuelta se prepara con el mismo camino que usa la interfaz: los datos de
	# destino y el token salen de la sesión caída.
	if not MatchReconnect.can_reconnect(first):
		print("FALLO cliente: la sesión caída no se puede reconectar")
		quit(1)
		return
	var target := MatchReconnect.target(first)
	var session := MatchReconnect.prepare(first)
	if session == null:
		print("FALLO cliente: no se pudo preparar la sesión nueva")
		quit(1)
		return
	first.link.close()
	first.queue_free()
	await create_timer(1.0).timeout
	root.add_child(session)
	await process_frame
	session.session_failed.connect(func(message: String) -> void: print("SESION: %s" % message))
	if not session.join(String(target[&"address"]), int(target[&"port"]), target[&"civ"] as StringName):
		print("FALLO cliente: %s" % session.last_error)
		quit(1)
		return
	print("FASE: reconexión con el token %s" % String(target[&"token"]))
	var deadline := Time.get_ticks_msec() + 90000
	var last_tick := -1
	var last_change := Time.get_ticks_msec()
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if session.started:
			var now_tick := session.network_match.state.tick
			if now_tick != last_tick:
				last_tick = now_tick
				last_change = Time.get_ticks_msec()
			elif Time.get_ticks_msec() - last_change > 8000:
				print("FALLO cliente: bloqueado en el tick %d (resync=%s, objetivo=%d)" % [now_tick, str(session._resyncing), session._resync_target])
				quit(1)
				return
		if session.started and session.network_match.state.tick >= TARGET_TICK:
			break
	if not session.started:
		print("FALLO cliente: no se reconecto (%s)" % session.last_error)
		quit(1)
		return
	var state := session.network_match.state
	print("CLIENTE tick=%d hash=%d jugador=%d resync_hash=%d desyncs=%d" % [
		state.tick, state.compute_hash(), session.local_player_id,
		session._last_resync_hash, session.network_match.desync_ticks.size(),
	])
	session.link.close()
	quit(0)


func _play_until(target: int) -> NetworkSession:
	var session := NetworkSession.new()
	session.name = "NetworkSession"
	root.add_child(session)
	await process_frame
	session.reconnect_token = TOKEN
	if not session.join("127.0.0.1", PORT, &"romanos"):
		print("FALLO cliente inicial: %s" % session.last_error)
		return null
	var ready_sent := false
	var deadline := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if not ready_sent and session.local_player_id != 0 and not session.started:
			ready_sent = true
			session.set_ready(true)
		if session.started and session.network_match.state.tick >= target:
			return session
	return null
