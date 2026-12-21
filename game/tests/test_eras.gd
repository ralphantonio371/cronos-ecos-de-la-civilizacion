extends RefCounted

## Pruebas de la Fase 5: datos de las quince eras, avance con requisito y
## cancelación con reembolso, árbol tecnológico con dependencias, aplicación de
## modificadores sin acumulaciones erróneas y una partida completa de era 1 a 15.

const ALL_RESOURCES := {
	&"food": 9999999,
	&"wood": 9999999,
	&"stone": 9999999,
	&"gold": 9999999,
	&"knowledge": 9999999,
	&"faith": 9999999,
	&"energy": 9999999,
	&"fuel": 9999999,
	&"data": 9999999,
}


static func _grant_all(player: PlayerState) -> void:
	for key: StringName in ALL_RESOURCES.keys():
		player.set_resource(key, int(ALL_RESOURCES[key]))


static func _build_era_world(with_town_center: bool = true) -> Dictionary:
	var state := GameState.new()
	state.reset(4242)
	var map := MapDef.new(32, 32)
	map.recompute_checksum()
	state.set_map(map)
	var player := state.add_player(1, "Uno")
	_grant_all(player)
	var town_center: SimEntity = null
	if with_town_center:
		town_center = Spawner.spawn_building(
			state, 1, &"centro_urbano", FixedVec2.from_ints(16, 16)
		)
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(EraSystem.new())
	loop.add_system(ResearchSystem.new())
	return {"state": state, "loop": loop, "player": player, "town_center": town_center}


static func _schedule_advance(loop: GameLoop, building_id: int, tick: int = -1) -> void:
	var command := AdvanceEraCommand.new()
	command.player_id = 1
	command.building_id = building_id
	var when := loop.state.tick if tick < 0 else tick
	command.tick = when
	loop.command_queue.schedule(command, when)


static func _schedule_research(loop: GameLoop, tech_id: StringName, tick: int = -1) -> void:
	var command := ResearchTechCommand.new()
	command.player_id = 1
	command.tech_id = tech_id
	var when := loop.state.tick if tick < 0 else tick
	command.tick = when
	loop.command_queue.schedule(command, when)


