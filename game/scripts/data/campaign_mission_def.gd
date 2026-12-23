class_name CampaignMissionDef
extends RefCounted

## Definición de una misión de campaña. Los datos viven en `CampaignData` y se
## convierten aquí para validarlos antes de que la interfaz los use. Una misión
## inválida se descarta con un diagnóstico; nunca debe cerrar el juego.

const MAX_PLAYERS: int = 4
const START_SLOTS: int = 4
const MIN_MAP_SIZE: int = 32
const MAX_MAP_SIZE: int = 256
const MAX_OFFSET: int = 5
const OBJECTIVE_KINDS := [
	&"resource_at_least",
	&"building_count_at_least",
	&"building_count_at_most",
	&"unit_count_at_least",
	&"unit_count_at_most",
	&"era_at_least",
]
const CATALOGS := [&"campaign", &"tutorial"]

var id: StringName = &""
var mode: StringName = &"campaign"
var order: int = 0
var requires: Array = []
var title_key: StringName = &""
var description_key: StringName = &""
var intro_key: StringName = &""
var map_seed: int = 0
var map_width: int = 64
var map_height: int = 64
## Cada jugador: {id, civ, era, human, ai, difficulty, start_slot, resources,
## buildings, units, resource_nodes}.
var players: Array = []
## Objetivos obligatorios u opcionales: {id, text_key, required, condition}.
var objectives: Array = []
## Condiciones de derrota: {id, text_key, condition}. Basta una.
var defeat: Array = []


static func from_dict(data: Dictionary) -> CampaignMissionDef:
	var mission := CampaignMissionDef.new()
	mission.id = StringName(data.get("id", &""))
	mission.mode = StringName(data.get("mode", &"campaign"))
	mission.order = int(data.get("order", 0))
	for raw_require: Variant in data.get("requires", []):
		mission.requires.append(StringName(raw_require))
	mission.title_key = StringName(data.get("title_key", &""))
	mission.description_key = StringName(data.get("description_key", &""))
	mission.intro_key = StringName(data.get("intro_key", &""))
	mission.map_seed = int(data.get("map_seed", 0))
	mission.map_width = int(data.get("map_width", 64))
	mission.map_height = int(data.get("map_height", 64))
	for raw_player: Variant in data.get("players", []):
		if typeof(raw_player) == TYPE_DICTIONARY:
			mission.players.append(_normalize_player(raw_player as Dictionary))
	for raw_objective: Variant in data.get("objectives", []):
		if typeof(raw_objective) == TYPE_DICTIONARY:
			mission.objectives.append(_normalize_condition_entry(raw_objective as Dictionary))
	for raw_defeat: Variant in data.get("defeat", []):
		if typeof(raw_defeat) == TYPE_DICTIONARY:
			mission.defeat.append(_normalize_condition_entry(raw_defeat as Dictionary))
	return mission


static func _normalize_player(raw: Dictionary) -> Dictionary:
	var resources: Dictionary = {}
	var raw_resources: Variant = raw.get("resources", {})
	if typeof(raw_resources) == TYPE_DICTIONARY:
		for key: Variant in (raw_resources as Dictionary).keys():
			resources[StringName(key)] = int((raw_resources as Dictionary)[key])
	var buildings: Array = []
	for item: Variant in raw.get("buildings", []):
		if typeof(item) == TYPE_DICTIONARY:
			buildings.append({
				&"id": StringName((item as Dictionary).get("id", &"")),
				&"offset": _offset((item as Dictionary).get("offset", Vector2i.ZERO)),
			})
	var units: Array = []
	for item: Variant in raw.get("units", []):
		if typeof(item) == TYPE_DICTIONARY:
			units.append({
				&"id": StringName((item as Dictionary).get("id", &"")),
				&"offset": _offset((item as Dictionary).get("offset", Vector2i.ZERO)),
			})
	var resource_nodes: Array = []
	for item: Variant in raw.get("resource_nodes", []):
		if typeof(item) == TYPE_DICTIONARY:
			resource_nodes.append({
				&"kind": StringName((item as Dictionary).get("kind", &"")),
				&"amount": int((item as Dictionary).get("amount", 0)),
				&"offset": _offset((item as Dictionary).get("offset", Vector2i.ZERO)),
			})
	return {
		&"id": int(raw.get("id", 0)),
		&"civ": StringName(raw.get("civ", &"")),
		&"era": int(raw.get("era", 1)),
		&"human": bool(raw.get("human", false)),
		&"ai": bool(raw.get("ai", false)),
		&"difficulty": StringName(raw.get("difficulty", &"")),
		&"start_slot": int(raw.get("start_slot", 0)),
		&"resources": resources,
		&"buildings": buildings,
		&"units": units,
		&"resource_nodes": resource_nodes,
	}


