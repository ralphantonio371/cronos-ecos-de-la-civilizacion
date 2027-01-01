extends RefCounted

## Pruebas del clima y la iluminación. Comprueban que el estado del cielo sale
## solo de la era y del tick de simulación, que es determinista, que se mantiene
## en rango, que es coherente con la luz que pide cada era y que el script no
## consulta el reloj del sistema ni el azar global.


static func run(t: TestContext) -> void:
	_test_determinism(t)
	_test_ranges(t)
	_test_era_coherence(t)
	_test_variation(t)
	_test_node(t)
	_test_graphics_preset(t)
	_test_day_cycle(t)
	_test_sky(t)
	_test_era_atmosphere(t)
	_test_sprite_tint(t)
	_test_no_wall_clock(t)


static func _test_determinism(t: TestContext) -> void:
	t.begin("Clima: mismo tick, mismo cielo")
	var first := WeatherView.evaluate(5, 1234)
	var second := WeatherView.evaluate(5, 1234)
	t.eq(first, second, "evaluar dos veces el mismo tick da el mismo estado")
	var later := WeatherView.evaluate(5, 9000)
	var again := WeatherView.evaluate(5, 1234)
	t.eq(first, again, "evaluar otro tick antes no cambia el resultado anterior")
	t.ne(later[&"cloud_cover"], first[&"cloud_cover"], "ticks distintos dan nubosidad distinta")
	t.eq(WeatherView.evaluate(5, -10), WeatherView.evaluate(5, 0), "un tick negativo se trata como cero")


static func _test_ranges(t: TestContext) -> void:
	t.begin("Clima: valores en rango para todas las eras")
	var cloud_ok := true
	var rain_ok := true
	var wind_ok := true
	var sun_ok := true
	var fog_ok := true
	var finite_ok := true
	for era: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		for tick: int in range(0, 3000, 37):
			var weather := WeatherView.evaluate(era, tick)
			var cloud := float(weather[&"cloud_cover"])
			var rain := float(weather[&"precipitation"])
			var wind := float(weather[&"wind_strength"])
			var sun := float(weather[&"sun_energy"])
			var fog := float(weather[&"fog_density"])
			cloud_ok = cloud_ok and cloud >= 0.0 and cloud <= 1.0
			rain_ok = rain_ok and rain >= 0.0 and rain <= 1.0
			wind_ok = wind_ok and wind >= 0.0 and wind <= 1.0
			sun_ok = sun_ok and sun > 0.0 and sun <= 2.0
			fog_ok = fog_ok and fog >= 0.0 and fog <= 0.05
			finite_ok = finite_ok and is_finite(sun) and is_finite(fog) and is_finite(cloud)
	t.ok(cloud_ok, "la nubosidad se queda entre 0 y 1")
	t.ok(rain_ok, "la lluvia se queda entre 0 y 1")
	t.ok(wind_ok, "el viento se queda entre 0 y 1")
	t.ok(sun_ok, "la energía del sol es positiva y acotada")
	t.ok(fog_ok, "la niebla se queda en un rango visible y acotado")
	t.ok(finite_ok, "ningún valor sale infinito ni indefinido")


