extends RefCounted

## Pruebas de audio. Miden propiedades reales de los flujos sintetizados
## (formato, frecuencia de muestreo, canales, duración, pico y valor eficaz),
## comprueban la mezcla adaptativa y que ni la biblioteca ni el director
## consultan el reloj del sistema ni el azar global.


static func run(t: TestContext) -> void:
	_test_sfx_properties(t)
	_test_sfx_determinism(t)
	_test_music_properties(t)
	_test_music_era_variation(t)
	_test_mixer(t)
	_test_decibels(t)
	_test_director(t)
	_test_no_wall_clock(t)


static func _test_sfx_properties(t: TestContext) -> void:
	t.begin("Audio: propiedades de los efectos")
	t.eq(AudioLibrary.SFX_DEFS.size(), 6, "hay seis efectos de sonido definidos")
	var all_ok := true
	var peak_ok := true
	var energy_ok := true
	var details: Array[String] = []
	for id: StringName in AudioLibrary.SFX_DEFS.keys():
		var stream := AudioLibrary.sfx(id)
		if stream == null:
			all_ok = false
			continue
		var expected := float(AudioLibrary.SFX_DEFS[id][&"seconds"])
		var duration := AudioLibrary.duration_seconds(stream)
		var format_ok := (
			stream.format == AudioStreamWAV.FORMAT_16_BITS
			and stream.mix_rate == AudioLibrary.SAMPLE_RATE
			and not stream.stereo
		)
		var length_ok := absf(duration - expected) <= expected * 0.05
		all_ok = all_ok and format_ok and length_ok
		var measured_peak := AudioLibrary.peak(stream)
		peak_ok = peak_ok and measured_peak <= AudioLibrary.PEAK_LIMIT
		peak_ok = peak_ok and measured_peak >= AudioLibrary.TARGET_PEAK * 0.95
		energy_ok = energy_ok and AudioLibrary.rms(stream) > 0.01
		details.append("%s %.0f ms pico %.3f" % [String(id), duration * 1000.0, measured_peak])
	t.ok(all_ok, "cada efecto tiene 16 bits, 22050 Hz, mono y su duración declarada")
	t.ok(peak_ok, "ningún efecto satura y todos llegan al pico objetivo")
	t.ok(energy_ok, "todos los efectos tienen energía real, no solo un pico")
	print("  " + " | ".join(details))
	t.ok(AudioLibrary.sfx(&"inexistente") == null, "un efecto desconocido no devuelve sonido")


static func _test_sfx_determinism(t: TestContext) -> void:
	t.begin("Audio: los efectos son deterministas")
	var first := AudioLibrary.sfx(&"victoria")
	var second := AudioLibrary.sfx(&"victoria")
	t.eq(AudioLibrary.frame_count(first), AudioLibrary.frame_count(second), "las dos síntesis duran lo mismo")
	t.eq(first.data, second.data, "las dos síntesis dan las mismas muestras")
	t.ne(
		AudioLibrary.sfx(&"victoria").data,
		AudioLibrary.sfx(&"derrota").data,
		"dos efectos distintos no comparten muestras"
	)


static func _test_music_properties(t: TestContext) -> void:
	t.begin("Audio: propiedades de la música")
	t.eq(AudioLibrary.MUSIC_LAYERS.size(), 4, "hay cuatro capas de música")
	var all_ok := true
	var loop_ok := true
	var peak_ok := true
	for era: int in [1, 5, 10, 15]:
		for layer: StringName in AudioLibrary.MUSIC_LAYERS.keys():
			var stream := AudioLibrary.music_layer(era, layer)
			if stream == null:
				all_ok = false
				continue
			all_ok = all_ok and stream.mix_rate == AudioLibrary.SAMPLE_RATE
			all_ok = all_ok and not stream.stereo
			all_ok = all_ok and absf(AudioLibrary.duration_seconds(stream) - AudioLibrary.MUSIC_SECONDS) <= 0.01
			loop_ok = loop_ok and stream.loop_mode == AudioStreamWAV.LOOP_FORWARD
			loop_ok = loop_ok and stream.loop_end == AudioLibrary.frame_count(stream)
			peak_ok = peak_ok and AudioLibrary.peak(stream) <= AudioLibrary.PEAK_LIMIT
			peak_ok = peak_ok and AudioLibrary.peak(stream) >= AudioLibrary.TARGET_PEAK * 0.9
	t.ok(all_ok, "cada capa dura lo declarado, en mono y a 22050 Hz")
	t.ok(loop_ok, "cada capa está marcada para repetirse de principio a fin")
	t.ok(peak_ok, "cada capa se queda por debajo del techo y llega al pico objetivo")
	t.ok(AudioLibrary.music_layer(5, &"inexistente") == null, "una capa desconocida no devuelve música")


static func _test_music_era_variation(t: TestContext) -> void:
	t.begin("Audio: cada era tiene su música")
	var base_streams := {}
	for era: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		var stream := AudioLibrary.music_layer(era, &"base")
		base_streams[era] = stream.data.slice(0, 512)
	var distinct := {}
	for era: int in base_streams.keys():
		distinct[base_streams[era]] = true
	t.ok(distinct.size() >= 12, "al menos doce eras suenan distinto (%d de 15)" % distinct.size())
	var repeated := AudioLibrary.music_layer(5, &"base")
	t.eq(repeated.data, AudioLibrary.music_layer(5, &"base").data, "la música de una era es determinista")
	t.ne(
		AudioLibrary.music_layer(5, &"base").data,
		AudioLibrary.music_layer(5, &"melodia").data,
		"las capas de una misma era no son la misma señal"
	)


