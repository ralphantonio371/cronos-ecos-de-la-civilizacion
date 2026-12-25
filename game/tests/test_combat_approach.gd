extends RefCounted

## Prueba de regresión del acercamiento en combate (fase 13, bloque A).
##
## Las pruebas de combate existentes atacan desde media celda, así que el golpe
## sale en el primer tick y nunca se ejercita el acercamiento. En partidas reales
## el enemigo está a varias celdas: si la ruta de aproximación no se calcula, la
## unidad se queda parada con la tarea de ataque y no hace daño nunca. Eso es lo
## que dejaba las partidas sin bajas y sin ganador.

const ATTACKER_CELL_RAW := 20000
const DEFENDER_CELL_RAW := 26000
const MAX_TICKS := 1500


static func _build_world(map_size: int = 64) -> Dictionary:
	var state := GameState.new()
	state.reset(4242)
	var map := MapDef.new(map_size, map_size)
	map.recompute_checksum()
	state.set_map(map)
	state.add_player(1, "Uno")
	state.add_player(2, "Dos")
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(MovementSystem.new())
	loop.add_system(CombatSystem.new())
	loop.add_system(VisionSystem.new())
	return {"state": state, "loop": loop}


static func run(t: TestContext) -> void:
	t.begin("Combate: la unidad se acerca y golpea a distancia")
	var world := _build_world()
	var state: GameState = world["state"]
	var loop: GameLoop = world["loop"]
	var attacker := Spawner.spawn_unit(
		state, 1, &"guerrero", FixedVec2.from_raw(ATTACKER_CELL_RAW, ATTACKER_CELL_RAW)
	)
	var defender := Spawner.spawn_unit(
		state, 2, &"guerrero", FixedVec2.from_raw(DEFENDER_CELL_RAW, ATTACKER_CELL_RAW)
	)
	var start_hp := defender.hp
	var command := AttackCommand.new()
	command.player_id = 1
	command.entity_id = attacker.id
	command.target_id = defender.id
	command.sequence = 1
	command.tick = 0
	loop.command_queue.schedule(command, 0)
	loop.advance_ticks(MAX_TICKS)
	var alive := state.get_entity(defender.id)
	# Si ya no está en el estado es que murió, que es el mejor resultado posible.
	var final_hp := 0 if alive == null else alive.hp
	t.ok(
		final_hp < start_hp,
		"el defensor recibe daño tras acercarse (vida %d de %d)" % [final_hp, start_hp],
	)
