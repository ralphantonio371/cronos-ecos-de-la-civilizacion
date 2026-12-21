extends RefCounted

## Pruebas de la Fase 6: datos de las veinticuatro civilizaciones, bonificaciones
## con origen rastreable, exclusividad de unidades únicas, regla de extinción y
## Condición de Legado. Se recorre cada civilización, así que ninguna queda sin
## probar.

const ALL_RESOURCES := {
	&"food": 999999,
	&"wood": 999999,
	&"stone": 999999,
	&"gold": 999999,
	&"knowledge": 999999,
	&"faith": 999999,
	&"energy": 999999,
	&"fuel": 999999,
	&"data": 999999,
}


static func _build_world(civ_id: StringName = &"") -> Dictionary:
	var state := GameState.new()
	state.reset(777)
	var map := MapDef.new(32, 32)
	map.recompute_checksum()
	state.set_map(map)
	var player := state.add_player(1, "Uno")
	player.civilization = civ_id
	for key: StringName in ALL_RESOURCES.keys():
		player.set_resource(key, int(ALL_RESOURCES[key]))
	var town_center := Spawner.spawn_building(
		state, 1, &"centro_urbano", FixedVec2.from_ints(16, 16)
	)
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(EraSystem.new())
	loop.add_system(ResearchSystem.new())
	return {"state": state, "loop": loop, "player": player, "town_center": town_center}


static func _advance(loop: GameLoop, building_id: int) -> void:
	var command := AdvanceEraCommand.new()
	command.player_id = 1
	command.building_id = building_id
	command.tick = loop.state.tick
	loop.command_queue.schedule(command, command.tick)


