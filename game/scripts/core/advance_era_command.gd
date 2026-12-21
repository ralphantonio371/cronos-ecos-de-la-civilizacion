class_name AdvanceEraCommand
extends GameCommand

## Inicia el avance a la era siguiente. El coste se paga al empezar, como dice
## el anexo A, y el edificio de poder de la era actual debe estar terminado.
## La comprobación vive en la simulación, no en la interfaz.

var building_id: int = 0


func _init() -> void:
	type = Type.ADVANCE_ERA


func validate(state: GameState) -> bool:
	var player := state.get_player(player_id)
	if player == null or not player.alive:
		return false
	if player.era >= EraDef.MAX_INDEX or player.is_advancing_era():
		return false
	if player.civilization != &"":
		var civ := GameData.civilization(player.civilization)
		if civ != null and civ.is_extinct_at(player.era):
			# Regla de extinción: la civilización no progresa más allá de su era final.
			return false
	var era_def := GameData.era(player.era)
	if era_def == null or era_def.is_final():
		return false
	if not _has_power_building(state, era_def.required_building):
		return false
	return player.can_afford(era_def.advance_cost)


func apply(state: GameState) -> void:
	var player := state.get_player(player_id)
	var era_def := GameData.era(player.era)
	if player == null or era_def == null:
		return
	if not player.pay(era_def.advance_cost):
		return
	player.advance_target = player.era + 1
	player.advance_remaining = era_def.advance_ticks
	player.advance_paid = era_def.advance_cost.duplicate()


func _has_power_building(state: GameState, building_id_required: StringName) -> bool:
	var building := state.get_entity(building_id)
	if building == null or not building.is_alive() or not building.is_building:
		return false
	if building.owner_id != player_id:
		return false
	if building_id_required == &"":
		return true
	return building.type_id == building_id_required


func _serialize_payload(buffer: StreamPeerBuffer) -> void:
	buffer.put_32(building_id)


func _deserialize_payload(buffer: StreamPeerBuffer) -> void:
	building_id = buffer.get_32()
