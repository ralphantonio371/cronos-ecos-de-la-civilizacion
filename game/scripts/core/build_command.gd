class_name BuildCommand
extends GameCommand

## Construye un edificio en una celda del mapa. La validación es la que impide
## gastar recursos en algo imposible: edificio desconocido, civilización ajena,
## falta de recursos o terreno ocupado o no transitable. El edificio aparece
## terminado, igual que los que coloca el generador de partidas; el tiempo de
## obra de los datos queda para cuando exista el sistema de construcción.

var building_id: StringName = &""
var cell_x: int = 0
var cell_y: int = 0


func _init() -> void:
	type = Type.BUILD


func validate(state: GameState) -> bool:
	var player := state.get_player(player_id)
	if player == null or not player.alive:
		return false
	var building_def := GameData.building(building_id)
	if building_def == null:
		return false
	if building_def.civilization != &"" and building_def.civilization != player.civilization:
		return false
	if state.map == null:
		return false
	if not _cells_are_free(state):
		return false
	return player.can_afford(building_def.cost)


func apply(state: GameState) -> void:
	var player := state.get_player(player_id)
	var building_def := GameData.building(building_id)
	if player == null or building_def == null:
		return
	if not player.pay(building_def.cost):
		return
	var center := state.map.world_center_raw(state.map.index(cell_x, cell_y))
	Spawner.spawn_building(state, player_id, building_id, FixedVec2.from_raw(center.x, center.y))


func _cells_are_free(state: GameState) -> bool:
	## La huella completa debe caber en el mapa y estar transitable: las celdas
	## ocupadas por otros edificios dejan de ser transitables, así que la misma
	## comprobación sirve para el terreno y para los solapamientos.
	var footprint := _footprint()
	var half := footprint / 2
	for offset_y: int in range(-half, footprint - half):
		for offset_x: int in range(-half, footprint - half):
			if not state.map.is_walkable_xy(cell_x + offset_x, cell_y + offset_y):
				return false
	return true


func _footprint() -> int:
	var building_def := GameData.building(building_id)
	return 1 if building_def == null else building_def.footprint


func _serialize_payload(buffer: StreamPeerBuffer) -> void:
	buffer.put_utf8_string(String(building_id))
	buffer.put_32(cell_x)
	buffer.put_32(cell_y)


func _deserialize_payload(buffer: StreamPeerBuffer) -> void:
	building_id = StringName(buffer.get_utf8_string())
	cell_x = buffer.get_32()
	cell_y = buffer.get_32()
