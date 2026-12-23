extends SceneTree

## Medida de rendimiento de la simulación: ocho jugadores con IA en un mapa
## grande. No forma parte de la suite porque el tiempo depende de la máquina;
## sirve para comprobar que sobra margen sobre los 50 ms de cada tick.

func _initialize() -> void:
	_run()
	quit(0)

func _run() -> void:
	var config := MatchConfig.new()
	config.seed_value = 909
	config.map_width = 96
	config.map_height = 96
	for index: int in range(8):
		config.add_player(index + 1, "J%d" % (index + 1), &"egipcios", false, &"normal")
	var built := MatchBuilder.build(config)
	var loop := GameLoop.new()
	loop.setup(built[&"state"])
	loop.add_system(MovementSystem.new())
	loop.add_system(GatherSystem.new())
	loop.add_system(ProductionSystem.new())
	loop.add_system(CombatSystem.new())
	loop.add_system(VisionSystem.new())
	loop.add_system(EraSystem.new())
	loop.add_system(ResearchSystem.new())
	var state: GameState = built[&"state"]
	var brains := {}
	for player_id: int in range(1, 9):
		var brain := AIPlayer.new()
		brain.setup(player_id, &"dificil")
		brains[player_id] = brain
	var started := Time.get_ticks_msec()
	var ticks := 4000
	for _tick: int in range(ticks):
		for player_id: int in brains.keys():
			for command: GameCommand in brains[player_id].think(state):
				if command.validate(state):
					loop.command_queue.schedule(command, command.tick)
		loop.advance_ticks(1)
	var elapsed := Time.get_ticks_msec() - started
	print("ticks=", ticks, " ms=", elapsed, " ms/tick=", float(elapsed) / float(ticks),
		" entidades=", state.sorted_entity_ids().size(), " hash=", state.compute_hash())
	print("Presupuesto por tick: 50 ms (20 Hz)")
