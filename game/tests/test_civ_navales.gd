extends RefCounted

## Unidades navales y aéreas de civilización (docs/03): cada rasgo cambia su base
## como dice el documento, el edificio que las entrena, la quemadura de los
## dromones de fuego y dhows, y el portaaviones que lleva aeronaves.

const MAP_SIZE: int = 48
const CIV_UNITS: Array = [
	&"griegos_trirreme_ateniense", &"cartagineses_quinquerreme", &"bizantinos_dromon_de_fuego_griego",
	&"vikingos_drakar", &"arabes_dhow_incendiario", &"coreanos_tortuga", &"espanoles_galeon_de_manila",
	&"britanicos_acorazado_dreadnought", &"estadounidenses_bombardero_b17",
	&"estadounidenses_portaaviones", &"estadounidenses_caza_furtivo",
]


static func _world() -> GameState:
	var state := GameState.new()
	state.reset(5151)
	var map := MapDef.new(MAP_SIZE, MAP_SIZE)
	map.recompute_checksum()
	state.set_map(map)
	state.add_player(1, "Uno")
	state.add_player(2, "Dos")
	return state


static func _at(state: GameState, x: int, y: int) -> FixedVec2:
	var map := state.map
	var center := map.world_center_raw(map.index(x, y))
	return FixedVec2.from_raw(center.x, center.y)


static func _board(transport: SimEntity, cargo: SimEntity) -> LoadUnitCommand:
	var command := LoadUnitCommand.new()
	command.player_id = 1
	command.entity_id = transport.id
	command.target_id = cargo.id
	return command


## Un barco ataca a una canoa enemiga a tres celdas. Cuando llega el primer golpe,
## deja de atacar y se deja correr el fuego durante 150 ticks.
static func _duel(attacker_id: StringName) -> Dictionary:
	var state := _world()
	# Los barcos solo navegan por agua: el duelo es en un lago de 9 por 5 celdas.
	for x: int in range(8, 17):
		for y: int in range(8, 13):
			state.map.set_cell(x, y, MapDef.Terrain.AGUA, false)
	state.map.recompute_checksum()
	var attacker := Spawner.spawn_unit(state, 1, attacker_id, _at(state, 10, 10))
	var target := Spawner.spawn_unit(state, 2, &"canoa", _at(state, 13, 10))
	var start := target.hp
	var strike := AttackCommand.new()
	strike.player_id = 1
	strike.entity_id = attacker.id
	strike.target_id = target.id
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(CombatSystem.new())
	loop.command_queue.schedule(strike, 0)
	var ticks := 0
	while target.hp == start and ticks < 300:
		loop.advance_ticks(1)
		ticks += 1
	var after_hit := target.hp
	attacker.clear_task()
	loop.advance_ticks(150)
	return {
		"hit": after_hit < start,
		"after_hit": after_hit,
		"final": target.hp,
		"burn_left": target.burn_ticks_left,
	}


