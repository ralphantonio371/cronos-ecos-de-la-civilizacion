class_name UnitAnimation
extends RefCounted

## Animación procedural de unidades. No hay animaciones pregrabadas: la pose
## sale del tick de simulación, del identificador de la entidad y de si se está
## moviendo. Es determinista y no consulta el reloj del sistema.
##
## Los valores que devuelve son desplazamientos pequeños pensados para
## aplicarse sobre la malla: `bob` sube y baja el cuerpo, `lean` inclina el
## torso hacia delante y `swing` abre y cierra el balanceo lateral.

## Ticks que dura un paso completo, a 20 Hz. Son 0.6 s por zancada.
const STEP_TICKS := 12
## Amplitud del balanceo vertical, en unidades de mundo.
const BOB_AMPLITUDE := 0.045
## Inclinación máxima hacia delante, en radianes.
const LEAN_MAX := 0.10
## Apertura lateral máxima, en radianes.
const SWING_MAX := 0.18


static func pose(era: int, tick: int, moving: bool, entity_id: int = 0) -> Dictionary:
	## Pose de una unidad. Quieta, la pose es neutra; en movimiento, el ciclo se
	## repite cada `STEP_TICKS` y cada entidad lleva su propio desfase para que
	## un grupo no se mueva como un bloque.
	if not moving:
		return {&"bob": 0.0, &"lean": 0.0, &"swing": 0.0}
	var safe_tick := maxi(tick, 0)
	var phase := float((safe_tick + _phase_offset(entity_id)) % STEP_TICKS) / float(STEP_TICKS)
	var angle := TAU * phase
	## Las eras antiguas caminan más pesado y las industriales más erguidas.
	var weight := clampf(1.0 - float(clampi(era, 1, 15) - 1) * 0.03, 0.70, 1.0)
	return {
		&"bob": absf(sin(angle)) * BOB_AMPLITUDE * weight,
		&"lean": sin(angle) * LEAN_MAX * weight,
		&"swing": sin(angle * 0.5) * SWING_MAX * weight,
	}


static func period_ticks() -> int:
	return STEP_TICKS


static func _phase_offset(entity_id: int) -> int:
	## Desfase estable por entidad: no usa azar, solo el identificador.
	return absi(entity_id * 7) % STEP_TICKS
