class_name CampaignData
extends RefCounted

## Datos de la campaña. Las misiones se escriben como diccionarios en GDScript,
## igual que el resto de los datos del proyecto, y se convierten a
## `CampaignMissionDef` para validarlas al cargar. Una definición inválida se
## descarta con un diagnóstico y no impide abrir el menú.

static var _loaded: bool = false
static var _missions: Array = []
static var _by_id: Dictionary = {}
static var _errors: PackedStringArray = PackedStringArray()
static var _tutorial_missions: Array = []
static var _tutorial_by_id: Dictionary = {}
static var _tutorial_errors: PackedStringArray = PackedStringArray()


static func missions() -> Array:
	_ensure_loaded()
	return _missions


static func tutorial_missions() -> Array:
	_ensure_loaded()
	return _tutorial_missions


static func mission(mission_id: StringName) -> CampaignMissionDef:
	_ensure_loaded()
	if _by_id.has(mission_id):
		return _by_id[mission_id]
	return _tutorial_by_id.get(mission_id, null)


static func errors() -> PackedStringArray:
	_ensure_loaded()
	return _errors


static func tutorial_errors() -> PackedStringArray:
	_ensure_loaded()
	return _tutorial_errors


static func validate_definitions(raw_missions: Array) -> Dictionary:
	## Valida una lista sin tocar el catálogo global. Lo usan las pruebas para
	## comprobar que los errores identifican misión y campo.
	var errors := PackedStringArray()
	var defs: Array = []
	var known_ids: Array = []
	var order_by_id: Dictionary = {}
	var seen_ids: Dictionary = {}
	var seen_orders: Dictionary = {}
	for raw: Variant in raw_missions:
		if typeof(raw) != TYPE_DICTIONARY:
			errors.append("Definición de misión que no es un diccionario")
			continue
		var definition := CampaignMissionDef.from_dict(raw as Dictionary)
		if definition.id == &"":
			errors.append("Misión sin id, campo 'id'")
			continue
		if seen_ids.has(definition.id):
			errors.append("Misión '%s', campo 'id': identificador duplicado" % definition.id)
			continue
		seen_ids[definition.id] = true
		known_ids.append(definition.id)
		order_by_id[definition.id] = definition.order
		defs.append(definition)
	for definition: CampaignMissionDef in defs:
		if seen_orders.has(definition.order):
			errors.append(
				"Misión '%s', campo 'order': orden repetido %d"
				% [definition.id, definition.order]
			)
			continue
		seen_orders[definition.order] = definition.id
	var valid: Array = []
	for definition: CampaignMissionDef in defs:
		var mission_errors := definition.validate(known_ids, order_by_id)
		if mission_errors.is_empty():
			valid.append(definition)
		else:
			errors.append_array(mission_errors)
	valid.sort_custom(func(a: CampaignMissionDef, b: CampaignMissionDef) -> bool:
		return a.order < b.order
	)
	return {&"missions": valid, &"errors": errors}


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var result := validate_definitions(raw_missions())
	_missions = result[&"missions"] as Array
	_errors = result[&"errors"] as PackedStringArray
	for mission_def: CampaignMissionDef in _missions:
		_by_id[mission_def.id] = mission_def
	for message: String in _errors:
		push_warning("Campaña: %s" % message)
	var tutorial_result := validate_definitions(raw_tutorial_missions())
	_tutorial_missions = tutorial_result[&"missions"] as Array
	_tutorial_errors = tutorial_result[&"errors"] as PackedStringArray
	for mission_def: CampaignMissionDef in _tutorial_missions:
		_tutorial_by_id[mission_def.id] = mission_def
	for message: String in _tutorial_errors:
		push_warning("Tutorial: %s" % message)


