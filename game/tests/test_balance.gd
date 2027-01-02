extends RefCounted

## Pruebas del banco de balance. Comprueban que la partida medida es
## determinista, que publica todas las columnas que el CSV espera y que sus
## números son coherentes con el estado de la simulación.

const SHORT_TICKS: int = 700
const SHORT_MAP: int = 32


static func run(t: TestContext) -> void:
	_test_columns(t)
	_test_determinism(t)
	_test_metrics(t)
	_test_military_building_data(t)


static func _test_columns(t: TestContext) -> void:
	t.begin("Balance: columnas del CSV")
	var result := BalanceMatch.run(910001, &"romanos", &"griegos", &"normal", SHORT_MAP, 200)
	t.ok(not result.is_empty(), "la partida de balance se construye")
	for column: String in BalanceMatch.COLUMNS:
		t.ok(result.has(StringName(column)), "el resultado trae la columna %s" % column)
	var row := BalanceMatch.to_row(result)
	t.eq(row.split(",").size(), BalanceMatch.COLUMNS.size(), "la fila tiene tantos campos como columnas")
	t.eq(str(result[&"civilizacion_1"]), "romanos", "la civilización del primer bando es la pedida")
	t.eq(str(result[&"civilizacion_2"]), "griegos", "la civilización del segundo bando es la pedida")


static func _test_determinism(t: TestContext) -> void:
	t.begin("Balance: misma semilla, mismo resultado")
	var first := BalanceMatch.run(910002, &"chinos", &"mayas", &"normal", SHORT_MAP, SHORT_TICKS)
	var second := BalanceMatch.run(910002, &"chinos", &"mayas", &"normal", SHORT_MAP, SHORT_TICKS)
	t.ok(not first.is_empty() and not second.is_empty(), "las dos partidas se construyen")
	t.eq(int(second[&"hash"]), int(first[&"hash"]), "el hash final coincide con la misma semilla")
	t.eq(BalanceMatch.to_row(second), BalanceMatch.to_row(first), "la fila completa coincide con la misma semilla")


static func _test_metrics(t: TestContext) -> void:
	t.begin("Balance: métricas coherentes")
	var result := BalanceMatch.run(910003, &"egipcios", &"persas", &"normal", SHORT_MAP, SHORT_TICKS)
	t.eq(int(result[&"ticks"]), SHORT_TICKS, "la partida dura los ticks pedidos cuando nadie pierde el centro")
	t.ok(int(result[&"aldeanos_1"]) > 0, "el primer bando conserva aldeanos")
	t.ok(int(result[&"aldeanos_2"]) > 0, "el segundo bando conserva aldeanos")
	t.ok(int(result[&"unidades_1"]) >= int(result[&"aldeanos_1"]), "las unidades incluyen a los aldeanos")
	t.ok(int(result[&"edificios_1"]) >= 1, "el primer bando tiene al menos su centro urbano")
	t.ok(int(result[&"recursos_1"]) >= 0, "los recursos sin gastar no son negativos")
	t.ok(int(result[&"ociosos_max_1"]) >= 0, "el máximo de ociosos no es negativo")
	t.ok(int(result[&"hash"]) != 0, "el estado final deja un hash")
	var outcome := str(result[&"resultado"])
	t.ok(
		outcome in ["victoria", "tablas", "tablas_por_bajas", "mutua"],
		"el resultado es uno de los cuatro estados previstos"
	)


static func _test_military_building_data(t: TestContext) -> void:
	t.begin("Balance: los edificios militares tienen era y unidades válidas")
	## Los edificios militares son parte del diseño (docs/02). Su era de
	## construcción y las unidades que entrenan deben existir en los datos.
	var military: Array[String] = []
	var broken: Array[String] = []
	for building_id: StringName in GameData.buildings().keys():
		var definition := GameData.building(building_id)
		if definition == null or definition.trains.is_empty():
			continue
		if building_id == BalanceMatch.TOWN_CENTER:
			continue
		var has_attack := false
		for unit_id: StringName in definition.trains:
			var unit := GameData.unit(unit_id)
			if unit == null:
				broken.append("%s→%s" % [building_id, unit_id])
			elif unit.attack > 0:
				has_attack = true
		if has_attack:
			military.append(str(building_id))
			if definition.era < 1 or definition.era > 15:
				broken.append("%s:era" % building_id)
	t.ok(military.size() > 0, "hay edificios militares en los datos")
	t.eq(broken, [], "cada edificio militar tiene era válida y unidades existentes")