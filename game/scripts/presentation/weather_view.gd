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
##
## Sobre ese clima corre un ciclo de día: el sol sale, cruza el cielo y se pone
## dentro del mismo tick, así que la hora de la partida también es determinista y
## dos clientes ven la misma luz a la misma hora. De noche no se apaga el mundo:
## queda la luz de la luna, fría y floja, porque un mapa negro no se puede jugar.

## Periodo de la onda de nubosidad, en ticks de simulación (20 Hz).
const CLOUD_PERIOD_TICKS := 900
## Periodo del viento, en ticks. Es distinto del de nubosidad para que la
## combinación no se repita pronto.
const WIND_PERIOD_TICKS := 611
## Cada cuánto cambia el frente de lluvia, en ticks.
const FRONT_PERIOD_TICKS := 1500
## Duración de un día completo, en ticks: doce minutos de partida. Un día corto
## deja ver el amanecer y el atardecer sin esperar, y no obliga a jugar a oscuras
## demasiado rato.
const DAY_PERIOD_TICKS := 14400
## Fracción de la energía solar de la era que queda de noche. No es cero: la luz
## de la luna deja el terreno legible y las siluetas se siguen distinguiendo. La
## primera versión con 0,10 daba una media de brillo de 0,03 sobre 1, o sea un mapa
## negro; con 0,22 la noche se lee y sigue estando claramente por debajo del día.
const MOONLIGHT_FLOOR := 0.22
## Color de la luz cuando el sol está bajo, al amanecer y al atardecer.
const WARM_LIGHT := Color(1.0, 0.72, 0.46)
## Color de la luz de noche.
const COOL_LIGHT := Color(0.58, 0.70, 0.92)
## Color del cielo cuando el sol está bajo. Es más saturado que el de la luz: el
## resplandor del horizonte se ve más encendido que la luz que da.
const SUNSET_SKY := Color(0.95, 0.45, 0.22)
## Escala que convierte la niebla de la nota de arte en niebla de motor. Es la
## misma que usa `GraphicsQuality.apply_era_atmosphere`, para que no haya dos
## densidades de niebla distintas para la misma era.
const FOG_SCALE := 0.15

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
	_apply_era_atmosphere()
	apply(0)


func era() -> int:
	return _era


func set_era(era: int) -> void:
	## Cambiar de era vuelve a aplicar la atmósfera de la era —color y energía del
	## sol, niebla base— y obliga a recalcular en el siguiente cuadro aunque el
	## tick sea el mismo: si no, el cambio de era no se vería hasta el tick
	## siguiente.
	if not ArtPalette.has_era(era):
		return
	_era = era
	_last_tick = -1
	_apply_era_atmosphere()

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
		_environment.ambient_light_color = weather[&"ambient_color"]
		_apply_sky(weather)
	## Los sprites usan un shader sin luces: el tinte del ciclo de día y del
	## clima se reparte por grupo para que sigan la hora igual que el terreno.
	if is_inside_tree():
		get_tree().call_group(&"sprites_direccionales", "fijar_tinte_luz", tinte_sprites(weather))


static func tinte_sprites(weather: Dictionary) -> Color:
	## Tinte multiplicativo para `sprite_direccional.gdshader`. Puro y
	## determinista: mismas entradas, mismo color. A mediodía queda cerca del
	## blanco para no desplazar el contraste ya aprobado del HUD sobre el arte;
	## de noche baja a luz de luna fría y con nube o lluvia pierde intensidad,
	## igual que hace el terreno con el sol y el ambiente.
	var daylight := clampf(float(weather[&"daylight"]), 0.0, 1.0)
	var sun: Color = weather[&"sun_color"]
	var cloud := clampf(float(weather[&"cloud_cover"]), 0.0, 1.0)
	var precipitation := clampf(float(weather[&"precipitation"]), 0.0, 1.0)
	## De noche el matiz frío pesa más; al mediodía el sol solo da un calor
	## suave para no teñir de más los materiales horneados.
	var matiz := Color.WHITE.lerp(sun, lerpf(0.65, 0.15, daylight))
	var intensidad := lerpf(0.42, 1.0, daylight) * (1.0 - 0.10 * cloud - 0.10 * precipitation)
	return Color(
		clampf(matiz.r * intensidad, 0.25, 1.0),
		clampf(matiz.g * intensidad, 0.25, 1.0),
		clampf(matiz.b * intensidad, 0.25, 1.0),
		1.0
	)


