class_name GameData
extends RefCounted

## Registro de datos del juego. Todo lo que define una unidad o un edificio
## vive aquí, no repartido por el código. Los datos se validan al cargar.

static var _units: Dictionary = {}
static var _buildings: Dictionary = {}
static var _eras: Dictionary = {}
static var _techs: Dictionary = {}
static var _loaded: bool = false


static func units() -> Dictionary:
	_ensure_loaded()
	return _units


static func buildings() -> Dictionary:
	_ensure_loaded()
	return _buildings


static func unit(unit_id: StringName) -> UnitDef:
	_ensure_loaded()
	return _units.get(unit_id, null)


static func building(building_id: StringName) -> BuildingDef:
	_ensure_loaded()
	return _buildings.get(building_id, null)


static func eras() -> Dictionary:
	_ensure_loaded()
	return _eras


static func era(index: int) -> EraDef:
	_ensure_loaded()
	return _eras.get(index, null)


static func max_era() -> int:
	_ensure_loaded()
	return _eras.size()


static func techs() -> Dictionary:
	_ensure_loaded()
	return _techs


static func tech(tech_id: StringName) -> TechDef:
	_ensure_loaded()
	return _techs.get(tech_id, null)


static func validate_all() -> PackedStringArray:
	_ensure_loaded()
	var errors := PackedStringArray()
	var unit_ids: Array = _units.keys()
	for unit_id: StringName in unit_ids:
		var unit_def: UnitDef = _units[unit_id]
		errors.append_array(unit_def.validate())
	for building_id: StringName in _buildings.keys():
		var building_def: BuildingDef = _buildings[building_id]
		errors.append_array(building_def.validate(unit_ids))
	var building_ids: Array = _buildings.keys()
	var era_indexes: Array = _eras.keys()
	era_indexes.sort()
	if era_indexes.size() != EraDef.MAX_INDEX:
		errors.append(
			"Se esperaban %d eras y hay %d" % [EraDef.MAX_INDEX, era_indexes.size()]
		)
	for expected: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		if not _eras.has(expected):
			errors.append("Falta la era %d" % expected)
			continue
		var era_def: EraDef = _eras[expected]
		if era_def.index != expected:
			errors.append("EraDef con índice %d guardada en la posición %d" % [era_def.index, expected])
		errors.append_array(era_def.validate(building_ids))
	var tech_ids: Array = _techs.keys()
	for tech_id: StringName in tech_ids:
		var tech_def: TechDef = _techs[tech_id]
		errors.append_array(tech_def.validate(tech_ids, building_ids))
	return errors


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_define_units()
	_define_buildings()
	_define_eras()
	_define_techs()


