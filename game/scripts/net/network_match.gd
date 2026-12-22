class_name NetworkMatch
extends RefCounted

## Coordinador de una partida en red. Junta la configuración compartida, el
## mundo determinista, el bucle de simulación y la sesión de bloqueo. No abre
## sockets: recibe y entrega paquetes, de modo que la misma pieza sirve para
## ENet, para LAN y para pruebas con clientes simulados.

signal chat_received(player_id: int, text: String)
signal desync_detected(tick: int)

var config: MatchConfig
var local_player_id: int = 0
var state: GameState
var loop: GameLoop
var session: LockstepSession
var chat_log: Array = []
var desync_ticks: Array = []
## Cerebros de IA. Solo los ejecuta el anfitrión; los clientes reciben sus
## órdenes por la red como las de cualquier jugador.
var ai_brains: Dictionary = {}


func setup(p_config: MatchConfig, p_local_player_id: int, run_ai: bool = false) -> bool:
	if p_config == null or not p_config.validate().is_empty():
		return false
	if not p_config.player_ids().has(p_local_player_id):
		return false
	var built := MatchBuilder.build(p_config)
	if built.is_empty():
		return false
	config = p_config
	local_player_id = p_local_player_id
	state = built[&"state"] as GameState
	loop = GameLoop.new()
	loop.setup(state)
	loop.add_system(MovementSystem.new())
	loop.add_system(GatherSystem.new())
	loop.add_system(ProductionSystem.new())
	loop.add_system(CombatSystem.new())
	loop.add_system(VisionSystem.new())
	loop.add_system(EraSystem.new())
	loop.add_system(ResearchSystem.new())
	session = LockstepSession.new()
	session.setup(local_player_id, config.player_ids())
	session.desync_detected.connect(_on_desync)
	chat_log.clear()
	desync_ticks.clear()
	ai_brains.clear()
	if run_ai:
		for ai_id: int in config.ai_player_ids():
			var brain := AIPlayer.new()
			if brain.setup(ai_id, config.ai_difficulty_of(ai_id)):
				ai_brains[ai_id] = brain
	return true


func _on_desync(tick: int, _local_hash: int, _remote: Dictionary) -> void:
	desync_ticks.append(tick)
	desync_detected.emit(tick)


func queue_command(command: GameCommand) -> bool:
	return session.queue_local(command)


func prepare_tick(tick: int) -> void:
	## Debe llamarse para cada tick que se quiera ejecutar, aunque no haya
	## órdenes: el lote vacío es la confirmación de que este cliente avanza.
	session.ensure_local_tick(tick)
	_think_ai()


func ai_player_ids() -> Array:
	var ids: Array = ai_brains.keys()
	ids.sort()
	return ids


func take_ai_batches(tick: int) -> Array:
	## Los lotes de IA se entregan al anfitrión y se envían a los clientes. Cada
	## jugador de IA confirma todos los ticks, incluso sin órdenes, para no
	## bloquear el bloqueo determinista.
	var result: Array = []
	for ai_id: int in ai_player_ids():
		var payload := session.take_batch_for(ai_id, tick)
		if payload.is_empty():
			continue
		var batch := NetPacket.decode_command_batch(payload)
		if batch.is_empty():
			continue
		if not session.receive_batch(ai_id, tick, batch[&"commands"] as Array):
			continue
		result.append({&"player_id": ai_id, &"payload": payload})
	return result


func _think_ai() -> void:
	if ai_brains.is_empty():
		return
	for ai_id: int in ai_player_ids():
		var brain: AIPlayer = ai_brains[ai_id]
		for command: GameCommand in brain.think(state):
			session.queue_for(ai_id, command)


func outbound_batch(tick: int) -> PackedByteArray:
	return session.take_local_batch(tick)


func receive_packet(player_id: int, bytes: PackedByteArray) -> bool:
	match NetPacket.peek_kind(bytes):
		NetPacket.Kind.COMMANDS:
			var batch := NetPacket.decode_command_batch(bytes)
			if batch.is_empty():
				return false
			if int(batch[&"player_id"]) != player_id:
				return false
			return session.receive_batch(
				player_id, int(batch[&"tick"]), batch[&"commands"]
			)
		NetPacket.Kind.HASH:
			var hash_data := NetPacket.decode_hash(bytes)
			if hash_data.is_empty() or int(hash_data[&"player_id"]) != player_id:
				return false
			if int(hash_data[&"tick_rate"]) != GameLoop.TICK_RATE:
				return false
			return session.receive_hash(
				player_id, int(hash_data[&"tick"]), int(hash_data[&"hash"])
			)
		NetPacket.Kind.CHAT:
			var chat_data := NetPacket.decode_chat(bytes)
			if chat_data.is_empty() or int(chat_data[&"player_id"]) != player_id:
				return false
			var text := String(chat_data[&"text"])
			chat_log.append({&"player_id": player_id, &"text": text})
			chat_received.emit(player_id, text)
			return true
	return false


func ready_to_advance() -> bool:
	return session.is_ready(session.executed_tick)


func advance_one_tick() -> bool:
	## Ejecuta exactamente un tick si ya están todos los lotes. Devolver falso
	## no es un error: significa que aún falta algún cliente y hay que esperar.
	var tick := session.executed_tick
	if not session.is_ready(tick):
		return false
	var commands := session.take_commands(tick)
	for command: GameCommand in commands:
		loop.command_queue.schedule(command, tick)
	loop.advance_ticks(1)
	session.mark_executed(tick)
	return true


func should_send_hash() -> bool:
	return session.should_hash(state.tick)


func local_hash_packet() -> PackedByteArray:
	return session.local_hash_packet(state.compute_hash(), GameLoop.TICK_RATE)


func send_chat(text: String) -> PackedByteArray:
	return NetPacket.encode_chat(local_player_id, text)


func local_player_civilization() -> StringName:
	return config.civilization_of(local_player_id)
