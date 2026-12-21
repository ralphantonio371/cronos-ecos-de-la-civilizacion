class_name FixedMath
extends RefCounted

## Utilidades enteras para la simulación: raíz cuadrada y normalización de
## vectores sin coma flotante, para que el resultado sea idéntico en cualquier
## plataforma. Todas las divisiones son enteras y truncan hacia cero.

const ONE: int = 1000


static func integer_sqrt(value: int) -> int:
	## Raíz cuadrada entera por método de Newton. Determinista.
	if value <= 0:
		return 0
	var estimate: int = value
	var next: int = (estimate + 1) / 2
	while next < estimate:
		estimate = next
		next = (estimate + value / estimate) / 2
	return estimate


static func direction(dx_raw: int, dy_raw: int) -> Vector3i:
	## Devuelve (dir_x, dir_y, longitud) con la dirección normalizada a escala
	## ONE y la longitud original en unidades crudas.
	var distance := integer_sqrt(dx_raw * dx_raw + dy_raw * dy_raw)
	if distance == 0:
		return Vector3i.ZERO
	return Vector3i(dx_raw * ONE / distance, dy_raw * ONE / distance, distance)