static func _normalize_condition_entry(raw: Dictionary) -> Dictionary:
	var raw_condition: Variant = raw.get("condition", {})
	var condition: Dictionary = {}
	if typeof(raw_condition) == TYPE_DICTIONARY:
		var source: Dictionary = raw_condition as Dictionary
		condition[&"kind"] = StringName(source.get("kind", &""))
		condition[&"owner_id"] = int(source.get("owner_id", 0))
		condition[&"resource"] = StringName(source.get("resource", &""))
		condition[&"building"] = StringName(source.get("building", &""))
		condition[&"unit"] = StringName(source.get("unit", &""))
		condition[&"count"] = int(source.get("count", 0))
	else:
		condition[&"kind"] = &""
		condition[&"owner_id"] = 0
		condition[&"resource"] = &""
		condition[&"building"] = &""
		condition[&"unit"] = &""
		condition[&"count"] = 0
	return {
		&"id": StringName(raw.get("id", &"")),
		&"text_key": StringName(raw.get("text_key", &"")),
		&"required": bool(raw.get("required", true)),
		&"condition": condition,
	}


static func _offset(value: Variant) -> Vector2i:
	if typeof(value) == TYPE_VECTOR2I:
		return value as Vector2i
	if typeof(value) == TYPE_ARRAY:
		var parts: Array = value as Array
		if parts.size() == 2:
			return Vector2i(int(parts[0]), int(parts[1]))
	return Vector2i.ZERO


func human_player_id() -> int:
	for player: Dictionary in players:
		if bool(player.get(&"human", false)):
			return int(player.get(&"id", 0))
	return 0


func player_of(player_id: int) -> Dictionary:
	for player: Dictionary in players:
		if int(player.get(&"id", 0)) == player_id:
			return player
	return {}


func validate(known_ids: Array, order_by_id: Dictionary = {}) -> PackedStringArray:
	var errors := PackedStringArray()
	if id == &"":
		errors.append("Misión sin id, campo 'id'")
	else:
		_validate_key(title_key, "title_key", errors)
		_validate_key(description_key, "description_key", errors)
		_validate_key(intro_key, "intro_key", errors)
	if not CATALOGS.has(mode):
		errors.append(_message("mode", "catálogo desconocido: %s" % mode))
	if order <= 0:
		errors.append(_message("order", "debe ser un entero positivo"))
	if map_width < MIN_MAP_SIZE or map_width > MAX_MAP_SIZE:
		errors.append(_message("map_width", "debe estar entre %d y %d" % [MIN_MAP_SIZE, MAX_MAP_SIZE]))
	if map_height < MIN_MAP_SIZE or map_height > MAX_MAP_SIZE:
		errors.append(_message("map_height", "debe estar entre %d y %d" % [MIN_MAP_SIZE, MAX_MAP_SIZE]))
	var seen_requires: Dictionary = {}
	for require_id: StringName in requires:
		if require_id == id:
			errors.append(_message("requires", "una misión no puede requerirse a sí misma"))
		elif not known_ids.has(require_id):
			errors.append(_message("requires", "apunta a una misión inexistente: %s" % require_id))
		elif order_by_id.has(require_id) and int(order_by_id[require_id]) >= order:
			errors.append(_message(
				"requires",
				"el prerrequisito %s debe tener un orden anterior" % require_id
			))
		if seen_requires.has(require_id):
			errors.append(_message("requires", "repite el prerrequisito %s" % require_id))
		seen_requires[require_id] = true
	_validate_players(errors)
	_validate_conditions(objectives, "objectives", true, errors)
	_validate_conditions(defeat, "defeat", false, errors)
	if defeat.is_empty():
		errors.append(_message("defeat", "necesita al menos una condición de derrota"))
	return errors


