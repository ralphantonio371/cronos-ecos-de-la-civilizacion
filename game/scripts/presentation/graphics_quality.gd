class_name GraphicsQuality
extends RefCounted

## Base de presentación para Godot 4.8 oficial alineada con la dirección visual
## realista y escalable de docs/17_direccion_visual_realista.md (bloques 3–5 de
## docs/27_prompt_cierre_total.md). Prioriza eficiencia en equipos de 8–16 GB de
## RAM y 2–4 GB de VRAM. La simulación no depende de este módulo.

enum Preset {
	LOW,
	MEDIUM,
	HIGH,
	ULTRA,
}

const PRESET_NAMES := {
	Preset.LOW: &"low",
	Preset.MEDIUM: &"medium",
	Preset.HIGH: &"high",
	Preset.ULTRA: &"ultra",
}

const PRESET_SPECS := {
	Preset.LOW: {
		&"target_resolution": Vector2i(1280, 720),
		&"target_fps": 30,
		&"ram_budget_gb": 8,
		&"vram_budget_mb": 1536,
		&"render_scale": 0.75,
		&"shadow_cascades": 1,
		&"gi_mode": &"ssao",
		&"vegetation_density": 0.35,
		&"aa_mode": &"none",
	},
	Preset.MEDIUM: {
		&"target_resolution": Vector2i(1920, 1080),
		&"target_fps": 60,
		&"ram_budget_gb": 8,
		&"vram_budget_mb": 2048,
		&"render_scale": 1.0,
		&"shadow_cascades": 2,
		&"gi_mode": &"ssao_ssil",
		&"vegetation_density": 0.65,
		&"aa_mode": &"msaa_2x",
	},
	Preset.HIGH: {
		&"target_resolution": Vector2i(2560, 1440),
		&"target_fps": 60,
		&"ram_budget_gb": 16,
		&"vram_budget_mb": 3584,
		&"render_scale": 1.0,
		&"shadow_cascades": 4,
		&"gi_mode": &"sdfgi",
		&"vegetation_density": 0.85,
		&"aa_mode": &"taa",
	},
	Preset.ULTRA: {
		&"target_resolution": Vector2i(2560, 1440),
		&"target_fps": 60,
		&"ram_budget_gb": 16,
		&"vram_budget_mb": 4096,
		&"render_scale": 1.0,
		&"shadow_cascades": 4,
		&"gi_mode": &"sdfgi",
		&"vegetation_density": 1.0,
		&"aa_mode": &"taa_msaa_2x",
	},
}


static func preset_name(preset: int) -> StringName:
	return PRESET_NAMES.get(preset, &"high") as StringName


static func preset_spec(preset: int) -> Dictionary:
	var clamped_preset := clampi(preset, Preset.LOW, Preset.ULTRA)
	return (PRESET_SPECS[clamped_preset] as Dictionary).duplicate()


static func apply_to_environment(environment: Environment, preset: int = Preset.HIGH) -> void:
	if environment == null:
		return
	var clamped_preset := clampi(preset, Preset.LOW, Preset.ULTRA)

	# Oclusión ambiental (SSAO) activa en todos los presets para asentar
	# unidades y edificios sobre el terreno sin coste excesivo de VRAM.
	environment.ssao_enabled = true
	environment.ssao_radius = 1.0 if clamped_preset == Preset.LOW else 1.1
	match clamped_preset:
		Preset.LOW:
			environment.ssao_intensity = 0.70
			environment.ssao_detail = 0.25
		Preset.MEDIUM:
			environment.ssao_intensity = 0.90
			environment.ssao_detail = 0.35
		Preset.HIGH:
			environment.ssao_intensity = 1.15
			environment.ssao_detail = 0.45
		Preset.ULTRA:
			environment.ssao_intensity = 1.25
			environment.ssao_detail = 0.55
	environment.ssao_power = 1.35
	environment.ssao_light_affect = 0.08

	# Luz indirecta de pantalla (SSIL) a partir de Medio; SDFGI en Alto/Ultra
	# (desactivado en Bajo/Medio para respetar equipos de 2 GB de VRAM).
	environment.ssil_enabled = clamped_preset >= Preset.MEDIUM
	if environment.ssil_enabled:
		environment.ssil_radius = 3.0 if clamped_preset == Preset.MEDIUM else 3.5
		environment.ssil_intensity = 0.50 if clamped_preset == Preset.MEDIUM else 0.65
		environment.ssil_sharpness = 0.85
		environment.ssil_normal_rejection = 1.0

	environment.sdfgi_enabled = clamped_preset >= Preset.HIGH

	# Brillo contenido para no perder contraste en la interfaz ni en los bandos.
	environment.glow_enabled = clamped_preset >= Preset.MEDIUM
	if environment.glow_enabled:
		environment.glow_intensity = 0.25 if clamped_preset == Preset.MEDIUM else 0.35
		environment.glow_strength = 1.0
		environment.glow_bloom = 0.03 if clamped_preset == Preset.MEDIUM else 0.04
		environment.glow_hdr_threshold = 1.1

	# Niebla de profundidad suave: da atmósfera sin ocultar siluetas lejanas.
	environment.fog_enabled = clamped_preset >= Preset.MEDIUM
	if environment.fog_enabled:
		environment.fog_light_color = Color(0.62, 0.72, 0.82)
		environment.fog_light_energy = 0.55
		environment.fog_density = 0.0012 if clamped_preset == Preset.MEDIUM else 0.0015
		environment.fog_sky_affect = 0.15
		environment.fog_aerial_perspective = 0.15 if clamped_preset == Preset.MEDIUM else 0.25

	# Exposición y balance de blancos suaves: el tono filmic se conserva para no
	# lavar la paleta de bando ni el modo daltónico, así que la exposición se queda
	# pegada a la unidad y solo corrige el preset más austero.
	environment.tonemap_mode = environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.06 if clamped_preset == Preset.LOW else 1.0
	environment.tonemap_white = 1.0

	# Niebla volumétrica solo en Alto y Ultra. En el renderizador de
	# compatibilidad no tiene efecto, así que no se usa como prueba de nada: está
	# aquí para que quien juegue en Forward+ tenga la atmósfera completa.
	environment.volumetric_fog_enabled = clamped_preset >= Preset.HIGH
	if environment.volumetric_fog_enabled:
		environment.volumetric_fog_density = 0.008 if clamped_preset == Preset.HIGH else 0.011
		environment.volumetric_fog_albedo = Color(0.80, 0.85, 0.92)
		environment.volumetric_fog_length = 48.0 if clamped_preset == Preset.HIGH else 64.0
		environment.volumetric_fog_ambient_inject = 0.25

	# Ajuste final moderado; el tono filmic se conserva para mantener la
	# lectura y la paleta normativa de materiales.
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.0
	environment.adjustment_contrast = 1.02 if clamped_preset == Preset.LOW else 1.04
	environment.adjustment_saturation = 1.0 if clamped_preset == Preset.LOW else 1.03


