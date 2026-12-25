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
	var bounded := true
	var colors_ok := true
	var dark_when_cloudy := true
	for era: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		var style := ArtPalette.style(era)
		var base := float(style[&"sun_energy"])
		for tick: int in [0, 250, 700, 1333, 2999]:
			var weather := WeatherView.evaluate(era, tick)
			var sun := float(weather[&"sun_energy"])
			bounded = bounded and sun <= base and sun >= base * 0.44
			var color: Color = weather[&"sun_color"]
			colors_ok = colors_ok and color.r >= 0.0 and color.b <= 1.0
		var clear_weather := WeatherView.evaluate(era, 0)
		var cloudy_weather := WeatherView.evaluate(era, 450)
		if float(cloudy_weather[&"cloud_cover"]) > float(clear_weather[&"cloud_cover"]):
			dark_when_cloudy = (
				dark_when_cloudy
				and float(cloudy_weather[&"sun_energy"]) < float(clear_weather[&"sun_energy"])
			)
	t.ok(bounded, "la energía solar se mueve entre el 44 % y el 100 % de la era")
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
