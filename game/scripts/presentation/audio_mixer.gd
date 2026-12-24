class_name AudioMixer
extends RefCounted

## Lógica de mezcla adaptativa. Es aritmética pura, sin nodos ni audio real, para
## poder medirla con pruebas: recibe el estado de la partida y devuelve el
## volumen lineal de cada capa de música.
##
## Reglas de diseño:
## - En pausa no suena nada.
## - La capa base siempre está, pero se agacha en combate para dejar sitio a la
##   tensión.
## - El ritmo entra con la población y la melodía con la era: la música cambia
##   porque cambia la partida, no porque pase el tiempo real.

const LAYERS := [&"base", &"ritmo", &"melodia", &"tension"]

const BASE_VOLUME := 0.75
const BASE_VOLUME_IN_COMBAT := 0.45
const RHYTHM_MAX := 0.55
const RHYTHM_POPULATION_FLOOR := 6
const RHYTHM_POPULATION_CEIL := 20
const MELODY_MAX := 0.50
const MELODY_ERA_FLOOR := 2
const MELODY_ERA_CEIL := 8
const TENSION_VOLUME := 0.70


static func mix(state: Dictionary) -> Dictionary:
	## Volumen lineal por capa, todas en [0, 1].
	var paused := bool(state.get(&"paused", false))
	if paused:
		return {&"base": 0.0, &"ritmo": 0.0, &"melodia": 0.0, &"tension": 0.0}
	var in_combat := bool(state.get(&"in_combat", false))
	var population := int(state.get(&"population", 0))
	var era := int(state.get(&"era", 1))
	var base := BASE_VOLUME_IN_COMBAT if in_combat else BASE_VOLUME
	var rhythm := (
		RHYTHM_MAX
		* clampf(
			float(population - RHYTHM_POPULATION_FLOOR)
			/ float(RHYTHM_POPULATION_CEIL - RHYTHM_POPULATION_FLOOR),
			0.0,
			1.0
		)
	)
	var melody := (
		MELODY_MAX
		* clampf(
			float(era - MELODY_ERA_FLOOR) / float(MELODY_ERA_CEIL - MELODY_ERA_FLOOR),
			0.0,
			1.0
		)
	)
	var tension := TENSION_VOLUME if in_combat else 0.0
	return {
		&"base": clampf(base, 0.0, 1.0),
		&"ritmo": clampf(rhythm, 0.0, 1.0),
		&"melodia": clampf(melody, 0.0, 1.0),
		&"tension": clampf(tension, 0.0, 1.0),
	}


static func total(mix_result: Dictionary) -> float:
	## Suma de capas. Se usa para comprobar que la mezcla no se dispara.
	var sum := 0.0
	for layer: StringName in LAYERS:
		sum += float(mix_result.get(layer, 0.0))
	return sum


static func volume_db(linear: float) -> float:
	## Conversión a decibelios con suelo: un volumen cero es silencio absoluto,
	## no menos infinito, para que el reproductor no reciba valores no válidos.
	if linear <= 0.0:
		return -80.0
	return linear_to_db(clampf(linear, 0.0001, 1.0))
