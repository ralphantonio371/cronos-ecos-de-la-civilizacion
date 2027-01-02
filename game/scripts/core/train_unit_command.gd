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
	if player.era < unit_def.era:
		# La unidad de una era posterior no se entrena antes de llegar a ella.
		return false
	if unit_def.civilization != &"" and player.civilization != unit_def.civilization:
		# Las unidades únicas solo las entrena su civilización.
		return false
	var modifiers := state.modifiers_for(player_id)
	if not player.can_afford(modifiers.adjusted_unit_cost(unit_def.cost, unit_def.category)):
		return false
	var population_needed := player.population_used + player.queued_population() + unit_def.population_cost
	return population_needed <= player.population_capacity


func apply(state: GameState) -> void:
	var player := state.get_player(player_id)
	var unit_def := GameData.unit(unit_id)
	if player == null or unit_def == null:
		return
	var modifiers := state.modifiers_for(player_id)
	if not player.pay(modifiers.adjusted_unit_cost(unit_def.cost, unit_def.category)):
		return
	var ticks := unit_def.build_ticks
	# building_id es el id de la entidad: su tipo dice qué edificio es.
	var building_entity := state.get_entity(building_id)
	var building_def: BuildingDef = null
	if building_entity != null:
		building_def = GameData.building(building_entity.type_id)
	if building_def != null and building_def.train_speed_percent > 0:
		ticks = maxi(1, ticks * 100 / (100 + building_def.train_speed_percent))
	player.production.append([building_id, unit_id, ticks, unit_def.population_cost])


func _serialize_payload(buffer: StreamPeerBuffer) -> void:
	buffer.put_32(building_id)
	buffer.put_utf8_string(String(unit_id))


func _deserialize_payload(buffer: StreamPeerBuffer) -> void:
	building_id = buffer.get_32()
	unit_id = StringName(buffer.get_utf8_string())
