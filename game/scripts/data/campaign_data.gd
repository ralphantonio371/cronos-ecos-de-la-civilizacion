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


static func missions() -> Array:
	_ensure_loaded()
	return _missions


static func mission(mission_id: StringName) -> CampaignMissionDef:
	_ensure_loaded()
	return _by_id.get(mission_id, null)


static func errors() -> PackedStringArray:
	_ensure_loaded()
	return _errors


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
	]
