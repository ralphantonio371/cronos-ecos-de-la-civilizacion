class_name GraphicsQuality
extends RefCounted

## Base de presentación disponible con Godot 4.8 oficial. No usa el fork
## Mariner, no carga assets externos y no convierte la escena en fotorrealista:
## solo activa efectos de entorno conservadores sobre la dirección visual
## vigente. La simulación no depende de este módulo.

enum Preset {
	LOW,
	MEDIUM,
	HIGH,
}

const PRESET_NAMES := {
	Preset.LOW: &"low",
	Preset.MEDIUM: &"medium",
	Preset.HIGH: &"high",
}


static func preset_name(preset: int) -> StringName:
	return PRESET_NAMES.get(preset, &"high") as StringName


static func apply_to_environment(environment: Environment, preset: int = Preset.HIGH) -> void:
	if environment == null:
		return
	var clamped_preset := clampi(preset, Preset.LOW, Preset.HIGH)

	# Oclusión y luz indirecta: asientan unidades y edificios sobre el terreno
	# sin cambiar la geometría ni la lectura de los colores de bando.
	if clamped_preset == Preset.LOW:
		environment.ssao_enabled = false
		environment.ssil_enabled = false
		environment.glow_enabled = false
		environment.fog_enabled = false
		environment.adjustment_enabled = true
		environment.adjustment_brightness = 1.0
		environment.adjustment_contrast = 1.02
		environment.adjustment_saturation = 1.0
		return

	environment.ssao_enabled = true
	environment.ssao_radius = 1.1
	environment.ssao_intensity = 0.85 if clamped_preset == Preset.MEDIUM else 1.15
	environment.ssao_power = 1.35
	environment.ssao_detail = 0.35 if clamped_preset == Preset.MEDIUM else 0.45
	environment.ssao_light_affect = 0.08

	if clamped_preset == Preset.HIGH:
		environment.ssil_enabled = true
		environment.ssil_radius = 3.5
		environment.ssil_intensity = 0.65
		environment.ssil_sharpness = 0.85
		environment.ssil_normal_rejection = 1.0
	else:
		environment.ssil_enabled = false

	# Brillo contenido para no perder contraste en la interfaz ni en los bandos.
	environment.glow_enabled = true
	environment.glow_intensity = 0.25 if clamped_preset == Preset.MEDIUM else 0.35
	environment.glow_strength = 1.0
	environment.glow_bloom = 0.03 if clamped_preset == Preset.MEDIUM else 0.04
	environment.glow_hdr_threshold = 1.1

	# Niebla de profundidad suave: da atmósfera sin ocultar siluetas lejanas.
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.62, 0.72, 0.82)
	environment.fog_light_energy = 0.55
	environment.fog_density = 0.0012 if clamped_preset == Preset.MEDIUM else 0.0015
	environment.fog_sky_affect = 0.15
	environment.fog_aerial_perspective = 0.15 if clamped_preset == Preset.MEDIUM else 0.25

	# Ajuste final moderado; el tono filmic y la exposición siguen siendo los
	# actuales para no alterar la paleta normativa de docs/08.
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.0
	environment.adjustment_contrast = 1.04
	environment.adjustment_saturation = 1.03


static func apply_to_light(sun: DirectionalLight3D, preset: int = Preset.HIGH) -> void:
	if sun == null:
		return
	var clamped_preset := clampi(preset, Preset.LOW, Preset.HIGH)
	sun.shadow_enabled = clamped_preset != Preset.LOW


static func apply_era_atmosphere(
	environment: Environment,
	sun: DirectionalLight3D,
	era_style: Dictionary,
	preset: int = Preset.HIGH
) -> void:
	apply_to_environment(environment, preset)
	apply_to_light(sun, preset)
	var clamped_preset := clampi(preset, Preset.LOW, Preset.HIGH)
	if sun != null:
		if era_style.has(&"sun_color"):
			sun.light_color = era_style[&"sun_color"] as Color
		if era_style.has(&"sun_energy"):
			sun.light_energy = float(era_style[&"sun_energy"])
	if environment != null and clamped_preset != Preset.LOW and era_style.has(&"fog_density"):
		var raw_density := clampf(float(era_style[&"fog_density"]), 0.0, 0.05)
		var fog_scale := 0.10 if clamped_preset == Preset.MEDIUM else 0.15
		environment.fog_density = maxf(0.0005, raw_density * fog_scale)
