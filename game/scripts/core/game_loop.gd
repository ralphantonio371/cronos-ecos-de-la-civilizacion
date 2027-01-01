class_name GameLoop
extends Node

## Bucle de simulación a 20 Hz con acumulador entero.
## La presentación interpola; la simulación nunca depende del frame rate.

signal tick_advanced(tick: int)

const TICK_RATE: int = 20
const TICK_DELTA_MS: int = 50

var state: GameState
var command_queue: CommandQueue
## Comandos rechazados al ejecutarse, contados por tipo. Sirve para medir
## órdenes que la IA emite y que nunca llegan a aplicarse.
var rejected_by_type: Dictionary = {}
## Igual que rejected_by_type, pero por jugador: clave "jugador:tipo".
var rejected_by_player: Dictionary = {}

var _accumulator_ms: int = 0
var _realtime_accumulator_ms: float = 0.0
var _systems: Array = []
var _fuel := FuelSystem.new()


func _init() -> void:
	state = GameState.new()
	command_queue = CommandQueue.new()


func _physics_process(delta: float) -> void:
	## Acumulador en coma flotante para el reloj real: así 20 Hz se mantiene
	## exacto aunque el frame tarde 16 ms. Los ticks ejecutados siguen siendo
	## enteros y deterministas; el reloj solo decide cuántos toca.
	_realtime_accumulator_ms += delta * 1000.0
	var guard := 0
	while _realtime_accumulator_ms >= float(TICK_DELTA_MS) and guard < 8:
		_realtime_accumulator_ms -= float(TICK_DELTA_MS)
		_advance_tick()
		guard += 1


func setup(p_state: GameState) -> void:
	state = p_state
	_accumulator_ms = 0


func add_system(system: RefCounted) -> void:
	_systems.append(system)


func advance_ms(delta_ms: int) -> void:
	if delta_ms <= 0:
		return
	_accumulator_ms += delta_ms
	while _accumulator_ms >= TICK_DELTA_MS:
		_accumulator_ms -= TICK_DELTA_MS
		_advance_tick()


func advance_ticks(tick_count: int) -> void:
	for _i: int in range(tick_count):
		_advance_tick()


func get_accumulator_ms() -> int:
	return _accumulator_ms


func _advance_tick() -> void:
	var commands: Array = command_queue.pop_for_tick(state.tick)
	for command: GameCommand in commands:
		if command.validate(state):
			command.apply(state)
		else:
			rejected_by_type[command.type] = int(rejected_by_type.get(command.type, 0)) + 1
			var player_key := "%d:%d" % [command.player_id, command.type]
			rejected_by_player[player_key] = int(rejected_by_player.get(player_key, 0)) + 1
			var detail := ""
			if command is BuildCommand:
				var build := command as BuildCommand
				detail = ", edificio %s en (%d,%d)" % [build.building_id, build.cell_x, build.cell_y]
			push_warning("Comando rechazado en tick %d: tipo %d, jugador %d%s" % [state.tick, command.type, command.player_id, detail])
	_fuel.step(state)
	for system: RefCounted in _systems:
		system.step(state)
	state.tick += 1
	state.maybe_update_hash()
	tick_advanced.emit(state.tick)