static func run(t: TestContext) -> void:
	t.begin("Civilizaciones: los datos de las veinticuatro son válidos")
	t.eq(GameData.validate_all().size(), 0, "no hay errores en los datos base")
	t.eq(GameData.civilizations().size(), 24, "hay veinticuatro civilizaciones")
	t.ok(GameData.civilization(&"egipcios") != null, "existe Egipto")
	t.ok(GameData.civilization(&"zulues") != null, "existen los zulúes")
	var civ_ids: Array = GameData.civilizations().keys()
	civ_ids.sort()
	var with_mapped_bonus := 0
	for civ_id: StringName in civ_ids:
		var civ: CivilizationDef = GameData.civilization(civ_id)
		t.ok(civ.end_era >= civ.start_era, "%s tiene un rango de eras coherente" % civ_id)
		t.ok(civ.unique_units.size() >= 1, "%s tiene al menos una unidad única" % civ_id)
		t.ok(civ.unique_buildings.size() >= 1, "%s tiene al menos un edificio único" % civ_id)
		t.ok(civ.legacy_effects.size() >= 1, "%s tiene efectos de legado" % civ_id)
		for bonus: Dictionary in civ.bonuses:
			var has_effects := not Array(bonus.get("effects", [])).is_empty()
			var pending := bool(bonus.get("pending", false))
			t.ok(has_effects != pending, "%s declara bien la bonificación %s" % [civ_id, bonus.get("id", "")])
			if has_effects:
				with_mapped_bonus += 1
	t.ok(with_mapped_bonus >= 30, "hay bonificaciones mecánicas suficientes (%d)" % with_mapped_bonus)

	t.begin("Civilizaciones: el validador rechaza datos incorrectos")
	var bad_civ := CivilizationDef.new()
	bad_civ.id = &"rota"
	bad_civ.display_name = ""
	bad_civ.start_era = 9
	bad_civ.end_era = 3
	bad_civ.bonuses = [{&"id": &"x", &"name": "", &"effects": []}]
	var errors := bad_civ.validate([], [], [])
	t.ok(errors.size() >= 5, "la civilización inválida acumula errores (%d)" % errors.size())
	var prefixed := CivilizationDef.new()
	prefixed.id = &"egipcios"
	prefixed.display_name = "Egipcios"
	prefixed.epithet = "Prueba"
	prefixed.special_rule = "Prueba"
	prefixed.legacy_unit = &"otra_unidad"
	prefixed.legacy_description = "Prueba"
	prefixed.legacy_effects = [{&"kind": &"unit_attack", &"target": &"any", &"percent": 10}]
	var prefix_errors := prefixed.validate([&"otra_unidad"], [], [])
	t.ok(
		prefix_errors.size() >= 1,
		"se rechaza una unidad de legado sin el prefijo de la civilización"
	)

	t.begin("Civilizaciones: cada civilización se detiene en su era final")
	for civ_id: StringName in civ_ids:
		var civ: CivilizationDef = GameData.civilization(civ_id)
		var world := _build_world(civ_id)
		var player: PlayerState = world["player"]
		var loop: GameLoop = world["loop"]
		var building_id: int = world["town_center"].id
		player.era = civ.end_era - 1
		player.legacy_active = false
		t.ok(not player.legacy_active, "%s no tiene legado antes de su era final" % civ_id)
		_advance(loop, building_id)
		loop.advance_ticks(GameData.era(player.era).advance_ticks + 2)
		t.eq(player.era, civ.end_era, "%s llega a su era final sin pasarse" % civ_id)
		t.ok(player.legacy_active, "%s activa la Condición de Legado al llegar" % civ_id)
		var blocked := AdvanceEraCommand.new()
		blocked.player_id = 1
		blocked.building_id = building_id
		t.ok(not blocked.validate(world["state"]), "la extinción impide avanzar a %s" % civ_id)

	t.begin("Civilizaciones: las bonificaciones se aplican con su origen")
	var egypt := _build_world(&"egipcios")
	var egypt_mods: ModifierSet = egypt["state"].modifiers_for(1)
	t.eq(egypt_mods.gather_bonus_percent(&"stone"), 25, "Egipto recolecta un 25 por ciento más de piedra")
	t.eq(egypt_mods.gather_bonus_percent(&"wood"), 0, "Egipto no mejora la madera")
	t.ok(
		egypt_mods.sources_for(&"gather", &"stone").size() >= 1,
		"la bonificación conserva su origen rastreable"
	)
	var roman := _build_world(&"romanos")
	var roman_mods: ModifierSet = roman["state"].modifiers_for(1)
	var legion_cost := roman_mods.adjusted_unit_cost(GameData.unit(&"guerrero").cost, &"infanteria")
	t.ok(
		int(legion_cost[&"food"]) < int(GameData.unit(&"guerrero").cost[&"food"]),
		"la legión romana abarata la infantería"
	)
	var mongol := _build_world(&"mongoles")
	var mongol_mods: ModifierSet = mongol["state"].modifiers_for(1)
	t.ok(
		not GameData.civilization(&"mongoles").bonuses.is_empty(),
		"una civilización sin bonos mecánicos conserva sus bonificaciones declaradas"
	)
	t.eq(mongol_mods.gather_bonus_percent(&"food"), 0, "Mongolia no altera la recolección de comida")

	t.begin("Civilizaciones: el legado añade sus bonus al alcanzar la era final")
	var legacy_world := _build_world(&"egipcios")
	var legacy_player: PlayerState = legacy_world["player"]
	var before: int = legacy_world["state"].modifiers_for(1).attack_bonus_percent(&"infanteria")
	legacy_player.era = 5
	legacy_player.legacy_active = true
	legacy_player.tech_version += 1
	var after: int = legacy_world["state"].modifiers_for(1).attack_bonus_percent(&"infanteria")
	t.eq(after - before, 10, "el legado aporta un diez por ciento de ataque")
	t.ok(
		legacy_world["state"].modifiers_for(1).sources_for(&"unit_attack", &"any").size() >= 1,
		"el bonus de legado queda registrado como origen"
	)

	t.begin("Civilizaciones: las unidades únicas son exclusivas")
	var civ_unit_id: StringName = GameData.civilization(&"egipcios").unique_units[0]
	var owner_world := _build_world(&"egipcios")
	var command := TrainUnitCommand.new()
	command.player_id = 1
	command.building_id = owner_world["town_center"].id
	command.unit_id = civ_unit_id
	t.ok(command.validate(owner_world["state"]), "Egipto puede entrenar su unidad única")
	var foreign_world := _build_world(&"romanos")
	var foreign := TrainUnitCommand.new()
	foreign.player_id = 1
	foreign.building_id = foreign_world["town_center"].id
	foreign.unit_id = civ_unit_id
	t.ok(not foreign.validate(foreign_world["state"]), "Roma no puede entrenar la unidad egipcia")
	var no_civ_world := _build_world(&"")
	var landless := TrainUnitCommand.new()
	landless.player_id = 1
	landless.building_id = no_civ_world["town_center"].id
	landless.unit_id = civ_unit_id
	t.ok(not landless.validate(no_civ_world["state"]), "sin civilización tampoco se entrena")

	t.begin("Civilizaciones: determinismo con civilización y legado")
	var first := _build_world(&"japoneses")
	var second := _build_world(&"japoneses")
	first["player"].learn_tech(&"fuego_controlado")
	second["player"].learn_tech(&"fuego_controlado")
	first["state"].tick = 40
	second["state"].tick = 40
	t.eq(
		first["state"].compute_hash(),
		second["state"].compute_hash(),
		"dos partidas con la misma civilización dan el mismo hash"
	)
	var third := _build_world(&"zulues")
	third["player"].learn_tech(&"fuego_controlado")
	third["state"].tick = 40
	t.ne(
		first["state"].compute_hash(),
		third["state"].compute_hash(),
		"cambiar de civilización cambia el hash"
	)
