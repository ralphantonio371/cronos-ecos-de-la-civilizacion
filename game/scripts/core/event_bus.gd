extends Node

## Bus de eventos global y tipado. La simulación no depende de él:
## los sistemas emiten sus propias señales y la presentación se conecta aquí.

signal simulation_started(seed: int)
signal tick_advanced(tick: int)
signal entity_spawned(entity_id: int, type_id: StringName)
signal entity_died(entity_id: int)
signal era_advanced(player_id: int, era: int)
signal command_rejected(player_id: int, reason: String)
