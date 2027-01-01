extends RefCounted

## Efectos navales de las civilizaciones (docs/03): fuego griego de los bizantinos,
## fuego griego refinado (tecnología única), drakares de los vikingos y astillero
## vikingo, que entrena los drakares más rápido.


static func _state(civ: StringName, era: int) -> GameState:
	var state := GameState.new()
	state.reset(424242)
	var map := MapDef.new(48, 48)
	map.recompute_checksum()
	state.set_map(map)
	var player := state.add_player(1, "Jugador")
	player.civilization = civ
	player.era = era
	player.population_capacity = 100
	for kind: StringName in [&"food", &"wood", &"gold", &"stone", &"knowledge"]:
		player.set_resource(kind, 5000)
	return state


static func _at(state: GameState, x: int, y: int) -> FixedVec2:
	var center := state.map.world_center_raw(state.map.index(x, y))
	return FixedVec2.from_raw(center.x, center.y)


static func run(t: TestContext) -> void:
	t.begin("Fuego griego: los buques y torres bizantinos queman; los demás no")
	var byzantine := _state(&"bizantinos", 6)
	var byz_ship := Spawner.spawn_unit(byzantine, 1, &"dromon", _at(byzantine, 10, 10))
	var byz_tower := Spawner.spawn_building(byzantine, 1, &"torre_de_arqueros", _at(byzantine, 14, 10))
	t.ok(GameData.building(&"torre_de_arqueros").attack > 0, "la torre de arqueros dispara")
	t.eq(byz_ship.burn_per_period, 2, "un dromón bizantino quema 2 por periodo")
	t.eq(byz_tower.burn_per_period, 2, "una torre bizantina quema 2 por periodo")
	var egyptian := _state(&"egipcios", 6)
	var egy_ship := Spawner.spawn_unit(egyptian, 1, &"dromon", _at(egyptian, 10, 10))
	var egy_tower := Spawner.spawn_building(egyptian, 1, &"torre_de_arqueros", _at(egyptian, 14, 10))
	t.eq(egy_ship.burn_per_period, 0, "un dromón egipcio no quema")
	t.eq(egy_tower.burn_per_period, 0, "una torre egipcia no quema")
	t.eq(GameData.unit(&"canoa").attack, 0, "la canoa no ataca")
	var canoe := Spawner.spawn_unit(byzantine, 1, &"canoa", _at(byzantine, 10, 14))
	t.eq(canoe.burn_per_period, 0, "un transporte sin ataque no recibe fuego")

	t.begin("Fuego griego refinado: +30 % de quemadura, solo para los bizantinos")
	var refined_tech := GameData.tech(&"bizantinos_fuego_griego_refinado")
	t.ok(refined_tech != null, "la tecnología única existe")
	t.eq(refined_tech.civilization, &"bizantinos", "es de los bizantinos")
	t.eq(refined_tech.era, 7, "es de era 7 (docs/03)")
	var research := ResearchTechCommand.new()
	research.player_id = 1
	research.tech_id = &"bizantinos_fuego_griego_refinado"
	t.ok(not _research_allowed(egyptian, research), "los egipcios no la pueden investigar")
	byzantine.get_player(1).era = 7
	t.ok(_research_allowed(byzantine, research), "los bizantinos de era 7 sí")
	byzantine.get_player(1).learn_tech(&"bizantinos_fuego_griego_refinado")
	var fire_ship := Spawner.spawn_unit(byzantine, 1, &"bizantinos_dromon_de_fuego_griego", _at(byzantine, 10, 18))
	# Base 4 + 2 del fuego griego = 6; +30 % = 7 (entero truncado).
	t.eq(fire_ship.burn_per_period, 7, "el dromón de fuego refinado quema 7 por periodo")

	t.begin("Drakares: los transportes navales vikingos son un 30 % más rápidos y llevan 30 % más")
	var vikings := _state(&"vikingos", 6)
	var drakar_vik := Spawner.spawn_unit(vikings, 1, &"vikingos_drakar", _at(vikings, 10, 10))
	t.eq(TransportRules.capacity_of(vikings, drakar_vik), 15, "el drakar vikingo lleva 15 (12 + 30 %)")
	var egypt_drakar := Spawner.spawn_unit(egyptian, 1, &"vikingos_drakar", _at(egyptian, 10, 10))
	t.eq(TransportRules.capacity_of(egyptian, egypt_drakar), 12, "fuera de los vikingos el drakar lleva 12")
	var def_speed := GameData.unit(&"vikingos_drakar").speed_raw
	t.eq(drakar_vik.speed_raw, def_speed * 130 / 100, "el drakar vikingo va un 30 % más rápido")
	t.eq(egypt_drakar.speed_raw, def_speed, "el mismo drakar sin el bono va a su velocidad base")
	var helicopter := Spawner.spawn_unit(vikings, 1, &"helicoptero", _at(vikings, 20, 20))
	t.eq(TransportRules.capacity_of(vikings, helicopter), GameData.unit(&"helicoptero").capacity, "el bono no toca a los transportes aéreos")

	t.begin("Astillero vikingo: entrena drakares y los saca 30 % más rápido")
	var shipyard := Spawner.spawn_building(vikings, 1, &"vikingos_astillero_vikingo", _at(vikings, 30, 30))
	t.ok(shipyard != null, "el astillero vikingo se coloca")
	t.eq(GameData.building(&"vikingos_astillero_vikingo").era, 6, "es de era 6 (docs/03)")
	t.eq(GameData.building(&"vikingos_astillero_vikingo").footprint, 5, "es de 5×5 (docs/03)")
	var train := TrainUnitCommand.new()
	train.player_id = 1
	train.building_id = shipyard.id
	train.unit_id = &"vikingos_drakar"
	t.ok(train.validate(vikings), "el astillero acepta encolar un drakar")
	train.apply(vikings)
	var entry: Array = vikings.get_player(1).production[0]
	var base_ticks := GameData.unit(&"vikingos_drakar").build_ticks
	t.eq(int(entry[2]), maxi(1, base_ticks * 100 / 130), "el drakar tarda 100/130 del tiempo base en el astillero")
	var carena := Spawner.spawn_building(vikings, 1, &"carena", _at(vikings, 36, 30))
	var wrong := TrainUnitCommand.new()
	wrong.player_id = 1
	wrong.building_id = carena.id
	wrong.unit_id = &"vikingos_drakar"
	t.ok(not wrong.validate(vikings), "la carena ya no entrena drakares")


static func _research_allowed(state: GameState, command: ResearchTechCommand) -> bool:
	return command.validate(state)
