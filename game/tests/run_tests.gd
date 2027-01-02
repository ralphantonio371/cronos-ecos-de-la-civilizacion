extends SceneTree

## Ejecutor de pruebas headless. Uso:
##   godot --headless --path game --script res://tests/run_tests.gd

const TEST_SCRIPTS := [
	preload("res://tests/test_fixed.gd"),
	preload("res://tests/test_rng.gd"),
	preload("res://tests/test_hash.gd"),
	preload("res://tests/test_commands.gd"),
	preload("res://tests/test_determinism.gd"),
	preload("res://tests/test_map.gd"),
	preload("res://tests/test_pathfinder.gd"),
	preload("res://tests/test_movement.gd"),
	preload("res://tests/test_economy.gd"),
	preload("res://tests/test_combat.gd"),
	preload("res://tests/test_eras.gd"),
	preload("res://tests/test_civilizations.gd"),
	preload("res://tests/test_netcode.gd"),
	preload("res://tests/test_match_setup.gd"),
	preload("res://tests/test_reconnect.gd"),
	preload("res://tests/test_ai.gd"),
	preload("res://tests/test_ai_army.gd"),
	preload("res://tests/test_ai_edificios_era.gd"),
	preload("res://tests/test_torres.gd"),
	preload("res://tests/test_dominios.gd"),
	preload("res://tests/test_combustible.gd"),
	preload("res://tests/test_transporte.gd"),
	preload("res://tests/test_civ_navales.gd"),
	preload("res://tests/test_ai_combustible.gd"),
	preload("res://tests/test_civ_efectos_navales.gd"),
	preload("res://tests/test_ai_transporte.gd"),
	preload("res://tests/test_saqueo_comercio.gd"),
	preload("res://tests/test_combat_approach.gd"),
	preload("res://tests/test_combat_unreachable.gd"),
	preload("res://tests/test_economia_atascos.gd"),
	preload("res://tests/test_salida_produccion.gd"),
	preload("res://tests/test_online.gd"),
	preload("res://tests/test_connectivity.gd"),
	preload("res://tests/test_relay.gd"),
	preload("res://tests/test_settings.gd"),
	preload("res://tests/test_graphics.gd"),
	preload("res://tests/test_asset_validator.gd"),
	preload("res://tests/test_terrain_view.gd"),
	preload("res://tests/test_water_view.gd"),
	preload("res://tests/test_cost_report.gd"),
	preload("res://tests/test_locale.gd"),
	preload("res://tests/test_build.gd"),
	preload("res://tests/test_match_handoff.gd"),
	preload("res://tests/test_match_reconnect.gd"),
	preload("res://tests/test_campaign.gd"),
	preload("res://tests/test_map_editor.gd"),
	preload("res://tests/test_local_match.gd"),
	preload("res://tests/test_replay.gd"),
	preload("res://tests/test_health_bar.gd"),
	preload("res://tests/test_data_locale.gd"),
	preload("res://tests/test_art_palette.gd"),
	preload("res://tests/test_weather.gd"),
	preload("res://tests/test_audio.gd"),
	preload("res://tests/test_models.gd"),
	preload("res://tests/test_sprite_atlas.gd"),
	preload("res://tests/test_assets.gd"),
	preload("res://tests/test_material_library.gd"),
	preload("res://tests/test_balance.gd"),
	preload("res://tests/test_docs_guia.gd"),
	preload("res://tests/test_spawn_ownership.gd"),
	preload("res://tests/test_villager_carry.gd"),
	preload("res://tests/test_effects.gd"),
]


static func _has_run(script: GDScript) -> bool:
	for method: Dictionary in script.get_script_method_list():
		if method.get("name", "") == "run":
			return true
	return false


func _initialize() -> void:
	var started := Time.get_ticks_msec()
	# Una suite que no compila deja el runner colgado sin llegar a quit(). Se
	# comprueba antes de ejecutar nada para fallar al instante, con el archivo.
	for script: GDScript in TEST_SCRIPTS:
		if not script.can_instantiate():
			printerr("ERROR: la suite no compila: %s" % script.resource_path)
			quit(1)
			return
		if not _has_run(script):
			printerr("ERROR: la suite no expone run(): %s" % script.resource_path)
			quit(1)
			return
	var context := TestContext.new()
	print("== CRONOS — pruebas del núcleo ==")
	for script: GDScript in TEST_SCRIPTS:
		script.run(context)
	var elapsed := Time.get_ticks_msec() - started
	print("")
	print("Comprobaciones: %d | Fallos: %d | Tiempo: %d ms" % [context.checks, context.failures, elapsed])
	if context.failures == 0:
		print("RESULTADO: OK")
		quit(0)
	else:
		print("RESULTADO: FALLOS")
		quit(1)
