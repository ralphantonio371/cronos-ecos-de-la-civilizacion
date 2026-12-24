class_name AudioLibrary
extends RefCounted

## Biblioteca de audio generada por código. No hay archivos de sonido en el
## repositorio: cada efecto y cada capa de música se sintetiza de forma
## determinista a partir de su identificador y de su era, así que el audio se
## puede medir (duración, frecuencia de muestreo, canales y pico) y reproducir
## sin depender de binarios externos.
##
## Reglas:
## - Nada de azar global ni de reloj: la forma de onda sale de la matemática y
##   de un hash entero, así que dos ejecuciones dan exactamente las mismas
##   muestras.
## - Ningún pico supera el margen de seguridad para no saturar la mezcla.
## - La música se genera en capas separadas para que la mezcla adaptativa pueda
##   subir y bajar cada una sin volver a sintetizar nada.

const SAMPLE_RATE := 22050
const MUSIC_SECONDS := 2.0
## Techo de amplitud por muestra. Deja margen para sumar capas sin recortar.
const PEAK_LIMIT := 0.85
## Pico al que se normaliza cada flujo, por debajo del techo.
const TARGET_PEAK := 0.70

## Efectos de sonido. `from` y `to` son las frecuencias de barrido, `decay` la
## rapidez del apagado y `partials` los armónicos que colorean el timbre.
const SFX_DEFS := {
	&"seleccion": {&"seconds": 0.09, &"from": 880.0, &"to": 1320.0, &"decay": 22.0, &"partials": 2},
	&"orden": {&"seconds": 0.14, &"from": 520.0, &"to": 660.0, &"decay": 14.0, &"partials": 3},
	&"construccion": {&"seconds": 0.30, &"from": 180.0, &"to": 260.0, &"decay": 8.0, &"partials": 4},
	&"ataque": {&"seconds": 0.18, &"from": 300.0, &"to": 120.0, &"decay": 16.0, &"partials": 5},
	&"victoria": {&"seconds": 1.20, &"from": 392.0, &"to": 784.0, &"decay": 2.2, &"partials": 3},
	&"derrota": {&"seconds": 1.00, &"from": 330.0, &"to": 110.0, &"decay": 2.6, &"partials": 3},
}

## Capas de música. `octave` desplaza la altura y `beat` la densidad rítmica.
const MUSIC_LAYERS := {
	&"base": {&"octave": 0, &"gain": 0.55, &"beat": 1.0},
	&"ritmo": {&"octave": 1, &"gain": 0.35, &"beat": 2.0},
	&"melodia": {&"octave": 2, &"gain": 0.30, &"beat": 0.5},
	&"tension": {&"octave": -1, &"gain": 0.40, &"beat": 4.0},
}

## Escala pentatónica menor relativa, en semitonos. Cada era toma una nota
## distinta como tónica, así que la música cambia al avanzar de era.
const SCALE_SEMITONES := [0, 3, 5, 7, 10]


static func sfx(id: StringName) -> AudioStreamWAV:
	## Sintetiza un efecto de sonido. Un identificador desconocido devuelve
	## nulo en vez de un sonido arbitrario, para que el fallo se note.
	if not SFX_DEFS.has(id):
		return null
	var def: Dictionary = SFX_DEFS[id]
	var seconds := float(def[&"seconds"])
	var frames := int(round(seconds * SAMPLE_RATE))
	var samples := PackedFloat32Array()
	samples.resize(frames)
	var from_freq := float(def[&"from"])
	var to_freq := float(def[&"to"])
	var decay := float(def[&"decay"])
	var partials := int(def[&"partials"])
	var phase := 0.0
	for i: int in frames:
		var t := float(i) / float(SAMPLE_RATE)
		var progress := float(i) / float(maxi(frames - 1, 1))
		var freq := lerpf(from_freq, to_freq, progress)
		phase += TAU * freq / float(SAMPLE_RATE)
		var envelope := exp(-decay * t) * sin(PI * minf(progress * 6.0, 1.0))
		var value := 0.0
		for h: int in range(1, partials + 1):
			value += sin(phase * float(h)) / float(h)
		samples[i] = value * envelope
	return _to_stream(samples, false)