func _validate_players(errors: PackedStringArray) -> void:
	if players.is_empty():
		errors.append(_message("players", "necesita al menos un jugador"))
		return
	if players.size() > MAX_PLAYERS:
		errors.append(_message("players", "no puede superar %d jugadores" % MAX_PLAYERS))
	var human_count := 0
	var seen_ids: Dictionary = {}
	var seen_slots: Dictionary = {}
	for player: Dictionary in players:
		var player_id := int(player.get(&"id", 0))
		var field := "players[%d]" % player_id
		if player_id <= 0:
			errors.append(_message(field, "identificador de jugador inválido"))
		elif seen_ids.has(player_id):
			errors.append(_message(field, "identificador de jugador repetido"))
		seen_ids[player_id] = true
		var civ_id: StringName = player.get(&"civ", &"")
		var civ := GameData.civilization(civ_id)
		if civ == null:
			errors.append(_message(field, "civilización inexistente: %s" % civ_id))
		else:
			var era := int(player.get(&"era", 1))
			if era < civ.start_era or era > civ.end_era:
				errors.append(_message(
					field,
					"era %d incompatible con %s (permitidas %d-%d)"
					% [era, civ_id, civ.start_era, civ.end_era]
				))
		var human := bool(player.get(&"human", false))
		var ai := bool(player.get(&"ai", false))
		if human:
			human_count += 1
			if ai:
				errors.append(_message(field, "no puede ser humano y IA a la vez"))
		elif not ai:
			errors.append(_message(field, "debe ser humano o IA"))
		if ai:
			var difficulty: StringName = player.get(&"difficulty", &"")
			if not AIPlayer.DIFFICULTY_CONFIG.has(difficulty):
				errors.append(_message(field, "dificultad de IA inválida: %s" % difficulty))
		var slot := int(player.get(&"start_slot", -1))
		if slot < 0 or slot >= START_SLOTS:
			errors.append(_message(field, "posición de inicio fuera de rango"))
		elif seen_slots.has(slot):
			errors.append(_message(field, "posición de inicio repetida: %d" % slot))
		seen_slots[slot] = true
		var resources: Dictionary = player.get(&"resources", {})
		for key: StringName in resources.keys():
			if not PlayerState.RESOURCE_KEYS.has(key):
				errors.append(_message(field, "recurso desconocido: %s" % key))
			elif int(resources[key]) < 0:
				errors.append(_message(field, "recurso negativo: %s" % key))
		_validate_spawns(player, civ_id, field, errors)
	if human_count != 1:
		errors.append(_message("players", "debe haber exactamente un jugador humano"))


func _validate_spawns(player: Dictionary, civ_id: StringName, field: String, errors: PackedStringArray) -> void:
	var building_offsets: Dictionary = {}
	for item: Dictionary in player.get(&"buildings", []):
		var building_id: StringName = item.get(&"id", &"")
		var building := GameData.building(building_id)
		if building == null:
			errors.append(_message(field, "edificio inicial inexistente: %s" % building_id))
		elif building.civilization != &"" and building.civilization != civ_id:
			errors.append(_message(field, "edificio inicial de otra civilización: %s" % building_id))
		var offset: Vector2i = item.get(&"offset", Vector2i.ZERO)
		if not _offset_is_safe(offset):
			errors.append(_message(field, "posición inicial fuera del área de inicio: %s" % offset))
		if building_offsets.has(offset):
			errors.append(_message(field, "edificio inicial repetido en la misma celda"))
		building_offsets[offset] = true
	for item: Dictionary in player.get(&"units", []):
		var unit_id: StringName = item.get(&"id", &"")
		var unit := GameData.unit(unit_id)
		if unit == null:
			errors.append(_message(field, "unidad inicial inexistente: %s" % unit_id))
		elif unit.civilization != &"" and unit.civilization != civ_id:
			errors.append(_message(field, "unidad inicial de otra civilización: %s" % unit_id))
		if not _offset_is_safe(item.get(&"offset", Vector2i.ZERO)):
			errors.append(_message(field, "posición inicial fuera del área de inicio"))
	for item: Dictionary in player.get(&"resource_nodes", []):
		var kind: StringName = item.get(&"kind", &"")
		if not PlayerState.RESOURCE_KEYS.has(kind):
			errors.append(_message(field, "nodo de recurso desconocido: %s" % kind))
		if int(item.get(&"amount", 0)) <= 0:
			errors.append(_message(field, "nodo de recurso sin cantidad positiva"))
		if not _offset_is_safe(item.get(&"offset", Vector2i.ZERO)):
			errors.append(_message(field, "posición de recurso fuera del área de inicio"))


