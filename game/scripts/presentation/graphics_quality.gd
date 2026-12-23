class_name GraphicsQuality
extends RefCounted

## Base de presentación disponible con Godot 4.8 oficial. No usa el fork
## Mariner, no carga assets externos y no convierte la escena en fotorrealista:
## solo activa efectos de entorno conservadores sobre la dirección visual
## vigente. La simulación no depende de este módulo.


static func apply_to_environment(environment: Environment) -> void:
	if environment == null:
		return
	# Oclusión y luz indirecta: asientan unidades y edificios sobre el terreno
	# sin cambiar la geometría ni la lectura de los colores de bando.
	environment.ssao_enabled = true
	environment.ssao_radius = 1.1
	environment.ssao_intensity = 1.15
	environment.ssao_power = 1.35
	environment.ssao_detail = 0.45
	environment.ssao_light_affect = 0.08
	environment.ssil_enabled = true
	environment.ssil_radius = 3.5
	environment.ssil_intensity = 0.65
	environment.ssil_sharpness = 0.85
	environment.ssil_normal_rejection = 1.0

	# Brillo contenido para no perder contraste en la interfaz ni en los bandos.
	environment.glow_enabled = true
	environment.glow_intensity = 0.35
	environment.glow_strength = 1.0
	environment.glow_bloom = 0.04
	environment.glow_hdr_threshold = 1.1

	# Niebla de profundidad suave: da atmósfera sin ocultar siluetas lejanas.
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.62, 0.72, 0.82)
	environment.fog_light_energy = 0.55
	environment.fog_density = 0.0015
	environment.fog_sky_affect = 0.15
	environment.fog_aerial_perspective = 0.25

	# Ajuste final moderado; el tono filmic y la exposición siguen siendo los
	# actuales para no alterar la paleta normativa de docs/08.
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.0
	environment.adjustment_contrast = 1.04
	environment.adjustment_saturation = 1.03