func _apply_sky(weather: Dictionary) -> void:
	## El cielo sigue al clima y a la hora: de noche se va a azul oscuro, al alba y
	## al atardecer se enciende en el horizonte y con nubes pierde color. El disco
	## del sol lo dibuja el propio cielo a partir de la luz direccional, así que no
	## hay que colocarlo a mano y nunca se descoloca de la luz.
	if _environment == null or _environment.sky == null:
		return
	var material := _environment.sky.sky_material as ProceduralSkyMaterial
	if material == null:
		return
	material.sky_top_color = weather[&"sky_top"]
	material.sky_horizon_color = weather[&"sky_horizon"]
	material.ground_horizon_color = weather[&"ground_horizon"]
	material.ground_bottom_color = (weather[&"ground_horizon"] as Color).darkened(0.35)
	material.sky_energy_multiplier = float(weather[&"sky_energy"])


func _apply_era_atmosphere() -> void:
	## La atmósfera de la era es la base: color y energía del sol y niebla de la
	## nota de arte. El clima y la hora modulan encima en cada tick.
	GraphicsQuality.apply_era_atmosphere(
		_environment, _light, ArtPalette.style(_era), _graphics_preset
	)


static func evaluate(era: int, tick: int) -> Dictionary:
	## Estado del clima y de la luz para una era y un tick. Puro: mismas entradas,
	## mismas salidas, sin efectos laterales.
	var style := ArtPalette.style(era)
	var safe_tick := maxi(tick, 0)
	## 0 es medianoche y 0.5 mediodía. La altura del sol sale de un seno sobre ese
	## día, así que amanecer y atardecer caen donde tienen que caer.
	var time_of_day := float(safe_tick % DAY_PERIOD_TICKS) / float(DAY_PERIOD_TICKS)
	var elevation := sin(TAU * (time_of_day - 0.25))
	var daylight := _smooth(clampf((elevation + 0.10) / 0.40, 0.0, 1.0))
	## Luz dorada: solo con el sol bajo y ya de día, que es cuando el sol atraviesa
	## más aire y se enciende.
	## La ventana dorada se abre con el sol bajo: con el divisor anterior solo se
	## encendía con el sol casi en el horizonte y las capturas de alba y atardecer
	## salían sin nada de calor.
	var golden := _smooth(clampf(1.0 - absf(elevation) / 0.40, 0.0, 1.0)) * daylight
	var cloud := 0.30 + 0.55 * _wave(safe_tick, CLOUD_PERIOD_TICKS, _hash(era, 17))
	## Las eras industriales en adelante tienen un cielo más cargado: la nota de
	## arte de la era 10 en adelante habla de humo y smog.
	var industrial := clampf(float(era - 8) / 7.0, 0.0, 1.0)
	cloud = clampf(cloud + industrial * 0.18, 0.0, 1.0)
	var front := _wave(safe_tick, FRONT_PERIOD_TICKS, _hash(era, 91))
	var precipitation := clampf((front - 0.72) / 0.28, 0.0, 1.0) * clampf(cloud - 0.35, 0.0, 1.0)
	var wind_strength := 0.15 + 0.85 * _wave(safe_tick, WIND_PERIOD_TICKS, _hash(era, 53))
	var era_energy := float(style[&"sun_energy"])
	## La energía del sol va de la luz de la luna al sol de la era, y las nubes le
	## quitan hasta algo más de la mitad.
	var sun_energy := (
		era_energy
		* (MOONLIGHT_FLOOR + (1.0 - MOONLIGHT_FLOOR) * daylight)
		* (1.0 - 0.65 * cloud)
	)
	var sun_color := (style[&"sun_color"] as Color).lerp(WARM_LIGHT, golden * 0.55)
	sun_color = sun_color.lerp(COOL_LIGHT, (1.0 - daylight) * 0.85)
	sun_color = sun_color.lerp(Color(0.80, 0.82, 0.86), cloud * 0.5)
	## La niebla de la era se escala igual que en `GraphicsQuality` para que la
	## atmósfera de la era y el clima no sean dos modelos distintos de la misma
	## niebla: aquí solo se modula la base que ya fija la nota de arte.
	var base_fog := float(style[&"fog_density"]) * FOG_SCALE
	var fog_density := maxf(0.0004, base_fog * (1.0 + 1.8 * cloud) + precipitation * 0.006)
	var fog_color := (style[&"primary"] as Color).lerp(Color(0.70, 0.74, 0.78), 0.55)
	fog_color = fog_color.lerp(Color(0.09, 0.12, 0.19), (1.0 - daylight) * 0.7)
	var ambient_color := Color(0.42, 0.50, 0.66).lerp(Color(0.55, 0.60, 0.68), daylight)
	ambient_color = ambient_color.lerp(WARM_LIGHT, golden * 0.18)
	var overcast := Color(0.30, 0.32, 0.36) * (0.22 + 0.78 * daylight)
	var sky_top := Color(0.02, 0.03, 0.08).lerp(Color(0.18, 0.32, 0.55), daylight)
	var sky_horizon := Color(0.05, 0.06, 0.13).lerp(Color(0.62, 0.72, 0.82), daylight)
	sky_horizon = sky_horizon.lerp(SUNSET_SKY, golden * 0.70)
	sky_top = sky_top.lerp(SUNSET_SKY, golden * 0.22)
	## La mitad baja de la bóveda toma el color de la niebla: es el terreno lejano
	## fundido en bruma, que es lo que de verdad hay ahí. Con un color propio se veía
	## una banda oscura dura justo encima de la isla, y en las capturas de alba y
	## atardecer era lo primero que saltaba a la vista.
	var ground_horizon := fog_color.lerp(sky_horizon, 0.35)
	return {
		&"time_of_day": time_of_day,
		&"daylight": daylight,
		&"cloud_cover": cloud,
		&"precipitation": precipitation,
		&"wind_strength": wind_strength,
		&"wind_yaw": _wave(safe_tick, WIND_PERIOD_TICKS, _hash(era, 211)) * 360.0,
		&"sun_energy": sun_energy,
		&"sun_color": sun_color,
		## El sol recorre el cielo: alto al mediodía y bajo al alba y al atardecer.
		## No llega a vertical del todo —de -62° como mucho— porque con el sol a
		## plomo no hay sombra lateral y el terreno se ve plano y lavado, que es
		## justo lo que la captura de mediodía enseñó en la primera pasada. De noche
		## la luz viene rasa, como la de la luna.
		&"sun_pitch": -(10.0 + 52.0 * maxf(elevation, 0.0)),
		&"sun_yaw": -35.0 + 25.0 * _wave(safe_tick, WIND_PERIOD_TICKS, _hash(era, 173)),
		&"fog_density": fog_density,
		&"fog_color": fog_color,
		## El ambiente va al revés de lo que pediría la física, y a propósito: de día
		## manda el sol y el ambiente se queda bajo para que la escena no se lave —con
		## 0,72 de ambiente el suelo medía 0,57 de brillo frente a los 0,43 de la
		## captura de vegetación ya aprobada—, y de noche el ambiente sostiene el mapa
		## porque el sol casi no llega. El contraste día-noche lo da el sol, no el
		## ambiente.
		&"ambient_energy": (0.24 + 0.20 * (1.0 - daylight)) * (1.0 - 0.18 * cloud),
		&"ambient_color": ambient_color,
		&"sky_top": sky_top.lerp(overcast, cloud * 0.8),
		&"sky_horizon": sky_horizon.lerp(overcast.lightened(0.25), cloud * 0.65),
		&"ground_horizon": ground_horizon.lerp(overcast.darkened(0.2), cloud * 0.5),
		&"sky_energy": 0.55 + 0.45 * daylight,
	}


static func _smooth(value: float) -> float:
	## Curva suave entre 0 y 1: evita que la luz salte al cruzar el horizonte.
	var clamped := clampf(value, 0.0, 1.0)
	return clamped * clamped * (3.0 - 2.0 * clamped)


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
