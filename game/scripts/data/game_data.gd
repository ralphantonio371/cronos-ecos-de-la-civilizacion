class_name GameData
extends RefCounted

## Registro de datos del juego. Todo lo que define una unidad o un edificio
## vive aquí, no repartido por el código. Los datos se validan al cargar.

static var _units: Dictionary = {}
static var _buildings: Dictionary = {}
static var _eras: Dictionary = {}
static var _techs: Dictionary = {}
static var _civilizations: Dictionary = {}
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


static func civilizations() -> Dictionary:
	_ensure_loaded()
	return _civilizations


static func civilization(civ_id: StringName) -> CivilizationDef:
	_ensure_loaded()
	return _civilizations.get(civ_id, null)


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
	var civ_ids: Array = _civilizations.keys()
	var unit_ids_2: Array = _units.keys()
	for civ_id: StringName in civ_ids:
		var civ_def: CivilizationDef = _civilizations[civ_id]
		errors.append_array(civ_def.validate(unit_ids_2, building_ids, tech_ids))
	return errors


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_define_units()
	_define_buildings()
	_define_eras()
	_define_techs()
	_define_civilizations()
	# Unidades del diseño que aún no tienen definición a mano (antes que edificios,
	# porque los edificios las referencian en su lista de entrenamiento).
	UnitCatalog.register(_units)
	# Al final: los edificios ya definidos a mano conservan su versión.
	BuildingCatalog.register(_buildings)
	# Variantes navales y aéreas de civilización: van después del catálogo porque
	# necesitan sus unidades genéricas y los edificios que las entrenan.
	_define_naval_civ_units()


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
	# Carbón y petróleo son recursos del mapa (docs/02): el aldeano los extrae igual que
	# el resto. La IA solo los pide cuando tiene la central o la refinería.
	aldeano.gather_kinds = [&"food", &"wood", &"stone", &"gold", &"coal", &"oil"]
	# Recolección: 12 ticks por unidad y 12 de carga dan un ritmo que permite
	# llegar a las eras altas dentro de una partida normal (antes 20 y 10, que
	# dejaban la economía estancada).
	aldeano.gather_ticks_per_unit = 12
	aldeano.carry_capacity = 12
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
	# Dispara flechas (docs/02). Valores provisionales: ataque 3, alcance de 6 celdas.
	centro.attack = 3
	centro.attack_range_raw = 6000
	centro.attack_cooldown_ticks = 40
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


static func _make_civ_unit(
	civ_id: StringName,
	unit_id: StringName,
	display_name: String,
	category: StringName,
	attack_add: int,
	hp_percent: int,
	cost_percent: int
) -> UnitDef:
	## Plantilla de unidad única: parte de un arquetipo de su categoría y
	## aplica los ajustes de la civilización. Los valores son de partida y se
	## recalibran con el marco de balance en una fase posterior.
	var def := UnitDef.new()
	def.id = unit_id
	def.display_name = display_name
	def.category = category
	def.civilization = civ_id
	def.population_cost = 1
	def.radius_raw = 300
	match category:
		&"arquero":
			def.cost = {&"wood": 45, &"gold": 15}
			def.build_ticks = 300
			def.hp = 60
			def.speed_raw = 2400
			def.attack = 8
			def.armor = 0
			def.attack_range_raw = 4800
			def.attack_cooldown_ticks = 38
			def.projectile_speed_raw = 9000
			def.sight_raw = 7500
		&"caballeria":
			def.cost = {&"food": 80, &"gold": 30}
			def.build_ticks = 340
			def.hp = 120
			def.speed_raw = 3200
			def.attack = 12
			def.armor = 1
			def.attack_range_raw = 900
			def.attack_cooldown_ticks = 30
			def.sight_raw = 8000
		&"asedio":
			def.cost = {&"wood": 120, &"gold": 60}
			def.build_ticks = 420
			def.hp = 150
			def.speed_raw = 1600
			def.attack = 25
			def.armor = 0
			def.attack_range_raw = 3500
			def.attack_cooldown_ticks = 60
			def.projectile_speed_raw = 7000
			def.sight_raw = 6000
		&"civil":
			def.cost = {&"food": 50}
			def.build_ticks = 240
			def.hp = 40
			def.speed_raw = 2600
			def.attack = 3
			def.attack_range_raw = 800
			def.attack_cooldown_ticks = 40
			def.sight_raw = 6000
		_:
			def.cost = {&"food": 60, &"wood": 20}
			def.build_ticks = 280
			def.hp = 100
			def.speed_raw = 2500
			def.attack = 10
			def.armor = 2
			def.attack_range_raw = 950
			def.attack_cooldown_ticks = 30
			def.sight_raw = 6500
	def.attack += attack_add
	if hp_percent > 0:
		def.hp = def.hp * (100 + hp_percent) / 100
	if cost_percent > 0:
		var adjusted := {}
		for key: StringName in def.cost.keys():
			adjusted[key] = maxi(1, int(def.cost[key]) * (100 + cost_percent) / 100)
		def.cost = adjusted
	return def


static func _define_naval_civ_units() -> void:
	## Unidades navales y aéreas de civilización (docs/03). Cada una es una variante
	## de una unidad genérica del mismo dominio, con los ajustes de su rasgo. Las
	## cifras son de partida, como las de las unidades terrestres de civilización.
	var variants: Array = [
		# civilización, id, nombre, base genérica, era, ajustes, edificio que la entrena
		[&"griegos", &"griegos_trirreme_ateniense", "Trirreme ateniense", &"galera", 4,
			{&"speed": 20, &"range_cells": 1}, &"carena"],
		[&"cartagineses", &"cartagineses_quinquerreme", "Quinquerreme", &"galera", 4,
			{&"range_cells": 2, &"capacity": 8}, &"carena"],
		[&"bizantinos", &"bizantinos_dromon_de_fuego_griego", "Dromon de fuego griego", &"dromon", 6,
			{&"burn": 4, &"burn_naval_only": true}, &"carena"],
		[&"vikingos", &"vikingos_drakar", "Drakar", &"carraca", 6,
			{&"speed": 30, &"capacity": 12}, &"vikingos_astillero_vikingo"],
		[&"arabes", &"arabes_dhow_incendiario", "Dhow incendiario", &"dromon", 6,
			{&"burn": 4}, &"carena"],
		[&"coreanos", &"coreanos_tortuga", "Tortuga", &"carraca", 8,
			{&"hp": 50, &"capacity": 0}, &"puerto"],
		[&"espanoles", &"espanoles_galeon_de_manila", "Galeón de Manila", &"galeon", 9,
			{&"capacity_percent": 30}, &"puerto"],
		[&"britanicos", &"britanicos_acorazado_dreadnought", "Acorazado Dreadnought", &"acorazado", 11,
			{&"attack": 30, &"cost_percent": 50}, &"academia_naval"],
		[&"estadounidenses", &"estadounidenses_bombardero_b17", "Bombardero B-17", &"bombardero", 12,
			{&"building_bonus": 30}, &"base_aerea_moderna"],
		# Lleva 4 aeronaves como base (como un helicóptero) y +50 % de capacidad.
		[&"estadounidenses", &"estadounidenses_portaaviones", "Portaaviones", &"acorazado", 13,
			{&"attack": -100, &"capacity": 6, &"cargo_domain": &"aereo"}, &"puerto_moderno"],
		[&"estadounidenses", &"estadounidenses_caza_furtivo", "Caza furtivo", &"caza_furtivo", 14,
			{&"hp": 30}, &"base_aerea_moderna"],
	]
	for variant: Array in variants:
		_add_civ_variant(
			variant[0], variant[1], variant[2], variant[3], variant[4], variant[5], variant[6]
		)


static func _add_civ_variant(
	civ_id: StringName,
	unit_id: StringName,
	display_name: String,
	base_id: StringName,
	era: int,
	mods: Dictionary,
	trainer_id: StringName
) -> void:
	## Copia las estadísticas de la unidad genérica y aplica los ajustes. Los
	## porcentajes son enteros sobre el valor de la base; el redondeo es hacia cero.
	var base: UnitDef = _units.get(base_id, null)
	if base == null:
		push_error("GameData: la base %s de %s no existe" % [base_id, unit_id])
		return
	var def := UnitDef.new()
	def.id = unit_id
	def.display_name = display_name
	def.civilization = civ_id
	def.era = era
	def.category = base.category
	def.domain = base.domain
	def.population_cost = base.population_cost
	def.radius_raw = base.radius_raw
	def.cost = base.cost.duplicate()
	def.build_ticks = base.build_ticks
	def.hp = base.hp
	def.speed_raw = base.speed_raw
	def.attack = base.attack
	def.armor = base.armor
	def.attack_range_raw = base.attack_range_raw
	def.attack_cooldown_ticks = base.attack_cooldown_ticks
	def.projectile_speed_raw = base.projectile_speed_raw
	def.sight_raw = base.sight_raw
	def.bonus_vs = base.bonus_vs.duplicate()
	def.capacity = base.capacity
	def.cargo_domain = base.cargo_domain
	def.fuel_upkeep = base.fuel_upkeep
	def.hp = def.hp * (100 + int(mods.get(&"hp", 0))) / 100
	def.speed_raw = def.speed_raw * (100 + int(mods.get(&"speed", 0))) / 100
	def.attack = def.attack * (100 + int(mods.get(&"attack", 0))) / 100
	def.attack_range_raw += int(mods.get(&"range_cells", 0)) * MapDef.CELL_SIZE_RAW
	if mods.has(&"capacity"):
		def.capacity = int(mods[&"capacity"])
	def.capacity = def.capacity * (100 + int(mods.get(&"capacity_percent", 0))) / 100
	if mods.has(&"cargo_domain"):
		def.cargo_domain = mods[&"cargo_domain"]
	var cost_percent := int(mods.get(&"cost_percent", 0))
	if cost_percent != 0:
		for key: StringName in def.cost.keys():
			def.cost[key] = maxi(1, int(def.cost[key]) * (100 + cost_percent) / 100)
	if mods.has(&"building_bonus"):
		def.bonus_vs[&"edificio"] = int(def.bonus_vs.get(&"edificio", 0)) + int(mods[&"building_bonus"])
	def.burn_damage = int(mods.get(&"burn", 0))
	def.burn_naval_only = bool(mods.get(&"burn_naval_only", false))
	_units[unit_id] = def
	var trainer: BuildingDef = _buildings.get(trainer_id, null)
	if trainer != null and not trainer.trains.has(unit_id):
		trainer.trains.append(unit_id)
	var civ: CivilizationDef = _civilizations.get(civ_id, null)
	if civ != null and not civ.unique_units.has(unit_id):
		civ.unique_units.append(unit_id)


