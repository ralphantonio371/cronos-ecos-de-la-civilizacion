extends RefCounted

## Pruebas de la Fase 4: fórmula de daño, bonificaciones, tiempos entre golpes,
## bajas con veteranía, visibilidad por jugador y una batalla de 400 unidades
## que debe mantenerse dentro del presupuesto de tiempo.

const BATTLE_UNITS_PER_SIDE: int = 200
const BATTLE_TICKS: int = 900
const BATTLE_TIME_BUDGET_MS: int = 30000


static func _build_world(map_size: int = 64) -> Dictionary:
	var state := GameState.new()
	state.reset(777)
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


static func _issue_attack(loop: GameLoop, player_id: int, attacker: SimEntity, target: SimEntity, sequence: int) -> void:
	var command := AttackCommand.new()
	command.player_id = player_id
	command.entity_id = attacker.id
	command.target_id = target.id
	command.sequence = sequence
	command.tick = 0
	loop.command_queue.schedule(command, 0)


static func run(t: TestContext) -> void:
	t.begin("Combate: fórmula de daño")
	t.eq(CombatMath.damage_per_hit(10, 0, 0, 2), 8, "ataque menos armadura")
	t.eq(CombatMath.damage_per_hit(3, 0, 0, 10), 1, "el daño nunca baja de uno")
	t.eq(CombatMath.damage_per_hit(10, 0, 50, 0), 15, "el bonus del cincuenta por ciento se aplica")
	t.eq(CombatMath.damage_per_hit(10, 30, 0, 0), 13, "la veteranía sube el ataque")
	t.eq(CombatMath.veteran_bonus_percent(9), 30, "tres grados de veteranía")
	t.eq(CombatMath.veteran_bonus_percent(100), 30, "la veteranía tiene tope")

	t.begin("Combate: matriz de bonificaciones")
	var bonuses := {&"infanteria": 30, &"caballeria": 10}
	t.eq(CombatMath.bonus_percent(bonuses, &"infanteria"), 30, "se aplica el bonus de la categoría")
	t.eq(CombatMath.bonus_percent(bonuses, &"arquero"), 0, "sin bonus si la categoría no coincide")

	t.begin("Combate: golpes, tiempos y bajas")
	var world := _build_world()
	var state: GameState = world["state"]
	var loop: GameLoop = world["loop"]
	var attacker := Spawner.spawn_unit(state, 1, &"guerrero", FixedVec2.from_raw(20000, 20000))
	var defender := Spawner.spawn_unit(state, 2, &"guerrero", FixedVec2.from_raw(20500, 20000))
	t.ok(attacker.attack > 0, "el guerrero tiene ataque")
	t.eq(attacker.category, &"infanteria", "categoría del guerrero")
	var defender_start := defender.hp
	_issue_attack(loop, 1, attacker, defender, 1)
	loop.advance_ticks(1)
	t.ok(defender.hp < defender_start, "el primer golpe hace daño (%d de %d)" % [defender.hp, defender_start])
	var after_first := defender.hp
	loop.advance_ticks(attacker.attack_cooldown_ticks - 1)
	t.eq(defender.hp, after_first, "no hay segundo golpe antes del tiempo de recarga")
	loop.advance_ticks(2)
	t.ok(defender.hp < after_first, "el segundo golpe llega tras la recarga")
	loop.advance_ticks(1200)
	t.ok(state.get_entity(defender.id) == null, "el defensor muere y sale del estado")
	t.ok(attacker.kills > 0, "el atacante anota la baja")
	var player_two: PlayerState = state.get_player(2)
	t.eq(player_two.population_used, 0 if state.get_entity(defender.id) == null else 1, "la baja libera población")

	t.begin("Combate: no se ataca a un aliado")
	var ally := Spawner.spawn_unit(state, 1, &"guerrero", FixedVec2.from_raw(21000, 21000))
	var friendly := Spawner.spawn_unit(state, 1, &"guerrero", FixedVec2.from_raw(21200, 21000))
	var ally_command := AttackCommand.new()
	ally_command.player_id = 1
	ally_command.entity_id = ally.id
	ally_command.target_id = friendly.id
	ally_command.tick = 0
	t.ok(not ally_command.validate(state), "el comando rechaza atacar a un aliado")

	t.begin("Visión: celdas visibles y memoria del mapa")
	var vision_world := _build_world(48)
	var vision_state: GameState = vision_world["state"]
	var vision_loop: GameLoop = vision_world["loop"]
	var scout := Spawner.spawn_unit(vision_state, 1, &"explorador", FixedVec2.from_raw(10000, 10000))
	vision_loop.advance_ticks(VisionSystem.REFRESH_TICKS)
	var own_cell := vision_state.map.cell_at_raw(10000, 10000)
	var far_cell := vision_state.map.cell_at_raw(40000, 40000)
	t.ok(vision_state.is_visible_to(1, own_cell), "la celda propia es visible")
	t.ok(not vision_state.is_visible_to(1, far_cell), "la celda lejana no es visible")
	t.ok(not vision_state.is_visible_to(2, own_cell), "la visión no se comparte entre jugadores")
	scout.position.x.raw = 30000
	scout.position.y.raw = 30000
	vision_loop.advance_ticks(VisionSystem.REFRESH_TICKS)
	t.ok(not vision_state.is_visible_to(1, own_cell), "al marcharse deja de ver la celda")
	t.ok(vision_state.is_explored_by(1, own_cell), "pero la recuerda como explorada")

	t.begin("Combate: batalla de 400 unidades")
	var battle_world := _build_world(64)
	var battle_state: GameState = battle_world["state"]
	var battle_loop: GameLoop = battle_world["loop"]
	var first_side: Array = []
	var second_side: Array = []
	for index: int in range(BATTLE_UNITS_PER_SIDE):
		var column := index % 20
		var row := index / 20
		var left := Spawner.spawn_unit(
			battle_state, 1, &"guerrero",
			FixedVec2.from_raw(6000 + column * 700, 8000 + row * 700)
		)
		var right := Spawner.spawn_unit(
			battle_state, 2, &"guerrero",
			FixedVec2.from_raw(14000 + column * 700, 8000 + row * 700)
		)
		first_side.append(left)
		second_side.append(right)
	for index: int in range(BATTLE_UNITS_PER_SIDE):
		_issue_attack(battle_loop, 1, first_side[index], second_side[index], index)
		_issue_attack(battle_loop, 2, second_side[index], first_side[index], index + BATTLE_UNITS_PER_SIDE)
	var started := Time.get_ticks_msec()
	battle_loop.advance_ticks(BATTLE_TICKS)
	var elapsed := Time.get_ticks_msec() - started
	t.ok(elapsed < BATTLE_TIME_BUDGET_MS, "la batalla mantiene el ritmo (%d ms para %d ticks)" % [elapsed, BATTLE_TICKS])
	var survivors_first := 0
	var survivors_second := 0
	for entity: SimEntity in first_side:
		if battle_state.get_entity(entity.id) != null:
			survivors_first += 1
	for entity: SimEntity in second_side:
		if battle_state.get_entity(entity.id) != null:
			survivors_second += 1
	t.ok(survivors_first < BATTLE_UNITS_PER_SIDE or survivors_second < BATTLE_UNITS_PER_SIDE, "la batalla produce bajas")
	t.ok(battle_state.tick == BATTLE_TICKS, "el reloj avanza exactamente los ticks pedidos")