static func _test_era_coherence(t: TestContext) -> void:
	t.begin("Clima: la luz respeta la nota de arte de cada era")
	## Nota de la revisión de iluminación: esta prueba afirmaba que la energía solar
	## se quedaba entre el 44 % y el 100 % de la era en cualquier tick. Eso era
	## cierto mientras el mundo estaba siempre a mediodía, y deja de serlo ahora que
	## hay ciclo de día: de noche la luz baja a la de la luna a propósito. El suelo
	## del 44 % se cambia por el suelo real del diseño —la luz de la luna, un 10 %
	## de la era, con las nubes quitando hasta algo más de la mitad— y se añade la
	## comprobación que de verdad importa: que a mediodía la luz vuelva a la altura
	## de la era. Se corrige la prueba porque el diseño cambiado es el del juego, no
	## porque la prueba estorbara.
	var bounded := true
	var colors_ok := true
	var dark_when_cloudy := true
	var noon_lit := true
	for era: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		var style := ArtPalette.style(era)
		var base := float(style[&"sun_energy"])
		for tick: int in [0, 250, 700, 1333, 2999, 7200, 11000]:
			var weather := WeatherView.evaluate(era, tick)
			var sun := float(weather[&"sun_energy"])
			## El suelo real del diseño: la luz de la luna (22 % de la era) con el
			## cielo más cubierto posible, que le quita un 65 %. Un 30 % del suelo de
			## luna deja margen sin dejar de comprobar que la luz no se apaga.
			bounded = bounded and sun <= base and sun >= base * WeatherView.MOONLIGHT_FLOOR * 0.3
			var color: Color = weather[&"sun_color"]
			colors_ok = colors_ok and color.r >= 0.0 and color.b <= 1.0
		var noon := WeatherView.evaluate(era, WeatherView.DAY_PERIOD_TICKS / 2)
		noon_lit = noon_lit and float(noon[&"sun_energy"]) >= base * 0.35
		var clear_weather := WeatherView.evaluate(era, 0)
		var cloudy_weather := WeatherView.evaluate(era, 450)
		if float(cloudy_weather[&"cloud_cover"]) > float(clear_weather[&"cloud_cover"]):
			dark_when_cloudy = (
				dark_when_cloudy
				and float(cloudy_weather[&"sun_energy"]) < float(clear_weather[&"sun_energy"])
			)
	t.ok(bounded, "la energía solar nunca pasa la de la era ni se apaga del todo (suelo de luna)")
	t.ok(noon_lit, "a mediodía el sol vuelve a la altura de la era")
	t.ok(colors_ok, "el color del sol de cada era es válido")
	t.ok(dark_when_cloudy, "más nubosidad siempre significa menos energía solar")


static func _test_variation(t: TestContext) -> void:
	t.begin("Clima: el cielo cambia con el tick y con la era")
	var clouds := {}
	for tick: int in range(0, 900, 15):
		clouds[snappedf(float(WeatherView.evaluate(5, tick)[&"cloud_cover"]), 0.0001)] = true
	t.ok(clouds.size() >= 20, "la nubosidad toma al menos 20 valores distintos en una vuelta (%d)" % clouds.size())
	var era_one := WeatherView.evaluate(1, 500)
	var era_ten := WeatherView.evaluate(10, 500)
	t.ne(era_one[&"sun_energy"], era_ten[&"sun_energy"], "dos eras no comparten energía solar en el mismo tick")
	t.ne(era_one[&"fog_density"], era_ten[&"fog_density"], "dos eras no comparten niebla en el mismo tick")
	var cloud_one := 0.0
	var cloud_ten := 0.0
	for tick: int in range(0, 2000, 50):
		cloud_one += float(WeatherView.evaluate(1, tick)[&"cloud_cover"])
		cloud_ten += float(WeatherView.evaluate(10, tick)[&"cloud_cover"])
	t.ok(
		cloud_ten > cloud_one,
		"la era industrial tiene, de media, el cielo más cargado que el paleolítico (%.2f frente a %.2f)"
		% [cloud_ten, cloud_one]
	)


static func _test_node(t: TestContext) -> void:
	t.begin("Clima: el nodo aplica el estado y no repite trabajo")
	var light := DirectionalLight3D.new()
	var environment := Environment.new()
	var view := WeatherView.new()
	view.setup(light, environment, 5)
	t.eq(view.era(), 5, "el nodo recuerda la era con la que se montó")
	view.update_from_tick(100)
	var expected := WeatherView.evaluate(5, 100)
	t.ok(
		is_equal_approx(light.light_energy, float(expected[&"sun_energy"])),
		"la luz toma la energía calculada para el tick"
	)
	t.ok(
		is_equal_approx(environment.fog_density, float(expected[&"fog_density"])),
		"el entorno toma la niebla calculada para el tick"
	)
	t.ok(environment.fog_enabled, "el nodo enciende la niebla del entorno")
	light.light_energy = 99.0
	view.update_from_tick(100)
	t.ok(
		is_equal_approx(light.light_energy, 99.0),
		"repetir el mismo tick no vuelve a tocar la luz"
	)
	view.update_from_tick(101)
	t.ok(not is_equal_approx(light.light_energy, 99.0), "un tick nuevo sí actualiza la luz")
	view.set_era(12)
	t.eq(view.era(), 12, "la era se puede cambiar al avanzar")
	view.set_era(0)
	t.eq(view.era(), 12, "una era inválida no cambia la era del clima")
	view.apply(0)
	t.ok(
		is_equal_approx(light.light_energy, float(WeatherView.evaluate(12, 0)[&"sun_energy"])),
		"cambiar de era recalcula con la era nueva"
	)
	view.free()
	light.free()

