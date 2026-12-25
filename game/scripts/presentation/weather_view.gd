class_name WeatherView
extends Node3D

## Clima e iluminación de la partida. Solo presentación: lee la era y el tick de
## la simulación, y de ahí saca el estado del cielo. No consulta el reloj del
## sistema, no usa el azar global y no altera la simulación.
##
## La regla es que el mismo tick y la misma era den siempre el mismo clima, en
## cualquier orden de llamada y en cualquier máquina. Por eso todo el cálculo es
## aritmética entera con un hash propio y ondas de fase, sin `randf`, sin
## `Time` y sin acumular estado entre cuadros.

## Periodo de la onda de nubosidad, en ticks de simulación (20 Hz).
const CLOUD_PERIOD_TICKS := 900
## Periodo del viento, en ticks. Es distinto del de nubosidad para que la
## combinación no se repita pronto.
const WIND_PERIOD_TICKS := 611
## Cada cuánto cambia el frente de lluvia, en ticks.
const FRONT_PERIOD_TICKS := 1500

var _light: DirectionalLight3D
var _environment: Environment
var _era: int = 1
var _last_tick: int = -1
var _graphics_preset: int = GraphicsQuality.Preset.HIGH


func setup(light: DirectionalLight3D, environment: Environment, era: int, preset: int = GraphicsQuality.Preset.HIGH) -> void:
	_light = light
	_environment = environment
	_era = era if ArtPalette.has_era(era) else 1
	_last_tick = -1
	_graphics_preset = clampi(preset, GraphicsQuality.Preset.LOW, GraphicsQuality.Preset.ULTRA)
	apply(0)


func era() -> int:
	return _era


func set_era(era: int) -> void:
	if ArtPalette.has_era(era):
		_era = era

func set_graphics_preset(preset: int) -> void:
	_graphics_preset = clampi(preset, GraphicsQuality.Preset.LOW, GraphicsQuality.Preset.ULTRA)
	
func update_from_tick(tick: int) -> void:
	## Punto de entrada del bucle de presentación. Repetir el mismo tick no
	## vuelve a tocar los nodos, y un tick menor reconstruye el estado igual.
	if tick == _last_tick:
		return
	_last_tick = tick
	apply(tick)


func apply(tick: int) -> void:
	var weather := evaluate(_era, tick)
	if _light != null:
		_light.light_energy = float(weather[&"sun_energy"])
		_light.light_color = weather[&"sun_color"]
		_light.rotation_degrees = Vector3(
			float(weather[&"sun_pitch"]),
			float(weather[&"sun_yaw"]),
			0.0
		)
	if _environment != null:
		var fog_active := _graphics_preset >= GraphicsQuality.Preset.MEDIUM
		_environment.fog_enabled = fog_active
		if fog_active:
			_environment.fog_density = float(weather[&"fog_density"])
			_environment.fog_light_color = weather[&"fog_color"]
		_environment.ambient_light_energy = float(weather[&"ambient_energy"])


static func evaluate(era: int, tick: int) -> Dictionary:
	## Estado del clima para una era y un tick. Puro: mismas entradas, mismas
	## salidas, sin efectos laterales.
	var style := ArtPalette.style(era)
	var safe_tick := maxi(tick, 0)
	var cloud := 0.30 + 0.55 * _wave(safe_tick, CLOUD_PERIOD_TICKS, _hash(era, 17))
	## Las eras industriales en adelante tienen un cielo más cargado: la nota de
	## arte de la era 10 en adelante habla de humo y smog.
	var industrial := clampf(float(era - 8) / 7.0, 0.0, 1.0)
	cloud = clampf(cloud + industrial * 0.18, 0.0, 1.0)
	var front := _wave(safe_tick, FRONT_PERIOD_TICKS, _hash(era, 91))
	var precipitation := clampf((front - 0.72) / 0.28, 0.0, 1.0) * clampf(cloud - 0.35, 0.0, 1.0)
	var wind_strength := 0.15 + 0.85 * _wave(safe_tick, WIND_PERIOD_TICKS, _hash(era, 53))
	var sun_energy := float(style[&"sun_energy"]) * (1.0 - 0.55 * cloud)
	var base_fog := float(style[&"fog_density"])
	var fog_density := base_fog * (1.0 + 1.2 * cloud) + precipitation * 0.006
	return {
		&"cloud_cover": cloud,
		&"precipitation": precipitation,
		&"wind_strength": wind_strength,
		&"wind_yaw": _wave(safe_tick, WIND_PERIOD_TICKS, _hash(era, 211)) * 360.0,
		&"sun_energy": sun_energy,
		&"sun_color": (style[&"sun_color"] as Color).lerp(Color(0.78, 0.82, 0.88), cloud * 0.6),
		&"sun_pitch": -58.0 + 12.0 * _wave(safe_tick, CLOUD_PERIOD_TICKS, _hash(era, 137)),
		&"sun_yaw": -35.0 + 25.0 * _wave(safe_tick, WIND_PERIOD_TICKS, _hash(era, 173)),
		&"fog_density": fog_density,
		&"fog_color": (style[&"primary"] as Color).lerp(Color(0.70, 0.74, 0.78), 0.55),
		&"ambient_energy": 0.85 + 0.45 * (1.0 - cloud),
	}


static func _wave(tick: int, period: int, salt: int) -> float:
	## Onda determinista en [0, 1] con la fase desplazada por la sal. No usa
	## senos del reloj: la fase sale del tick, así que no depende del render.
	var phase := float((tick + salt) % period) / float(period)
	## Curva triangular suave, sin llamadas trigonométricas y sin estado.
	var triangle := 1.0 - absf(phase * 2.0 - 1.0)
	return triangle * triangle * (3.0 - 2.0 * triangle)


static func _hash(a: int, b: int) -> int:
	## Mezcla entera de dos valores. Se usa para que cada era tenga una fase
	## distinta sin depender del azar global ni del orden de llamada.
	var h := (a * 374761393 + b * 668265263) & 0x7FFFFFFF
	h = (h ^ (h >> 13)) * 1274126177
	return h & 0x7FFFFFFF
