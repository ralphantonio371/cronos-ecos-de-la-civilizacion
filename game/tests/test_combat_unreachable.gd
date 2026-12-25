extends RefCounted

## Regresión de la fase 13, bloque de combate: una unidad que no tiene ruta a su
## objetivo no debe quedarse para siempre con la tarea de ataque, y la IA no debe
## elegir como objetivo a un enemigo al que no puede llegar.

const MAP_SIZE: int = 32


static func _build_world() -> Dictionary:
	var state := GameState.new()
	state.reset(4242)
	var map := MapDef.new(MAP_SIZE, MAP_SIZE)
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


static func _cell_position(map: MapDef, x: int, y: int) -> FixedVec2:
	var center := map.world_center_raw(map.index(x, y))
	return FixedVec2.from_raw(center.x, center.y)


static func _cell_of(map: MapDef, entity: SimEntity) -> Vector2i:
	var cell := map.cell_at_raw(entity.position.x.raw, entity.position.y.raw)
	return Vector2i(map.cell_x(cell), map.cell_y(cell))


## Vuelve no transitables las ocho celdas que rodean a la unidad: queda en un
## hueco de una celda, transitable pero sin salida.
static func _enclose(map: MapDef, entity: SimEntity) -> void:
	var center := _cell_of(map, entity)
	for offset_y: int in range(-1, 2):
		for offset_x: int in range(-1, 2):
			if offset_x == 0 and offset_y == 0:
				continue
			var x := center.x + offset_x
			var y := center.y + offset_y
			if map.in_bounds(x, y):
				map.set_cell(x, y, 0, false)


static func _issue_attack(loop: GameLoop, player_id: int, attacker: SimEntity, target: SimEntity, sequence: int) -> void:
	var command := AttackCommand.new()
	command.player_id = player_id
	command.entity_id = attacker.id
	command.target_id = target.id
	command.sequence = sequence
	command.tick = 0
	loop.command_queue.schedule(command, 0)


static func run(t: TestContext) -> void:
	t.begin("Combate sin ruta: la unidad encerrada suelta la tarea de ataque")
	var world := _build_world()
	var state: GameState = world[&"state"]
	var loop: GameLoop = world[&"loop"]
	var map := state.map
	var attacker := Spawner.spawn_unit(state, 1, &"guerrero", _cell_position(map, 6, 6))
	var defender := Spawner.spawn_unit(state, 2, &"guerrero", _cell_position(map, 24, 24))
	_enclose(map, attacker)
	_issue_attack(loop, 1, attacker, defender, 1)
	loop.advance_ticks(40)
	t.ok(attacker.task != SimEntity.Task.ATTACK, "sin ruta la unidad deja de intentar atacar")
	t.ok(not attacker.has_path(), "no queda un camino pendiente que nunca se recorre")
	t.eq(defender.hp, defender.max_hp, "el enemigo lejano no recibe daño desde el hueco")

	t.begin("Combate cuerpo a cuerpo: un guerrero a seis celdas llega y golpea")
	var melee_world := _build_world()
	var melee_state: GameState = melee_world[&"state"]
	var melee_loop: GameLoop = melee_world[&"loop"]
	var melee_map := melee_state.map
	var swordsman := Spawner.spawn_unit(melee_state, 1, &"guerrero", _cell_position(melee_map, 6, 6))
	var victim := Spawner.spawn_unit(melee_state, 2, &"guerrero", _cell_position(melee_map, 12, 6))
	_issue_attack(melee_loop, 1, swordsman, victim, 1)
	melee_loop.advance_ticks(200)
	t.ok(victim.hp < victim.max_hp, "el guerrero recorre la distancia y hace daño")

	t.begin("Ruta: PathHelper distingue un objetivo alcanzable de uno encerrado")
	var reach_world := _build_world()
	var reach_state: GameState = reach_world[&"state"]
	var reach_map := reach_state.map
	var walker := Spawner.spawn_unit(reach_state, 1, &"guerrero", _cell_position(reach_map, 6, 6))
	var open_target := Spawner.spawn_unit(reach_state, 2, &"guerrero", _cell_position(reach_map, 12, 6))
	t.ok(PathHelper.can_reach(reach_state, walker, open_target), "un objetivo en campo abierto es alcanzable")
	var sealed_target := Spawner.spawn_unit(reach_state, 2, &"guerrero", _cell_position(reach_map, 20, 20))
	_enclose(reach_map, sealed_target)
	t.ok(not PathHelper.can_reach(reach_state, walker, sealed_target), "un objetivo encerrado no es alcanzable")
	var before := walker.path.size()
	t.eq(before, 0, "comprobar alcance no deja caminos pendientes en la unidad")

	t.begin("IA: elige un enemigo alcanzable aunque haya otro más cerca encerrado")
	var brain_world := _build_world()
	var brain_state: GameState = brain_world[&"state"]
	var brain_loop: GameLoop = brain_world[&"loop"]
	var brain_map := brain_state.map
	var soldier := Spawner.spawn_unit(brain_state, 1, &"guerrero", _cell_position(brain_map, 6, 6))
	var trapped_enemy := Spawner.spawn_unit(brain_state, 2, &"guerrero", _cell_position(brain_map, 9, 6))
	var reachable_enemy := Spawner.spawn_unit(brain_state, 2, &"guerrero", _cell_position(brain_map, 6, 10))
	_enclose(brain_map, trapped_enemy)
	brain_loop.advance_ticks(1)
	var trapped_cell := _cell_of(brain_map, trapped_enemy)
	var reachable_cell := _cell_of(brain_map, reachable_enemy)
	t.ok(brain_state.is_visible_to(1, brain_map.index(trapped_cell.x, trapped_cell.y)), "el enemigo encerrado está a la vista")
	t.ok(brain_state.is_visible_to(1, brain_map.index(reachable_cell.x, reachable_cell.y)), "el enemigo alcanzable está a la vista")
	var brain := AIPlayer.new()
	brain.setup(1, &"normal")
	var choice := brain._visible_enemy(brain_state, soldier)
	t.ok(choice != null, "la IA encuentra un objetivo")
	if choice != null:
		t.eq(choice.id, reachable_enemy.id, "la IA descarta al enemigo encerrado y elige al alcanzable")
