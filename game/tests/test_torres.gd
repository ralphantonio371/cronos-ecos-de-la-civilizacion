extends RefCounted

## Torres y edificios defensivos: disparan al enemigo dentro de su alcance, no a
## los aliados ni a los que están fuera de alcance.

const MAP_SIZE: int = 48


static func _world() -> Dictionary:
	var state := GameState.new()
	state.reset(7070)
	var map := MapDef.new(MAP_SIZE, MAP_SIZE)
	map.recompute_checksum()
	state.set_map(map)
	state.add_player(1, "Uno")
	state.add_player(2, "Dos")
	return {"state": state, "map": map}


static func _at(map: MapDef, x: int, y: int) -> FixedVec2:
	var center := map.world_center_raw(map.index(x, y))
	return FixedVec2.from_raw(center.x, center.y)


static func run(t: TestContext) -> void:
	t.begin("Torres: disparan al enemigo dentro de su alcance")
	var world := _world()
	var state: GameState = world["state"]
	var map: MapDef = world["map"]
	var tower := Spawner.spawn_building(state, 1, &"torre_de_vigilancia", _at(map, 20, 20))
	t.ok(tower.attack > 0, "la torre de vigilancia tiene ataque")
	var enemy := Spawner.spawn_unit(state, 2, &"aldeano", _at(map, 24, 20))
	var far := Spawner.spawn_unit(state, 2, &"aldeano", _at(map, 44, 44))
	var ally := Spawner.spawn_unit(state, 1, &"aldeano", _at(map, 22, 20))
	var enemy_start := enemy.hp
	var far_start := far.hp
	var ally_start := ally.hp
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(CombatSystem.new())
	loop.advance_ticks(400)
	t.ok(enemy.hp < enemy_start, "el enemigo dentro de alcance recibe daño")
	t.ok(far.hp == far_start, "el enemigo fuera de alcance no recibe daño")
	t.ok(ally.hp == ally_start, "la torre no dispara a sus aliados")

	t.begin("Torres: no disparan a los nodos de recursos")
	var node_world := _world()
	var node_state: GameState = node_world["state"]
	var node_map: MapDef = node_world["map"]
	Spawner.spawn_building(node_state, 1, &"centro_urbano", _at(node_map, 20, 20))
	var node := Spawner.spawn_resource_node(node_state, &"stone", _at(node_map, 22, 20), 800)
	var node_loop := GameLoop.new()
	node_loop.setup(node_state)
	node_loop.add_system(CombatSystem.new())
	node_loop.advance_ticks(200)
	t.ok(node.is_alive() and node.resource_amount == 800, "un nodo de piedra cerca del centro sigue intacto")

	t.begin("Torres: la cadencia limita los disparos")
	var one_shot := _world()
	var shot_state: GameState = one_shot["state"]
	var shot_map: MapDef = one_shot["map"]
	var shot_tower := Spawner.spawn_building(shot_state, 1, &"torre_de_vigilancia", _at(shot_map, 20, 20))
	var target := Spawner.spawn_unit(shot_state, 2, &"aldeano", _at(shot_map, 24, 20))
	var shot_loop := GameLoop.new()
	shot_loop.setup(shot_state)
	shot_loop.add_system(CombatSystem.new())
	var start_hp := target.hp
	shot_loop.advance_ticks(10)
	var after_first := target.hp
	t.ok(after_first < start_hp, "la torre dispara en cuanto el enemigo entra en alcance")
	shot_loop.advance_ticks(20)
	t.eq(target.hp, after_first, "dentro de la cadencia no hay un segundo disparo")
	t.ok(shot_tower.attack_cooldown_remaining > 0, "la torre queda recargando tras disparar")

	t.begin("Muros: ocupan su celda y la liberan al destruirse")
	var wall_world := _world()
	var wall_state: GameState = wall_world["state"]
	var wall_map: MapDef = wall_world["map"]
	var wall := Spawner.spawn_building(wall_state, 1, &"muralla_de_piedra", _at(wall_map, 30, 30))
	t.ok(not wall_map.is_walkable_xy(30, 30), "un muro bloquea el paso por su celda")
	wall_state.kill_entity(wall.id, 0)
	t.ok(wall_map.is_walkable_xy(30, 30), "al destruirse el muro vuelve a dejar pasar")
