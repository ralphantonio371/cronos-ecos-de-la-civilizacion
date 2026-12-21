class_name EraSystem
extends RefCounted

## Avance de era. El comando ya pagó el coste y fijó el objetivo; este sistema
## solo descuenta ticks y, al llegar a cero, sube la era. Sin aleatoriedad y en
## orden de id, así que el resultado es determinista.

func step(state: GameState) -> void:
	for player_id: int in state.sorted_player_ids():
		var player: PlayerState = state.players[player_id]
		if not player.is_advancing_era():
			continue
		player.advance_remaining -= 1
		if player.advance_remaining > 0:
			continue
		player.era = maxi(player.era, player.advance_target)
		if player.civilization != &"" and not player.legacy_active:
			var civ := GameData.civilization(player.civilization)
			if civ != null and player.era >= civ.end_era:
				player.legacy_active = true
				player.tech_version += 1
		player.advance_target = 0
		player.advance_remaining = 0
		player.advance_paid.clear()
