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


## Amplitud del galope, en radianes: cuánto abre cada pata al correr.
const GALLOP_STRIDE := 0.62
## Vaivén del lomo y del jinete al galope, en radianes y en unidades de mundo.
const GALLOP_BODY := 0.05
const GALLOP_BOB := 0.030
## Inclinación fija del jinete sobre la silla, en radianes.
const RIDER_LEAN := 0.12
## Giro de las ruedas de asedio por tick, en radianes.
const WHEEL_SPIN := 0.34


## Pose de cualquier cuerpo articulado, por nombre de pieza. Devuelve el giro de
## cada pieza y el desplazamiento de la raíz; así la vista aplica la pose sin
## saber si anima a una persona, a un jinete o a una máquina. Todo sale del tick,
## nunca del reloj, para que dos clientes vean lo mismo.
static func pose_body(
	role: StringName,
	era: int,
	tick: int,
	moving: bool,
	entity_id: int = 0,
	attack: float = -1.0
) -> Dictionary:
	match role:
		&"caballeria":
			return _cavalry_pose(era, tick, moving, entity_id, attack)
		&"asedio":
			return _siege_pose(era, tick, moving, entity_id, attack)
	return _humanoid_pose(era, tick, moving, entity_id, attack)


static func _humanoid_pose(
	era: int, tick: int, moving: bool, entity_id: int, attack: float
) -> Dictionary:
	## La pose de a pie ya está resuelta pieza a pieza en `rig_pose`; aquí solo se
	## envuelve en el formato general, con el balanceo como desplazamiento del
	## torso y el empuje del golpe como desplazamiento de la raíz.
	var pose := rig_pose(era, tick, moving, entity_id, attack)
	return {
		&"root": Vector3(0.0, 0.0, float(pose[&"lunge"])),
		&"parts": {
			&"torso":
			{
				&"rotation": Vector3(float(pose[&"torso_pitch"]), 0.0, 0.0),
				&"offset": Vector3(0.0, float(pose[&"bob"]), 0.0),
			},
			&"head": {&"rotation": Vector3.ZERO, &"offset": Vector3.ZERO},
			&"arm_left": {&"rotation": Vector3(float(pose[&"arm_left"]), 0.0, 0.0), &"offset": Vector3.ZERO},
			&"arm_right":
			{&"rotation": Vector3(float(pose[&"arm_right"]), 0.0, 0.0), &"offset": Vector3.ZERO},
			&"leg_left": {&"rotation": Vector3(float(pose[&"leg_left"]), 0.0, 0.0), &"offset": Vector3.ZERO},
			&"leg_right": {&"rotation": Vector3(float(pose[&"leg_right"]), 0.0, 0.0), &"offset": Vector3.ZERO},
		},
	}


static func _cavalry_pose(
	era: int, tick: int, moving: bool, entity_id: int, attack: float
) -> Dictionary:
	## Galope a cuatro tiempos: las patas van en diagonal por parejas —delantera
	## izquierda con trasera derecha—, que es como galopa un cuadrúpedo de verdad.
	## El lomo se mece, el jinete se inclina sobre la silla y, si ataca, se echa
	## adelante con el empuje.
	var weight := _weight(era)
	var phase := _phase(tick, entity_id)
	var swing := sin(phase) * GALLOP_STRIDE * weight if moving else 0.0
	var body := sin(phase * 2.0) * GALLOP_BODY * weight if moving else 0.0
	var bob := absf(sin(phase)) * GALLOP_BOB * weight if moving else 0.0
	var lean := RIDER_LEAN
	if moving:
		lean += sin(phase * 2.0) * 0.03 * weight
	var root := Vector3.ZERO
	if attack >= 0.0:
		## El jinete carga: se echa adelante al golpear y vuelve a la silla.
		var push := sin(clampf((clampf(attack, 0.0, 1.0) - 0.2) / 0.6, 0.0, 1.0) * PI)
		lean += push * 0.22
		root.z = push * 0.05
	return {
		&"root": root,
		&"parts": {
			&"horse":
			{
				&"rotation": Vector3(body, 0.0, 0.0),
				&"offset": Vector3(0.0, bob, 0.0),
			},
			&"leg_front_left": {&"rotation": Vector3(swing, 0.0, 0.0), &"offset": Vector3.ZERO},
			&"leg_back_right": {&"rotation": Vector3(swing, 0.0, 0.0), &"offset": Vector3.ZERO},
			&"leg_front_right": {&"rotation": Vector3(-swing, 0.0, 0.0), &"offset": Vector3.ZERO},
			&"leg_back_left": {&"rotation": Vector3(-swing, 0.0, 0.0), &"offset": Vector3.ZERO},
			&"rider": {&"rotation": Vector3(lean, 0.0, 0.0), &"offset": Vector3.ZERO},
		},
	}


static func _siege_pose(
	era: int, tick: int, moving: bool, entity_id: int, attack: float
) -> Dictionary:
	## La máquina avanza rodando: las ruedas giran con el tick, sin dar saltos.
	## Al atacar, el brazo se echa atrás, descarga y vuelve, y el bastidor se
	## mece con el golpe.
	var weight := _weight(era)
	var spin := float(maxi(tick, 0)) * WHEEL_SPIN if moving else 0.0
	var arm := 0.0
	var shake := 0.0
	var root := Vector3.ZERO
	if attack >= 0.0:
		var safe_attack := clampf(attack, 0.0, 1.0)
		var windup := clampf(safe_attack / 0.40, 0.0, 1.0)
		var release := clampf((safe_attack - 0.40) / 0.25, 0.0, 1.0)
		var recover := clampf((safe_attack - 0.65) / 0.35, 0.0, 1.0)
		arm = lerpf(0.0, 0.55, _ease(windup))
		arm = lerpf(arm, -1.20, _ease(release))
		arm = lerpf(arm, 0.0, _ease(recover))
		shake = sin(clampf((safe_attack - 0.40) / 0.30, 0.0, 1.0) * PI) * 0.05
		root.z = shake * 0.6
	return {
		&"root": root,
		&"parts": {
			&"base": {&"rotation": Vector3(-shake, 0.0, 0.0), &"offset": Vector3.ZERO},
			&"wheel_left": {&"rotation": Vector3(spin, 0.0, 0.0), &"offset": Vector3.ZERO},
			&"wheel_right": {&"rotation": Vector3(spin, 0.0, 0.0), &"offset": Vector3.ZERO},
			&"arm": {&"rotation": Vector3(arm, 0.0, 0.0), &"offset": Vector3.ZERO},
		},
	}


static func _weight(era: int) -> float:
	## Las eras antiguas son más pausadas: la animación pierde fuerza con los
	## siglos de la partida, igual que en la pose de a pie.
	return clampf(1.0 - float(clampi(era, 1, 15) - 1) * 0.03, 0.70, 1.0)


static func _phase(tick: int, entity_id: int) -> float:
	return TAU * float((maxi(tick, 0) + _phase_offset(entity_id)) % STEP_TICKS) / float(STEP_TICKS)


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