static func music_layer(era: int, layer: StringName) -> AudioStreamWAV:
	## Sintetiza una capa de música para una era. La misma era y la misma capa
	## dan siempre las mismas muestras.
	if not MUSIC_LAYERS.has(layer):
		return null
	var def: Dictionary = MUSIC_LAYERS[layer]
	var frames := int(round(MUSIC_SECONDS * SAMPLE_RATE))
	var samples := PackedFloat32Array()
	samples.resize(frames)
	var root := _era_root_frequency(era)
	var octave := int(def[&"octave"])
	var gain := float(def[&"gain"])
	var beat := float(def[&"beat"])
	var freq := root * pow(2.0, float(octave))
	var salt := _hash(era, _layer_salt(layer))
	## Dos voces: una sostenida y otra que pulsa al ritmo de la capa.
	var pulse_freq := freq * pow(2.0, float(SCALE_SEMITONES[salt % SCALE_SEMITONES.size()]) / 12.0)
	var phase_a := 0.0
	var phase_b := 0.0
	for i: int in frames:
		var t := float(i) / float(SAMPLE_RATE)
		phase_a += TAU * freq / float(SAMPLE_RATE)
		phase_b += TAU * pulse_freq * (1.0 + 0.002 * sin(TAU * 0.25 * t)) / float(SAMPLE_RATE)
		var pulse := 0.5 + 0.5 * sin(TAU * beat * t)
		var value := sin(phase_a) * 0.7 + sin(phase_b) * 0.3 * pulse
		## Desvanecido en los extremos: la capa se puede encadenar en bucle sin
		## chasquido, porque empieza y termina en silencio.
		var edge := minf(1.0, t / 0.05) * minf(1.0, (MUSIC_SECONDS - t) / 0.05)
		samples[i] = value * gain * clampf(edge, 0.0, 1.0)
	return _to_stream(samples, true)


static func peak(stream: AudioStreamWAV) -> float:
	## Pico absoluto del flujo, medido sobre las muestras reales. Es la medida
	## que se usa para comprobar que la mezcla no satura.
	if stream == null:
		return 0.0
	var data := stream.data
	var frames := data.size() / 2
	var peak_value := 0.0
	for i: int in frames:
		var sample := float(data.decode_s16(i * 2)) / 32768.0
		peak_value = maxf(peak_value, absf(sample))
	return peak_value


static func rms(stream: AudioStreamWAV) -> float:
	## Valor eficaz del flujo. Sirve para distinguir un sonido real de un
	## silencio con un pico artificial.
	if stream == null:
		return 0.0
	var data := stream.data
	var frames := data.size() / 2
	if frames == 0:
		return 0.0
	var total := 0.0
	for i: int in frames:
		var sample := float(data.decode_s16(i * 2)) / 32768.0
		total += sample * sample
	return sqrt(total / float(frames))


static func frame_count(stream: AudioStreamWAV) -> int:
	return stream.data.size() / 2 if stream != null else 0


static func duration_seconds(stream: AudioStreamWAV) -> float:
	if stream == null:
		return 0.0
	return float(frame_count(stream)) / float(stream.mix_rate)


static func _era_root_frequency(era: int) -> float:
	## Tónica de la era: desciende y vuelve a subir en ciclos de cinco, para que
	## la música de cada era tenga una altura distinta y reconocible.
	var safe_era := clampi(era, 1, 15)
	var step := (safe_era - 1) % SCALE_SEMITONES.size()
	var octave := (safe_era - 1) / SCALE_SEMITONES.size()
	return 196.0 * pow(2.0, float(SCALE_SEMITONES[step]) / 12.0 + float(octave) * 0.25)


static func _layer_salt(layer: StringName) -> int:
	match layer:
		&"base":
			return 7
		&"ritmo":
			return 23
		&"melodia":
			return 41
		&"tension":
			return 59
		_:
			return 3


static func _to_stream(samples: PackedFloat32Array, looping: bool) -> AudioStreamWAV:
	## Normaliza al pico objetivo, recorta al techo y empaqueta en 16 bits.
	var measured := 0.0
	for value: float in samples:
		measured = maxf(measured, absf(value))
	var scale := 0.0 if measured <= 0.0 else TARGET_PEAK / measured
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i: int in samples.size():
		var value := clampf(samples[i] * scale, -PEAK_LIMIT, PEAK_LIMIT)
		data.encode_s16(i * 2, int(round(value * 32767.0)))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = data
	if looping:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = samples.size()
	return stream


static func _hash(a: int, b: int) -> int:
	var h := (a * 374761393 + b * 668265263) & 0x7FFFFFFF
	h = (h ^ (h >> 13)) * 1274126177
	return h & 0x7FFFFFFF
