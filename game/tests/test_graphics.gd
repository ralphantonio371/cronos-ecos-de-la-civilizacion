extends RefCounted

## Pruebas de la base de presentación con Godot oficial. No validan fotorrealismo
## ni el fork Mariner: fijan que los efectos disponibles se apliquen sin tocar la
## simulación y que un entorno ausente no provoque errores.


static func run(t: TestContext) -> void:
	t.begin("Gráficos: la base oficial activa efectos conservadores")
	var environment := Environment.new()
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	GraphicsQuality.apply_to_environment(environment)
	t.ok(environment.ssao_enabled, "la oclusión ambiental está activa")
	t.ok(environment.ssil_enabled, "la luz indirecta está activa")
	t.ok(environment.glow_enabled, "el brillo está activo")
	t.ok(environment.fog_enabled, "la niebla de profundidad está activa")
	t.ok(environment.adjustment_enabled, "el ajuste de color está activo")
	t.ok(environment.ssao_intensity > 0.0, "la oclusión tiene intensidad")
	t.ok(environment.fog_density > 0.0, "la niebla tiene densidad")
	t.ok(environment.glow_hdr_threshold > 1.0, "el brillo no quema los blancos")
	t.ok(environment.fog_sky_affect < 0.5, "la niebla no borra el horizonte")
	t.eq(environment.tonemap_mode, Environment.TONE_MAPPER_FILMIC, "el tono filmic se conserva")

	t.begin("Gráficos: un entorno ausente no rompe la presentación")
	GraphicsQuality.apply_to_environment(null)
	t.ok(true, "aplicar sin entorno no provoca errores")