static func run(t: TestContext) -> void:
	t.begin("Eras: los datos de las quince eras son válidos")
	t.eq(GameData.validate_all().size(), 0, "no hay errores en los datos base")
	t.eq(GameData.max_era(), 15, "hay quince eras")
	t.eq(GameData.era(1).display_name, "Paleolítico", "la primera era es el Paleolítico")
	t.eq(GameData.era(15).display_name, "Era Contemporánea", "la última era es la Contemporánea")
	t.ok(GameData.era(15).is_final(), "la era 15 es final y no tiene avance")
	t.ok(GameData.era(1).advance_cost.has(&"food"), "la era 1 cuesta comida para avanzar")
	t.ok(GameData.techs().size() >= 30, "el árbol tiene al menos treinta tecnologías")
	t.ok(GameData.tech(&"silex_tallado") != null, "existe la tecnología del sílex")
	t.eq(GameData.tech(&"agricultura").requires, [&"fuego_controlado"], "la agricultura depende del fuego")

	t.begin("Eras: el validador rechaza datos incorrectos")
	var bad_era := EraDef.new()
	bad_era.index = 99
	bad_era.display_name = ""
	bad_era.advance_cost = {&"recurso_raro": 10}
	bad_era.advance_ticks = 0
	var era_errors := bad_era.validate([&"centro_urbano"])
	t.ok(era_errors.size() >= 4, "la era inválida acumula errores (%d)" % era_errors.size())
	var bad_tech := TechDef.new()
	bad_tech.id = &"rota"
	bad_tech.display_name = ""
	bad_tech.era = 0
	bad_tech.cost = {&"recurso_raro": 5}
	bad_tech.effects = [{&"kind": &"magia", &"target": &"infanteria", &"add": 1}]
	var tech_errors := bad_tech.validate([&"rota"], [&"centro_urbano"])
	t.ok(tech_errors.size() >= 4, "la tecnología inválida acumula errores (%d)" % tech_errors.size())

	t.begin("Eras: avanzar exige edificio de poder y recursos")
	var world := _build_era_world(false)
	_schedule_advance(world["loop"], 0)
	world["loop"].advance_ticks(5)
	t.eq(world["player"].era, 1, "sin edificio de poder no se avanza")
	t.ok(not world["player"].is_advancing_era(), "no se inició ningún avance")

	world = _build_era_world(true)
	var poor_state: GameState = world["state"]
	world["player"].set_resource(&"food", 10)
	_schedule_advance(world["loop"], world["town_center"].id)
	world["loop"].advance_ticks(5)
	t.eq(world["player"].era, 1, "sin recursos no se avanza")
	t.ok(poor_state != null, "el estado sigue siendo válido")

	world = _build_era_world(true)
	var state: GameState = world["state"]
	var player: PlayerState = world["player"]
	var food_before := player.get_resource(&"food")
	var cost := GameData.era(1).advance_cost.duplicate()
	_schedule_advance(world["loop"], world["town_center"].id)
	world["loop"].advance_ticks(1)
	t.ok(player.is_advancing_era(), "el avance queda en curso")
	t.eq(player.get_resource(&"food"), food_before - int(cost[&"food"]), "el coste se paga al empezar")
	world["loop"].advance_ticks(GameData.era(1).advance_ticks)
	t.eq(player.era, 2, "al terminar el tiempo se sube a la era 2")
	t.ok(not player.is_advancing_era(), "el avance se limpia al terminar")
	t.ok(player.advance_paid.is_empty(), "no quedan pagos pendientes")
	t.ok(state != null, "el estado se mantiene")

	t.begin("Eras: cancelar devuelve la mitad")
	world = _build_era_world(true)
	player = world["player"]
	food_before = player.get_resource(&"food")
	_schedule_advance(world["loop"], world["town_center"].id)
	world["loop"].advance_ticks(1)
	t.ok(player.is_advancing_era(), "el avance comenzó")
	var cancel := CancelEraCommand.new()
	cancel.player_id = 1
	cancel.tick = 2
	world["loop"].command_queue.schedule(cancel, 2)
	world["loop"].advance_ticks(2)
	t.ok(not player.is_advancing_era(), "el avance se cancela")
	t.eq(player.era, 1, "la era no cambia al cancelar")
	t.eq(
		player.get_resource(&"food"),
		food_before - int(cost[&"food"]) + int(cost[&"food"]) / 2,
		"se devuelve la mitad exacta de la comida"
	)

	t.begin("Eras: partida completa de la era 1 a la 15")
	world = _build_era_world(true)
	player = world["player"]
	var loop: GameLoop = world["loop"]
	var building_id: int = world["town_center"].id
	for expected_era: int in range(2, 16):
		_grant_all(player)
		var era_def := GameData.era(player.era)
		_schedule_advance(loop, building_id, state_tick(loop))
		loop.advance_ticks(era_def.advance_ticks + 2)
		t.eq(player.era, expected_era, "se alcanza la era %d" % expected_era)
	t.eq(player.era, 15, "la partida termina en la era 15")
	var final_command := AdvanceEraCommand.new()
	final_command.player_id = 1
	final_command.building_id = building_id
	t.ok(not final_command.validate(loop.state), "en la era 15 ya no se puede avanzar")

	t.begin("Tecnologías: dependencias y una investigación a la vez")
	world = _build_era_world(true)
	state = world["state"]
	player = world["player"]
	loop = world["loop"]
	_schedule_research(loop, &"silex_tallado")
	loop.advance_ticks(2)
	t.ok(not player.has_tech(&"silex_tallado"), "sin el requisito no se investiga")
	t.ok(not player.is_researching(), "tampoco queda nada en curso")
	_schedule_research(loop, &"fuego_controlado")
	loop.advance_ticks(1)
	t.ok(player.is_researching(), "el fuego controlado empieza a investigarse")
	_schedule_research(loop, &"agricultura")
	loop.advance_ticks(1)
	t.eq(player.researching_id, &"fuego_controlado", "no se puede investigar dos cosas a la vez")
	loop.advance_ticks(GameData.tech(&"fuego_controlado").research_ticks)
	t.ok(player.has_tech(&"fuego_controlado"), "el fuego controlado se aprende")
	_schedule_research(loop, &"silex_tallado")
	loop.advance_ticks(1)
	t.ok(player.is_researching(), "con el requisito aprendido, el sílex empieza")
	loop.advance_ticks(GameData.tech(&"silex_tallado").research_ticks)
	t.ok(player.has_tech(&"silex_tallado"), "el sílex se aprende")
	_schedule_research(loop, &"silex_tallado")
	loop.advance_ticks(2)
	t.ok(not player.is_researching(), "no se repite una tecnología ya aprendida")
	t.eq(player.techs.count(&"silex_tallado"), 1, "la tecnología aparece una sola vez")

	t.begin("Tecnologías: los modificadores se aplican sin acumularse")
	var bare := ModifierSet.build([])
	t.ok(bare.is_empty(), "sin tecnologías no hay modificadores")
	t.eq(bare.attack_bonus(&"infanteria"), 0, "sin tecnologías el ataque no cambia")
	var with_silex := ModifierSet.build([&"silex_tallado"])
	t.eq(with_silex.attack_bonus(&"infanteria"), 1, "el sílex da un punto de ataque a la infantería")
	t.eq(with_silex.attack_bonus(&"arquero"), 0, "el sílex no afecta a los arqueros")
	var repeated := ModifierSet.build([&"silex_tallado", &"silex_tallado"])
	t.eq(repeated.attack_bonus(&"infanteria"), 2, "el agregado es una suma pura de entradas")
	var stacked := ModifierSet.build([&"silex_tallado", &"fundicion_cobre"])
	t.eq(stacked.attack_bonus(&"infanteria"), 2, "dos tecnologías de ataque se suman una vez cada una")
	t.eq(
		stacked.sources_for(&"unit_attack", &"infanteria").size(),
		2,
		"cada punto conserva su tecnología de origen"
	)
	t.eq(with_silex.gather_bonus_percent(&"food"), 0, "el sílex no altera la recolección")
	var with_fire := ModifierSet.build([&"fuego_controlado"])
	t.eq(with_fire.gather_bonus_percent(&"food"), 10, "el fuego controlado mejora la comida un 10 por ciento")
	t.eq(with_fire.gather_bonus_percent(&"wood"), 0, "no mejora la madera")
	var with_wheel := ModifierSet.build([&"rueda"])
	t.eq(with_wheel.gather_bonus_percent(&"wood"), 5, "la rueda mejora todos los recursos")

	t.begin("Tecnologías: el combate y la recolección usan los modificadores")
	state = world["state"]
	player = world["player"]
	player.techs.clear()
	player.tech_version += 1
	var attacker := Spawner.spawn_unit(state, 1, &"guerrero", FixedVec2.from_ints(10, 10))
	var defender := Spawner.spawn_unit(state, 2, &"guerrero", FixedVec2.from_raw(10400, 10000))
	defender.owner_id = 2
	var combat := GameLoop.new()
	combat.setup(state)
	combat.add_system(CombatSystem.new())
	attacker.task = SimEntity.Task.ATTACK
	attacker.attack_target_id = defender.id
	attacker.attack_cooldown_remaining = 0
	combat.advance_ticks(1)
	var plain_damage := defender.max_hp - defender.hp
	t.ok(plain_damage > 0, "el ataque sin tecnologías hace daño (%d)" % plain_damage)
	defender.hp = defender.max_hp
	player.learn_tech(&"silex_tallado")
	attacker.attack_cooldown_remaining = 0
	combat.advance_ticks(1)
	var boosted_damage := defender.max_hp - defender.hp
	t.eq(boosted_damage, plain_damage + 1, "el sílex suma exactamente un punto de daño")
	t.eq(state.modifiers_for(1).attack_bonus(&"infanteria"), 1, "el estado expone los modificadores del jugador")

	t.begin("Tecnologías: la recolección mejora con la tecnología")
	var gather_world := _build_era_world(true)
	var gather_state: GameState = gather_world["state"]
	var gather_player: PlayerState = gather_world["player"]
	var villager := Spawner.spawn_unit(gather_state, 1, &"aldeano", FixedVec2.from_ints(12, 12))
	var berries := Spawner.spawn_resource_node(gather_state, &"food", FixedVec2.from_ints(12, 13), 5000)
	var gather_loop: GameLoop = gather_world["loop"]
	gather_loop.add_system(MovementSystem.new())
	gather_loop.add_system(GatherSystem.new())
	var gather_command := GatherCommand.new()
	gather_command.player_id = 1
	gather_command.entity_id = villager.id
	gather_command.target_id = berries.id
	gather_loop.command_queue.schedule(gather_command, 0)
	gather_player.set_resource(&"food", 0)
	gather_loop.advance_ticks(400)
	var baseline := gather_player.get_resource(&"food")
	t.ok(baseline > 0, "el aldeano entrega comida sin tecnologías (%d)" % baseline)
	gather_player.set_resource(&"food", 0)
	gather_player.learn_tech(&"fuego_controlado")
	gather_loop.advance_ticks(400)
	var improved := gather_player.get_resource(&"food")
	t.ok(improved >= baseline, "con fuego controlado se recolecta igual o más (%d frente a %d)" % [improved, baseline])
	t.ok(
		gather_state.modifiers_for(1).gather_bonus_percent(&"food") == 10,
		"el estado refleja la mejora de recolección"
	)

	t.begin("Eras: el estado sigue siendo determinista")
	var first := _build_era_world(true)
	var second := _build_era_world(true)
	for each_world: Dictionary in [first, second]:
		_schedule_research(each_world["loop"], &"fuego_controlado")
		each_world["loop"].advance_ticks(50)
	t.eq(first["state"].compute_hash(), second["state"].compute_hash(), "dos partidas iguales dan el mismo hash")
	var third := _build_era_world(true)
	third["loop"].advance_ticks(50)
	t.ne(
		first["state"].compute_hash(),
		third["state"].compute_hash(),
		"investigar cambia el hash del estado"
	)


static func state_tick(loop: GameLoop) -> int:
	return loop.state.tick
