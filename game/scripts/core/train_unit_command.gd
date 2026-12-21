class_name TrainUnitCommand
extends GameCommand

## Encola la producción de una unidad en un edificio propio.

const MAX_QUEUE: int = 5

var building_id: int = 0
var unit_id: StringName = &""


func _init() -> void:
	type = Type.TRAIN_UNIT


func validate(state: GameState) -> bool:
	var building := state.get_entity(building_id)
	if building == null or not building.is_alive() or not building.is_building:
		return false
	if building.owner_id != player_id:
		return false
	var building_def := GameData.building(building.type_id)
	if building_def == null or not building_def.trains.has(unit_id):
		return false
	var unit_def := GameData.unit(unit_id)
	if unit_def == null:
		return false
	var player := state.get_player(player_id)
	if player == null:
		return false
	if player.production.size() >= MAX_QUEUE:
		return false
	if not player.can_afford(unit_def.cost):
		return false
	var population_needed := player.population_used + player.queued_population() + unit_def.population_cost
	return population_needed <= player.population_capacity


func apply(state: GameState) -> void:
	var player := state.get_player(player_id)
	var unit_def := GameData.unit(unit_id)
	if player == null or unit_def == null:
		return
	if not player.pay(unit_def.cost):
		return
	player.production.append([building_id, unit_id, unit_def.build_ticks, unit_def.population_cost])


func _serialize_payload(buffer: StreamPeerBuffer) -> void:
	buffer.put_32(building_id)
	buffer.put_utf8_string(String(unit_id))


func _deserialize_payload(buffer: StreamPeerBuffer) -> void:
	building_id = buffer.get_32()
	unit_id = StringName(buffer.get_utf8_string())