static func raw_missions() -> Array:
	return [
		{
			"id": &"primeros_pasos",
			"order": 1,
			"requires": [],
			"title_key": &"campaign.mission.primeros_pasos.title",
			"description_key": &"campaign.mission.primeros_pasos.description",
			"intro_key": &"campaign.mission.primeros_pasos.intro",
			"map_seed": 20261224,
			"map_width": 48,
			"map_height": 48,
			"players": [
				{
					"id": 1,
					"civ": &"mayas",
					"era": 1,
					"human": true,
					"start_slot": 0,
					"resources": {&"food": 100, &"wood": 80},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 800, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 600, "offset": Vector2i(-3, -3)},
						{"kind": &"wood", "amount": 600, "offset": Vector2i(-4, 2)},
						{"kind": &"gold", "amount": 200, "offset": Vector2i(4, -3)},
						{"kind": &"stone", "amount": 200, "offset": Vector2i(-2, 4)},
					],
				},
				{
					"id": 2,
					"civ": &"mayas",
					"era": 1,
					"ai": true,
					"difficulty": &"muy_facil",
					"start_slot": 3,
					"resources": {&"food": 100, &"wood": 80},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 800, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 600, "offset": Vector2i(-3, -3)},
						{"kind": &"wood", "amount": 600, "offset": Vector2i(-4, 2)},
						{"kind": &"gold", "amount": 200, "offset": Vector2i(4, -3)},
						{"kind": &"stone", "amount": 200, "offset": Vector2i(-2, 4)},
					],
				},
			],
			"objectives": [
				{
					"id": &"comida",
					"text_key": &"campaign.mission.primeros_pasos.objective.food",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"food",
						"count": 200,
					},
				},
				{
					"id": &"madera",
					"text_key": &"campaign.mission.primeros_pasos.objective.wood",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"wood",
						"count": 100,
					},
				},
				{
					"id": &"casa",
					"text_key": &"campaign.mission.primeros_pasos.objective.house",
					"required": true,
					"condition": {
						"kind": &"building_count_at_least",
						"building": &"casa",
						"count": 1,
					},
				},
				{
					"id": &"aldeanos",
					"text_key": &"campaign.mission.primeros_pasos.objective.villagers",
					"required": true,
					"condition": {
						"kind": &"unit_count_at_least",
						"unit": &"aldeano",
						"count": 5,
					},
				},
			],
			"defeat": [
				{
					"id": &"centro_perdido",
					"text_key": &"campaign.mission.primeros_pasos.defeat.center",
					"condition": {
						"kind": &"building_count_at_most",
						"building": &"centro_urbano",
						"count": 0,
					},
				},
			],
		},
		{
			"id": &"valle_de_las_cosechas",
			"order": 2,
			"requires": [&"primeros_pasos"],
			"title_key": &"campaign.mission.valle_de_las_cosechas.title",
			"description_key": &"campaign.mission.valle_de_las_cosechas.description",
			"intro_key": &"campaign.mission.valle_de_las_cosechas.intro",
			"map_seed": 20261225,
			"map_width": 56,
			"map_height": 56,
			"players": [
				{
					"id": 1,
					"civ": &"egipcios",
					"era": 2,
					"human": true,
					"start_slot": 0,
					"resources": {&"food": 200, &"wood": 150, &"stone": 50, &"gold": 30},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
						{"id": &"aldeano", "offset": Vector2i(3, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 1200, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-3, -3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-4, 2)},
						{"kind": &"gold", "amount": 400, "offset": Vector2i(4, -3)},
						{"kind": &"stone", "amount": 400, "offset": Vector2i(-2, 4)},
					],
				},
				{
					"id": 2,
					"civ": &"chinos",
					"era": 2,
					"ai": true,
					"difficulty": &"facil",
					"start_slot": 3,
					"resources": {&"food": 200, &"wood": 150},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 1200, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-3, -3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-4, 2)},
						{"kind": &"gold", "amount": 400, "offset": Vector2i(4, -3)},
						{"kind": &"stone", "amount": 400, "offset": Vector2i(-2, 4)},
					],
				},
			],
			"objectives": [
				{
					"id": &"comida",
					"text_key": &"campaign.mission.valle_de_las_cosechas.objective.food",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"food",
						"count": 350,
					},
				},
				{
					"id": &"madera",
					"text_key": &"campaign.mission.valle_de_las_cosechas.objective.wood",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"wood",
						"count": 220,
					},
				},
				{
					"id": &"casas",
					"text_key": &"campaign.mission.valle_de_las_cosechas.objective.houses",
					"required": true,
					"condition": {
						"kind": &"building_count_at_least",
						"building": &"casa",
						"count": 2,
					},
				},
				{
					"id": &"aldeanos",
					"text_key": &"campaign.mission.valle_de_las_cosechas.objective.villagers",
					"required": true,
					"condition": {
						"kind": &"unit_count_at_least",
						"unit": &"aldeano",
						"count": 6,
					},
				},
			],
			"defeat": [
				{
					"id": &"centro_perdido",
					"text_key": &"campaign.mission.valle_de_las_cosechas.defeat.center",
					"condition": {
						"kind": &"building_count_at_most",
						"building": &"centro_urbano",
						"count": 0,
					},
				},
			],
		},
		{
			"id": &"el_paso_de_las_caravanas",
			"order": 3,
			"requires": [&"valle_de_las_cosechas"],
			"title_key": &"campaign.mission.el_paso_de_las_caravanas.title",
			"description_key": &"campaign.mission.el_paso_de_las_caravanas.description",
			"intro_key": &"campaign.mission.el_paso_de_las_caravanas.intro",
			"map_seed": 20261226,
			"map_width": 64,
			"map_height": 64,
			"players": [
				{
					"id": 1,
					"civ": &"persas",
					"era": 3,
					"human": true,
					"start_slot": 0,
					"resources": {&"food": 300, &"wood": 250, &"gold": 80, &"stone": 50},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
						{"id": &"aldeano", "offset": Vector2i(3, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 1600, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 1200, "offset": Vector2i(-3, -3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-4, 2)},
						{"kind": &"gold", "amount": 600, "offset": Vector2i(4, -3)},
						{"kind": &"stone", "amount": 600, "offset": Vector2i(-2, 4)},
					],
				},
				{
					"id": 2,
					"civ": &"griegos",
					"era": 3,
					"ai": true,
					"difficulty": &"normal",
					"start_slot": 3,
					"resources": {&"food": 200, &"wood": 150},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 1200, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-3, -3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-4, 2)},
						{"kind": &"gold", "amount": 400, "offset": Vector2i(4, -3)},
						{"kind": &"stone", "amount": 400, "offset": Vector2i(-2, 4)},
					],
				},
			],
			"objectives": [
				{
					"id": &"food",
					"text_key": &"campaign.mission.el_paso_de_las_caravanas.objective.food",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"food",
						"count": 450,
					},
				},
				{
					"id": &"wood",
					"text_key": &"campaign.mission.el_paso_de_las_caravanas.objective.wood",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"wood",
						"count": 300,
					},
				},
				{
					"id": &"gold",
					"text_key": &"campaign.mission.el_paso_de_las_caravanas.objective.gold",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"gold",
						"count": 150,
					},
				},
				{
					"id": &"houses",
					"text_key": &"campaign.mission.el_paso_de_las_caravanas.objective.houses",
					"required": true,
					"condition": {
						"kind": &"building_count_at_least",
						"building": &"casa",
						"count": 2,
					},
				},
				{
					"id": &"villagers",
					"text_key": &"campaign.mission.el_paso_de_las_caravanas.objective.villagers",
					"required": true,
					"condition": {
						"kind": &"unit_count_at_least",
						"unit": &"aldeano",
						"count": 7,
					},
				},
			],
			"defeat": [
				{
					"id": &"centro_perdido",
					"text_key": &"campaign.mission.el_paso_de_las_caravanas.defeat.center",
					"condition": {
						"kind": &"building_count_at_most",
						"building": &"centro_urbano",
						"count": 0,
					},
				},
			],
		},
		{
			"id": &"las_minas_del_norte",
			"order": 4,
			"requires": [&"el_paso_de_las_caravanas"],
			"title_key": &"campaign.mission.las_minas_del_norte.title",
			"description_key": &"campaign.mission.las_minas_del_norte.description",
			"intro_key": &"campaign.mission.las_minas_del_norte.intro",
			"map_seed": 20261227,
			"map_width": 64,
			"map_height": 64,
			"players": [
				{
					"id": 1,
					"civ": &"romanos",
					"era": 4,
					"human": true,
					"start_slot": 0,
					"resources": {&"food": 400, &"wood": 300, &"gold": 80, &"stone": 100},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
						{"id": &"aldeano", "offset": Vector2i(3, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 1600, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 1200, "offset": Vector2i(-3, -3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-4, 2)},
						{"kind": &"gold", "amount": 600, "offset": Vector2i(4, -3)},
						{"kind": &"stone", "amount": 600, "offset": Vector2i(-2, 4)},
					],
				},
				{
					"id": 2,
					"civ": &"cartagineses",
					"era": 4,
					"ai": true,
					"difficulty": &"normal",
					"start_slot": 3,
					"resources": {&"food": 200, &"wood": 150},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 1200, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-3, -3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-4, 2)},
						{"kind": &"gold", "amount": 400, "offset": Vector2i(4, -3)},
						{"kind": &"stone", "amount": 400, "offset": Vector2i(-2, 4)},
					],
				},
			],
			"objectives": [
				{
					"id": &"food",
					"text_key": &"campaign.mission.las_minas_del_norte.objective.food",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"food",
						"count": 550,
					},
				},
				{
					"id": &"wood",
					"text_key": &"campaign.mission.las_minas_del_norte.objective.wood",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"wood",
						"count": 400,
					},
				},
				{
					"id": &"stone",
					"text_key": &"campaign.mission.las_minas_del_norte.objective.piedra",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"stone",
						"count": 250,
					},
				},
				{
					"id": &"houses",
					"text_key": &"campaign.mission.las_minas_del_norte.objective.houses",
					"required": true,
					"condition": {
						"kind": &"building_count_at_least",
						"building": &"casa",
						"count": 3,
					},
				},
				{
					"id": &"villagers",
					"text_key": &"campaign.mission.las_minas_del_norte.objective.villagers",
					"required": true,
					"condition": {
						"kind": &"unit_count_at_least",
						"unit": &"aldeano",
						"count": 8,
					},
				},
			],
			"defeat": [
				{
					"id": &"centro_perdido",
					"text_key": &"campaign.mission.las_minas_del_norte.defeat.center",
					"condition": {
						"kind": &"building_count_at_most",
						"building": &"centro_urbano",
						"count": 0,
					},
				},
			],
		},
		{
			"id": &"la_puerta_de_bronce",
			"order": 5,
			"requires": [&"las_minas_del_norte"],
			"title_key": &"campaign.mission.la_puerta_de_bronce.title",
			"description_key": &"campaign.mission.la_puerta_de_bronce.description",
			"intro_key": &"campaign.mission.la_puerta_de_bronce.intro",
			"map_seed": 20261228,
			"map_width": 72,
			"map_height": 72,
			"players": [
				{
					"id": 1,
					"civ": &"bizantinos",
					"era": 5,
					"human": true,
					"start_slot": 0,
					"resources": {&"food": 500, &"wood": 400, &"gold": 120, &"stone": 100},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
						{"id": &"aldeano", "offset": Vector2i(3, 3)},
						{"id": &"aldeano", "offset": Vector2i(4, 2)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 1600, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 1200, "offset": Vector2i(-3, -3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-4, 2)},
						{"kind": &"gold", "amount": 600, "offset": Vector2i(4, -3)},
						{"kind": &"stone", "amount": 600, "offset": Vector2i(-2, 4)},
					],
				},
				{
					"id": 2,
					"civ": &"arabes",
					"era": 5,
					"ai": true,
					"difficulty": &"dificil",
					"start_slot": 3,
					"resources": {&"food": 200, &"wood": 150},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 1200, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-3, -3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-4, 2)},
						{"kind": &"gold", "amount": 400, "offset": Vector2i(4, -3)},
						{"kind": &"stone", "amount": 400, "offset": Vector2i(-2, 4)},
					],
				},
			],
			"objectives": [
				{
					"id": &"food",
					"text_key": &"campaign.mission.la_puerta_de_bronce.objective.food",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"food",
						"count": 650,
					},
				},
				{
					"id": &"wood",
					"text_key": &"campaign.mission.la_puerta_de_bronce.objective.wood",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"wood",
						"count": 450,
					},
				},
				{
					"id": &"gold",
					"text_key": &"campaign.mission.la_puerta_de_bronce.objective.gold",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"gold",
						"count": 250,
					},
				},
				{
					"id": &"houses",
					"text_key": &"campaign.mission.la_puerta_de_bronce.objective.houses",
					"required": true,
					"condition": {
						"kind": &"building_count_at_least",
						"building": &"casa",
						"count": 3,
					},
				},
				{
					"id": &"villagers",
					"text_key": &"campaign.mission.la_puerta_de_bronce.objective.villagers",
					"required": true,
					"condition": {
						"kind": &"unit_count_at_least",
						"unit": &"aldeano",
						"count": 9,
					},
				},
			],
			"defeat": [
				{
					"id": &"centro_perdido",
					"text_key": &"campaign.mission.la_puerta_de_bronce.defeat.center",
					"condition": {
						"kind": &"building_count_at_most",
						"building": &"centro_urbano",
						"count": 0,
					},
				},
			],
		},
		{
			"id": &"la_ruta_de_las_especias",
			"order": 6,
			"requires": [&"la_puerta_de_bronce"],
			"title_key": &"campaign.mission.la_ruta_de_las_especias.title",
			"description_key": &"campaign.mission.la_ruta_de_las_especias.description",
			"intro_key": &"campaign.mission.la_ruta_de_las_especias.intro",
			"map_seed": 20261228,
			"map_width": 64,
			"map_height": 64,
			"players": [
				{
					"id": 1,
					"civ": &"arabes",
					"era": 6,
					"human": true,
					"start_slot": 0,
					"resources": {&"food": 300, &"wood": 250, &"gold": 80, &"stone": 50},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
						{"id": &"aldeano", "offset": Vector2i(3, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 1600, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 1200, "offset": Vector2i(-3, -3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-4, 2)},
						{"kind": &"gold", "amount": 600, "offset": Vector2i(4, -3)},
						{"kind": &"stone", "amount": 600, "offset": Vector2i(-2, 4)},
					],
				},
				{
					"id": 2,
					"civ": &"bizantinos",
					"era": 6,
					"ai": true,
					"difficulty": &"normal",
					"start_slot": 3,
					"resources": {&"food": 200, &"wood": 150},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 1200, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-3, -3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-4, 2)},
						{"kind": &"gold", "amount": 400, "offset": Vector2i(4, -3)},
						{"kind": &"stone", "amount": 400, "offset": Vector2i(-2, 4)},
					],
				},
			],
			"objectives": [
				{
					"id": &"food",
					"text_key": &"campaign.mission.la_ruta_de_las_especias.objective.food",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"food",
						"count": 450,
					},
				},
				{
					"id": &"wood",
					"text_key": &"campaign.mission.la_ruta_de_las_especias.objective.wood",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"wood",
						"count": 300,
					},
				},
				{
					"id": &"gold",
					"text_key": &"campaign.mission.la_ruta_de_las_especias.objective.gold",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"gold",
						"count": 150,
					},
				},
				{
					"id": &"houses",
					"text_key": &"campaign.mission.la_ruta_de_las_especias.objective.houses",
					"required": true,
					"condition": {
						"kind": &"building_count_at_least",
						"building": &"casa",
						"count": 2,
					},
				},
				{
					"id": &"villagers",
					"text_key": &"campaign.mission.la_ruta_de_las_especias.objective.villagers",
					"required": true,
					"condition": {
						"kind": &"unit_count_at_least",
						"unit": &"aldeano",
						"count": 7,
					},
				},
			],
			"defeat": [
				{
					"id": &"centro_perdido",
					"text_key": &"campaign.mission.la_ruta_de_las_especias.defeat.center",
					"condition": {
						"kind": &"building_count_at_most",
						"building": &"centro_urbano",
						"count": 0,
					},
				},
			],
		},
		{
			"id": &"los_hielos_del_norte",
			"order": 7,
			"requires": [&"la_ruta_de_las_especias"],
			"title_key": &"campaign.mission.los_hielos_del_norte.title",
			"description_key": &"campaign.mission.los_hielos_del_norte.description",
			"intro_key": &"campaign.mission.los_hielos_del_norte.intro",
			"map_seed": 20261229,
			"map_width": 64,
			"map_height": 64,
			"players": [
				{
					"id": 1,
					"civ": &"vikingos",
					"era": 7,
					"human": true,
					"start_slot": 0,
					"resources": {&"food": 300, &"wood": 250, &"gold": 80, &"stone": 50},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
						{"id": &"aldeano", "offset": Vector2i(3, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 1600, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 1200, "offset": Vector2i(-3, -3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-4, 2)},
						{"kind": &"gold", "amount": 600, "offset": Vector2i(4, -3)},
						{"kind": &"stone", "amount": 600, "offset": Vector2i(-2, 4)},
					],
				},
				{
					"id": 2,
					"civ": &"britanicos",
					"era": 7,
					"ai": true,
					"difficulty": &"normal",
					"start_slot": 3,
					"resources": {&"food": 200, &"wood": 150},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 1200, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-3, -3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-4, 2)},
						{"kind": &"gold", "amount": 400, "offset": Vector2i(4, -3)},
						{"kind": &"stone", "amount": 400, "offset": Vector2i(-2, 4)},
					],
				},
			],
			"objectives": [
				{
					"id": &"food",
					"text_key": &"campaign.mission.los_hielos_del_norte.objective.food",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"food",
						"count": 450,
					},
				},
				{
					"id": &"wood",
					"text_key": &"campaign.mission.los_hielos_del_norte.objective.wood",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"wood",
						"count": 300,
					},
				},
				{
					"id": &"gold",
					"text_key": &"campaign.mission.los_hielos_del_norte.objective.gold",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"gold",
						"count": 150,
					},
				},
				{
					"id": &"houses",
					"text_key": &"campaign.mission.los_hielos_del_norte.objective.houses",
					"required": true,
					"condition": {
						"kind": &"building_count_at_least",
						"building": &"casa",
						"count": 2,
					},
				},
				{
					"id": &"villagers",
					"text_key": &"campaign.mission.los_hielos_del_norte.objective.villagers",
					"required": true,
					"condition": {
						"kind": &"unit_count_at_least",
						"unit": &"aldeano",
						"count": 7,
					},
				},
			],
			"defeat": [
				{
					"id": &"centro_perdido",
					"text_key": &"campaign.mission.los_hielos_del_norte.defeat.center",
					"condition": {
						"kind": &"building_count_at_most",
						"building": &"centro_urbano",
						"count": 0,
					},
				},
			],
		},
		{
			"id": &"la_marea_de_polvora",
			"order": 8,
			"requires": [&"los_hielos_del_norte"],
			"title_key": &"campaign.mission.la_marea_de_polvora.title",
			"description_key": &"campaign.mission.la_marea_de_polvora.description",
			"intro_key": &"campaign.mission.la_marea_de_polvora.intro",
			"map_seed": 20261230,
			"map_width": 64,
			"map_height": 64,
			"players": [
				{
					"id": 1,
					"civ": &"otomanos",
					"era": 8,
					"human": true,
					"start_slot": 0,
					"resources": {&"food": 300, &"wood": 250, &"gold": 80, &"stone": 50},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
						{"id": &"aldeano", "offset": Vector2i(3, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 1600, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 1200, "offset": Vector2i(-3, -3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-4, 2)},
						{"kind": &"gold", "amount": 600, "offset": Vector2i(4, -3)},
						{"kind": &"stone", "amount": 600, "offset": Vector2i(-2, 4)},
					],
				},
				{
					"id": 2,
					"civ": &"bizantinos",
					"era": 8,
					"ai": true,
					"difficulty": &"normal",
					"start_slot": 3,
					"resources": {&"food": 200, &"wood": 150},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 1200, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-3, -3)},
						{"kind": &"wood", "amount": 900, "offset": Vector2i(-4, 2)},
						{"kind": &"gold", "amount": 400, "offset": Vector2i(4, -3)},
						{"kind": &"stone", "amount": 400, "offset": Vector2i(-2, 4)},
					],
				},
			],
			"objectives": [
				{
					"id": &"food",
					"text_key": &"campaign.mission.la_marea_de_polvora.objective.food",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"food",
						"count": 450,
					},
				},
				{
					"id": &"wood",
					"text_key": &"campaign.mission.la_marea_de_polvora.objective.wood",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"wood",
						"count": 300,
					},
				},
				{
					"id": &"gold",
					"text_key": &"campaign.mission.la_marea_de_polvora.objective.gold",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"gold",
						"count": 150,
					},
				},
				{
					"id": &"houses",
					"text_key": &"campaign.mission.la_marea_de_polvora.objective.houses",
					"required": true,
					"condition": {
						"kind": &"building_count_at_least",
						"building": &"casa",
						"count": 2,
					},
				},
				{
					"id": &"villagers",
					"text_key": &"campaign.mission.la_marea_de_polvora.objective.villagers",
					"required": true,
					"condition": {
						"kind": &"unit_count_at_least",
						"unit": &"aldeano",
						"count": 7,
					},
				},
			],
			"defeat": [
				{
					"id": &"centro_perdido",
					"text_key": &"campaign.mission.la_marea_de_polvora.defeat.center",
					"condition": {
						"kind": &"building_count_at_most",
						"building": &"centro_urbano",
						"count": 0,
					},
				},
			],
		},
	]