static func _test_mixer(t: TestContext) -> void:
	t.begin("Audio: mezcla adaptativa")
	var paused := AudioMixer.mix({&"paused": true, &"era": 5, &"population": 30, &"in_combat": true})
	for layer: StringName in AudioMixer.LAYERS:
		t.eq(float(paused[layer]), 0.0, "en pausa la capa %s está en silencio" % String(layer))
	var calm := AudioMixer.mix({&"era": 5, &"population": 12, &"in_combat": false})
	var combat := AudioMixer.mix({&"era": 5, &"population": 12, &"in_combat": true})
	t.ok(float(calm[&"tension"]) == 0.0, "sin combate no hay capa de tensión")
	t.ok(float(combat[&"tension"]) > 0.0, "en combate entra la capa de tensión")
	t.ok(
		float(combat[&"base"]) < float(calm[&"base"]),
		"en combate la base se agacha para dejar sitio a la tensión"
	)
	var previous_rhythm := -1.0
	var rhythm_monotonic := true
	for population: int in [0, 6, 10, 14, 20, 40]:
		var value := float(AudioMixer.mix({&"era": 5, &"population": population})[&"ritmo"])
		rhythm_monotonic = rhythm_monotonic and value >= previous_rhythm
		previous_rhythm = value
	t.ok(rhythm_monotonic, "el ritmo crece con la población y nunca baja")
	var previous_melody := -1.0
	var melody_monotonic := true
	for era: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		var value := float(AudioMixer.mix({&"era": era, &"population": 12})[&"melodia"])
		melody_monotonic = melody_monotonic and value >= previous_melody
		previous_melody = value
	t.ok(melody_monotonic, "la melodía crece con la era y nunca baja")
	var in_range := true
	for era: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		for population: int in [0, 10, 25]:
			for combat_flag: bool in [false, true]:
				var result := AudioMixer.mix({&"era": era, &"population": population, &"in_combat": combat_flag})
				for layer: StringName in AudioMixer.LAYERS:
					var value := float(result[layer])
					in_range = in_range and value >= 0.0 and value <= 1.0
	t.ok(in_range, "todas las capas se quedan entre 0 y 1")
	t.eq(combat, AudioMixer.mix({&"era": 5, &"population": 12, &"in_combat": true}), "la mezcla es determinista")
	print(
		"  calma: base %.2f ritmo %.2f melodía %.2f tensión %.2f | combate: base %.2f tensión %.2f"
		% [
			float(calm[&"base"]), float(calm[&"ritmo"]), float(calm[&"melodia"]),
			float(calm[&"tension"]), float(combat[&"base"]), float(combat[&"tension"]),
		]
	)


static func _test_decibels(t: TestContext) -> void:
	t.begin("Audio: conversión a decibelios")
	t.eq(AudioMixer.volume_db(0.0), -80.0, "el silencio tiene un suelo de -80 dB")
	t.ok(is_equal_approx(AudioMixer.volume_db(1.0), 0.0), "el volumen máximo son 0 dB")
	t.ok(
		absf(AudioMixer.volume_db(0.5) - (-6.0206)) < 0.01,
		"el volumen medio son -6 dB"
	)
	t.ok(AudioMixer.volume_db(2.0) <= 0.0, "un volumen fuera de rango no sube de 0 dB")


static func _test_director(t: TestContext) -> void:
	t.begin("Audio: el director aplica la mezcla")
	var director := AudioDirector.new()
	director.setup(5)
	t.eq(director.era(), 5, "el director arranca en la era pedida")
	var base_player := director.layer_player(&"base")
	t.ok(base_player != null, "existe el reproductor de la capa base")
	t.ok(base_player.stream != null, "la capa base tiene un flujo asignado")
	t.eq(
		AudioLibrary.frame_count(base_player.stream as AudioStreamWAV),
		AudioLibrary.frame_count(AudioLibrary.music_layer(5, &"base")),
		"el flujo de la capa base es el de su era"
	)
	director.update_from({&"paused": true, &"era": 5})
	t.ok(
		is_equal_approx(base_player.volume_db, -80.0),
		"en pausa el reproductor queda en silencio"
	)
	director.update_from({&"era": 5, &"population": 12, &"in_combat": true})
	t.ok(base_player.volume_db > -80.0, "al reanudar el reproductor recupera volumen")
	t.ok(float(director.mix_state()[&"tension"]) > 0.0, "el director refleja el estado de combate")
	t.ok(director.play_sfx(&"seleccion"), "el director dispara un efecto conocido")
	t.ok(not director.play_sfx(&"inexistente"), "el director rechaza un efecto desconocido")
	director.set_era(9)
	t.eq(director.era(), 9, "el director cambia de era")
	t.eq(
		AudioLibrary.frame_count(base_player.stream as AudioStreamWAV),
		AudioLibrary.frame_count(AudioLibrary.music_layer(9, &"base")),
		"al cambiar de era el flujo es el de la era nueva"
	)
	director.set_era(0)
	t.eq(director.era(), 9, "una era inválida no cambia la música")
	director.free()


static func _test_no_wall_clock(t: TestContext) -> void:
	t.begin("Audio: sin reloj del sistema ni azar global")
	var files := [
		"res://scripts/presentation/audio_library.gd",
		"res://scripts/presentation/audio_mixer.gd",
		"res://scripts/presentation/audio_director.gd",
	]
	var found: Array[String] = []
	for path: String in files:
		var source := FileAccess.get_file_as_string(path)
		for needle: String in ["Time.", "randf(", "randi(", "randomize("]:
			if source.contains(needle):
				found.append("%s usa %s" % [path.get_file(), needle])
	t.ok(found.is_empty(), "el audio no usa reloj ni azar: %s" % str(found))