static func _make_civ_building(
	civ_id: StringName,
	building_id: StringName,
	display_name: String,
	footprint: int
) -> BuildingDef:
	## Edificio único con función declarada en el anexo B. Queda registrado y
	## validado; su construcción entra cuando exista colocación de edificios.
	var def := BuildingDef.new()
	def.id = building_id
	def.display_name = display_name
	def.cost = {&"wood": 200, &"stone": 150}
	def.build_ticks = 900
	def.hp = 900
	def.footprint = footprint
	def.radius_raw = 1000
	def.sight_raw = 7000
	def.population_provided = 0
	def.civilization = civ_id
	return def


static func _define_civilizations() -> void:
	var egipcios_unit := _make_civ_unit(&"egipcios", &"egipcios_arquero_del_nilo", "Arquero del Nilo", &"arquero", 2, 15, 20)
	_units[egipcios_unit.id] = egipcios_unit
	var egipcios_legacy := _make_civ_unit(&"egipcios", &"egipcios_legado_guardia_de_medjay", "Guardia de Medjay", &"arquero", 5, 35, 35)
	_units[egipcios_legacy.id] = egipcios_legacy
	var egipcios_building := _make_civ_building(&"egipcios", &"egipcios_cantera_real", "Cantera real", 3)
	_buildings[egipcios_building.id] = egipcios_building
	var civ_egipcios := CivilizationDef.new()
	civ_egipcios.id = &"egipcios"
	civ_egipcios.display_name = "Egipcios"
	civ_egipcios.epithet = "Los que construyen para la eternidad"
	civ_egipcios.start_era = 2
	civ_egipcios.end_era = 5
	civ_egipcios.unique_units = [&"egipcios_arquero_del_nilo"]
	civ_egipcios.unique_buildings = [&"egipcios_cantera_real"]
	civ_egipcios.unique_techs = []
	civ_egipcios.legacy_unit = &"egipcios_legado_guardia_de_medjay"
	civ_egipcios.legacy_description = "**Unidad de élite:** Guardia de Medjay, infantería con +30 % de vida y bonus contra caballería. **Tecnología de legado:** «Eternidad de piedra», que hace que los edificios de piedra se reparen solos un 1 % por segundo fuera de combate."
	civ_egipcios.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_egipcios.special_rule = "Los egipcios pueden construir murallas de piedra en la era 2, una era antes que el resto, lo que les permite cerrar su base antes de la primera amenaza seria."
	civ_egipcios.bonuses = [
		{&"id": &"canteras_reales", &"name": "Canteras reales", &"description": "+25 % de recolección de piedra.", &"effects": [{&"kind": &"gather", &"target": &"stone", &"percent": 25}]},
		{&"id": &"manos_del_nilo", &"name": "Manos del Nilo", &"description": "las granjas junto a agua producen +20 % de comida.", &"effects": [{&"kind": &"gather", &"target": &"food", &"percent": 20}]},
		{&"id": &"leva_del_nomo", &"name": "Leva del nomo", &"description": "la infantería básica cuesta un 15 % menos.", &"effects": [{&"kind": &"unit_cost", &"target": &"infanteria", &"percent": 15}]},
	]
	_civilizations[civ_egipcios.id] = civ_egipcios

	var romanos_unit := _make_civ_unit(&"romanos", &"romanos_legionario_imperial", "Legionario imperial", &"infanteria", 2, 15, 20)
	_units[romanos_unit.id] = romanos_unit
	var romanos_legacy := _make_civ_unit(&"romanos", &"romanos_legado_pretoriano", "Pretoriano", &"infanteria", 5, 35, 35)
	_units[romanos_legacy.id] = romanos_legacy
	var romanos_building := _make_civ_building(&"romanos", &"romanos_castrum", "Castrum", 3)
	_buildings[romanos_building.id] = romanos_building
	var civ_romanos := CivilizationDef.new()
	civ_romanos.id = &"romanos"
	civ_romanos.display_name = "Romanos"
	civ_romanos.epithet = "El orden que conquistó el mundo"
	civ_romanos.start_era = 3
	civ_romanos.end_era = 5
	civ_romanos.unique_units = [&"romanos_legionario_imperial"]
	civ_romanos.unique_buildings = [&"romanos_castrum"]
	civ_romanos.unique_techs = []
	civ_romanos.legacy_unit = &"romanos_legado_pretoriano"
	civ_romanos.legacy_description = "**Unidad de élite:** Pretoriano, infantería con +25 % de vida y resistencia a la conversión. **Tecnología de legado:** «Ley romana», que reduce un 15 % el costo de todas las tecnologías de infraestructura."
	civ_romanos.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_romanos.special_rule = "Los romanos pueden construir calzadas, que modifican el terreno de forma permanente y otorgan velocidad a quien las use, incluido el enemigo. Es una ventaja con riesgo: facilitan también la invasión."
	civ_romanos.bonuses = [
		{&"id": &"legiones", &"name": "Legiones", &"description": "la infantería pesada cuesta un 10 % menos y se entrena un 15 % más rápido.", &"effects": [{&"kind": &"unit_cost", &"target": &"infanteria", &"percent": 10}]},
		{&"id": &"calzadas", &"name": "Calzadas", &"description": "las unidades se mueven un 15 % más rápido sobre carreteras propias.", &"pending": true, &"effects": []},
		{&"id": &"ingenieria_militar", &"name": "Ingeniería militar", &"description": "el asedio cuesta un 20 % menos de madera.", &"effects": [{&"kind": &"unit_cost", &"target": &"asedio", &"percent": 20}]},
	]
	_civilizations[civ_romanos.id] = civ_romanos

	var griegos_unit := _make_civ_unit(&"griegos", &"griegos_falangita_de_elite", "Falangita de élite", &"infanteria", 2, 15, 20)
	_units[griegos_unit.id] = griegos_unit
	var griegos_legacy := _make_civ_unit(&"griegos", &"griegos_legado_companero_a_caballo", "Companero a caballo", &"infanteria", 5, 35, 35)
	_units[griegos_legacy.id] = griegos_legacy
	var griegos_building := _make_civ_building(&"griegos", &"griegos_acropolis", "Acrópolis", 3)
	_buildings[griegos_building.id] = griegos_building
	var civ_griegos := CivilizationDef.new()
	civ_griegos.id = &"griegos"
	civ_griegos.display_name = "Griegos"
	civ_griegos.epithet = "La razón en formación"
	civ_griegos.start_era = 3
	civ_griegos.end_era = 5
	civ_griegos.unique_units = [&"griegos_falangita_de_elite"]
	civ_griegos.unique_buildings = [&"griegos_acropolis"]
	civ_griegos.unique_techs = []
	civ_griegos.legacy_unit = &"griegos_legado_companero_a_caballo"
	civ_griegos.legacy_description = "**Unidad de élite:** Companero a caballo, caballería pesada con +20 % de ataque. **Tecnología de legado:** «Paideia», que otorga +20 % de experiencia a todas las unidades."
	civ_griegos.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_griegos.special_rule = "La falange griega es devastadora de frente y muy vulnerable por los flancos y a los arqueros: recibe un 25 % más de daño si es atacada por la retaguardia. Es una civilización de posicionamiento, no de maniobra."
	civ_griegos.bonuses = [
		{&"id": &"falange", &"name": "Falange", &"description": "los soldados con escudo reciben +2 de armadura cuerpo a cuerpo cuando están en formación y adyacentes.", &"effects": [{&"kind": &"unit_armor", &"target": &"any", &"add": 2}]},
		{&"id": &"filosofia", &"name": "Filosofía", &"description": "las tecnologías cuestan un 15 % menos de conocimiento.", &"effects": [{&"kind": &"unit_cost", &"target": &"any", &"percent": 15}]},
		{&"id": &"academias", &"name": "Academias", &"description": "las academias generan un 20 % más de conocimiento.", &"pending": true, &"effects": []},
	]
	_civilizations[civ_griegos.id] = civ_griegos

	var persas_unit := _make_civ_unit(&"persas", &"persas_inmortal", "Inmortal", &"infanteria", 2, 15, 20)
	_units[persas_unit.id] = persas_unit
	var persas_legacy := _make_civ_unit(&"persas", &"persas_legado_guardia_inmortal_real", "Guardia Inmortal Real", &"infanteria", 5, 35, 35)
	_units[persas_legacy.id] = persas_legacy
	var persas_building := _make_civ_building(&"persas", &"persas_camino_real", "Camino real", 1)
	_buildings[persas_building.id] = persas_building
	var civ_persas := CivilizationDef.new()
	civ_persas.id = &"persas"
	civ_persas.display_name = "Persas"
	civ_persas.epithet = "El camino real"
	civ_persas.start_era = 3
	civ_persas.end_era = 5
	civ_persas.unique_units = [&"persas_inmortal"]
	civ_persas.unique_buildings = [&"persas_camino_real"]
	civ_persas.unique_techs = []
	civ_persas.legacy_unit = &"persas_legado_guardia_inmortal_real"
	civ_persas.legacy_description = "**Unidad de élite:** Guardia Inmortal Real, infantería con regeneración y +20 % de vida. **Tecnología de legado:** «Tesoro del rey», que convierte el 5 % del oro gastado en conocimiento."
	civ_persas.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_persas.special_rule = "Los persas obtienen oro pasivo de las rutas comerciales aunque no las controlen, siempre que existan mercados aliados en el mapa. Su economía es la más líquida de la antigüedad, pero dependen de proteger esas rutas."
	civ_persas.bonuses = [
		{&"id": &"camino_real", &"name": "Camino real", &"description": "+20 % de oro de las rutas comerciales.", &"pending": true, &"effects": []},
		{&"id": &"caballeria_real", &"name": "Caballería real", &"description": "la caballería cuesta un 15 % menos de oro.", &"effects": [{&"kind": &"unit_cost", &"target": &"caballeria", &"percent": 15}]},
		{&"id": &"arqueros_de_la_inmortal", &"name": "Arqueros de la inmortal", &"description": "los arqueros tienen +10 % de velocidad de ataque.", &"effects": [{&"kind": &"attack_speed", &"target": &"arquero", &"percent": 10}]},
	]
	_civilizations[civ_persas.id] = civ_persas

	var cartagineses_unit := _make_civ_unit(&"cartagineses", &"cartagineses_elefante_de_guerra_cartagines", "Elefante de guerra cartaginés", &"caballeria", 2, 15, 20)
	_units[cartagineses_unit.id] = cartagineses_unit
	var cartagineses_legacy := _make_civ_unit(&"cartagineses", &"cartagineses_legado_elefante_blindado", "Elefante blindado", &"caballeria", 5, 35, 35)
	_units[cartagineses_legacy.id] = cartagineses_legacy
	var cartagineses_building := _make_civ_building(&"cartagineses", &"cartagineses_cothon", "Cothon", 3)
	_buildings[cartagineses_building.id] = cartagineses_building
	var civ_cartagineses := CivilizationDef.new()
	civ_cartagineses.id = &"cartagineses"
	civ_cartagineses.display_name = "Cartagineses"
	civ_cartagineses.epithet = "Señores del mar interior"
	civ_cartagineses.start_era = 3
	civ_cartagineses.end_era = 5
	civ_cartagineses.unique_units = [&"cartagineses_elefante_de_guerra_cartagines"]
	civ_cartagineses.unique_buildings = [&"cartagineses_cothon"]
	civ_cartagineses.unique_techs = []
	civ_cartagineses.legacy_unit = &"cartagineses_legado_elefante_blindado"
	civ_cartagineses.legacy_description = "**Unidad de élite:** Elefante blindado, con +30 % de vida y armadura. **Tecnología de legado:** «Rutas de Aníbal», que otorga oro por cada unidad enemiga destruida."
	civ_cartagineses.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_cartagineses.special_rule = "Los cartagineses pueden construir puertos en la era 3, antes que nadie, y sus unidades navales pueden transportar más tropas. En mapas sin agua pierden su ventaja principal: es una civilización de mapa, no universal."
	civ_cartagineses.bonuses = [
		{&"id": &"astilleros_de_tiro", &"name": "Astilleros de Tiro", &"description": "los buques cuestan un 20 % menos de madera.", &"effects": [{&"kind": &"unit_cost", &"target": &"any", &"percent": 20}]},
		{&"id": &"comercio_maritimo", &"name": "Comercio marítimo", &"description": "cada unidad desembarcada desde un transporte naval da 10 de oro.", &"effects": [{&"kind": &"naval_gold", &"target": &"any", &"add": 10}]},
		{&"id": &"elefantes", &"name": "Elefantes", &"description": "los elefantes cuestan un 15 % menos.", &"effects": [{&"kind": &"unit_cost", &"target": &"any", &"percent": 15}]},
	]
	_civilizations[civ_cartagineses.id] = civ_cartagineses

	var chinos_unit := _make_civ_unit(&"chinos", &"chinos_arbalista_de_repeticion", "Arbalista de repetición", &"asedio", 2, 15, 20)
	_units[chinos_unit.id] = chinos_unit
	var chinos_legacy := _make_civ_unit(&"chinos", &"chinos_legado_guardian_del_legado", "Guardián del legado", &"asedio", 5, 35, 35)
	_units[chinos_legacy.id] = chinos_legacy
	var chinos_building := _make_civ_building(&"chinos", &"chinos_gran_muralla", "Gran Muralla", 2)
	_buildings[chinos_building.id] = chinos_building
	var civ_chinos := CivilizationDef.new()
	civ_chinos.id = &"chinos"
	civ_chinos.display_name = "Chinos"
	civ_chinos.epithet = "El centro del mundo"
	civ_chinos.start_era = 2
	civ_chinos.end_era = 15
	civ_chinos.unique_units = [&"chinos_arbalista_de_repeticion"]
	civ_chinos.unique_buildings = [&"chinos_gran_muralla"]
	civ_chinos.unique_techs = []
	civ_chinos.legacy_unit = &"chinos_legado_guardian_del_legado"
	civ_chinos.legacy_description = "No aplica: los chinos llegan a la era 15. Su equivalente es la tecnología de era 15 «Mandato del Cielo», que otorga +15 % a todas las producciones."
	civ_chinos.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_chinos.special_rule = "Los chinos pueden construir murallas desde la era 3 y mejorarlas con guarnición desde la era 4. Su curva es lenta al principio y dominante al final: es la civilización que más se beneficia de partidas largas."
	civ_chinos.bonuses = [
		{&"id": &"mano_de_obra", &"name": "Mano de obra", &"description": "los aldeanos cuestan un 10 % menos y se entrenan un 15 % más rápido.", &"effects": [{&"kind": &"unit_cost", &"target": &"civil", &"percent": 10}]},
		{&"id": &"polvora_temprana", &"name": "Pólvora temprana", &"description": "desbloquea arcabuces y cañones una era antes.", &"pending": true, &"effects": []},
		{&"id": &"murallas", &"name": "Murallas", &"description": "las murallas tienen +25 % de vida.", &"effects": [{&"kind": &"unit_hp", &"target": &"any", &"percent": 25}]},
	]
	_civilizations[civ_chinos.id] = civ_chinos

	var indios_unit := _make_civ_unit(&"indios", &"indios_elefante_arquero", "Elefante arquero", &"caballeria", 2, 15, 20)
	_units[indios_unit.id] = indios_unit
	var indios_legacy := _make_civ_unit(&"indios", &"indios_legado_guardian_del_legado", "Guardián del legado", &"caballeria", 5, 35, 35)
	_units[indios_legacy.id] = indios_legacy
	var indios_building := _make_civ_building(&"indios", &"indios_fuerte_de_elefantes", "Fuerte de elefantes", 3)
	_buildings[indios_building.id] = indios_building
	var civ_indios := CivilizationDef.new()
	civ_indios.id = &"indios"
	civ_indios.display_name = "Indios"
	civ_indios.epithet = "El subcontinente de mil reinos"
	civ_indios.start_era = 2
	civ_indios.end_era = 15
	civ_indios.unique_units = [&"indios_elefante_arquero"]
	civ_indios.unique_buildings = [&"indios_fuerte_de_elefantes"]
	civ_indios.unique_techs = []
	civ_indios.legacy_unit = &"indios_legado_guardian_del_legado"
	civ_indios.legacy_description = "No aplica: llegan a la era 15. Su tecnología de era 15 «Economía del conocimiento» otorga +20 % de datos y conocimiento."
	civ_indios.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_indios.special_rule = "Los indios pueden mantener una población un 10 % superior al límite estándar, lo que les permite absorber bajas mejor que nadie. Su debilidad es la velocidad: sus ejércitos son lentos y difíciles de reagrupar."
	civ_indios.bonuses = [
		{&"id": &"especias", &"name": "Especias", &"description": "+20 % de oro de mercado y rutas.", &"pending": true, &"effects": []},
		{&"id": &"demografia", &"name": "Demografía", &"description": "+1 de población por casa desde la era 3.", &"pending": true, &"effects": []},
		{&"id": &"elefantes", &"name": "Elefantes", &"description": "los elefantes cuestan un 10 % menos y tienen +10 % de vida.", &"effects": [{&"kind": &"unit_hp", &"target": &"any", &"percent": 10}, {&"kind": &"unit_cost", &"target": &"any", &"percent": 10}]},
	]
	_civilizations[civ_indios.id] = civ_indios

	var mayas_unit := _make_civ_unit(&"mayas", &"mayas_arquero_maya", "Arquero maya", &"arquero", 2, 15, 20)
	_units[mayas_unit.id] = mayas_unit
	var mayas_legacy := _make_civ_unit(&"mayas", &"mayas_legado_guerrero_aguila", "Guerrero Águila", &"arquero", 5, 35, 35)
	_units[mayas_legacy.id] = mayas_legacy
	var mayas_building := _make_civ_building(&"mayas", &"mayas_piramide_escalonada", "Pirámide escalonada", 3)
	_buildings[mayas_building.id] = mayas_building
	var civ_mayas := CivilizationDef.new()
	civ_mayas.id = &"mayas"
	civ_mayas.display_name = "Mayas"
	civ_mayas.epithet = "Los astrónomos de la selva"
	civ_mayas.start_era = 1
	civ_mayas.end_era = 7
	civ_mayas.unique_units = [&"mayas_arquero_maya"]
	civ_mayas.unique_buildings = [&"mayas_piramide_escalonada"]
	civ_mayas.unique_techs = []
	civ_mayas.legacy_unit = &"mayas_legado_guerrero_aguila"
	civ_mayas.legacy_description = "**Unidad de élite:** Guerrero Águila, infantería con +30 % de daño contra arqueros y capacidad de detectar unidades ocultas. **Tecnología de legado:** «Cuenta larga», que otorga +25 % de conocimiento y un 10 % de probabilidad de investigación instantánea en tecnologías de era 4 o inferior."
	civ_mayas.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_mayas.special_rule = "Los mayas no pueden usar caballería, ganado ni vehículos de tracción animal en ninguna era. Su árbol tecnológico bloquea esas ramas por completo. A cambio, su infantería y arquería son las más eficientes por costo de toda la primera mitad del juego."
	civ_mayas.bonuses = [
		{&"id": &"agricultura_de_milpa", &"name": "Agricultura de milpa", &"description": "+25 % de comida de granjas, pero las granjas se agotan un 15 % más rápido.", &"effects": [{&"kind": &"gather", &"target": &"food", &"percent": 25}]},
		{&"id": &"sin_ganado", &"name": "Sin ganado", &"description": "no puede construir corrales ni establos; compensa con +20 % de recolección de arbustos.", &"pending": true, &"effects": []},
		{&"id": &"arqueros_de_selva", &"name": "Arqueros de selva", &"description": "los arqueros tienen +15 % de velocidad y +10 % de daño en bosque.", &"effects": [{&"kind": &"unit_speed", &"target": &"arquero", &"percent": 15}]},
	]
	_civilizations[civ_mayas.id] = civ_mayas

	var aztecas_unit := _make_civ_unit(&"aztecas", &"aztecas_guerrero_aguila", "Guerrero águila", &"infanteria", 2, 15, 20)
	_units[aztecas_unit.id] = aztecas_unit
	var aztecas_legacy := _make_civ_unit(&"aztecas", &"aztecas_legado_caballero_aguila", "Caballero Águila", &"infanteria", 5, 35, 35)
	_units[aztecas_legacy.id] = aztecas_legacy
	var aztecas_building := _make_civ_building(&"aztecas", &"aztecas_templo_mayor", "Templo mayor", 3)
	_buildings[aztecas_building.id] = aztecas_building
	var civ_aztecas := CivilizationDef.new()
	civ_aztecas.id = &"aztecas"
	civ_aztecas.display_name = "Aztecas"
	civ_aztecas.epithet = "El pueblo del sol"
	civ_aztecas.start_era = 5
	civ_aztecas.end_era = 8
	civ_aztecas.unique_units = [&"aztecas_guerrero_aguila"]
	civ_aztecas.unique_buildings = [&"aztecas_templo_mayor"]
	civ_aztecas.unique_techs = []
	civ_aztecas.legacy_unit = &"aztecas_legado_caballero_aguila"
	civ_aztecas.legacy_description = "**Unidad de élite:** Caballero Águila, infantería con +35 % de daño y capacidad de cargar. **Tecnología de legado:** «Ofrenda al sol», que duplica los recursos obtenidos por muerte enemiga."
	civ_aztecas.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_aztecas.special_rule = "Los aztecas ganan recursos al matar y no pueden construir establos ni cuarteles de caballería. Su economía depende del conflicto: una partida sin combate los empobrece. Es la civilización más agresiva por diseño."
	civ_aztecas.bonuses = [
		{&"id": &"sacrificio", &"name": "Sacrificio", &"description": "cada unidad enemiga muerta otorga 5 de oro y 5 de fe.", &"pending": true, &"effects": []},
		{&"id": &"guerreros_aguila_y_jaguar", &"name": "Guerreros águila y jaguar", &"description": "la infantería de élite cuesta un 15 % menos.", &"effects": [{&"kind": &"unit_cost", &"target": &"infanteria", &"percent": 15}]},
		{&"id": &"educacion_obligatoria", &"name": "Educación obligatoria", &"description": "+15 % de conocimiento.", &"effects": [{&"kind": &"research_speed", &"target": &"any", &"percent": 15}]},
	]
	_civilizations[civ_aztecas.id] = civ_aztecas

	var incas_unit := _make_civ_unit(&"incas", &"incas_corredor_chasqui", "Corredor chasqui", &"caballeria", 2, 15, 20)
	_units[incas_unit.id] = incas_unit
	var incas_legacy := _make_civ_unit(&"incas", &"incas_legado_guardia_del_sapa_inca", "Guardia del Sapa Inca", &"caballeria", 5, 35, 35)
	_units[incas_legacy.id] = incas_legacy
	var incas_building := _make_civ_building(&"incas", &"incas_tambo", "Tambo", 3)
	_buildings[incas_building.id] = incas_building
	var civ_incas := CivilizationDef.new()
	civ_incas.id = &"incas"
	civ_incas.display_name = "Incas"
	civ_incas.epithet = "El imperio de las alturas"
	civ_incas.start_era = 5
	civ_incas.end_era = 8
	civ_incas.unique_units = [&"incas_corredor_chasqui"]
	civ_incas.unique_buildings = [&"incas_tambo"]
	civ_incas.unique_techs = []
	civ_incas.legacy_unit = &"incas_legado_guardia_del_sapa_inca"
	civ_incas.legacy_description = "**Unidad de élite:** Guardia del Sapa Inca, infantería con +30 % de vida y aura de moral. **Tecnología de legado:** «Red de caminos», que otorga +25 % de velocidad a todas las unidades y +10 % de comercio."
	civ_incas.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_incas.special_rule = "Los incas obtienen ventajas en terreno elevado y penalizaciones en llanuras: sus unidades tienen -10 % de velocidad en terreno abierto. Su dominio es el mapa montañoso, y su debilidad, la estepa."
	civ_incas.bonuses = [
		{&"id": &"mita", &"name": "Mita", &"description": "los edificios cuestan un 15 % menos de piedra.", &"effects": [{&"kind": &"unit_cost", &"target": &"any", &"percent": 15}]},
		{&"id": &"caminos_del_inca", &"name": "Caminos del inca", &"description": "las unidades se mueven un 20 % más rápido en terreno elevado.", &"pending": true, &"effects": []},
		{&"id": &"qollqa", &"name": "Qollqa", &"description": "los almacenes tienen +50 % de capacidad.", &"pending": true, &"effects": []},
	]
	_civilizations[civ_incas.id] = civ_incas

	var mongoles_unit := _make_civ_unit(&"mongoles", &"mongoles_arquero_a_caballo_mongol", "Arquero a caballo mongol", &"caballeria", 2, 15, 20)
	_units[mongoles_unit.id] = mongoles_unit
	var mongoles_legacy := _make_civ_unit(&"mongoles", &"mongoles_legado_khan_de_la_horda", "Khan de la Horda", &"caballeria", 5, 35, 35)
	_units[mongoles_legacy.id] = mongoles_legacy
	var mongoles_building := _make_civ_building(&"mongoles", &"mongoles_campamento_nomada", "Campamento nómada", 3)
	_buildings[mongoles_building.id] = mongoles_building
	var civ_mongoles := CivilizationDef.new()
	civ_mongoles.id = &"mongoles"
	civ_mongoles.display_name = "Mongoles"
	civ_mongoles.epithet = "La tempestad de la estepa"
	civ_mongoles.start_era = 6
	civ_mongoles.end_era = 8
	civ_mongoles.unique_units = [&"mongoles_arquero_a_caballo_mongol"]
	civ_mongoles.unique_buildings = [&"mongoles_campamento_nomada"]
	civ_mongoles.unique_techs = []
	civ_mongoles.legacy_unit = &"mongoles_legado_khan_de_la_horda"
	civ_mongoles.legacy_description = "**Unidad de élite:** Khan de la Horda, caballería con +30 % de ataque y aura de velocidad. **Tecnología de legado:** «Yassa», que otorga +20 % de velocidad de ataque a toda la caballería."
	civ_mongoles.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_mongoles.special_rule = "Los mongoles no pueden construir murallas ni torres de piedra, lo que los obliga a una defensa móvil. A cambio, su caballería es la más rápida y su economía de saqueo recompensa la agresión constante. Son la civilización con mayor movilidad estratégica del juego."
	civ_mongoles.bonuses = [
		{&"id": &"jinetes_de_la_estepa", &"name": "Jinetes de la estepa", &"description": "la caballería se mueve un 25 % más rápido fuera del territorio propio.", &"pending": true, &"effects": []},
		{&"id": &"saqueo", &"name": "Saqueo", &"description": "destruir edificios enemigos otorga oro y comida.", &"pending": true, &"effects": []},
		{&"id": &"sin_murallas_de_piedra", &"name": "Sin murallas de piedra", &"description": "no puede construir murallas ni torres de piedra.", &"pending": true, &"effects": []},
	]
	_civilizations[civ_mongoles.id] = civ_mongoles

	var bizantinos_unit := _make_civ_unit(&"bizantinos", &"bizantinos_catafracto_bizantino", "Catafracto bizantino", &"caballeria", 2, 15, 20)
	_units[bizantinos_unit.id] = bizantinos_unit
	var bizantinos_legacy := _make_civ_unit(&"bizantinos", &"bizantinos_legado_guardia_de_constantino", "Guardia de Constantino", &"caballeria", 5, 35, 35)
	_units[bizantinos_legacy.id] = bizantinos_legacy
	var bizantinos_building := _make_civ_building(&"bizantinos", &"bizantinos_muralla_de_tres_capas", "Muralla de tres capas", 2)
	_buildings[bizantinos_building.id] = bizantinos_building
	var civ_bizantinos := CivilizationDef.new()
	civ_bizantinos.id = &"bizantinos"
	civ_bizantinos.display_name = "Bizantinos"
	civ_bizantinos.epithet = "El fuego que no se apaga"
	civ_bizantinos.start_era = 5
	civ_bizantinos.end_era = 8
	civ_bizantinos.unique_units = [&"bizantinos_catafracto_bizantino"]
	civ_bizantinos.unique_buildings = [&"bizantinos_muralla_de_tres_capas"]
	# Docs/03: «Fuego griego refinado» (era 7), +30 % de quemadura. Solo la investiga
	# su civilización (TechDef.civilization).
	var bizantinos_tech := TechDef.new()
	bizantinos_tech.id = &"bizantinos_fuego_griego_refinado"
	bizantinos_tech.display_name = "Fuego griego refinado"
	bizantinos_tech.era = 7
	bizantinos_tech.cost = {&"food": 280, &"wood": 140, &"gold": 70, &"knowledge": 175}
	bizantinos_tech.research_ticks = 580
	bizantinos_tech.civilization = &"bizantinos"
	bizantinos_tech.effects = [{&"kind": &"burn", &"target": &"any", &"percent": 30}]
	_techs[bizantinos_tech.id] = bizantinos_tech
	civ_bizantinos.unique_techs = [&"bizantinos_fuego_griego_refinado"]
	civ_bizantinos.legacy_unit = &"bizantinos_legado_guardia_de_constantino"
	civ_bizantinos.legacy_description = "**Unidad de élite:** Guardia de Constantino, infantería con +30 % de vida y resistencia a asedio. **Tecnología de legado:** «Fuego eterno», que hace que las torres y murallas quemen a los atacantes."
	civ_bizantinos.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_bizantinos.special_rule = "Los bizantinos obtienen una bonificación defensiva creciente: cada muralla y torre adicional en su base otorga un 2 % de reducción de daño a los edificios cercanos, hasta un 10 %. Son la civilización más difícil de asediar del juego medio."
	civ_bizantinos.bonuses = [
		{&"id": &"murallas_de_teodosio", &"name": "Murallas de Teodosio", &"description": "las murallas y torres tienen +30 % de vida.", &"effects": [{&"kind": &"unit_hp", &"target": &"any", &"percent": 30}]},
		{&"id": &"fuego_griego", &"name": "Fuego griego", &"description": "los buques y torres causan daño en el tiempo.", &"effects": [{&"kind": &"burn_add", &"target": &"naval", &"add": 2}, {&"kind": &"burn_add", &"target": &"torre", &"add": 2}]},
		{&"id": &"diplomacia", &"name": "Diplomacia", &"description": "las alianzas y tributos cuestan un 25 % menos.", &"effects": [{&"kind": &"unit_cost", &"target": &"any", &"percent": 25}]},
	]
	_civilizations[civ_bizantinos.id] = civ_bizantinos

	var vikingos_unit := _make_civ_unit(&"vikingos", &"vikingos_berserker", "Berserker", &"infanteria", 2, 15, 20)
	_units[vikingos_unit.id] = vikingos_unit
	var vikingos_legacy := _make_civ_unit(&"vikingos", &"vikingos_legado_jarl_del_norte", "Jarl del Norte", &"infanteria", 5, 35, 35)
	_units[vikingos_legacy.id] = vikingos_legacy
	var vikingos_building := _make_civ_building(&"vikingos", &"vikingos_astillero_vikingo", "Astillero vikingo", 3)
	# Docs/03: astillero vikingo de 5×5, era 6; produce drakares más rápido.
	vikingos_building.footprint = 5
	vikingos_building.era = 6
	vikingos_building.train_speed_percent = 30
	_buildings[vikingos_building.id] = vikingos_building
	var civ_vikingos := CivilizationDef.new()
	civ_vikingos.id = &"vikingos"
	civ_vikingos.display_name = "Vikingos"
	civ_vikingos.epithet = "Los que vienen del mar"
	civ_vikingos.start_era = 5
	civ_vikingos.end_era = 7
	civ_vikingos.unique_units = [&"vikingos_berserker"]
	civ_vikingos.unique_buildings = [&"vikingos_astillero_vikingo"]
	civ_vikingos.unique_techs = []
	civ_vikingos.legacy_unit = &"vikingos_legado_jarl_del_norte"
	civ_vikingos.legacy_description = "**Unidad de élite:** Jarl del Norte, infantería con +25 % de vida y aura de velocidad. **Tecnología de legado:** «Sangre de Yggdrasil», que hace que las unidades aliadas cercanas ganen +1 de ataque por cada enemigo muerto en radio."
	civ_vikingos.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_vikingos.special_rule = "Los vikingos obtienen recursos al saquear costas y pueden desembarcar tropas sin penalización, lo que les permite atacar donde el enemigo no espera. En mapas sin agua pierden gran parte de su identidad: es una civilización de mapa, no universal."
	civ_vikingos.bonuses = [
		{&"id": &"drakares", &"name": "Drakares", &"description": "los transportes navales son un 30 % más rápidos y llevan más tropas.", &"effects": [{&"kind": &"unit_speed", &"target": &"transporte_naval", &"percent": 30}, {&"kind": &"transport_capacity", &"target": &"transporte_naval", &"percent": 30}]},
		{&"id": &"saqueo_costero", &"name": "Saqueo costero", &"description": "destruir un edificio enemigo a 3 celdas o menos del agua otorga 20 de oro.", &"effects": [{&"kind": &"coastal_loot", &"target": &"any", &"add": 20}]},
		{&"id": &"infanteria_berserker", &"name": "Infantería berserker", &"description": "la infantería tiene +15 % de velocidad de ataque.", &"effects": [{&"kind": &"attack_speed", &"target": &"infanteria", &"percent": 15}]},
	]
	_civilizations[civ_vikingos.id] = civ_vikingos

	var arabes_unit := _make_civ_unit(&"arabes", &"arabes_jinete_arabe", "Jinete árabe", &"caballeria", 2, 15, 20)
	_units[arabes_unit.id] = arabes_unit
	var arabes_legacy := _make_civ_unit(&"arabes", &"arabes_legado_guardia_del_califa", "Guardia del Califa", &"caballeria", 5, 35, 35)
	_units[arabes_legacy.id] = arabes_legacy
	var arabes_building := _make_civ_building(&"arabes", &"arabes_casa_de_la_sabiduria", "Casa de la Sabiduría", 3)
	_buildings[arabes_building.id] = arabes_building
	var civ_arabes := CivilizationDef.new()
	civ_arabes.id = &"arabes"
	civ_arabes.display_name = "Árabes / Califato"
	civ_arabes.epithet = "La palabra y la espada"
	civ_arabes.start_era = 5
	civ_arabes.end_era = 7
	civ_arabes.unique_units = [&"arabes_jinete_arabe"]
	civ_arabes.unique_buildings = [&"arabes_casa_de_la_sabiduria"]
	civ_arabes.unique_techs = []
	civ_arabes.legacy_unit = &"arabes_legado_guardia_del_califa"
	civ_arabes.legacy_description = "**Unidad de élite:** Guardia del Califa, caballería con +30 % de ataque y aura de moral. **Tecnología de legado:** «Casa de la Sabiduría eterna», que otorga +30 % de conocimiento y reduce un 20 % el costo de tecnologías de era 7 o inferior."
	civ_arabes.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_arabes.special_rule = "Los árabes obtienen conocimiento de los mercados y bonificaciones en terreno desértico. Su economía es la más equilibrada entre oro y conocimiento, lo que les permite investigar más rápido que nadie en su rango de eras."
	civ_arabes.bonuses = [
		{&"id": &"casas_de_la_sabiduria", &"name": "Casas de la sabiduría", &"description": "+25 % de conocimiento.", &"effects": [{&"kind": &"research_speed", &"target": &"any", &"percent": 25}]},
		{&"id": &"rutas_del_desierto", &"name": "Rutas del desierto", &"description": "+20 % de oro de comercio terrestre.", &"pending": true, &"effects": []},
		{&"id": &"caballeria_ligera", &"name": "Caballería ligera", &"description": "la caballería ligera cuesta un 15 % menos.", &"effects": [{&"kind": &"unit_cost", &"target": &"caballeria", &"percent": 15}]},
	]
	_civilizations[civ_arabes.id] = civ_arabes

	var otomanos_unit := _make_civ_unit(&"otomanos", &"otomanos_bombarda_otomana", "Bombarda otomana", &"asedio", 2, 15, 20)
	_units[otomanos_unit.id] = otomanos_unit
	var otomanos_legacy := _make_civ_unit(&"otomanos", &"otomanos_legado_jenizaro_de_la_puerta", "Jenízaro de la Puerta", &"asedio", 5, 35, 35)
	_units[otomanos_legacy.id] = otomanos_legacy
	var otomanos_building := _make_civ_building(&"otomanos", &"otomanos_tophane", "Tophane", 3)
	_buildings[otomanos_building.id] = otomanos_building
	var civ_otomanos := CivilizationDef.new()
	civ_otomanos.id = &"otomanos"
	civ_otomanos.display_name = "Otomanos"
	civ_otomanos.epithet = "La puerta del mundo"
	civ_otomanos.start_era = 6
	civ_otomanos.end_era = 13
	civ_otomanos.unique_units = [&"otomanos_bombarda_otomana"]
	civ_otomanos.unique_buildings = [&"otomanos_tophane"]
	civ_otomanos.unique_techs = []
	civ_otomanos.legacy_unit = &"otomanos_legado_jenizaro_de_la_puerta"
	civ_otomanos.legacy_description = "**Unidad de élite:** Jenízaro de la Puerta, infantería con +35 % de daño contra edificios y +20 % de vida. **Tecnología de legado:** «Cañón del sultán», que otorga +40 % de daño de asedio contra murallas."
	civ_otomanos.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_otomanos.special_rule = "Los otomanos tienen la artillería más potente del juego desde la era 7 hasta la 12, lo que les permite romper fortificaciones que nadie más puede. Su infantería es lenta y su caballería, limitada: dependen de proteger sus cañones."
	civ_otomanos.bonuses = [
		{&"id": &"topcu", &"name": "Topçu", &"description": "la artillería de asedio cuesta un 20 % menos y hace +15 % de daño contra edificios.", &"effects": [{&"kind": &"unit_cost", &"target": &"asedio", &"percent": 20}]},
		{&"id": &"administracion", &"name": "Administración", &"description": "las unidades cuestan un 10 % menos de oro.", &"effects": [{&"kind": &"unit_cost", &"target": &"any", &"percent": 10}]},
		{&"id": &"cebecis", &"name": "Cebecis", &"description": "la infantería se entrena un 15 % más rápido.", &"pending": true, &"effects": []},
	]
	_civilizations[civ_otomanos.id] = civ_otomanos

	var japoneses_unit := _make_civ_unit(&"japoneses", &"japoneses_samurai", "Samurái", &"infanteria", 2, 15, 20)
	_units[japoneses_unit.id] = japoneses_unit
	var japoneses_legacy := _make_civ_unit(&"japoneses", &"japoneses_legado_guardian_del_legado", "Guardián del legado", &"infanteria", 5, 35, 35)
	_units[japoneses_legacy.id] = japoneses_legacy
	var japoneses_building := _make_civ_building(&"japoneses", &"japoneses_castillo_japones", "Castillo japonés", 3)
	_buildings[japoneses_building.id] = japoneses_building
	var civ_japoneses := CivilizationDef.new()
	civ_japoneses.id = &"japoneses"
	civ_japoneses.display_name = "Japoneses"
	civ_japoneses.epithet = "La disciplina del acero"
	civ_japoneses.start_era = 4
	civ_japoneses.end_era = 15
	civ_japoneses.unique_units = [&"japoneses_samurai"]
	civ_japoneses.unique_buildings = [&"japoneses_castillo_japones"]
	civ_japoneses.unique_techs = []
	civ_japoneses.legacy_unit = &"japoneses_legado_guardian_del_legado"
	civ_japoneses.legacy_description = "No aplica: llegan a la era 15. Su tecnología de era 15 «Tecnología de precisión» otorga +20 % de precisión y +10 % de producción."
	civ_japoneses.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_japoneses.special_rule = "Los japoneses tienen la infantería más fuerte del juego medio, pero su caballería y artillería son mediocres. Su economía es sólida y su curva es estable: no tienen un pico espectacular, pero tampoco un valle."
	civ_japoneses.bonuses = [
		{&"id": &"acero_tamahagane", &"name": "Acero tamahagane", &"description": "la infantería tiene +2 de ataque desde la era 6.", &"effects": [{&"kind": &"unit_attack", &"target": &"infanteria", &"add": 2}]},
		{&"id": &"disciplina", &"name": "Disciplina", &"description": "las unidades en formación reciben un 10 % menos de daño.", &"pending": true, &"effects": []},
		{&"id": &"eficiencia", &"name": "Eficiencia", &"description": "los aldeanos recolectan un 10 % más rápido.", &"pending": true, &"effects": []},
	]
	_civilizations[civ_japoneses.id] = civ_japoneses

	var coreanos_unit := _make_civ_unit(&"coreanos", &"coreanos_hwacha", "Hwacha", &"asedio", 2, 15, 20)
	_units[coreanos_unit.id] = coreanos_unit
	var coreanos_legacy := _make_civ_unit(&"coreanos", &"coreanos_legado_guardian_del_legado", "Guardián del legado", &"asedio", 5, 35, 35)
	_units[coreanos_legacy.id] = coreanos_legacy
	var coreanos_building := _make_civ_building(&"coreanos", &"coreanos_torre_de_senal", "Torre de señal", 2)
	_buildings[coreanos_building.id] = coreanos_building
	var civ_coreanos := CivilizationDef.new()
	civ_coreanos.id = &"coreanos"
	civ_coreanos.display_name = "Coreanos"
	civ_coreanos.epithet = "El reino de las torres"
	civ_coreanos.start_era = 5
	civ_coreanos.end_era = 15
	civ_coreanos.unique_units = [&"coreanos_hwacha"]
	civ_coreanos.unique_buildings = [&"coreanos_torre_de_senal"]
	civ_coreanos.unique_techs = []
	civ_coreanos.legacy_unit = &"coreanos_legado_guardian_del_legado"
	civ_coreanos.legacy_description = "No aplica: llegan a la era 15. Su tecnología de era 15 «Red de defensa integrada» otorga +25 % de alcance a torres y +10 % de producción."
	civ_coreanos.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_coreanos.special_rule = "Los coreanos obtienen una bonificación defensiva acumulativa: cada torre construida otorga +1 % de reducción de daño a los edificios en radio de 10 celdas, hasta un 10 %. Son la civilización más difícil de romper por asedio terrestre."
	civ_coreanos.bonuses = [
		{&"id": &"torres_de_senal", &"name": "Torres de señal", &"description": "las torres tienen +30 % de alcance y +20 % de vida.", &"effects": [{&"kind": &"unit_hp", &"target": &"any", &"percent": 20}]},
		{&"id": &"hwacha", &"name": "Hwacha", &"description": "desbloquea artillería de cohetes temprana.", &"pending": true, &"effects": []},
		{&"id": &"investigacion", &"name": "Investigación", &"description": "+15 % de velocidad de investigación.", &"effects": [{&"kind": &"research_speed", &"target": &"any", &"percent": 15}, {&"kind": &"unit_speed", &"target": &"any", &"percent": 15}]},
	]
	_civilizations[civ_coreanos.id] = civ_coreanos

	var espanoles_unit := _make_civ_unit(&"espanoles", &"espanoles_conquistador", "Conquistador", &"caballeria", 2, 15, 20)
	_units[espanoles_unit.id] = espanoles_unit
	var espanoles_legacy := _make_civ_unit(&"espanoles", &"espanoles_legado_guardian_del_legado", "Guardián del legado", &"caballeria", 5, 35, 35)
	_units[espanoles_legacy.id] = espanoles_legacy
	var espanoles_building := _make_civ_building(&"espanoles", &"espanoles_casa_de_contratacion", "Casa de Contratación", 3)
	_buildings[espanoles_building.id] = espanoles_building
	var civ_espanoles := CivilizationDef.new()
	civ_espanoles.id = &"espanoles"
	civ_espanoles.display_name = "Españoles"
	civ_espanoles.epithet = "El imperio donde no se pone el sol"
	civ_espanoles.start_era = 7
	civ_espanoles.end_era = 15
	civ_espanoles.unique_units = [&"espanoles_conquistador"]
	civ_espanoles.unique_buildings = [&"espanoles_casa_de_contratacion"]
	civ_espanoles.unique_techs = []
	civ_espanoles.legacy_unit = &"espanoles_legado_guardian_del_legado"
	civ_espanoles.legacy_description = "No aplica: llegan a la era 15. Su tecnología de era 15 «Logística global» otorga +20 % de velocidad de suministro y +10 % de oro."
	civ_espanoles.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_espanoles.special_rule = "Los españoles obtienen bonificaciones por operar lejos de su base, lo que los convierte en la civilización más cómoda para jugar mapas grandes y partidas con expansión. En mapas pequeños pierden parte de su ventaja."
	civ_espanoles.bonuses = [
		{&"id": &"conquistadores", &"name": "Conquistadores", &"description": "la infantería y la caballería tienen +10 % de velocidad en territorio enemigo.", &"effects": [{&"kind": &"unit_speed", &"target": &"caballeria", &"percent": 10}]},
		{&"id": &"armada", &"name": "Armada", &"description": "los buques cuestan un 15 % menos.", &"effects": [{&"kind": &"unit_cost", &"target": &"any", &"percent": 15}]},
		{&"id": &"misiones", &"name": "Misiones", &"description": "los templos y monasterios otorgan +20 % de fe y visión.", &"pending": true, &"effects": []},
	]
	_civilizations[civ_espanoles.id] = civ_espanoles

	var franceses_unit := _make_civ_unit(&"franceses", &"franceses_caballero_noble", "Caballero noble", &"caballeria", 2, 15, 20)
	_units[franceses_unit.id] = franceses_unit
	var franceses_legacy := _make_civ_unit(&"franceses", &"franceses_legado_guardian_del_legado", "Guardián del legado", &"caballeria", 5, 35, 35)
	_units[franceses_legacy.id] = franceses_legacy
	var franceses_building := _make_civ_building(&"franceses", &"franceses_academia_militar", "Academia militar", 3)
	_buildings[franceses_building.id] = franceses_building
	var civ_franceses := CivilizationDef.new()
	civ_franceses.id = &"franceses"
	civ_franceses.display_name = "Franceses"
	civ_franceses.epithet = "La caballería de Europa"
	civ_franceses.start_era = 7
	civ_franceses.end_era = 15
	civ_franceses.unique_units = [&"franceses_caballero_noble"]
	civ_franceses.unique_buildings = [&"franceses_academia_militar"]
	civ_franceses.unique_techs = []
	civ_franceses.legacy_unit = &"franceses_legado_guardian_del_legado"
	civ_franceses.legacy_description = "No aplica: llegan a la era 15. Su tecnología de era 15 «Fuerza de disuasión» otorga +20 % de daño a vehículos y aviación."
	civ_franceses.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_franceses.special_rule = "Los franceses tienen la mejor caballería pesada del juego medio y una producción militar muy rápida, pero su economía es media. Son la civilización de la ventana de oportunidad: si no cierran la partida en su pico, sufren."
	civ_franceses.bonuses = [
		{&"id": &"caballeria_noble", &"name": "Caballería noble", &"description": "la caballería pesada cuesta un 15 % menos y tiene +10 % de vida.", &"effects": [{&"kind": &"unit_hp", &"target": &"caballeria", &"percent": 10}, {&"kind": &"unit_cost", &"target": &"caballeria", &"percent": 15}]},
		{&"id": &"artilleria", &"name": "Artillería", &"description": "la artillería cuesta un 15 % menos.", &"effects": [{&"kind": &"unit_cost", &"target": &"asedio", &"percent": 15}]},
		{&"id": &"levee_en_masse", &"name": "Levée en masse", &"description": "la infantería se entrena un 20 % más rápido.", &"pending": true, &"effects": []},
	]
	_civilizations[civ_franceses.id] = civ_franceses

	var britanicos_unit := _make_civ_unit(&"britanicos", &"britanicos_arquero_de_arco_largo", "Arquero de arco largo", &"arquero", 2, 15, 20)
	_units[britanicos_unit.id] = britanicos_unit
	var britanicos_legacy := _make_civ_unit(&"britanicos", &"britanicos_legado_guardian_del_legado", "Guardián del legado", &"arquero", 5, 35, 35)
	_units[britanicos_legacy.id] = britanicos_legacy
	var britanicos_building := _make_civ_building(&"britanicos", &"britanicos_torre_de_senales", "Torre de señales", 3)
	_buildings[britanicos_building.id] = britanicos_building
	var civ_britanicos := CivilizationDef.new()
	civ_britanicos.id = &"britanicos"
	civ_britanicos.display_name = "Británicos"
	civ_britanicos.epithet = "La flecha y la niebla"
	civ_britanicos.start_era = 6
	civ_britanicos.end_era = 15
	civ_britanicos.unique_units = [&"britanicos_arquero_de_arco_largo"]
	civ_britanicos.unique_buildings = [&"britanicos_torre_de_senales"]
	civ_britanicos.unique_techs = []
	civ_britanicos.legacy_unit = &"britanicos_legado_guardian_del_legado"
	civ_britanicos.legacy_description = "No aplica: llegan a la era 15. Su tecnología de era 15 «Vigilancia global» otorga visión de todo el mapa durante 30 segundos cada 5 minutos."
	civ_britanicos.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_britanicos.special_rule = "Los británicos obtienen visión compartida gratuita de todos los aliados desde la era 11, lo que les da una ventaja de información enorme en partidas en equipo. Su infantería es media; su fuerza está en arqueros, marina y aviación."
	civ_britanicos.bonuses = [
		{&"id": &"arco_largo", &"name": "Arco largo", &"description": "los arqueros tienen +2 de alcance desde la era 7.", &"pending": true, &"effects": []},
		{&"id": &"marina", &"name": "Marina", &"description": "los buques tienen +20 % de vida y cuestan un 10 % menos.", &"effects": [{&"kind": &"unit_hp", &"target": &"any", &"percent": 20}, {&"kind": &"unit_cost", &"target": &"any", &"percent": 10}]},
		{&"id": &"vision", &"name": "Visión", &"description": "+20 % de visión de todas las unidades desde la era 8.", &"effects": [{&"kind": &"vision", &"target": &"any", &"percent": 20}]},
	]
	_civilizations[civ_britanicos.id] = civ_britanicos

	var alemanes_unit := _make_civ_unit(&"alemanes", &"alemanes_landsknecht", "Landsknecht", &"infanteria", 2, 15, 20)
	_units[alemanes_unit.id] = alemanes_unit
	var alemanes_legacy := _make_civ_unit(&"alemanes", &"alemanes_legado_guardian_del_legado", "Guardián del legado", &"infanteria", 5, 35, 35)
	_units[alemanes_legacy.id] = alemanes_legacy
	var alemanes_building := _make_civ_building(&"alemanes", &"alemanes_complejo_industrial", "Complejo industrial", 3)
	_buildings[alemanes_building.id] = alemanes_building
	var civ_alemanes := CivilizationDef.new()
	civ_alemanes.id = &"alemanes"
	civ_alemanes.display_name = "Alemanes"
	civ_alemanes.epithet = "La máquina de guerra"
	civ_alemanes.start_era = 7
	civ_alemanes.end_era = 15
	civ_alemanes.unique_units = [&"alemanes_landsknecht"]
	civ_alemanes.unique_buildings = [&"alemanes_complejo_industrial"]
	civ_alemanes.unique_techs = []
	civ_alemanes.legacy_unit = &"alemanes_legado_guardian_del_legado"
	civ_alemanes.legacy_description = "No aplica: llegan a la era 15. Su tecnología de era 15 «Industria 4.0» otorga +25 % de producción militar y -15 % de costo de vehículos."
	civ_alemanes.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_alemanes.special_rule = "Los alemanes tienen la mejor producción militar de las eras 10 a 15 y los vehículos más resistentes, pero su economía temprana es media y su marina, débil. Son la civilización del late game industrial."
	civ_alemanes.bonuses = [
		{&"id": &"industria_pesada", &"name": "Industria pesada", &"description": "+15 % de producción de unidades militares desde la era 10.", &"pending": true, &"effects": []},
		{&"id": &"blindaje", &"name": "Blindaje", &"description": "los vehículos tienen +20 % de vida desde la era 12.", &"effects": [{&"kind": &"unit_hp", &"target": &"any", &"percent": 20}]},
		{&"id": &"logistica", &"name": "Logística", &"description": "las unidades consumen un 10 % menos de mantenimiento.", &"pending": true, &"effects": []},
	]
	_civilizations[civ_alemanes.id] = civ_alemanes

	var rusos_unit := _make_civ_unit(&"rusos", &"rusos_streltsi", "Streltsi", &"infanteria", 2, 15, 20)
	_units[rusos_unit.id] = rusos_unit
	var rusos_legacy := _make_civ_unit(&"rusos", &"rusos_legado_guardian_del_legado", "Guardián del legado", &"infanteria", 5, 35, 35)
	_units[rusos_legacy.id] = rusos_legacy
	var rusos_building := _make_civ_building(&"rusos", &"rusos_fortaleza_de_invierno", "Fortaleza de invierno", 3)
	_buildings[rusos_building.id] = rusos_building
	var civ_rusos := CivilizationDef.new()
	civ_rusos.id = &"rusos"
	civ_rusos.display_name = "Rusos"
	civ_rusos.epithet = "El invierno y la tierra"
	civ_rusos.start_era = 6
	civ_rusos.end_era = 15
	civ_rusos.unique_units = [&"rusos_streltsi"]
	civ_rusos.unique_buildings = [&"rusos_fortaleza_de_invierno"]
	civ_rusos.unique_techs = []
	civ_rusos.legacy_unit = &"rusos_legado_guardian_del_legado"
	civ_rusos.legacy_description = "No aplica: llegan a la era 15. Su tecnología de era 15 «Profundidad estratégica» otorga +15 % de población máxima y +10 % de producción."
	civ_rusos.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_rusos.special_rule = "Los rusos pueden superar el límite de población en un 10 % (hasta 220 con el tope en 200), lo que les permite absorber bajas y saturar. Su calidad individual es inferior: ganan por masa y por desgaste."
	civ_rusos.bonuses = [
		{&"id": &"leva", &"name": "Leva", &"description": "la infantería básica cuesta un 20 % menos.", &"effects": [{&"kind": &"unit_cost", &"target": &"infanteria", &"percent": 20}]},
		{&"id": &"invierno", &"name": "Invierno", &"description": "las unidades enemigas se mueven un 10 % más lento en territorio ruso desde la era 8.", &"pending": true, &"effects": []},
		{&"id": &"territorio", &"name": "Territorio", &"description": "los edificios cuestan un 15 % menos de madera.", &"effects": [{&"kind": &"unit_cost", &"target": &"any", &"percent": 15}]},
	]
	_civilizations[civ_rusos.id] = civ_rusos

	var estadounidenses_unit := _make_civ_unit(&"estadounidenses", &"estadounidenses_marines", "Marines", &"infanteria", 2, 15, 20)
	_units[estadounidenses_unit.id] = estadounidenses_unit
	var estadounidenses_legacy := _make_civ_unit(&"estadounidenses", &"estadounidenses_legado_guardian_del_legado", "Guardián del legado", &"infanteria", 5, 35, 35)
	_units[estadounidenses_legacy.id] = estadounidenses_legacy
	var estadounidenses_building := _make_civ_building(&"estadounidenses", &"estadounidenses_cadena_de_montaje", "Cadena de montaje", 3)
	_buildings[estadounidenses_building.id] = estadounidenses_building
	var civ_estadounidenses := CivilizationDef.new()
	civ_estadounidenses.id = &"estadounidenses"
	civ_estadounidenses.display_name = "Estadounidenses"
	civ_estadounidenses.epithet = "La fábrica del mundo"
	civ_estadounidenses.start_era = 9
	civ_estadounidenses.end_era = 15
	civ_estadounidenses.unique_units = [&"estadounidenses_marines"]
	civ_estadounidenses.unique_buildings = [&"estadounidenses_cadena_de_montaje"]
	civ_estadounidenses.unique_techs = []
	civ_estadounidenses.legacy_unit = &"estadounidenses_legado_guardian_del_legado"
	civ_estadounidenses.legacy_description = "No aplica: llegan a la era 15. Su tecnología de era 15 «Supremacía tecnológica» otorga +25 % de daño aéreo y +15 % de producción."
	civ_estadounidenses.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_estadounidenses.special_rule = "Los estadounidenses no existen antes de la era 9 y no pueden elegirse en partidas con era inicial anterior salvo con «Aparición histórica». A cambio, su economía y aviación del late game son las mejores del juego. Su infantería es buena, pero su caballería y asedio temprano no existen."
	civ_estadounidenses.bonuses = [
		{&"id": &"produccion_industrial", &"name": "Producción industrial", &"description": "+20 % de producción de unidades desde la era 10.", &"pending": true, &"effects": []},
		{&"id": &"aviacion", &"name": "Aviación", &"description": "los aviones cuestan un 20 % menos y tienen +15 % de vida.", &"effects": [{&"kind": &"unit_hp", &"target": &"any", &"percent": 15}, {&"kind": &"unit_cost", &"target": &"any", &"percent": 20}]},
		{&"id": &"economia_de_consumo", &"name": "Economía de consumo", &"description": "+20 % de oro de edificios económicos.", &"pending": true, &"effects": []},
	]
	_civilizations[civ_estadounidenses.id] = civ_estadounidenses

	var zulues_unit := _make_civ_unit(&"zulues", &"zulues_impi", "Impi", &"infanteria", 2, 15, 20)
	_units[zulues_unit.id] = zulues_unit
	var zulues_legacy := _make_civ_unit(&"zulues", &"zulues_legado_guardia_del_rey", "Guardia del Rey", &"infanteria", 5, 35, 35)
	_units[zulues_legacy.id] = zulues_legacy
	var zulues_building := _make_civ_building(&"zulues", &"zulues_kraal", "Kraal", 3)
	_buildings[zulues_building.id] = zulues_building
	var civ_zulues := CivilizationDef.new()
	civ_zulues.id = &"zulues"
	civ_zulues.display_name = "Zulúes"
	civ_zulues.epithet = "La marea de escudos"
	civ_zulues.start_era = 9
	civ_zulues.end_era = 12
	civ_zulues.unique_units = [&"zulues_impi"]
	civ_zulues.unique_buildings = [&"zulues_kraal"]
	civ_zulues.unique_techs = []
	civ_zulues.legacy_unit = &"zulues_legado_guardia_del_rey"
	civ_zulues.legacy_description = "**Unidad de élite:** Guardia del Rey, infantería con +30 % de velocidad y +25 % de daño al cargar. **Tecnología de legado:** «Cuernos del búfalo», que otorga +30 % de daño a los ataques por el flanco y la retaguardia."
	civ_zulues.legacy_effects = [
		{&"kind": &"unit_attack", &"target": &"any", &"percent": 10},
		{&"kind": &"unit_hp", &"target": &"any", &"percent": 10},
	]
	civ_zulues.special_rule = "Los zulúes no pueden construir artillería pesada ni vehículos blindados en ninguna era. Su ejército es exclusivamente de infantería y exploradores, lo que los obliga a ganar por velocidad, flanqueo y masa. Su pico es la era 11; en la era 12 sufren contra la potencia de fuego moderna."
	civ_zulues.bonuses = [
		{&"id": &"impi", &"name": "Impi", &"description": "la infantería se mueve un 20 % más rápido y cuesta un 15 % menos.", &"effects": [{&"kind": &"unit_cost", &"target": &"infanteria", &"percent": 15}]},
		{&"id": &"cuernos_del_bufalo", &"name": "Cuernos del búfalo", &"description": "las formaciones de flanqueo otorgan +20 % de daño.", &"pending": true, &"effects": []},
		{&"id": &"sin_artilleria_pesada", &"name": "Sin artillería pesada", &"description": "no puede construir fábricas de artillería ni vehículos blindados.", &"pending": true, &"effects": []},
	]
	_civilizations[civ_zulues.id] = civ_zulues

	# Todas las unidades únicas y de legado se entrenan en el centro urbano;
	# el comando de entrenamiento comprueba la civilización del jugador.
	var centro: BuildingDef = _buildings[&"centro_urbano"]
	for unit_id: StringName in [&"egipcios_arquero_del_nilo", &"egipcios_legado_guardia_de_medjay", &"romanos_legionario_imperial", &"romanos_legado_pretoriano", &"griegos_falangita_de_elite", &"griegos_legado_companero_a_caballo", &"persas_inmortal", &"persas_legado_guardia_inmortal_real", &"cartagineses_elefante_de_guerra_cartagines", &"cartagineses_legado_elefante_blindado", &"chinos_arbalista_de_repeticion", &"chinos_legado_guardian_del_legado", &"indios_elefante_arquero", &"indios_legado_guardian_del_legado", &"mayas_arquero_maya", &"mayas_legado_guerrero_aguila", &"aztecas_guerrero_aguila", &"aztecas_legado_caballero_aguila", &"incas_corredor_chasqui", &"incas_legado_guardia_del_sapa_inca", &"mongoles_arquero_a_caballo_mongol", &"mongoles_legado_khan_de_la_horda", &"bizantinos_catafracto_bizantino", &"bizantinos_legado_guardia_de_constantino", &"vikingos_berserker", &"vikingos_legado_jarl_del_norte", &"arabes_jinete_arabe", &"arabes_legado_guardia_del_califa", &"otomanos_bombarda_otomana", &"otomanos_legado_jenizaro_de_la_puerta", &"japoneses_samurai", &"japoneses_legado_guardian_del_legado", &"coreanos_hwacha", &"coreanos_legado_guardian_del_legado", &"espanoles_conquistador", &"espanoles_legado_guardian_del_legado", &"franceses_caballero_noble", &"franceses_legado_guardian_del_legado", &"britanicos_arquero_de_arco_largo", &"britanicos_legado_guardian_del_legado", &"alemanes_landsknecht", &"alemanes_legado_guardian_del_legado", &"rusos_streltsi", &"rusos_legado_guardian_del_legado", &"estadounidenses_marines", &"estadounidenses_legado_guardian_del_legado", &"zulues_impi", &"zulues_legado_guardia_del_rey"]:
		if not centro.trains.has(unit_id):
			centro.trains.append(unit_id)