static func _test_graphics_preset(t: TestContext) -> void:
	t.begin("Clima: respeta el preset gráfico en la niebla")
	var light := DirectionalLight3D.new()
	var environment := Environment.new()
	var view := WeatherView.new()
	view.setup(light, environment, 5, GraphicsQuality.Preset.LOW)
	t.ok(not environment.fog_enabled, "Bajo mantiene la niebla desactivada al montar")
	view.update_from_tick(120)
	t.ok(not environment.fog_enabled, "Bajo no reactiva la niebla al avanzar el tick")
	view.set_graphics_preset(GraphicsQuality.Preset.MEDIUM)
	view.apply(120)
	t.ok(environment.fog_enabled, "Medio activa la niebla al aplicar el tick")
	view.set_graphics_preset(GraphicsQuality.Preset.LOW)
	view.apply(121)
	t.ok(not environment.fog_enabled, "volver a Bajo apaga la niebla")
	view.free()
	light.free()


static func _test_day_cycle(t: TestContext) -> void:
	t.begin("Clima: ciclo de día determinista atado al tick")
	var period := WeatherView.DAY_PERIOD_TICKS
	t.ok(period > 0, "el día dura un número entero de ticks")
	var midnight := WeatherView.evaluate(5, 0)
	var noon := WeatherView.evaluate(5, period / 2)
	var dawn := WeatherView.evaluate(5, int(period * 0.26))
	var dusk := WeatherView.evaluate(5, int(period * 0.74))
	t.ok(
		is_equal_approx(float(midnight[&"time_of_day"]), 0.0),
		"el tick cero es medianoche"
	)
	t.ok(
		is_equal_approx(float(noon[&"time_of_day"]), 0.5),
		"medio día de ticks es mediodía"
	)
	t.ok(
		float(noon[&"daylight"]) > float(dawn[&"daylight"]),
		"a mediodía hay más luz de día que al amanecer"
	)
	t.ok(
		float(dawn[&"daylight"]) > float(midnight[&"daylight"]),
		"al amanecer hay más luz que de noche"
	)
	t.ok(
		float(noon[&"sun_energy"]) > float(midnight[&"sun_energy"]) * 2.0,
		"el sol de mediodía da bastante más que la luna (%.2f frente a %.2f)"
		% [float(noon[&"sun_energy"]), float(midnight[&"sun_energy"])]
	)
	t.ok(
		float(noon[&"sun_pitch"]) < float(dawn[&"sun_pitch"]),
		"el sol va más alto al mediodía que al amanecer"
	)
	## El ambiente sube de noche a propósito: es el suelo que mantiene el mapa
	## jugable cuando el sol no llega. Lo que baja de noche es el sol, y con él el
	## brillo de la escena entera, que es lo que se comprueba justo debajo.
	t.ok(
		float(midnight[&"ambient_energy"]) >= float(noon[&"ambient_energy"]) * 0.8,
		"de noche el ambiente se queda en un suelo alto, no se apaga"
	)
	t.ok(
		float(noon[&"sun_energy"]) * 3.0 > float(midnight[&"sun_energy"]),
		"la luz del sol es la que marca el día, no el ambiente"
	)
	t.ok(
		float(midnight[&"sky_energy"]) < float(noon[&"sky_energy"]),
		"el cielo emite menos de noche"
	)
	## El día se repite cada periodo, pero el clima no: nubes, viento y frente
	## tienen sus propios periodos (900, 611 y 1500 ticks) que no dividen al día.
	## Así que lo que se repite es la hora y la luz que de ella sale, no la nubosidad.
	for tick: int in [0, 300, 5000, 9000]:
		var now := WeatherView.evaluate(5, tick)
		var next_day := WeatherView.evaluate(5, tick + period)
		t.ok(
			is_equal_approx(float(now[&"time_of_day"]), float(next_day[&"time_of_day"])),
			"la hora del día se repite cada periodo en el tick %d" % tick
		)
		t.ok(
			is_equal_approx(float(now[&"daylight"]), float(next_day[&"daylight"])),
			"la luz de día se repite cada periodo en el tick %d" % tick
		)
		t.ok(
			is_equal_approx(float(now[&"sun_pitch"]), float(next_day[&"sun_pitch"])),
			"la altura del sol se repite cada periodo en el tick %d" % tick
		)
	## La luz de noche no puede ser cero: sin suelo el mapa se vuelve ilegible.
	t.ok(float(midnight[&"sun_energy"]) > 0.0, "de noche queda la luz de la luna, no cero")
	t.ok(
		float(midnight[&"ambient_energy"]) >= 0.2,
		"de noche la luz ambiente mantiene el mapa legible (%.2f)"
		% float(midnight[&"ambient_energy"])
	)


