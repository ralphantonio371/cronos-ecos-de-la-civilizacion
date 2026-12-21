extends RefCounted

## Pruebas de la aritmética de punto fijo.


static func run(t: TestContext) -> void:
	t.begin("Fixed: construcción y conversión")
	t.eq(Fixed.from_int(3).raw, 3000, "from_int escala por 1000")
	t.eq(Fixed.from_raw(2500).raw, 2500, "from_raw conserva el valor")
	t.eq(Fixed.from_float(1.5).raw, 1500, "from_float redondea a milésimas")
	t.eq(Fixed.from_int(-2).to_text(), "-2.000", "formato negativo")
	t.eq(Fixed.from_raw(250).to_text(), "0.250", "formato con ceros")
	t.eq(Fixed.from_int(7).to_int(), 7, "to_int trunca")

	t.begin("Fixed: suma y resta")
	t.eq(Fixed.from_int(2).add(Fixed.from_int(3)).raw, 5000, "2 + 3 = 5")
	t.eq(Fixed.from_int(2).sub(Fixed.from_int(5)).raw, -3000, "2 - 5 = -3")
	t.eq(Fixed.from_int(2).add(Fixed.from_int(-2)).raw, 0, "2 + (-2) = 0")

	t.begin("Fixed: multiplicación")
	t.eq(Fixed.from_int(2).mul(Fixed.from_int(3)).raw, 6000, "2 * 3 = 6")
	t.eq(Fixed.from_raw(2500).mul(Fixed.from_int(4)).raw, 10000, "2.5 * 4 = 10")
	t.eq(Fixed.from_int(-2).mul(Fixed.from_int(3)).raw, -6000, "-2 * 3 = -6")

	t.begin("Fixed: división")
	t.eq(Fixed.from_int(7).div(Fixed.from_int(2)).raw, 3500, "7 / 2 = 3.5")
	t.eq(Fixed.from_int(-7).div(Fixed.from_int(2)).raw, -3500, "-7 / 2 = -3.5")
	t.eq(Fixed.from_int(1).div(Fixed.from_int(3)).raw, 333, "1 / 3 trunca a 0.333")
	t.eq(Fixed.from_int(5).div(Fixed.zero()).raw, 0, "división por cero devuelve cero seguro")

	t.begin("Fixed: comparación y utilidades")
	t.eq(Fixed.from_int(3).cmp(Fixed.from_int(5)), -1, "3 < 5")
	t.eq(Fixed.from_int(5).cmp(Fixed.from_int(5)), 0, "5 = 5")
	t.eq(Fixed.from_int(7).cmp(Fixed.from_int(5)), 1, "7 > 5")
	t.ok(Fixed.from_int(-3).abs_f().equals(Fixed.from_int(3)), "valor absoluto")
	t.ok(Fixed.zero().is_zero(), "cero detectado")
	t.ok(Fixed.from_int(2).equals(Fixed.from_int(2)), "igualdad")
