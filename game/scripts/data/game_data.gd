class_name GameData
extends RefCounted

## Registro de datos del juego. Todo lo que define una unidad o un edificio
## vive aquí, no repartido por el código. Los datos se validan al cargar.

static var _units: Dictionary = {}
static var _buildings: Dictionary = {}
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
	return errors


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_define_units()
	_define_buildings()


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
