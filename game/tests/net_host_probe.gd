extends SceneTree

## Sonda de anfitrión para probar ENet de extremo a extremo con un proceso
## real. Abre una sala, espera al cliente, arranca la partida y avanza hasta
## el tick 160. Imprime el hash determinista para compararlo con el cliente.

const PORT: int = 27991
const TARGET_TICK: int = 160


func _initialize() -> void:
	_run()


func _run() -> void:
	var session := NetworkSession.new()
	session.name = "NetworkSession"
	root.add_child(session)
	await process_frame
	if not session.host(PORT, "", &"egipcios", 2):
		print("FALLO anfitrion: %s" % session.last_error)
		quit(1)
		return
	var deadline := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if session.started and session.network_match.state.tick >= TARGET_TICK:
			break
	if not session.started:
		print("FALLO anfitrion: la partida no arranco")
		quit(1)
		return
	var state := session.network_match.state
	print("ANFITRION tick=%d hash=%d jugadores=%d desyncs=%d" % [state.tick, state.compute_hash(), state.players.size(), session.network_match.desync_ticks.size()])
	session.link.close()
	quit(0)