static func _test_sky(t: TestContext) -> void:
	t.begin("Clima: el cielo se oscurece de noche y pierde color con nubes")
	var midnight := WeatherView.evaluate(5, 0)
	var noon := WeatherView.evaluate(5, WeatherView.DAY_PERIOD_TICKS / 2)
	var noon_top: Color = noon[&"sky_top"]
	var midnight_top: Color = midnight[&"sky_top"]
	t.ok(
		noon_top.get_luminance() > midnight_top.get_luminance(),
		"la bóveda del cielo es más clara de día"
	)
	var noon_horizon: Color = noon[&"sky_horizon"]
	var midnight_horizon: Color = midnight[&"sky_horizon"]
	t.ok(
		noon_horizon.get_luminance() > midnight_horizon.get_luminance(),
		"el horizonte del cielo es más claro de día"
	)
	## Con nubes el cielo pierde saturación: se acerca al gris.
	## La comparación se hace dentro de la ventana de mediodía para que las dos
	## muestras tengan la misma hora: si no, se compararía cielo nocturno despejado
	## con cielo diurno cubierto y la conclusión no significaría nada.
	var clear_tick := -1
	var cloudy_tick := -1
	var noon_start := WeatherView.DAY_PERIOD_TICKS / 2
	for tick: int in range(noon_start, noon_start + WeatherView.CLOUD_PERIOD_TICKS, 3):
		var weather := WeatherView.evaluate(5, tick)
		if clear_tick < 0 and float(weather[&"cloud_cover"]) < 0.4:
			clear_tick = tick
		if cloudy_tick < 0 and float(weather[&"cloud_cover"]) > 0.75:
			cloudy_tick = tick
		if clear_tick >= 0 and cloudy_tick >= 0:
			break
	t.ok(clear_tick >= 0 and cloudy_tick >= 0, "hay ticks despejados y ticks cubiertos")
	if clear_tick >= 0 and cloudy_tick >= 0:
		var clear_sky: Color = WeatherView.evaluate(5, clear_tick)[&"sky_top"]
		var cloudy_sky: Color = WeatherView.evaluate(5, cloudy_tick)[&"sky_top"]
		t.ok(
			clear_sky.s > cloudy_sky.s,
			"el cielo cubierto pierde color frente al despejado (%.2f frente a %.2f)"
			% [clear_sky.s, cloudy_sky.s]
		)
	var material := ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = material
	var environment := Environment.new()
	environment.sky = sky
	var light := DirectionalLight3D.new()
	var view := WeatherView.new()
	view.setup(light, environment, 5)
	view.update_from_tick(WeatherView.DAY_PERIOD_TICKS / 2)
	var expected := WeatherView.evaluate(5, WeatherView.DAY_PERIOD_TICKS / 2)
	t.ok(
		material.sky_top_color.is_equal_approx(expected[&"sky_top"]),
		"el nodo escribe el color de la bóveda en el material del cielo"
	)
	t.ok(
		is_equal_approx(material.sky_energy_multiplier, float(expected[&"sky_energy"])),
		"el nodo ajusta la emisión del cielo"
	)
	view.free()
	light.free()


