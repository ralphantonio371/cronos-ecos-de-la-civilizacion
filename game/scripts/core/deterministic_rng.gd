class_name DeterministicRng
extends RefCounted

## Generador xorshift32 con estado explícito y flujos independientes por sistema.
## Nunca usar randf() ni randi() dentro de la simulación.

const MASK_32: int = 0xFFFFFFFF
const STREAM_SEED: int = 0x9E3779B1

var _state: int = 0


func _init(seed_value: int = 0, stream: int = 0) -> void:
	reset(seed_value, stream)


func reset(seed_value: int, stream: int = 0) -> void:
	var mixed := (seed_value ^ (stream * STREAM_SEED)) & MASK_32
	if mixed == 0:
		mixed = 0x1F123BB5
	_state = mixed


func next_u32() -> int:
	var x := _state
	x ^= (x << 13) & MASK_32
	x ^= x >> 17
	x ^= (x << 5) & MASK_32
	x &= MASK_32
	_state = x
	return x


func next_int(max_exclusive: int) -> int:
	if max_exclusive <= 0:
		return 0
	return next_u32() % max_exclusive


func next_range(min_inclusive: int, max_inclusive: int) -> int:
	if max_inclusive <= min_inclusive:
		return min_inclusive
	return min_inclusive + next_int(max_inclusive - min_inclusive + 1)


func next_fixed_01() -> Fixed:
	## Devuelve un valor en [0, 0.999] con 3 decimales.
	return Fixed.from_raw(next_u32() % Fixed.SCALE)


func next_fixed_signed() -> Fixed:
	## Devuelve un valor en [-0.999, 0.999] con 3 decimales.
	return Fixed.from_raw((next_u32() % (Fixed.SCALE * 2)) - Fixed.SCALE)


func get_state() -> int:
	return _state


func set_state(state_value: int) -> void:
	_state = state_value & MASK_32
