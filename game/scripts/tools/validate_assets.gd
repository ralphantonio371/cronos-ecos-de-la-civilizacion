extends SceneTree

## Valida el manifiesto de arte contra la norma visual (`docs/17`) y sale con
## código 1 si algo incumple. Es la misma comprobación que aplica la suite, pero
## ejecutable a mano para ver el informe completo.
##
## Uso:
##   godot --headless --path game --script res://scripts/tools/validate_assets.gd
##   godot --headless --path game --script res://scripts/tools/validate_assets.gd -- --preset=ultra


func _initialize() -> void:
	var preset := GraphicsQuality.Preset.HIGH
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--preset="):
			preset = _parse_preset(argument.get_slice("=", 1))
	var entries := AssetManifest.build()
	entries.append_array(AssetManifest.external())
	print("== Validación de assets — %d entradas ==" % entries.size())
	var problems := AssetValidator.validate_manifest(entries)
	var budget_problems := AssetValidator.check_vram_budget(entries, preset)
	problems.append_array(budget_problems)
	print(
		"Preset %s: %.1f MB estimados de texturas"
		% [GraphicsQuality.preset_name(preset), AssetValidator.estimate_vram_mb(entries)]
	)
	if problems.is_empty():
		print("RESULTADO: OK — todo el arte cumple la norma")
		quit(0)
		return
	print("RESULTADO: %d incumplimientos" % problems.size())
	for problem: String in problems:
		print("  - " + problem)
	quit(1)


func _parse_preset(raw: String) -> int:
	match raw.strip_edges().to_lower():
		"low", "bajo":
			return GraphicsQuality.Preset.LOW
		"medium", "medio":
			return GraphicsQuality.Preset.MEDIUM
		"ultra":
			return GraphicsQuality.Preset.ULTRA
		_:
			return GraphicsQuality.Preset.HIGH
