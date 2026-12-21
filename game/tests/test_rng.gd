extends RefCounted

## Pruebas del generador determinista.


static func run(t: TestContext) -> void:
	t.begin("RNG: misma semilla, misma secuencia")
	var a := DeterministicRng.new(12345, 0)
	var b := DeterministicRng.new(12345, 0)
	var equal_sequence := true
	for _i: int in range(200):
		if a.next_u32() != b.next_u32():
			equal_sequence = false
			break
	t.ok(equal_sequence, "dos generadores con la misma semilla producen la misma secuencia")

	t.begin("RNG: flujos independientes")
	var stream_a := DeterministicRng.new(12345, 1)
	var stream_b := DeterministicRng.new(12345, 2)
	t.ne(stream_a.next_u32(), stream_b.next_u32(), "flujos distintos divergen")

	t.begin("RNG: estado serializable")
	var rng := DeterministicRng.new(777, 3)
	for _i: int in range(10):
		rng.next_u32()
	var saved := rng.get_state()
	var expected := rng.next_u32()
	var restored := DeterministicRng.new(0, 0)
	restored.set_state(saved)
	t.eq(restored.next_u32(), expected, "restaurar el estado reproduce la secuencia")

	t.begin("RNG: rangos")
	var ranged := DeterministicRng.new(42, 5)
	var in_range := true
	for _i: int in range(500):
		var value := ranged.next_int(10)
		if value < 0 or value >= 10:
			in_range = false
			break
	t.ok(in_range, "next_int respeta el límite superior")
	var fixed_value := ranged.next_fixed_01()
	t.ok(fixed_value.raw >= 0 and fixed_value.raw < Fixed.SCALE, "next_fixed_01 está en [0, 1)")
