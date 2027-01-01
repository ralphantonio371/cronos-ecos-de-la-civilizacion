extends RefCounted

## La IA usa carbón y petróleo solo cuando tiene su central o su refinería (docs/02).
## Levanta cada uno en su era, no repite el que ya tiene, y manda una parte fija de
## sus aldeanos al recurso. Sin el edificio no recolecta combustible.


static func _state(era: int) -> GameState:
	var state := GameState.new()
	state.reset(717171)
	var map := MapDef.new(48, 48)
	map.recompute_checksum()
	state.set_map(map)
	var player := state.add_player(1, "IA")
	player.civilization = &"egipcios"
	player.era = era
	for kind: StringName in [&"food", &"wood", &"gold", &"stone"]:
		player.set_resource(kind, 3000)
	player.set_resource(&"energy", 1000)
	Spawner.spawn_building(state, 1, &"centro_urbano", _raw_at(state, 24, 24))
	var layer := PackedByteArray()
	layer.resize(map.cell_count())
	layer.fill(1)
	state.explored[1] = layer
	return state


static func _brain() -> AIPlayer:
	var brain := AIPlayer.new()
	brain.setup(1, &"normal")
	# Sin avance de era, la prueba mira solo las órdenes de combustible.
	brain.era_enabled = false
	return brain


static func _raw_at(state: GameState, x: int, y: int) -> FixedVec2:
	var center := state.map.world_center_raw(state.map.index(x, y))
	return FixedVec2.from_raw(center.x, center.y)


static func _built(commands: Array, building_id: StringName) -> bool:
	for command: GameCommand in commands:
		if command is BuildCommand and (command as BuildCommand).building_id == building_id:
			return true
	return false


static func _gathers_kind(state: GameState, commands: Array, kind: StringName) -> bool:
	for command: GameCommand in commands:
		if command is GatherCommand:
			var node: SimEntity = state.get_entity((command as GatherCommand).target_id)
			if node != null and node.resource_kind == kind:
				return true
	return false


static func _add_villagers(state: GameState, count: int) -> void:
	for index: int in range(count):
		Spawner.spawn_unit(state, 1, &"aldeano", _raw_at(state, 34 + (index & 3), 34 + (index >> 2)))


static func run(t: TestContext) -> void:
	t.begin("IA combustible: el aldeano puede extraer carbón y petróleo")
	var villager := GameData.unit(&"aldeano")
	t.ok(villager.gather_kinds.has(&"coal") and villager.gather_kinds.has(&"oil"), "el aldeano declara carbón y petróleo")

	t.begin("IA combustible: el reparto incluye carbón y petróleo solo con su edificio")
	var state := _state(9)
	var brain := _brain()
	var plan := brain._resource_plan(state)
	t.ok(not plan.has(&"coal") and not plan.has(&"oil"), "sin central ni refinería no hay reparto de combustible")
	Spawner.spawn_building(state, 1, &"central_de_carbon", _raw_at(state, 12, 12))
	plan = brain._resource_plan(state)
	t.eq(int(plan.get(&"coal", 0)), AIPlayer.FUEL_SHARE, "con central, el carbón recibe su parte fija")
	t.ok(not plan.has(&"oil"), "sin refinería no hay reparto de petróleo")
	var total := 0
	for kind: Variant in plan.keys():
		total += int(plan[kind])
	t.ok(total <= 100 and total >= 95, "el reparto con central suma casi 100 (%d)" % total)
	Spawner.spawn_building(state, 1, &"refineria", _raw_at(state, 12, 18))
	plan = brain._resource_plan(state)
	t.eq(int(plan.get(&"oil", 0)), AIPlayer.FUEL_SHARE, "con refinería, el petróleo recibe su parte fija")
	total = 0
	for kind: Variant in plan.keys():
		total += int(plan[kind])
	t.eq(total, 100, "con central y refinería el reparto suma exactamente 100")

	t.begin("IA combustible: levanta la central en era 9, una sola vez")
	var early := _brain()
	t.ok(not _built(early.decide(_state(8)), &"central_de_carbon"), "antes de la era 9 no levanta la central")
	var ready := _state(9)
	t.ok(_built(_brain().decide(ready), &"central_de_carbon"), "en era 9 y con recursos levanta la central")
	var owned := _state(9)
	Spawner.spawn_building(owned, 1, &"central_de_carbon", _raw_at(owned, 12, 12))
	t.ok(not _built(_brain().decide(owned), &"central_de_carbon"), "con central ya construida no levanta otra")

	t.begin("IA combustible: la refinería exige era 12 y energía")
	var era11 := _state(11)
	t.ok(not _built(_brain().decide(era11), &"refineria"), "en era 11 no levanta la refinería")
	var no_energy := _state(12)
	no_energy.get_player(1).set_resource(&"energy", 0)
	t.ok(not _built(_brain().decide(no_energy), &"refineria"), "sin energía no levanta la refinería")
	# Con la central ya construida; si no, la IA levanta primero la central (una orden por decisión).
	var with_energy := _state(12)
	Spawner.spawn_building(with_energy, 1, &"central_de_carbon", _raw_at(with_energy, 12, 12))
	t.ok(_built(_brain().decide(with_energy), &"refineria"), "en era 12 con energía levanta la refinería")
	var refinery_owned := _state(12)
	Spawner.spawn_building(refinery_owned, 1, &"refineria", _raw_at(refinery_owned, 12, 18))
	t.ok(not _built(_brain().decide(refinery_owned), &"refineria"), "con refinería ya construida no levanta otra")

	t.begin("IA combustible: recolecta carbón solo cuando tiene la central")
	var no_central := _state(9)
	_add_villagers(no_central, 12)
	Spawner.spawn_resource_node(no_central, &"coal", _raw_at(no_central, 38, 38), 600)
	t.ok(not _gathers_kind(no_central, _brain().decide(no_central), &"coal"), "sin central ningún aldeano va al carbón")
	var with_central := _state(9)
	_add_villagers(with_central, 12)
	Spawner.spawn_resource_node(with_central, &"coal", _raw_at(with_central, 38, 38), 600)
	Spawner.spawn_building(with_central, 1, &"central_de_carbon", _raw_at(with_central, 12, 12))
	t.ok(_gathers_kind(with_central, _brain().decide(with_central), &"coal"), "con central, algún aldeano va al carbón")