static func apply_to_light(sun: DirectionalLight3D, preset: int = Preset.HIGH) -> void:
	if sun == null:
		return
	var clamped_preset := clampi(preset, Preset.LOW, Preset.ULTRA)
	sun.shadow_enabled = true
	match clamped_preset:
		Preset.LOW:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		Preset.MEDIUM:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		_:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	# Sombra con tamaño angular: un sol es un disco, no un punto, y con el disco
	# grande el borde de la sombra se abre. Es lo que evita el filo de cuchillo.
	match clamped_preset:
		Preset.LOW:
			sun.light_angular_distance = 0.4
		Preset.MEDIUM:
			sun.light_angular_distance = 0.7
		Preset.HIGH:
			sun.light_angular_distance = 1.0
		Preset.ULTRA:
			sun.light_angular_distance = 1.3
	sun.shadow_blur = 1.0 if clamped_preset == Preset.LOW else 1.6
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.0
	# Hasta dónde llega la sombra del sol: más lejos en los presets altos, que
	# tienen cascadas de sobra para repartir el detalle.
	match clamped_preset:
		Preset.LOW:
			sun.directional_shadow_max_distance = 60.0
		Preset.MEDIUM:
			sun.directional_shadow_max_distance = 80.0
		Preset.HIGH:
			sun.directional_shadow_max_distance = 110.0
		Preset.ULTRA:
			sun.directional_shadow_max_distance = 140.0
	sun.directional_shadow_fade_start = 0.8


static func apply_to_viewport(viewport: Viewport, preset: int = Preset.HIGH) -> void:
	if viewport == null:
		return
	var clamped_preset := clampi(preset, Preset.LOW, Preset.ULTRA)
	match clamped_preset:
		Preset.LOW:
			viewport.scaling_3d_scale = 0.75
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			viewport.use_taa = false
		Preset.MEDIUM:
			viewport.scaling_3d_scale = 1.0
			viewport.msaa_3d = Viewport.MSAA_2X
			viewport.use_taa = false
		Preset.HIGH:
			viewport.scaling_3d_scale = 1.0
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			viewport.use_taa = true
		Preset.ULTRA:
			viewport.scaling_3d_scale = 1.0
			viewport.msaa_3d = Viewport.MSAA_2X
			viewport.use_taa = true


static func apply_era_atmosphere(
	environment: Environment,
	sun: DirectionalLight3D,
	era_style: Dictionary,
	preset: int = Preset.HIGH
) -> void:
	apply_to_environment(environment, preset)
	apply_to_light(sun, preset)
	var clamped_preset := clampi(preset, Preset.LOW, Preset.ULTRA)
	if sun != null:
		if era_style.has(&"sun_color"):
			sun.light_color = era_style[&"sun_color"] as Color
		if era_style.has(&"sun_energy"):
			sun.light_energy = float(era_style[&"sun_energy"])
	if environment != null and clamped_preset >= Preset.MEDIUM and era_style.has(&"fog_density"):
		var raw_density := clampf(float(era_style[&"fog_density"]), 0.0, 0.05)
		var fog_scale := 0.10 if clamped_preset == Preset.MEDIUM else 0.15
		environment.fog_density = maxf(0.0005, raw_density * fog_scale)
