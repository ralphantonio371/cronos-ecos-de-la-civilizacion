extends RefCounted

## Dominios de movimiento y reglas de combate naval y aéreo (docs/04 §2.1 y §4).
## Mapa de prueba: una franja de agua en x = 10 que separa las dos orillas.

const MAP_SIZE: int = 48
const WATER_X: int = 10


static func _world() -> Dictionary:
	var state := GameState.new()
	state.reset(8080)
	var map := MapDef.new(MAP_SIZE, MAP_SIZE)
	for y: int in range(MAP_SIZE):
		map.set_cell(WATER_X, y, MapDef.Terrain.AGUA, false)
	map.recompute_checksum()
	state.set_map(map)
	state.add_player(1, "Uno")
	state.add_player(2, "Dos")
	return {"state": state, "map": map}


static func _at(map: MapDef, x: int, y: int) -> FixedVec2:
	var center := map.world_center_raw(map.index(x, y))
	return FixedVec2.from_raw(center.x, center.y)


static func _cell_of(map: MapDef, entity: SimEntity) -> int:
	return map.cell_at_raw(entity.position.x.raw, entity.position.y.raw)


static func run(t: TestContext) -> void:
	t.begin("Dominios: el agua solo la cruza el naval y el aéreo vuela")
	var world := _world()
	var state: GameState = world["state"]
	var map: MapDef = world["map"]
	var water := map.passable_mask(Domains.NAVAL)
	var air := map.passable_mask(Domains.AEREO)
	var land := map.passable_mask(Domains.TIERRA)
	t.ok(water[map.index(WATER_X, 20)] == 1, "una celda de agua es navegable")
	t.ok(land[map.index(WATER_X, 20)] == 0, "el agua no es caminable por tierra")
	t.ok(air[map.index(WATER_X, 20)] == 1, "el aéreo vuela sobre el agua")

	var swim := state.pathfinder.find_path(map.index(WATER_X, 5), map.index(WATER_X, 40), 40000, water)
	t.ok(not swim.is_empty(), "el naval recorre la franja de agua de norte a sur")
	var sail_inland := state.pathfinder.find_path(map.index(WATER_X, 5), map.index(20, 20), 40000, water)
	t.ok(sail_inland.is_empty(), "el naval no sale del agua a tierra")
	var walk_across := state.pathfinder.find_path(map.index(12, 20), map.index(8, 20), 40000, land)
	t.ok(walk_across.is_empty(), "la tierra no cruza el agua")
	var fly_across := state.pathfinder.find_path(map.index(12, 20), map.index(8, 20), 40000, air)
	t.ok(not fly_across.is_empty(), "el aéreo cruza el agua")

	t.begin("Dominios: el naval nace en el agua y el terrestre en tierra")
	var ship := Spawner.spawn_unit(state, 1, &"canoa", _at(map, 12, 20))
	t.ok(ship != null and ship.domain == Domains.NAVAL, "la canoa es de dominio naval")
	t.ok(ship != null and map.is_water_xy(map.cell_x(_cell_of(map, ship)), map.cell_y(_cell_of(map, ship))), "la canoa nace en el agua más cercana")
	var foot := Spawner.spawn_unit(state, 1, &"espadachin", _at(map, 12, 30))
	t.ok(foot != null and foot.domain == Domains.TIERRA, "el espadachín es de dominio tierra")
	var flyer := Spawner.spawn_unit(state, 1, &"caza", _at(map, 12, 30))
	t.ok(flyer != null and flyer.domain == Domains.AEREO, "el caza es de dominio aéreo")

	t.begin("Dominios: el puerto se levanta junto al agua")
	var build_world := _world()
	var build_state: GameState = build_world["state"]
	var build_map: MapDef = build_world["map"]
	var player := build_state.get_player(1)
	player.civilization = &"griegos"
	player.era = 3
	for kind: StringName in [&"food", &"wood", &"stone", &"gold"]:
		player.set_resource(kind, 5000)
	var port := BuildCommand.new()
	port.player_id = 1
	port.building_id = &"puerto"
	port.cell_x = 13
	port.cell_y = 20
	t.ok(port.validate(build_state), "un puerto a una celda de la costa se puede construir")
	port.cell_x = 30
	t.ok(not port.validate(build_state), "un puerto lejos del agua no se puede construir")
	t.ok(GameData.building(&"puerto").requires_water, "el puerto exige agua en sus datos")
	t.ok(not GameData.building(&"cuartel").requires_water, "el cuartel no exige agua")

	t.begin("Combate: solo los que declaran antiaéreo golpean aéreos")
	var fight := _world()
	var fight_state: GameState = fight["state"]
	var fight_map: MapDef = fight["map"]
	var swordsman := Spawner.spawn_unit(fight_state, 1, &"espadachin", _at(fight_map, 20, 20))
	var plane := Spawner.spawn_unit(fight_state, 2, &"caza", _at(fight_map, 22, 20))
	var aa := Spawner.spawn_unit(fight_state, 1, &"sistema_antiaereo", _at(fight_map, 18, 20))
	t.ok(not CombatRules.can_attack(fight_state, swordsman, plane), "un espadachín no golpea a un avión")
	t.ok(CombatRules.can_attack(fight_state, plane, swordsman), "un avión golpea a un espadachín")
	t.ok(CombatRules.can_attack(fight_state, aa, plane), "el sistema antiaéreo golpea al avión")

	t.begin("Combate: el naval golpea desde la costa, no tierra adentro")
	var sea := _world()
	var sea_state: GameState = sea["state"]
	var sea_map: MapDef = sea["map"]
	var galley := Spawner.spawn_unit(sea_state, 1, &"galera", _at(sea_map, 12, 20))
	var inland := Spawner.spawn_unit(sea_state, 2, &"espadachin", _at(sea_map, 30, 20))
	var coastal := Spawner.spawn_unit(sea_state, 2, &"espadachin", _at(sea_map, 11, 25))
	t.ok(not CombatRules.can_attack(sea_state, galley, inland), "la galera no golpea a un espadachín tierra adentro")
	t.ok(not CombatRules.can_attack(sea_state, galley, coastal), "la galera no golpea a un espadachín aunque esté en la costa")
	var rival_ship := Spawner.spawn_unit(sea_state, 2, &"canoa", _at(sea_map, 8, 20))
	t.ok(CombatRules.can_attack(sea_state, galley, rival_ship), "la galera golpea a una canoa en el agua")

	var harbour := Spawner.spawn_building(sea_state, 2, &"puerto", _at(sea_map, 13, 20))
	var keep := Spawner.spawn_building(sea_state, 2, &"centro_urbano", _at(sea_map, 40, 40))
	t.ok(CombatRules.can_attack(sea_state, galley, harbour), "la galera golpea un puerto en la costa")
	t.ok(not CombatRules.can_attack(sea_state, galley, keep), "la galera no golpea un centro urbano tierra adentro")

	t.begin("Combate: torres y búnkeres según su tabla")
	var towers := _world()
	var tower_state: GameState = towers["state"]
	var tower_map: MapDef = towers["map"]
	var bunker := Spawner.spawn_building(tower_state, 1, &"bunker", _at(tower_map, 20, 20))
	var watch := Spawner.spawn_building(tower_state, 1, &"torre_de_vigilancia", _at(tower_map, 22, 20))
	var jet := Spawner.spawn_unit(tower_state, 2, &"caza", _at(tower_map, 24, 20))
	t.ok(CombatRules.can_attack(tower_state, bunker, jet), "el búnker dispara a un avión")
	t.ok(not CombatRules.can_attack(tower_state, watch, jet), "la torre de vigilancia no dispara a un avión")

	t.begin("Dominios: una unidad naval con categoría de tierra no es válida")
	var broken := UnitDef.new()
	broken.id = &"barco_roto"
	broken.display_name = "Barco roto"
	broken.category = &"infanteria"
	broken.domain = Domains.NAVAL
	broken.hp = 100
	broken.build_ticks = 100
	broken.attack_cooldown_ticks = 30
	broken.attack_range_raw = 900
	broken.sight_raw = 6000
	var problems := broken.validate()
	t.ok(not problems.is_empty(), "el validador rechaza un naval con categoría de infantería")

	t.begin("Producción: la unidad naval espera a su era y al puerto")
	var train := _world()
	var train_state: GameState = train["state"]
	var train_map: MapDef = train["map"]
	Spawner.spawn_building(train_state, 1, &"centro_urbano", _at(train_map, 16, 20))
	Spawner.spawn_building(train_state, 1, &"casa", _at(train_map, 18, 22))
	var yard := Spawner.spawn_building(train_state, 1, &"puerto", _at(train_map, 13, 20))
	var trainee := train_state.get_player(1)
	trainee.civilization = &"griegos"
	for kind: StringName in [&"food", &"wood", &"stone", &"gold"]:
		trainee.set_resource(kind, 5000)
	var order := TrainUnitCommand.new()
	order.player_id = 1
	order.building_id = yard.id
	order.unit_id = &"galera"
	trainee.era = 2
	t.ok(not order.validate(train_state), "en era 2 no se entrena la galera (es de era 3)")
	trainee.era = 3
	t.ok(order.validate(train_state), "en era 3 sí se entrena la galera en el puerto")

	t.begin("IA: con puerto y costa levanta un barco")
	var brain_world := _world()
	var brain_state: GameState = brain_world["state"]
	var brain_map: MapDef = brain_world["map"]
	var owner := brain_state.get_player(1)
	owner.civilization = &"griegos"
	owner.era = 3
	for kind: StringName in [&"food", &"wood", &"stone", &"gold"]:
		owner.set_resource(kind, 5000)
	Spawner.spawn_building(brain_state, 1, &"centro_urbano", _at(brain_map, 16, 20))
	Spawner.spawn_building(brain_state, 1, &"puerto", _at(brain_map, 13, 20))
	Spawner.spawn_building(brain_state, 1, &"casa", _at(brain_map, 18, 22))
	for i: int in range(12):
		Spawner.spawn_unit(brain_state, 1, &"aldeano", _at(brain_map, 17, 15 + i))
	Spawner.spawn_unit(brain_state, 1, &"espadachin", _at(brain_map, 17, 25))
	var mind := AIPlayer.new()
	mind.setup(1, &"normal")
	var orders: Array = []
	mind._collect_training_orders(brain_state, owner, mind._own_units(brain_state, 1), mind._own_buildings(brain_state, 1), orders)
	var trained_naval := false
	for command: GameCommand in orders:
		if command is TrainUnitCommand and GameData.unit((command as TrainUnitCommand).unit_id).domain == Domains.NAVAL:
			trained_naval = true
	t.ok(trained_naval, "la IA entrena un barco cuando tiene puerto junto al agua")
	t.ok(mind._coast_near_base(brain_state), "la IA reconoce la costa cerca de su base")

	t.begin("Simulación: la galera navega hasta la costa y golpea el puerto enemigo")
	var battle := _world()
	var battle_state: GameState = battle["state"]
	var battle_map: MapDef = battle["map"]
	var galley_ship := Spawner.spawn_unit(battle_state, 1, &"galera", _at(battle_map, 6, 20))
	var enemy_port := Spawner.spawn_building(battle_state, 2, &"puerto", _at(battle_map, 13, 26))
	var port_start := enemy_port.hp
	var attack := AttackCommand.new()
	attack.player_id = 1
	attack.entity_id = galley_ship.id
	attack.target_id = enemy_port.id
	t.ok(attack.validate(battle_state), "la orden de atacar el puerto costero es válida")
	attack.apply(battle_state)
	var battle_loop := GameLoop.new()
	battle_loop.setup(battle_state)
	battle_loop.add_system(MovementSystem.new())
	battle_loop.add_system(CombatSystem.new())
	battle_loop.advance_ticks(900)
	t.ok(enemy_port.hp < port_start, "el puerto enemigo recibe daño de la galera")
	var ship_cell := battle_map.cell_at_raw(galley_ship.position.x.raw, galley_ship.position.y.raw)
	t.ok(battle_map.is_water_xy(battle_map.cell_x(ship_cell), battle_map.cell_y(ship_cell)), "la galera sigue en el agua al atacar")

	t.begin("Simulación: el caza vuela sobre el agua y golpea a la infantería")
	var sky := _world()
	var sky_state: GameState = sky["state"]
	var sky_map: MapDef = sky["map"]
	var plane_unit := Spawner.spawn_unit(sky_state, 1, &"caza", _at(sky_map, 6, 20))
	# El caza necesita combustible para volar y atacar (docs/31 §9).
	sky_state.get_player(1).set_resource(&"fuel", 100)
	var footman := Spawner.spawn_unit(sky_state, 2, &"espadachin", _at(sky_map, 14, 20))
	var footman_start := footman.hp
	var dive := AttackCommand.new()
	dive.player_id = 1
	dive.entity_id = plane_unit.id
	dive.target_id = footman.id
	t.ok(dive.validate(sky_state), "el caza puede atacar al espadachín al otro lado del agua")
	dive.apply(sky_state)
	var sky_loop := GameLoop.new()
	sky_loop.setup(sky_state)
	sky_loop.add_system(MovementSystem.new())
	sky_loop.add_system(CombatSystem.new())
	sky_loop.advance_ticks(600)
	t.ok(footman.hp < footman_start or not footman.is_alive(), "el espadachín recibe daño del caza")