static func raw_tutorial_missions() -> Array:
	return [
		{
			"id": &"tutorial_moverse",
			"mode": &"tutorial",
			"order": 1,
			"requires": [],
			"title_key": &"tutorial.mission.tutorial_moverse.title",
			"description_key": &"tutorial.mission.tutorial_moverse.description",
			"intro_key": &"tutorial.mission.tutorial_moverse.intro",
			"map_seed": 20270101,
			"map_width": 40,
			"map_height": 40,
			"players": [
				{
					"id": 1,
					"civ": &"egipcios",
					"era": 2,
					"human": true,
					"start_slot": 0,
					"resources": {&"food": 0, &"wood": 0, &"gold": 0, &"stone": 0},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 400, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 300, "offset": Vector2i(-3, -3)},
					],
				},
			],
			"objectives": [
				{
					"id": &"comida",
					"text_key": &"tutorial.mission.tutorial_moverse.objective.comida",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"food",
						"count": 25,
					},
				},
			],
			"defeat": [
				{
					"id": &"centro_perdido",
					"text_key": &"tutorial.mission.tutorial_moverse.defeat.center",
					"required": true,
					"condition": {
						"kind": &"building_count_at_most",
						"building": &"centro_urbano",
						"count": 0,
					},
				},
			],
		},
		{
			"id": &"tutorial_recolectar",
			"mode": &"tutorial",
			"order": 2,
			"requires": [&"tutorial_moverse"],
			"title_key": &"tutorial.mission.tutorial_recolectar.title",
			"description_key": &"tutorial.mission.tutorial_recolectar.description",
			"intro_key": &"tutorial.mission.tutorial_recolectar.intro",
			"map_seed": 20270102,
			"map_width": 40,
			"map_height": 40,
			"players": [
				{
					"id": 1,
					"civ": &"egipcios",
					"era": 2,
					"human": true,
					"start_slot": 0,
					"resources": {&"food": 0, &"wood": 0, &"gold": 0, &"stone": 0},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 500, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 400, "offset": Vector2i(-3, -3)},
						{"kind": &"gold", "amount": 200, "offset": Vector2i(4, -3)},
					],
				},
			],
			"objectives": [
				{
					"id": &"comida",
					"text_key": &"tutorial.mission.tutorial_recolectar.objective.comida",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"food",
						"count": 100,
					},
				},
				{
					"id": &"madera",
					"text_key": &"tutorial.mission.tutorial_recolectar.objective.madera",
					"required": true,
					"condition": {
						"kind": &"resource_at_least",
						"resource": &"wood",
						"count": 50,
					},
				},
			],
			"defeat": [
				{
					"id": &"centro_perdido",
					"text_key": &"tutorial.mission.tutorial_recolectar.defeat.center",
					"required": true,
					"condition": {
						"kind": &"building_count_at_most",
						"building": &"centro_urbano",
						"count": 0,
					},
				},
			],
		},
		{
			"id": &"tutorial_construir",
			"mode": &"tutorial",
			"order": 3,
			"requires": [&"tutorial_recolectar"],
			"title_key": &"tutorial.mission.tutorial_construir.title",
			"description_key": &"tutorial.mission.tutorial_construir.description",
			"intro_key": &"tutorial.mission.tutorial_construir.intro",
			"map_seed": 20270103,
			"map_width": 40,
			"map_height": 40,
			"players": [
				{
					"id": 1,
					"civ": &"egipcios",
					"era": 2,
					"human": true,
					"start_slot": 0,
					"resources": {&"food": 100, &"wood": 120},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 200, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 200, "offset": Vector2i(-3, -3)},
					],
				},
			],
			"objectives": [
				{
					"id": &"casa",
					"text_key": &"tutorial.mission.tutorial_construir.objective.casa",
					"required": true,
					"condition": {
						"kind": &"building_count_at_least",
						"building": &"casa",
						"count": 1,
					},
				},
			],
			"defeat": [
				{
					"id": &"centro_perdido",
					"text_key": &"tutorial.mission.tutorial_construir.defeat.center",
					"required": true,
					"condition": {
						"kind": &"building_count_at_most",
						"building": &"centro_urbano",
						"count": 0,
					},
				},
			],
		},
		{
			"id": &"tutorial_combatir",
			"mode": &"tutorial",
			"order": 4,
			"requires": [&"tutorial_construir"],
			"title_key": &"tutorial.mission.tutorial_combatir.title",
			"description_key": &"tutorial.mission.tutorial_combatir.description",
			"intro_key": &"tutorial.mission.tutorial_combatir.intro",
			"map_seed": 20270104,
			"map_width": 40,
			"map_height": 40,
			"players": [
				{
					"id": 1,
					"civ": &"egipcios",
					"era": 2,
					"human": true,
					"start_slot": 0,
					"resources": {&"food": 50, &"wood": 50},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"guerrero", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 200, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 200, "offset": Vector2i(-3, -3)},
					],
				},
				{
					"id": 2,
					"civ": &"romanos",
					"era": 3,
					"ai": true,
					"difficulty": &"normal",
					"start_slot": 3,
					"buildings": [
					],
					"units": [
						{"id": &"guerrero", "offset": Vector2i(2, 2)},
					],
					"resource_nodes": [
					],
				},
			],
			"objectives": [
				{
					"id": &"propia_guerrera",
					"text_key": &"tutorial.mission.tutorial_combatir.objective.propia",
					"required": true,
					"condition": {
						"kind": &"unit_count_at_least",
						"unit": &"guerrero",
						"count": 1,
					},
				},
				{
					"id": &"rival_derrotado",
					"text_key": &"tutorial.mission.tutorial_combatir.objective.rival",
					"required": true,
					"condition": {
						"kind": &"unit_count_at_most",
						"owner_id": 2,
						"unit": &"guerrero",
						"count": 0,
					},
				},
			],
			"defeat": [
				{
					"id": &"centro_perdido",
					"text_key": &"tutorial.mission.tutorial_combatir.defeat.center",
					"required": true,
					"condition": {
						"kind": &"building_count_at_most",
						"building": &"centro_urbano",
						"count": 0,
					},
				},
			],
		},
		{
			"id": &"tutorial_avanzar",
			"mode": &"tutorial",
			"order": 5,
			"requires": [&"tutorial_combatir"],
			"title_key": &"tutorial.mission.tutorial_avanzar.title",
			"description_key": &"tutorial.mission.tutorial_avanzar.description",
			"intro_key": &"tutorial.mission.tutorial_avanzar.intro",
			"map_seed": 20270105,
			"map_width": 40,
			"map_height": 40,
			"players": [
				{
					"id": 1,
					"civ": &"egipcios",
					"era": 2,
					"human": true,
					"start_slot": 0,
					"resources": {&"food": 1500, &"wood": 600, &"gold": 300},
					"buildings": [
						{"id": &"centro_urbano", "offset": Vector2i(0, 0)},
					],
					"units": [
						{"id": &"aldeano", "offset": Vector2i(2, 2)},
						{"id": &"aldeano", "offset": Vector2i(3, 1)},
						{"id": &"aldeano", "offset": Vector2i(1, 3)},
					],
					"resource_nodes": [
						{"kind": &"food", "amount": 200, "offset": Vector2i(3, 3)},
						{"kind": &"wood", "amount": 200, "offset": Vector2i(-3, -3)},
					],
				},
			],
			"objectives": [
				{
					"id": &"era",
					"text_key": &"tutorial.mission.tutorial_avanzar.objective.era",
					"required": true,
					"condition": {
						"kind": &"era_at_least",
						"count": 3,
					},
				},
			],
			"defeat": [
				{
					"id": &"centro_perdido",
					"text_key": &"tutorial.mission.tutorial_avanzar.defeat.center",
					"required": true,
					"condition": {
						"kind": &"building_count_at_most",
						"building": &"centro_urbano",
						"count": 0,
					},
				},
			],
		},
	]