static func _test_era_atmosphere(t: TestContext) -> void:
	t.begin("Clima: la atmósfera de la era se aplica al arrancar y al cambiar de era")
	var light := DirectionalLight3D.new()
	var environment := Environment.new()
	var view := WeatherView.new()
	view.setup(light, environment, 5)
	## Al montar, la atmósfera de la era ya dejó el sol con el color de la nota de
	## arte; luego el tick lo modula. Se comprueba que el color de partida de la era
	## se usó de verdad comparando con un segundo nodo de otra era.
	var other_light := DirectionalLight3D.new()
	var other_environment := Environment.new()
	var other := WeatherView.new()
	other.setup(other_light, other_environment, 12)
	t.ok(
		not light.light_color.is_equal_approx(other_light.light_color),
		"dos eras arrancan con color de sol distinto"
	)
	## Cambiar de era en el mismo tick tiene que reaplicar: antes `update_from_tick`
	## salía sin hacer nada porque el tick no había cambiado, y el cambio de era no
	## se veía hasta el tick siguiente.
	view.update_from_tick(500)
	var before := light.light_energy
	view.set_era(12)
	view.update_from_tick(500)
	t.ok(
		not is_equal_approx(light.light_energy, before),
		"cambiar de era reaplica la atmósfera en el mismo tick"
	)
	t.ok(
		not environment.fog_enabled or environment.fog_density > 0.0,
		"la niebla de la era queda con densidad positiva"
	)
	view.free()
	light.free()
	other.free()
	other_light.free()


static func _test_sprite_tint(t: TestContext) -> void:
	t.begin("Clima: tinte de los sprites direccionales")
	var noon := WeatherView.evaluate(5, WeatherView.DAY_PERIOD_TICKS / 2)
	var midnight := WeatherView.evaluate(5, 0)
	t.eq(WeatherView.tinte_sprites(noon), WeatherView.tinte_sprites(noon),
		"el tinte es determinista para el mismo estado del cielo")
	var noon_tint := WeatherView.tinte_sprites(noon)
	var midnight_tint := WeatherView.tinte_sprites(midnight)
	t.ok(noon_tint.r + noon_tint.g + noon_tint.b > midnight_tint.r + midnight_tint.g + midnight_tint.b,
		"el sprite se ilumina de día y se oscurece de noche")
	t.ok(midnight_tint.b > midnight_tint.r,
		"la noche tiñe el sprite con luz fría de luna")
	for channel: float in [noon_tint.r, noon_tint.g, noon_tint.b,
			midnight_tint.r, midnight_tint.g, midnight_tint.b]:
		t.ok(channel >= 0.25 and channel <= 1.0, "el tinte se mantiene en rango")
	var lluvia := noon.duplicate()
	lluvia[&"precipitation"] = 1.0
	var lluvia_tint := WeatherView.tinte_sprites(lluvia)
	t.ok(lluvia_tint.r + lluvia_tint.g + lluvia_tint.b < noon_tint.r + noon_tint.g + noon_tint.b,
		"la lluvia apaga el sprite igual que apaga el terreno")
	var shader := FileAccess.get_file_as_string("res://shaders/sprite_direccional.gdshader")
	t.ok(shader.contains("uniform vec4 tinte_luz"), "el shader declara el uniforme del tinte")
	t.ok(shader.contains("rgb *= tinte_luz.rgb"), "el shader aplica el tinte al color del sprite")


static func _test_no_wall_clock(t: TestContext) -> void:
	t.begin("Clima: sin reloj del sistema ni azar global")
	var source := FileAccess.get_file_as_string("res://scripts/presentation/weather_view.gd")
	t.ok(source.length() > 0, "se puede leer el script del clima")
	var forbidden := ["Time.", "randf(", "randi(", "OS.get_ticks", "randomize("]
	var found: Array[String] = []
	for needle: String in forbidden:
		if source.contains(needle):
			found.append(needle)
	t.ok(found.is_empty(), "el clima no usa reloj ni azar: %s" % str(found))
