class_name CampaignRuntime
extends RefCounted

## Evalúa los objetivos de una misión contra el estado determinista. No depende
## del reloj real ni de la presentación: la pantalla lo llama después de cada
## tick de simulación. Si victoria y derrota coinciden, la victoria tiene
## prioridad y así queda documentado y probado.

const NONE: int = 0
const VICTORY: int = 1
const DEFEAT: int = 2

var mission: CampaignMissionDef
var human_player: int = 0
var result: int = NONE
var defeat_reason_key: StringName = &""


func _init(p_mission: CampaignMissionDef = null, p_human_player: int = 0) -> void:
	mission = p_mission
	human_player = p_human_player


func evaluate(state: GameState) -> int:
	if mission == null or state == null or result != NONE:
		return result
	if _all_required_complete(state):
		result = VICTORY
		return result
	var failed := _first_defeat(state)
	if not failed.is_empty():
		result = DEFEAT
		defeat_reason_key = failed.get(&"text_key", &"")
	return result


func objective_status(state: GameState) -> Array:
	## Lista para la interfaz: texto, estado, progreso y si es obligatorio.
	var status: Array = []
	if mission == null or state == null:
		return status
	for objective: Dictionary in mission.objectives:
		var condition: Dictionary = objective.get(&"condition", {})
		var current := _condition_value(condition, state)
		var target := int(condition.get(&"count", 0))
		status.append({
			&"id": objective.get(&"id", &""),
			&"text_key": objective.get(&"text_key", &""),
			&"required": bool(objective.get(&"required", true)),
			&"done": _condition_met(condition, state),
			&"current": current,
			&"target": target,
			&"show_progress": String(condition.get(&"kind", &"")).ends_with("_at_least"),
		})
	return status


func _all_required_complete(state: GameState) -> bool:
	for objective: Dictionary in mission.objectives:
		if not bool(objective.get(&"required", true)):
			continue
		var condition: Dictionary = objective.get(&"condition", {})
		if not _condition_met(condition, state):
			return false
	return true


func _first_defeat(state: GameState) -> Dictionary:
	for entry: Dictionary in mission.defeat:
		var condition: Dictionary = entry.get(&"condition", {})
		if _condition_met(condition, state):
			return entry
	return {}


func _condition_met(condition: Dictionary, state: GameState) -> bool:
	var kind: StringName = condition.get(&"kind", &"")
	var target := int(condition.get(&"count", 0))
	var current := _condition_value(condition, state)
	match kind:
		&"resource_at_least", &"building_count_at_least", &"unit_count_at_least", &"era_at_least":
			return current >= target
		&"building_count_at_most", &"unit_count_at_most":
			return current <= target
	return false


func _condition_value(condition: Dictionary, state: GameState) -> int:
	var owner_id := int(condition.get(&"owner_id", 0))
	if owner_id == 0:
		owner_id = human_player
	var player := state.get_player(owner_id)
	if player == null:
		return 0
	var kind: StringName = condition.get(&"kind", &"")
	if kind == &"resource_at_least":
		return player.get_resource(condition.get(&"resource", &""))
	if kind == &"era_at_least":
		return player.era
	if kind.begins_with("building_count"):
		return _count_entities(state, owner_id, condition.get(&"building", &""), true)
	if kind.begins_with("unit_count"):
		return _count_entities(state, owner_id, condition.get(&"unit", &""), false)
	return 0


func _count_entities(state: GameState, owner_id: int, type_id: StringName, buildings: bool) -> int:
	var total := 0
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id != owner_id or not entity.is_alive():
			continue
		if entity.is_building != buildings:
			continue
		if entity.type_id == type_id:
			total += 1
	return total