func _validate_conditions(
	entries: Array,
	field_name: String,
	require_one_required: bool,
	errors: PackedStringArray
) -> void:
	var seen_ids: Dictionary = {}
	var required_count := 0
	for index: int in range(entries.size()):
		var entry: Dictionary = entries[index]
		var entry_id: StringName = entry.get(&"id", &"")
		var field := "%s[%d]" % [field_name, index]
		if entry_id == &"":
			errors.append(_message(field, "condición sin id"))
		elif seen_ids.has(entry_id):
			errors.append(_message(field, "id de condición repetido: %s" % entry_id))
		seen_ids[entry_id] = true
		_validate_key(entry.get(&"text_key", &""), "%s.text_key" % field, errors)
		if bool(entry.get(&"required", true)):
			required_count += 1
		var condition: Dictionary = entry.get(&"condition", {})
		var kind: StringName = condition.get(&"kind", &"")
		if not OBJECTIVE_KINDS.has(kind):
			errors.append(_message("%s.condition.kind" % field, "tipo desconocido: %s" % kind))
			continue
		var owner_id := int(condition.get(&"owner_id", 0))
		if owner_id == 0:
			owner_id = human_player_id()
		if player_of(owner_id).is_empty():
			errors.append(_message("%s.condition.owner_id" % field, "jugador inexistente: %d" % owner_id))
		var count := int(condition.get(&"count", 0))
		if count < 0:
			errors.append(_message("%s.condition.count" % field, "no puede ser negativo"))
		if kind == &"resource_at_least":
			var resource: StringName = condition.get(&"resource", &"")
			if not PlayerState.RESOURCE_KEYS.has(resource):
				errors.append(_message("%s.condition.resource" % field, "recurso desconocido: %s" % resource))
			if count < 1:
				errors.append(_message("%s.condition.count" % field, "debe ser mayor que cero"))
		elif kind.begins_with("building_count"):
			var building_id: StringName = condition.get(&"building", &"")
			var building := GameData.building(building_id)
			if building == null:
				errors.append(_message("%s.condition.building" % field, "edificio inexistente: %s" % building_id))
			else:
				_validate_civ_entity(building.civilization, owner_id, "%s.condition.building" % field, errors)
		elif kind.begins_with("unit_count"):
			var unit_id: StringName = condition.get(&"unit", &"")
			var unit := GameData.unit(unit_id)
			if unit == null:
				errors.append(_message("%s.condition.unit" % field, "unidad inexistente: %s" % unit_id))
			else:
				_validate_civ_entity(unit.civilization, owner_id, "%s.condition.unit" % field, errors)
		elif kind == &"era_at_least" and count < 1:
			errors.append(_message("%s.condition.count" % field, "debe ser mayor que cero"))
	if require_one_required and required_count == 0:
		errors.append(_message(field_name, "necesita al menos un objetivo obligatorio"))


func _validate_civ_entity(
	entity_civ: StringName,
	owner_id: int,
	field: String,
	errors: PackedStringArray
) -> void:
	if entity_civ == &"":
		return
	var player := player_of(owner_id)
	if not player.is_empty() and player.get(&"civ", &"") != entity_civ:
		errors.append(_message(field, "la entidad no pertenece a la civilización del jugador"))


func _validate_key(key: StringName, field: String, errors: PackedStringArray) -> void:
	if key == &"":
		errors.append(_message(field, "clave de traducción vacía"))
		return
	for language: String in Locale.LANGUAGES:
		if not Locale.has_in(language, key):
			errors.append(_message(field, "falta la traducción '%s' de %s" % [language, key]))


func _offset_is_safe(offset: Vector2i) -> bool:
	return absi(offset.x) <= MAX_OFFSET and absi(offset.y) <= MAX_OFFSET


func _message(field: String, detail: String) -> String:
	return "Misión '%s', campo '%s': %s" % [id, field, detail]