static func _define_units() -> void:
	var aldeano := UnitDef.new()
	aldeano.id = &"aldeano"
	aldeano.display_name = "Aldeano"
	aldeano.cost = {&"food": 50}
	aldeano.build_ticks = 240
	aldeano.hp = 40
	aldeano.speed_raw = 2600
	aldeano.radius_raw = 300
	aldeano.population_cost = 1
	aldeano.can_gather = true
	aldeano.gather_kinds = [&"food", &"wood", &"stone", &"gold"]
	aldeano.gather_ticks_per_unit = 20
	aldeano.carry_capacity = 10
	aldeano.can_build = true
	aldeano.category = &"civil"
	aldeano.attack = 3
	aldeano.armor = 0
	aldeano.attack_range_raw = 800
	aldeano.attack_cooldown_ticks = 40
	aldeano.sight_raw = 6000
	_units[aldeano.id] = aldeano

	var explorador := UnitDef.new()
	explorador.id = &"explorador"
	explorador.display_name = "Explorador"
	explorador.cost = {&"food": 80}
	explorador.build_ticks = 300
	explorador.hp = 60
	explorador.speed_raw = 4200
	explorador.radius_raw = 280
	explorador.population_cost = 1
	explorador.category = &"caballeria"
	explorador.attack = 4
	explorador.armor = 0
	explorador.attack_range_raw = 800
	explorador.attack_cooldown_ticks = 40
	explorador.sight_raw = 9000
	_units[explorador.id] = explorador

	var guerrero := UnitDef.new()
	guerrero.id = &"guerrero"
	guerrero.display_name = "Guerrero"
	guerrero.cost = {&"food": 60, &"wood": 20}
	guerrero.build_ticks = 300
	guerrero.hp = 90
	guerrero.speed_raw = 2400
	guerrero.radius_raw = 300
	guerrero.population_cost = 1
	guerrero.category = &"infanteria"
	guerrero.attack = 9
	guerrero.armor = 2
	guerrero.attack_range_raw = 850
	guerrero.attack_cooldown_ticks = 30
	guerrero.sight_raw = 6500
	guerrero.bonus_vs = {&"asedio": 25, &"civil": 15}
	_units[guerrero.id] = guerrero

	var arquero := UnitDef.new()
	arquero.id = &"arquero"
	arquero.display_name = "Arquero"
	arquero.cost = {&"wood": 45, &"gold": 15}
	arquero.build_ticks = 320
	arquero.hp = 55
	arquero.speed_raw = 2300
	arquero.radius_raw = 280
	arquero.population_cost = 1
	arquero.category = &"arquero"
	arquero.attack = 7
	arquero.armor = 0
	arquero.attack_range_raw = 4800
	arquero.attack_cooldown_ticks = 38
	arquero.projectile_speed_raw = 9000
	arquero.sight_raw = 7500
	arquero.bonus_vs = {&"infanteria": 30}
	_units[arquero.id] = arquero

	var lancero := UnitDef.new()
	lancero.id = &"lancero"
	lancero.display_name = "Lancero"
	lancero.cost = {&"food": 45, &"wood": 30}
	lancero.build_ticks = 280
	lancero.hp = 75
	lancero.speed_raw = 2450
	lancero.radius_raw = 300
	lancero.population_cost = 1
	lancero.category = &"infanteria"
	lancero.attack = 7
	lancero.armor = 1
	lancero.attack_range_raw = 950
	lancero.attack_cooldown_ticks = 32
	lancero.sight_raw = 6200
	lancero.bonus_vs = {&"caballeria": 40}
	_units[lancero.id] = lancero


static func _define_buildings() -> void:
	var centro := BuildingDef.new()
	centro.id = &"centro_urbano"
	centro.display_name = "Centro urbano"
	centro.cost = {&"wood": 275, &"stone": 100}
	centro.build_ticks = 1200
	centro.hp = 1500
	centro.footprint = 4
	centro.drop_off_kinds = [&"food", &"wood", &"stone", &"gold"]
	centro.trains = [&"aldeano", &"explorador", &"guerrero", &"arquero", &"lancero"]
	centro.population_provided = 10
	centro.radius_raw = 1400
	_buildings[centro.id] = centro

	var casa := BuildingDef.new()
	casa.id = &"casa"
	casa.display_name = "Casa"
	casa.cost = {&"wood": 30}
	casa.build_ticks = 300
	casa.hp = 300
	casa.footprint = 2
	casa.population_provided = 10
	casa.radius_raw = 700
	_buildings[casa.id] = casa


