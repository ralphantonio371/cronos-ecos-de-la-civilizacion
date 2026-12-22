class_name LockstepSession
extends RefCounted

## Núcleo de sincronización del multijugador. No abre sockets: recibe y produce
## paquetes, de modo que se puede probar con clientes simulados y después
## conectar a ENet sin cambiar la lógica. El modelo es de bloqueo determinista:
## ningún tick se ejecuta hasta que todos los jugadores han enviado su lote, y
## cada cierto intervalo se comparan hashes para detectar desincronizaciones.

signal desync_detected(tick: int, local_hash: int, remote_hashes: Dictionary)
signal desync_recovered(tick: int)

const DEFAULT_INPUT_DELAY: int = 3
const HASH_INTERVAL_TICKS: int = 20
const MAX_INPUT_DELAY: int = 20
const MAX_FUTURE_TICKS: int = 200

var local_player_id: int = 0
var input_delay: int = DEFAULT_INPUT_DELAY
var executed_tick: int = 0
var rejected_commands: int = 0
var desyncs: Array = []

var _players: Array = []
var _outbox: Dictionary = {}
var _inbox: Dictionary = {}
var _local_sequence: int = 0
## Secuencias por jugador para los lotes de IA que produce el anfitrión.
var _sequences: Dictionary = {}
var _local_hashes: Dictionary = {}
var _remote_hashes: Dictionary = {}
var _pending_desyncs: Dictionary = {}


func setup(p_local_player_id: int, player_ids: Array, p_input_delay: int = DEFAULT_INPUT_DELAY) -> void:
	local_player_id = p_local_player_id
	input_delay = clampi(p_input_delay, 1, MAX_INPUT_DELAY)
	_players = player_ids.duplicate()
	_players.sort()
	_outbox.clear()
	_inbox.clear()
	_local_hashes.clear()
	_remote_hashes.clear()
	_pending_desyncs.clear()
	desyncs.clear()
	executed_tick = 0
	rejected_commands = 0
	_local_sequence = 0
	_sequences.clear()


func players() -> Array:
	return _players.duplicate()


func has_player(player_id: int) -> bool:
	return _players.has(player_id)


func queue_local(command: GameCommand) -> bool:
	## La orden se sella con el jugador local y un tick futuro, nunca el actual:
	## así todos los clientes reciben el lote antes de que toque ejecutarlo.
	return queue_for(local_player_id, command)


func queue_for(player_id: int, command: GameCommand) -> bool:
	## El anfitrión usa esto también para los jugadores controlados por la IA:
	## sus órdenes viajan como las de cualquier cliente, sin atajos ni estado
	## privilegiado. La secuencia es independiente por jugador.
	if not has_player(player_id):
		return false
	command.player_id = player_id
	command.sequence = int(_sequences.get(player_id, 0))
	_sequences[player_id] = int(_sequences.get(player_id, 0)) + 1
	if player_id == local_player_id:
		_local_sequence = int(command.sequence) + 1
	command.tick = executed_tick + input_delay
	var tick: int = command.tick
	if not _outbox.has(tick):
		_outbox[tick] = []
	(_outbox[tick] as Array).append(command)
	return true


func pending_ticks() -> Array:
	var ticks: Array = _outbox.keys()
	ticks.sort()
	return ticks


func ensure_local_tick(tick: int) -> void:
	## Todo tick necesita un lote local, aunque vaya vacío: es lo que confirma a
	## los demás que este cliente también avanza. Sin eso la partida se bloquea.
	if tick >= executed_tick and not _outbox.has(tick):
		_outbox[tick] = []


func take_local_batch(tick: int) -> PackedByteArray:
	## Lote serializado listo para enviar. Un lote vacío también es un mensaje
	## válido: significa "este tick no tengo órdenes".
	return take_batch_for(local_player_id, tick)


func take_batch_for(player_id: int, tick: int) -> PackedByteArray:
	## Extrae solo las órdenes de un jugador. El mismo tick puede contener los
	## lotes de varios jugadores de IA, y cada uno viaja en su propio paquete.
	if not _outbox.has(tick):
		return PackedByteArray()
	var commands: Array = []
	for command: GameCommand in _outbox[tick]:
		if command.player_id == player_id:
			commands.append(command)
	return NetPacket.encode_command_batch(player_id, tick, commands)


func import_local_batch(tick: int, commands: Array) -> bool:
	## Repone un lote propio ya ejecutado en otro cliente. Se usa al reconectar:
	## el cliente reconstruye su historia local sin volver a simular el pasado.
	if tick < executed_tick:
		return false
	for command: GameCommand in commands:
		if command.player_id != local_player_id or command.tick != tick:
			return false
	_outbox[tick] = commands.duplicate()
	return true


