class_name Fixed
extends RefCounted

## Aritmética de punto fijo determinista con 3 decimales.
## Toda la simulación usa esta clase en lugar de float.
## La división entera de GDScript trunca hacia cero, igual en todas las plataformas.

const SCALE: int = 1000
const RAW_ONE: int = 1000

var raw: int = 0


func _init(value_raw: int = 0) -> void:
	raw = value_raw


static func zero() -> Fixed:
	return Fixed.new(0)


static func from_int(value: int) -> Fixed:
	return Fixed.new(value * SCALE)


static func from_raw(value_raw: int) -> Fixed:
	return Fixed.new(value_raw)


static func from_float(value: float) -> Fixed:
	return Fixed.new(int(roundf(value * float(SCALE))))


static func min_f(a: Fixed, b: Fixed) -> Fixed:
	return a if a.raw <= b.raw else b


static func max_f(a: Fixed, b: Fixed) -> Fixed:
	return a if a.raw >= b.raw else b


func to_float() -> float:
	return float(raw) / float(SCALE)


func to_int() -> int:
	return raw / SCALE


func add(other: Fixed) -> Fixed:
	return Fixed.new(raw + other.raw)


func sub(other: Fixed) -> Fixed:
	return Fixed.new(raw - other.raw)


func mul(other: Fixed) -> Fixed:
	return Fixed.new((raw * other.raw) / SCALE)


func div(other: Fixed) -> Fixed:
	if other.raw == 0:
		push_error("Fixed: división por cero")
		return Fixed.new(0)
	return Fixed.new((raw * SCALE) / other.raw)


func neg() -> Fixed:
	return Fixed.new(-raw)


func abs_f() -> Fixed:
	return Fixed.new(absi(raw))


func cmp(other: Fixed) -> int:
	return signi(raw - other.raw)


func equals(other: Fixed) -> bool:
	return raw == other.raw


func is_zero() -> bool:
	return raw == 0


func to_text() -> String:
	var prefix := "-" if raw < 0 else ""
	var magnitude := absi(raw)
	return "%s%d.%03d" % [prefix, magnitude / SCALE, magnitude % SCALE]