static func run(t: TestContext) -> void:
	t.begin("Civilizaciones navales: cada unidad existe, es válida y pertenece a su civilización")
	for unit_id: StringName in CIV_UNITS:
		var def := GameData.unit(unit_id)
		t.ok(def != null, "%s existe" % unit_id)
		if def == null:
			continue
		t.eq(def.validate().size(), 0, "%s tiene datos válidos" % unit_id)
		t.ok(def.civilization != &"", "%s pertenece a una civilización" % unit_id)

	t.begin("Civilizaciones navales: cada rasgo cambia su base como dice docs/03")
	var galera := GameData.unit(&"galera")
	var trirreme := GameData.unit(&"griegos_trirreme_ateniense")
	t.eq(trirreme.speed_raw, galera.speed_raw * 120 / 100, "la trirreme ateniense es un 20 % más rápida")
	t.eq(trirreme.attack_range_raw, galera.attack_range_raw + MapDef.CELL_SIZE_RAW, "la trirreme ateniense gana 1 de alcance")
	var quinquerreme := GameData.unit(&"cartagineses_quinquerreme")
	t.eq(quinquerreme.attack_range_raw, galera.attack_range_raw + 2 * MapDef.CELL_SIZE_RAW, "la quinquerreme gana 2 de alcance")
	t.eq(quinquerreme.capacity, 8, "la quinquerreme transporta 8")
	var carraca := GameData.unit(&"carraca")
	var drakar := GameData.unit(&"vikingos_drakar")
	t.eq(drakar.capacity, 12, "el drakar transporta 12")
	t.eq(drakar.speed_raw, carraca.speed_raw * 130 / 100, "el drakar es un 30 % más rápido")
	var tortuga := GameData.unit(&"coreanos_tortuga")
	t.eq(tortuga.hp, carraca.hp * 150 / 100, "la tortuga tiene un 50 % más de vida")
	t.eq(tortuga.capacity, 0, "la tortuga es un buque de combate, no transporta")
	var galeon := GameData.unit(&"galeon")
	var manila := GameData.unit(&"espanoles_galeon_de_manila")
	t.eq(manila.capacity, galeon.capacity * 130 / 100, "el galeón de Manila tiene un 30 % más de capacidad")
	var acorazado := GameData.unit(&"acorazado")
	var dreadnought := GameData.unit(&"britanicos_acorazado_dreadnought")
	t.eq(dreadnought.attack, acorazado.attack * 130 / 100, "el Dreadnought hace un 30 % más de daño")
	var pricier := true
	for key: StringName in acorazado.cost.keys():
		if int(dreadnought.cost.get(key, 0)) <= int(acorazado.cost[key]):
			pricier = false
	t.ok(pricier, "el Dreadnought es más caro que el acorazado")
	var bombardero := GameData.unit(&"bombardero")
	var b17 := GameData.unit(&"estadounidenses_bombardero_b17")
	t.eq(int(b17.bonus_vs.get(&"edificio", 0)), int(bombardero.bonus_vs.get(&"edificio", 0)) + 30, "el B-17 gana 30 % contra edificios")
	var carrier := GameData.unit(&"estadounidenses_portaaviones")
	t.eq(carrier.cargo_domain, &"aereo", "el portaaviones lleva aeronaves")
	t.eq(carrier.capacity, 6, "el portaaviones lleva 6 aeronaves")
	t.eq(carrier.attack, 0, "el portaaviones no ataca")
	var furtive := GameData.unit(&"caza_furtivo")
	var stealth := GameData.unit(&"estadounidenses_caza_furtivo")
	t.eq(stealth.hp, furtive.hp * 130 / 100, "el caza furtivo aguanta un 30 % más")
	var fire_ship := GameData.unit(&"bizantinos_dromon_de_fuego_griego")
	t.eq(fire_ship.burn_damage, 4, "el dromón de fuego quema")
	t.ok(fire_ship.burn_naval_only, "el dromón de fuego solo quema barcos")
	var dhow := GameData.unit(&"arabes_dhow_incendiario")
	t.eq(dhow.burn_damage, 4, "el dhow incendia")
	t.ok(not dhow.burn_naval_only, "el dhow incendia cualquier objetivo")

	t.begin("Civilizaciones navales: cada variante la entrena el edificio de su clase")
	var trainers := {
		&"carena": [&"griegos_trirreme_ateniense", &"cartagineses_quinquerreme", &"bizantinos_dromon_de_fuego_griego", &"arabes_dhow_incendiario"],
		&"vikingos_astillero_vikingo": [&"vikingos_drakar"],
		&"puerto": [&"coreanos_tortuga", &"espanoles_galeon_de_manila"],
		&"academia_naval": [&"britanicos_acorazado_dreadnought"],
		&"puerto_moderno": [&"estadounidenses_portaaviones"],
		&"base_aerea_moderna": [&"estadounidenses_bombardero_b17", &"estadounidenses_caza_furtivo"],
	}
	for building_id: StringName in trainers.keys():
		var trainer := GameData.building(building_id)
		for unit_id: StringName in trainers[building_id]:
			t.ok(trainer != null and trainer.trains.has(unit_id), "%s entrena %s" % [building_id, unit_id])
	for unit_id: StringName in CIV_UNITS:
		var civ := GameData.civilization(GameData.unit(unit_id).civilization)
		t.ok(civ != null and civ.unique_units.has(unit_id), "%s figura entre las únicas de su civilización" % unit_id)

	t.begin("Quemadura: el dromón de fuego quema a un barco y el fuego quita vida durante cinco periodos")
	var burning := _duel(&"bizantinos_dromon_de_fuego_griego")
	var plain := _duel(&"dromon")
	t.ok(burning["hit"], "el dromón de fuego golpea")
	t.eq(burning["after_hit"], plain["after_hit"], "el primer golpe es igual que el del dromón normal")
	t.eq(int(plain["final"]) - int(burning["final"]), 20, "el fuego quita 4 en cada uno de los 5 periodos")
	t.eq(int(burning["burn_left"]), 0, "el fuego se apaga tras 100 ticks")

	t.begin("Quemadura: el dromón de fuego no prende en edificios; el dhow sí")
	var state := _world()
	var fire_on_water := Spawner.spawn_unit(state, 1, &"bizantinos_dromon_de_fuego_griego", _at(state, 10, 10))
	var incendiary := Spawner.spawn_unit(state, 1, &"arabes_dhow_incendiario", _at(state, 10, 12))
	var canoa := Spawner.spawn_unit(state, 2, &"canoa", _at(state, 10, 14))
	var port := Spawner.spawn_building(state, 2, &"puerto", _at(state, 20, 20))
	t.ok(CombatSystem.burns(fire_on_water, canoa), "el dromón prende en un barco")
	t.ok(not CombatSystem.burns(fire_on_water, port), "el dromón no prende en un edificio")
	t.ok(CombatSystem.burns(incendiary, port), "el dhow prende también en un edificio")
	t.ok(CombatSystem.burns(incendiary, canoa), "el dhow prende también en un barco")

	t.begin("Portaaviones: lleva aeronaves, no tropas; una aeronave guardada no gasta combustible")
	var fleet := _world()
	var carrier_ship := Spawner.spawn_unit(fleet, 1, &"estadounidenses_portaaviones", _at(fleet, 10, 10))
	var jet := Spawner.spawn_unit(fleet, 1, &"caza", _at(fleet, 11, 10))
	var soldier := Spawner.spawn_unit(fleet, 1, &"espadachin", _at(fleet, 9, 10))
	t.ok(not _board(carrier_ship, soldier).validate(fleet), "el portaaviones no lleva tropas de tierra")
	t.ok(_board(carrier_ship, jet).validate(fleet), "el portaaviones sube un caza pegado")
	_board(carrier_ship, jet).apply(fleet)
	fleet.get_player(1).set_resource(&"fuel", 0)
	var stowed_loop := GameLoop.new()
	stowed_loop.setup(fleet)
	stowed_loop.advance_ticks(1)
	t.ok(fleet.get_player(1).fuel_ok, "el caza guardado no cobra combustible")

	var parked_world := _world()
	Spawner.spawn_unit(parked_world, 1, &"estadounidenses_portaaviones", _at(parked_world, 10, 10))
	Spawner.spawn_unit(parked_world, 1, &"caza", _at(parked_world, 30, 30))
	parked_world.get_player(1).set_resource(&"fuel", 0)
	var parked_loop := GameLoop.new()
	parked_loop.setup(parked_world)
	parked_loop.advance_ticks(1)
	t.ok(not parked_world.get_player(1).fuel_ok, "un caza sobre el mapa sin combustible se detiene")