static func _define_eras() -> void:
	var era_1 := EraDef.new()
	era_1.index = 1
	era_1.display_name = "Paleolítico"
	era_1.power_building_name = "Hogar Comunal"
	era_1.required_building = &"centro_urbano"
	era_1.advance_cost = {&"food": 800, &"wood": 250}
	era_1.advance_ticks = 1200
	_eras[1] = era_1

	var era_2 := EraDef.new()
	era_2.index = 2
	era_2.display_name = "Neolítico"
	era_2.power_building_name = "Casa Comunal de Adobe"
	era_2.required_building = &"centro_urbano"
	era_2.advance_cost = {&"food": 1200, &"wood": 400, &"gold": 200}
	era_2.advance_ticks = 1800
	_eras[2] = era_2

	var era_3 := EraDef.new()
	era_3.index = 3
	era_3.display_name = "Edad del Cobre y Bronce"
	era_3.power_building_name = "Palacio de Adobe y Piedra"
	era_3.required_building = &"centro_urbano"
	era_3.advance_cost = {&"food": 1800, &"wood": 600, &"gold": 400, &"knowledge": 200}
	era_3.advance_ticks = 2400
	_eras[3] = era_3

	var era_4 := EraDef.new()
	era_4.index = 4
	era_4.display_name = "Edad del Hierro"
	era_4.power_building_name = "Fortaleza de Piedra"
	era_4.required_building = &"centro_urbano"
	era_4.advance_cost = {&"food": 2400, &"wood": 800, &"gold": 600, &"knowledge": 400}
	era_4.advance_ticks = 3000
	_eras[4] = era_4

	var era_5 := EraDef.new()
	era_5.index = 5
	era_5.display_name = "Antigüedad Clásica"
	era_5.power_building_name = "Foro o Acrópolis"
	era_5.required_building = &"centro_urbano"
	era_5.advance_cost = {&"food": 3000, &"wood": 1000, &"gold": 800, &"knowledge": 600, &"faith": 300}
	era_5.advance_ticks = 3600
	_eras[5] = era_5

	var era_6 := EraDef.new()
	era_6.index = 6
	era_6.display_name = "Alta Edad Media"
	era_6.power_building_name = "Castillo"
	era_6.required_building = &"centro_urbano"
	era_6.advance_cost = {&"food": 3800, &"wood": 1200, &"gold": 1000, &"knowledge": 800, &"faith": 400}
	era_6.advance_ticks = 4200
	_eras[6] = era_6

	var era_7 := EraDef.new()
	era_7.index = 7
	era_7.display_name = "Baja Edad Media"
	era_7.power_building_name = "Ciudadela"
	era_7.required_building = &"centro_urbano"
	era_7.advance_cost = {&"food": 4500, &"wood": 1500, &"gold": 1200, &"knowledge": 900, &"faith": 400}
	era_7.advance_ticks = 4800
	_eras[7] = era_7

	var era_8 := EraDef.new()
	era_8.index = 8
	era_8.display_name = "Renacimiento"
	era_8.power_building_name = "Palacio Renacentista"
	era_8.required_building = &"centro_urbano"
	era_8.advance_cost = {&"food": 5500, &"wood": 1800, &"gold": 1500, &"knowledge": 1000, &"faith": 500, &"energy": 200}
	era_8.advance_ticks = 5400
	_eras[8] = era_8

	var era_9 := EraDef.new()
	era_9.index = 9
	era_9.display_name = "Ilustración y Revolución Científica"
	era_9.power_building_name = "Casa de Gobierno"
	era_9.required_building = &"centro_urbano"
	era_9.advance_cost = {&"food": 6500, &"wood": 2200, &"gold": 1800, &"knowledge": 1200, &"faith": 700, &"energy": 500}
	era_9.advance_ticks = 6000
	_eras[9] = era_9

	var era_10 := EraDef.new()
	era_10.index = 10
	era_10.display_name = "Revolución Industrial"
	era_10.power_building_name = "Fábrica"
	era_10.required_building = &"centro_urbano"
	era_10.advance_cost = {&"food": 7500, &"wood": 2500, &"gold": 2000, &"knowledge": 1500, &"faith": 800, &"energy": 700}
	era_10.advance_ticks = 6600
	_eras[10] = era_10

	var era_11 := EraDef.new()
	era_11.index = 11
	era_11.display_name = "Era Imperial y Victoriana"
	era_11.power_building_name = "Palacio Imperial"
	era_11.required_building = &"centro_urbano"
	era_11.advance_cost = {&"food": 9000, &"wood": 3000, &"gold": 2500, &"knowledge": 1800, &"faith": 1000, &"energy": 900, &"fuel": 400}
	era_11.advance_ticks = 7200
	_eras[11] = era_11

	var era_12 := EraDef.new()
	era_12.index = 12
	era_12.display_name = "Guerras Mundiales"
	era_12.power_building_name = "Cuartel General"
	era_12.required_building = &"centro_urbano"
	era_12.advance_cost = {&"food": 10500, &"wood": 3500, &"gold": 3000, &"knowledge": 2200, &"faith": 1200, &"energy": 1100, &"fuel": 600, &"data": 300}
	era_12.advance_ticks = 7800
	_eras[12] = era_12

	var era_13 := EraDef.new()
	era_13.index = 13
	era_13.display_name = "Era Nuclear y Guerra Fría"
	era_13.power_building_name = "Centro de Comando"
	era_13.required_building = &"centro_urbano"
	era_13.advance_cost = {&"food": 12000, &"wood": 4000, &"gold": 3500, &"knowledge": 2600, &"faith": 1400, &"energy": 1300, &"fuel": 800, &"data": 500}
	era_13.advance_ticks = 8400
	_eras[13] = era_13

	var era_14 := EraDef.new()
	era_14.index = 14
	era_14.display_name = "Era de la Información"
	era_14.power_building_name = "Campus Tecnológico"
	era_14.required_building = &"centro_urbano"
	era_14.advance_cost = {&"food": 14000, &"wood": 4500, &"gold": 4000, &"knowledge": 3000, &"faith": 1600, &"energy": 1500, &"fuel": 1000, &"data": 700}
	era_14.advance_ticks = 9000
	_eras[14] = era_14

	var era_15 := EraDef.new()
	era_15.index = 15
	era_15.display_name = "Era Contemporánea"
	era_15.power_building_name = "Centro de Operaciones Integrado"
	era_15.required_building = &"centro_urbano"
	era_15.advance_cost = {}
	era_15.advance_ticks = 0
	_eras[15] = era_15


