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
	_units[explorador.id] = explorador


static func _define_buildings() -> void:
	var centro := BuildingDef.new()
	centro.id = &"centro_urbano"
	centro.display_name = "Centro urbano"
	centro.cost = {&"wood": 275, &"stone": 100}
	centro.build_ticks = 1200
	centro.hp = 1500
	centro.footprint = 4
	centro.drop_off_kinds = [&"food", &"wood", &"stone", &"gold"]
	centro.trains = [&"aldeano", &"explorador"]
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
