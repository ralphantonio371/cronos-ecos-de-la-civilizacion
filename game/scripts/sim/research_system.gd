class_name ResearchSystem
extends RefCounted

## Investigación de tecnologías. Al terminar se aprende la tecnología y sube la
## versión, lo que invalida la caché de modificadores del estado.

func step(state: GameState) -> void:
	for player_id: int in state.sorted_player_ids():
		var player: PlayerState = state.players[player_id]
		if not player.is_researching():
			continue
		player.research_remaining -= 1
		if player.research_remaining > 0:
			continue
		var tech_id := player.researching_id
		player.researching_id = &""
		player.research_remaining = 0
		player.learn_tech(tech_id)
