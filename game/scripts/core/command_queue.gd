class_name CommandQueue
extends RefCounted

## Cola de comandos por tick. Orden determinista: tick, jugador, secuencia.

var _by_tick: Dictionary = {}


func schedule(command: GameCommand, tick: int) -> void:
	if not _by_tick.has(tick):
		_by_tick[tick] = []
	_by_tick[tick].append(command)


func pop_for_tick(tick: int) -> Array:
	if not _by_tick.has(tick):
		return []
	var batch: Array = _by_tick[tick]
	_by_tick.erase(tick)
	batch.sort_custom(
		func(a: GameCommand, b: GameCommand) -> bool:
			if a.player_id == b.player_id:
				return a.sequence < b.sequence
			return a.player_id < b.player_id
	)
	return batch


func pending_count() -> int:
	var total := 0
	for key: int in _by_tick.keys():
		total += _by_tick[key].size()
	return total


func clear() -> void:
	_by_tick.clear()
