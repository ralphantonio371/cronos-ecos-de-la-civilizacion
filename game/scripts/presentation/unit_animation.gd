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
## Apertura máxima de la pierna en el paso, en radianes. Es lo que separa un
## paso de verdad de un balanceo: la pierna va de delante a atrás.
const STRIDE_MAX := 0.50
## Braceo de los brazos, en radianes. Van en contrafase con las piernas, como
## al caminar de verdad.
const ARM_SWING_MAX := 0.36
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


static func rig_pose(
	era: int, tick: int, moving: bool, entity_id: int = 0, attack: float = -1.0
) -> Dictionary:
	## Pose de un cuerpo articulado. Devuelve el giro de cada extremidad en
	## radianes: las piernas alternan en el paso, los brazos las contradicen y,
	## si `attack` está entre cero y uno, el brazo derecho levanta y golpea.
	## Todo sale del tick, así que dos clientes ven la misma animación.
	var weight := clampf(1.0 - float(clampi(era, 1, 15) - 1) * 0.03, 0.70, 1.0)
	var position_in_step := float((maxi(tick, 0) + _phase_offset(entity_id)) % STEP_TICKS)
	var phase := TAU * position_in_step / float(STEP_TICKS)
	var stride := sin(phase) * STRIDE_MAX * weight if moving else 0.0
	var result := {
		&"bob": absf(sin(phase)) * BOB_AMPLITUDE * weight if moving else 0.0,
		&"torso_pitch": sin(phase * 2.0) * 0.04 * weight if moving else 0.0,
		&"leg_left": stride,
		&"leg_right": -stride,
		&"arm_left": -stride * 0.7,
		&"arm_right": stride * 0.7,
		&"lunge": 0.0,
	}
	if attack < 0.0:
		return result
	## Golpe en tres tramos: echar el brazo atrás, clavarlo adelante y volver a la
	## pose. El tramo se mide con el avance del enfriamiento de ataque, que ya
	## viene de la simulación, así que el golpe dura lo que dura el ataque real.
	## El brazo va hacia delante y no por encima de la cabeza: girando hacia
	## atrás se cruzaba con la cabeza y se leía como un palo atravesado.
	var safe_attack := clampf(attack, 0.0, 1.0)
	var windup := clampf(safe_attack / 0.30, 0.0, 1.0)
	var thrust := clampf((safe_attack - 0.30) / 0.30, 0.0, 1.0)
	var recover := clampf((safe_attack - 0.60) / 0.40, 0.0, 1.0)
	var arm := lerpf(0.0, 0.55, _ease(windup))
	arm = lerpf(arm, -1.35, _ease(thrust))
	arm = lerpf(arm, 0.0, _ease(recover))
	result[&"arm_right"] = arm
	## El cuerpo acompaña el golpe: se echa adelante al descargar y vuelve.
	var push := sin(clampf((safe_attack - 0.25) / 0.5, 0.0, 1.0) * PI)
	result[&"torso_pitch"] = float(result[&"torso_pitch"]) + push * 0.16
	result[&"lunge"] = push * 0.06
	## La pierna izquierda se afirma mientras el brazo derecho clava el golpe.
	result[&"leg_left"] = float(result[&"leg_left"]) + push * 0.16
	return result


static func attack_progress(cooldown_ticks: int, cooldown_remaining: int) -> float:
	## Avance del golpe a partir del enfriamiento de ataque de la simulación.
	## Devuelve -1 si la unidad no está atacando, que es lo que espera `rig_pose`.
	if cooldown_ticks <= 0 or cooldown_remaining <= 0:
		return -1.0
	return clampf(
		1.0 - float(cooldown_remaining) / float(cooldown_ticks), 0.0, 1.0
	)


static func _ease(value: float) -> float:
	## Suavizado de entrada y salida: el brazo no arranca ni frena de golpe.
	return value * value * (3.0 - 2.0 * value)