static func _define_techs() -> void:
	var tech_fuego_controlado := TechDef.new()
	tech_fuego_controlado.id = &"fuego_controlado"
	tech_fuego_controlado.display_name = "Fuego controlado"
	tech_fuego_controlado.era = 1
	tech_fuego_controlado.cost = {&"food": 40, &"wood": 20, &"gold": 10}
	tech_fuego_controlado.research_ticks = 340
	tech_fuego_controlado.effects = [{&"kind": &"gather", &"target": &"food", &"add": 0, &"percent": 10}]
	_techs[tech_fuego_controlado.id] = tech_fuego_controlado

	var tech_silex_tallado := TechDef.new()
	tech_silex_tallado.id = &"silex_tallado"
	tech_silex_tallado.display_name = "Sílex tallado"
	tech_silex_tallado.era = 1
	tech_silex_tallado.cost = {&"food": 40, &"wood": 20, &"gold": 10}
	tech_silex_tallado.research_ticks = 340
	tech_silex_tallado.requires = [&"fuego_controlado"]
	tech_silex_tallado.effects = [{&"kind": &"unit_attack", &"target": &"infanteria", &"add": 1, &"percent": 0}]
	_techs[tech_silex_tallado.id] = tech_silex_tallado

	var tech_agricultura := TechDef.new()
	tech_agricultura.id = &"agricultura"
	tech_agricultura.display_name = "Agricultura"
	tech_agricultura.era = 2
	tech_agricultura.cost = {&"food": 80, &"wood": 40, &"gold": 20}
	tech_agricultura.research_ticks = 380
	tech_agricultura.requires = [&"fuego_controlado"]
	tech_agricultura.effects = [{&"kind": &"gather", &"target": &"food", &"add": 0, &"percent": 15}]
	_techs[tech_agricultura.id] = tech_agricultura

	var tech_tejido := TechDef.new()
	tech_tejido.id = &"tejido"
	tech_tejido.display_name = "Tejido"
	tech_tejido.era = 2
	tech_tejido.cost = {&"food": 80, &"wood": 40, &"gold": 20}
	tech_tejido.research_ticks = 380
	tech_tejido.requires = [&"agricultura"]
	tech_tejido.effects = [{&"kind": &"unit_armor", &"target": &"any", &"add": 1, &"percent": 0}]
	_techs[tech_tejido.id] = tech_tejido

	var tech_fundicion_cobre := TechDef.new()
	tech_fundicion_cobre.id = &"fundicion_cobre"
	tech_fundicion_cobre.display_name = "Fundición de cobre"
	tech_fundicion_cobre.era = 3
	tech_fundicion_cobre.cost = {&"food": 120, &"wood": 60, &"gold": 30}
	tech_fundicion_cobre.research_ticks = 420
	tech_fundicion_cobre.requires = [&"silex_tallado"]
	tech_fundicion_cobre.effects = [{&"kind": &"unit_attack", &"target": &"infanteria", &"add": 1, &"percent": 0}]
	_techs[tech_fundicion_cobre.id] = tech_fundicion_cobre

	var tech_rueda := TechDef.new()
	tech_rueda.id = &"rueda"
	tech_rueda.display_name = "Rueda"
	tech_rueda.era = 3
	tech_rueda.cost = {&"food": 120, &"wood": 60, &"gold": 30}
	tech_rueda.research_ticks = 420
	tech_rueda.requires = [&"fundicion_cobre"]
	tech_rueda.effects = [{&"kind": &"gather", &"target": &"any", &"add": 0, &"percent": 5}]
	_techs[tech_rueda.id] = tech_rueda

	var tech_metalurgia_hierro := TechDef.new()
	tech_metalurgia_hierro.id = &"metalurgia_hierro"
	tech_metalurgia_hierro.display_name = "Metalurgia del hierro"
	tech_metalurgia_hierro.era = 4
	tech_metalurgia_hierro.cost = {&"food": 160, &"wood": 80, &"gold": 40, &"knowledge": 100}
	tech_metalurgia_hierro.research_ticks = 460
	tech_metalurgia_hierro.requires = [&"fundicion_cobre"]
	tech_metalurgia_hierro.effects = [{&"kind": &"unit_attack", &"target": &"infanteria", &"add": 2, &"percent": 0}]
	_techs[tech_metalurgia_hierro.id] = tech_metalurgia_hierro

	var tech_escritura := TechDef.new()
	tech_escritura.id = &"escritura"
	tech_escritura.display_name = "Escritura"
	tech_escritura.era = 4
	tech_escritura.cost = {&"food": 160, &"wood": 80, &"gold": 40, &"knowledge": 100}
	tech_escritura.research_ticks = 460
	tech_escritura.requires = [&"metalurgia_hierro"]
	tech_escritura.effects = [{&"kind": &"gather", &"target": &"any", &"add": 0, &"percent": 5}]
	_techs[tech_escritura.id] = tech_escritura

	var tech_ingenieria := TechDef.new()
	tech_ingenieria.id = &"ingenieria"
	tech_ingenieria.display_name = "Ingeniería"
	tech_ingenieria.era = 5
	tech_ingenieria.cost = {&"food": 200, &"wood": 100, &"gold": 50, &"knowledge": 125}
	tech_ingenieria.research_ticks = 500
	tech_ingenieria.requires = [&"metalurgia_hierro"]
	tech_ingenieria.effects = [{&"kind": &"unit_armor", &"target": &"any", &"add": 1, &"percent": 0}]
	_techs[tech_ingenieria.id] = tech_ingenieria

	var tech_tacticas_asedio := TechDef.new()
	tech_tacticas_asedio.id = &"tacticas_asedio"
	tech_tacticas_asedio.display_name = "Tácticas de asedio"
	tech_tacticas_asedio.era = 5
	tech_tacticas_asedio.cost = {&"food": 200, &"wood": 100, &"gold": 50, &"knowledge": 125}
	tech_tacticas_asedio.research_ticks = 500
	tech_tacticas_asedio.requires = [&"ingenieria"]
	tech_tacticas_asedio.effects = [{&"kind": &"unit_attack", &"target": &"asedio", &"add": 2, &"percent": 0}]
	_techs[tech_tacticas_asedio.id] = tech_tacticas_asedio

	var tech_arco_longo := TechDef.new()
	tech_arco_longo.id = &"arco_longo"
	tech_arco_longo.display_name = "Arco largo"
	tech_arco_longo.era = 6
	tech_arco_longo.cost = {&"food": 240, &"wood": 120, &"gold": 60, &"knowledge": 150}
	tech_arco_longo.research_ticks = 540
	tech_arco_longo.requires = [&"tejido"]
	tech_arco_longo.effects = [{&"kind": &"unit_attack", &"target": &"arquero", &"add": 2, &"percent": 0}]
	_techs[tech_arco_longo.id] = tech_arco_longo

	var tech_feudos := TechDef.new()
	tech_feudos.id = &"feudos"
	tech_feudos.display_name = "Feudos"
	tech_feudos.era = 6
	tech_feudos.cost = {&"food": 240, &"wood": 120, &"gold": 60, &"knowledge": 150}
	tech_feudos.research_ticks = 540
	tech_feudos.requires = [&"arco_longo"]
	tech_feudos.effects = [{&"kind": &"gather", &"target": &"food", &"add": 0, &"percent": 10}]
	_techs[tech_feudos.id] = tech_feudos

	var tech_placas := TechDef.new()
	tech_placas.id = &"placas"
	tech_placas.display_name = "Armadura de placas"
	tech_placas.era = 7
	tech_placas.cost = {&"food": 280, &"wood": 140, &"gold": 70, &"knowledge": 175}
	tech_placas.research_ticks = 580
	tech_placas.requires = [&"ingenieria"]
	tech_placas.effects = [{&"kind": &"unit_armor", &"target": &"caballeria", &"add": 2, &"percent": 0}]
	_techs[tech_placas.id] = tech_placas

	var tech_ballesta := TechDef.new()
	tech_ballesta.id = &"ballesta"
	tech_ballesta.display_name = "Ballesta"
	tech_ballesta.era = 7
	tech_ballesta.cost = {&"food": 280, &"wood": 140, &"gold": 70, &"knowledge": 175}
	tech_ballesta.research_ticks = 580
	tech_ballesta.requires = [&"arco_longo"]
	tech_ballesta.effects = [{&"kind": &"unit_attack", &"target": &"arquero", &"add": 2, &"percent": 0}]
	_techs[tech_ballesta.id] = tech_ballesta

	var tech_polvora := TechDef.new()
	tech_polvora.id = &"polvora"
	tech_polvora.display_name = "Pólvora"
	tech_polvora.era = 8
	tech_polvora.cost = {&"food": 320, &"wood": 160, &"gold": 80, &"knowledge": 200}
	tech_polvora.research_ticks = 620
	tech_polvora.requires = [&"tacticas_asedio"]
	tech_polvora.effects = [{&"kind": &"unit_attack", &"target": &"asedio", &"add": 3, &"percent": 0}]
	_techs[tech_polvora.id] = tech_polvora

	var tech_imprenta := TechDef.new()
	tech_imprenta.id = &"imprenta"
	tech_imprenta.display_name = "Imprenta"
	tech_imprenta.era = 8
	tech_imprenta.cost = {&"food": 320, &"wood": 160, &"gold": 80, &"knowledge": 200}
	tech_imprenta.research_ticks = 620
	tech_imprenta.requires = [&"escritura"]
	tech_imprenta.effects = [{&"kind": &"gather", &"target": &"any", &"add": 0, &"percent": 5}]
	_techs[tech_imprenta.id] = tech_imprenta

	var tech_tactica_lineal := TechDef.new()
	tech_tactica_lineal.id = &"tactica_lineal"
	tech_tactica_lineal.display_name = "Táctica lineal"
	tech_tactica_lineal.era = 9
	tech_tactica_lineal.cost = {&"food": 360, &"wood": 180, &"gold": 90, &"knowledge": 225}
	tech_tactica_lineal.research_ticks = 660
	tech_tactica_lineal.requires = [&"placas"]
	tech_tactica_lineal.effects = [{&"kind": &"unit_attack", &"target": &"infanteria", &"add": 1, &"percent": 0}]
	_techs[tech_tactica_lineal.id] = tech_tactica_lineal

	var tech_academia := TechDef.new()
	tech_academia.id = &"academia"
	tech_academia.display_name = "Academia"
	tech_academia.era = 9
	tech_academia.cost = {&"food": 360, &"wood": 180, &"gold": 90, &"knowledge": 225}
	tech_academia.research_ticks = 660
	tech_academia.requires = [&"imprenta"]
	tech_academia.effects = [{&"kind": &"gather", &"target": &"any", &"add": 0, &"percent": 5}]
	_techs[tech_academia.id] = tech_academia

	var tech_acero := TechDef.new()
	tech_acero.id = &"acero"
	tech_acero.display_name = "Acero"
	tech_acero.era = 10
	tech_acero.cost = {&"food": 400, &"wood": 200, &"gold": 100, &"knowledge": 250}
	tech_acero.research_ticks = 700
	tech_acero.requires = [&"tactica_lineal"]
	tech_acero.effects = [{&"kind": &"unit_attack", &"target": &"infanteria", &"add": 2, &"percent": 0}]
	_techs[tech_acero.id] = tech_acero

	var tech_ferrocarril := TechDef.new()
	tech_ferrocarril.id = &"ferrocarril"
	tech_ferrocarril.display_name = "Ferrocarril"
	tech_ferrocarril.era = 10
	tech_ferrocarril.cost = {&"food": 400, &"wood": 200, &"gold": 100, &"knowledge": 250}
	tech_ferrocarril.research_ticks = 700
	tech_ferrocarril.requires = [&"academia"]
	tech_ferrocarril.effects = [{&"kind": &"gather", &"target": &"any", &"add": 0, &"percent": 8}]
	_techs[tech_ferrocarril.id] = tech_ferrocarril

	var tech_rifles := TechDef.new()
	tech_rifles.id = &"rifles"
	tech_rifles.display_name = "Rifles de repetición"
	tech_rifles.era = 11
	tech_rifles.cost = {&"food": 440, &"wood": 220, &"gold": 110, &"knowledge": 275}
	tech_rifles.research_ticks = 740
	tech_rifles.requires = [&"acero"]
	tech_rifles.effects = [{&"kind": &"unit_attack", &"target": &"infanteria", &"add": 3, &"percent": 0}]
	_techs[tech_rifles.id] = tech_rifles

	var tech_medicina := TechDef.new()
	tech_medicina.id = &"medicina"
	tech_medicina.display_name = "Medicina moderna"
	tech_medicina.era = 11
	tech_medicina.cost = {&"food": 440, &"wood": 220, &"gold": 110, &"knowledge": 275}
	tech_medicina.research_ticks = 740
	tech_medicina.requires = [&"ferrocarril"]
	tech_medicina.effects = [{&"kind": &"unit_armor", &"target": &"any", &"add": 1, &"percent": 0}]
	_techs[tech_medicina.id] = tech_medicina

	var tech_blindaje := TechDef.new()
	tech_blindaje.id = &"blindaje"
	tech_blindaje.display_name = "Blindaje"
	tech_blindaje.era = 12
	tech_blindaje.cost = {&"food": 480, &"wood": 240, &"gold": 120, &"knowledge": 300}
	tech_blindaje.research_ticks = 780
	tech_blindaje.requires = [&"rifles"]
	tech_blindaje.effects = [{&"kind": &"unit_armor", &"target": &"caballeria", &"add": 2, &"percent": 0}]
	_techs[tech_blindaje.id] = tech_blindaje

	var tech_aviacion := TechDef.new()
	tech_aviacion.id = &"aviacion"
	tech_aviacion.display_name = "Aviación"
	tech_aviacion.era = 12
	tech_aviacion.cost = {&"food": 480, &"wood": 240, &"gold": 120, &"knowledge": 300}
	tech_aviacion.research_ticks = 780
	tech_aviacion.requires = [&"medicina"]
	tech_aviacion.effects = [{&"kind": &"unit_attack", &"target": &"any", &"add": 2, &"percent": 0}]
	_techs[tech_aviacion.id] = tech_aviacion

	var tech_computacion := TechDef.new()
	tech_computacion.id = &"computacion"
	tech_computacion.display_name = "Computación"
	tech_computacion.era = 13
	tech_computacion.cost = {&"food": 520, &"wood": 260, &"gold": 130, &"knowledge": 325}
	tech_computacion.research_ticks = 820
	tech_computacion.requires = [&"ferrocarril"]
	tech_computacion.effects = [{&"kind": &"gather", &"target": &"any", &"add": 0, &"percent": 8}]
	_techs[tech_computacion.id] = tech_computacion

	var tech_doctrina := TechDef.new()
	tech_doctrina.id = &"doctrina"
	tech_doctrina.display_name = "Doctrina de disuasión"
	tech_doctrina.era = 13
	tech_doctrina.cost = {&"food": 520, &"wood": 260, &"gold": 130, &"knowledge": 325}
	tech_doctrina.research_ticks = 820
	tech_doctrina.requires = [&"aviacion"]
	tech_doctrina.effects = [{&"kind": &"unit_attack", &"target": &"asedio", &"add": 4, &"percent": 0}]
	_techs[tech_doctrina.id] = tech_doctrina

	var tech_internet := TechDef.new()
	tech_internet.id = &"internet"
	tech_internet.display_name = "Internet"
	tech_internet.era = 14
	tech_internet.cost = {&"food": 560, &"wood": 280, &"gold": 140, &"knowledge": 350}
	tech_internet.research_ticks = 860
	tech_internet.requires = [&"computacion"]
	tech_internet.effects = [{&"kind": &"gather", &"target": &"any", &"add": 0, &"percent": 10}]
	_techs[tech_internet.id] = tech_internet

	var tech_municiones := TechDef.new()
	tech_municiones.id = &"municiones"
	tech_municiones.display_name = "Municiones guiadas"
	tech_municiones.era = 14
	tech_municiones.cost = {&"food": 560, &"wood": 280, &"gold": 140, &"knowledge": 350}
	tech_municiones.research_ticks = 860
	tech_municiones.requires = [&"doctrina"]
	tech_municiones.effects = [{&"kind": &"unit_attack", &"target": &"arquero", &"add": 3, &"percent": 0}]
	_techs[tech_municiones.id] = tech_municiones

	var tech_ia_aplicada := TechDef.new()
	tech_ia_aplicada.id = &"ia_aplicada"
	tech_ia_aplicada.display_name = "Inteligencia artificial aplicada"
	tech_ia_aplicada.era = 15
	tech_ia_aplicada.cost = {&"food": 600, &"wood": 300, &"gold": 150, &"knowledge": 375}
	tech_ia_aplicada.research_ticks = 900
	tech_ia_aplicada.requires = [&"internet"]
	tech_ia_aplicada.effects = [{&"kind": &"gather", &"target": &"any", &"add": 0, &"percent": 10}]
	_techs[tech_ia_aplicada.id] = tech_ia_aplicada

	var tech_drones := TechDef.new()
	tech_drones.id = &"drones"
	tech_drones.display_name = "Drones autónomos"
	tech_drones.era = 15
	tech_drones.cost = {&"food": 600, &"wood": 300, &"gold": 150, &"knowledge": 375}
	tech_drones.research_ticks = 900
	tech_drones.requires = [&"municiones"]
	tech_drones.effects = [{&"kind": &"unit_attack", &"target": &"any", &"add": 3, &"percent": 0}]
	_techs[tech_drones.id] = tech_drones
