extends SceneTree

## Anfitrión de la prueba de reconexión. Mantiene la sala mientras el cliente
## se cae y vuelve, y termina en el tick 120 con un hash que debe coincidir.

const PORT: int = 27992
const TARGET_TICK: int = 120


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
	var deadline := Time.get_ticks_msec() + 90000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if session.started and session.network_match.state.tick >= TARGET_TICK:
			break
	if not session.started:
		print("FALLO anfitrion: la partida no arranco")
		quit(1)
		return
	var state := session.network_match.state
	print("ANFITRION tick=%d hash=%d desyncs=%d" % [state.tick, state.compute_hash(), session.network_match.desync_ticks.size()])
	session.link.close()
	quit(0)
