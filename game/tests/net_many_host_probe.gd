extends SceneTree

## Sonda de anfitrión para la prueba de ocho jugadores. Abre una sala para ocho,
## espera a que estén todos, arranca la partida y avanza hasta el tick pedido.
## Imprime el hash determinista para compararlo con los siete clientes.

var target_tick: int = 160
var max_players: int = 8


func _initialize() -> void:
	_run()


func _run() -> void:
	target_tick = _env_int("CRONOS_TARGET_TICK", 160)
	max_players = clampi(_env_int("CRONOS_PLAYERS", 8), 2, 8)
	var port := int(OS.get_environment("CRONOS_PORT"))
	if port <= 0:
		port = 27993
	var session := NetworkSession.new()
	session.name = "NetworkSession"
	root.add_child(session)
	await process_frame
	session.auto_start = false
	if not session.host(port, "", &"egipcios", max_players):
		print("FALLO anfitrion: %s" % session.last_error)
		quit(1)
		return
	var deadline := Time.get_ticks_msec() + 120000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if not session.started and session.lobby != null and session.lobby.player_ids().size() == max_players:
			session.start_match()
		if session.started and session.network_match.state.tick >= target_tick:
			break
	if not session.started:
		print("FALLO anfitrion: la partida no arranco con %d jugadores" % max_players)
		quit(1)
		return
	var state := session.network_match.state
	print("PARTIDA tick=%d hash=%d jugadores=%d desyncs=%d" % [state.tick, state.compute_hash(), state.players.size(), session.network_match.desync_ticks.size()])
	session.link.close()
	quit(0)


func _env_int(name: String, fallback: int) -> int:
	## Los valores se pueden ajustar desde el guion de pruebas sin editar la
	## sonda: sirve para medir con dos, cuatro u ocho jugadores.
	var text := OS.get_environment(name)
	if text.is_empty():
		return fallback
	return int(text)
