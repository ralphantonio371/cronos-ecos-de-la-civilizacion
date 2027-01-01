class_name ResearchTechCommand
extends GameCommand

## Inicia la investigación de una tecnología. Solo una a la vez por jugador y
## con los requisitos ya aprendidos. El coste se paga al empezar.

var tech_id: StringName = &""


func _init() -> void:
	type = Type.RESEARCH_TECH


func validate(state: GameState) -> bool:
	var player := state.get_player(player_id)
	if player == null or not player.alive:
		return false
	if player.is_researching():
		return false
	var tech_def := GameData.tech(tech_id)
	if tech_def == null:
		return false
	if player.has_tech(tech_id):
		return false
	# Una tecnología única solo la investiga su civilización (docs/03).
	if tech_def.civilization != &"" and player.civilization != tech_def.civilization:
		return false
	if player.era < tech_def.era:
		return false
	for required: StringName in tech_def.requires:
		if not player.has_tech(required):
			return false
	return player.can_afford(tech_def.cost)


func apply(state: GameState) -> void:
	var player := state.get_player(player_id)
	var tech_def := GameData.tech(tech_id)
	if player == null or tech_def == null:
		return
	if not player.pay(tech_def.cost):
		return
	player.researching_id = tech_id
	var ticks := tech_def.research_ticks
	var speed := state.modifiers_for(player_id).research_speed_percent()
	if speed > 0:
		ticks = maxi(1, ticks * 100 / (100 + speed))
	player.research_remaining = ticks


func _serialize_payload(buffer: StreamPeerBuffer) -> void:
	buffer.put_utf8_string(String(tech_id))


func _deserialize_payload(buffer: StreamPeerBuffer) -> void:
	tech_id = StringName(buffer.get_utf8_string())