func outbox_commands(tick: int) -> Array:
	return (_outbox.get(tick, []) as Array).duplicate()


func receive_batch(player_id: int, tick: int, commands: Array) -> bool:
	## Acepta un lote remoto. Un lote fuera de la ventana o de un jugador que no
	## está en la partida se descarta entero, sin ejecutar nada a medias.
	if not has_player(player_id) or player_id == local_player_id:
		return false
	if tick < executed_tick or tick > executed_tick + input_delay + MAX_FUTURE_TICKS:
		return false
	for command: GameCommand in commands:
		if command.player_id != player_id or command.tick != tick:
			rejected_commands += 1
			return false
	if not _inbox.has(tick):
		_inbox[tick] = {}
	var slot: Dictionary = _inbox[tick]
	if slot.has(player_id):
		return false
	slot[player_id] = commands.duplicate()
	return true


func is_ready(tick: int) -> bool:
	if not _outbox.has(tick):
		return false
	if not _inbox.has(tick):
		return false
	var slot: Dictionary = _inbox[tick]
	for player_id: int in _players:
		if player_id == local_player_id:
			continue
		if not slot.has(player_id):
			return false
	return true


func take_commands(tick: int) -> Array:
	## Comandos del tick en orden canónico: jugador y luego secuencia. Ese orden
	## es el mismo en todos los clientes, así que el resultado es idéntico.
	if not is_ready(tick):
		return []
	var merged: Array = []
	# El cajón del tick puede contener también las órdenes de la IA que produce
	# el anfitrión; esas llegan por la bandeja, no se ejecutan dos veces.
	for command: GameCommand in _outbox.get(tick, []):
		if command.player_id == local_player_id:
			merged.append(command)
	if _inbox.has(tick):
		for player_id: int in _players:
			if player_id == local_player_id:
				continue
			var commands: Array = (_inbox[tick] as Dictionary).get(player_id, [])
			merged.append_array(commands)
	merged.sort_custom(func(a: GameCommand, b: GameCommand) -> bool:
		if a.player_id != b.player_id:
			return a.player_id < b.player_id
		return a.sequence < b.sequence
	)
	return merged


func mark_executed(tick: int) -> void:
	## Se llama después de simular el tick. Libera las colas ya usadas para que
	## una partida larga no acumule memoria.
	executed_tick = tick + 1
	_outbox.erase(tick)
	if _inbox.has(tick):
		(_inbox[tick] as Dictionary).clear()
		_inbox.erase(tick)
	var stale: Array = []
	for future_tick: int in _outbox.keys():
		if future_tick < executed_tick:
			stale.append(future_tick)
	for future_tick: int in stale:
		_outbox.erase(future_tick)


func local_hash_packet(hash_value: int, tick_rate: int) -> PackedByteArray:
	_local_hashes[executed_tick] = hash_value
	return NetPacket.encode_hash(local_player_id, executed_tick, hash_value, tick_rate)


func receive_hash(player_id: int, tick: int, hash_value: int) -> bool:
	## Compara el hash remoto con el local del mismo tick. Si todavía no se
	## calculó el local se guarda y se resuelve al llegar.
	if not has_player(player_id) or player_id == local_player_id:
		return false
	if not _remote_hashes.has(tick):
		_remote_hashes[tick] = {}
	(_remote_hashes[tick] as Dictionary)[player_id] = hash_value
	_resolve_desync(tick)
	return true


func report_local_hash(tick: int, hash_value: int) -> void:
	_local_hashes[tick] = hash_value
	_resolve_desync(tick)


func _resolve_desync(tick: int) -> void:
	if not _local_hashes.has(tick) or not _remote_hashes.has(tick):
		return
	var local_value: int = _local_hashes[tick]
	var remote: Dictionary = _remote_hashes[tick]
	var mismatch := {}
	for player_id: int in remote.keys():
		if int(remote[player_id]) != local_value:
			mismatch[player_id] = int(remote[player_id])
	if mismatch.is_empty():
		if _pending_desyncs.has(tick):
			_pending_desyncs.erase(tick)
			desync_recovered.emit(tick)
		return
	if _pending_desyncs.has(tick):
		return
	_pending_desyncs[tick] = true
	desyncs.append({&"tick": tick, &"local": local_value, &"remote": mismatch})
	desync_detected.emit(tick, local_value, mismatch)


func should_hash(tick: int) -> bool:
	return tick > 0 and tick % HASH_INTERVAL_TICKS == 0


func local_sequence() -> int:
	return _local_sequence
