extends SceneTree

## Banco de balance: corre partidas de IA contra IA en headless, con semillas
## fijas y sin presentación, y escribe una fila por partida con lo que de verdad
## se mide: resultado, duración, era alcanzada, primer ataque, primer edificio
## militar, aldeanos ociosos máximos y recursos sin gastar al final.
##
## La partida en sí la ejecuta `BalanceMatch`, que también usan las pruebas, para
## que el banco y la suite midan exactamente la misma ruta de código.
##
## Uso:
##   godot --headless --path . --script res://scripts/tools/balance_sim.gd -- \
##     --partidas=8 --ticks=9000 --mapa=48 --dificultad=normal --salida=/tmp/b.csv
##
## Todas las partidas usan la misma dificultad para los dos bandos, así que
## cualquier diferencia de resultado sale de la civilización y de la semilla, no
## de una ventaja de dificultad.

## Civilizaciones del juego, leídas del catálogo. Una lista escrita a mano se
## desincronizó: seis nombres no existían y esas partidas no se construían.
static func _all_civs() -> Array:
	var names: Array = []
	for civ_id: StringName in GameData.civilizations().keys():
		names.append(civ_id)
	names.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return names

var _matches: int = 4
var _ticks: int = BalanceMatch.DEFAULT_TICKS
var _map_size: int = BalanceMatch.DEFAULT_MAP_SIZE
var _difficulty: StringName = &"normal"
var _output: String = ""
var _base_seed: int = 700000
var _civs: Array = _all_civs()
## Mapas con dos islas y canal, para medir el transporte naval de la IA.
var _islands: bool = false


func _init() -> void:
	for argument: String in OS.get_cmdline_user_args():
		var arg := argument.trim_prefix("--")
		if arg.begins_with("partidas="):
			_matches = maxi(int(arg.trim_prefix("partidas=")), 1)
		elif arg.begins_with("ticks="):
			_ticks = maxi(int(arg.trim_prefix("ticks=")), 100)
		elif arg.begins_with("mapa="):
			_map_size = clampi(int(arg.trim_prefix("mapa=")), 32, 256)
		elif arg.begins_with("dificultad="):
			_difficulty = StringName(arg.trim_prefix("dificultad="))
		elif arg.begins_with("salida="):
			_output = arg.trim_prefix("salida=")
		elif arg.begins_with("semilla="):
			_base_seed = int(arg.trim_prefix("semilla="))
		elif arg.begins_with("islas="):
			_islands = arg.trim_prefix("islas=") == "1"
		elif arg.begins_with("civs="):
			var list: Array = []
			for name: String in arg.trim_prefix("civs=").split(",", false):
				var civ_id := StringName(name.strip_edges())
				if GameData.civilization(civ_id) == null:
					print("ERROR: la civilización %s no existe" % civ_id)
					quit(1)
					return
				list.append(civ_id)
			if not list.is_empty():
				_civs = list
	print(
		"Balance | partidas %d | ticks %d | mapa %d | dificultad %s | civs %d"
		% [_matches, _ticks, _map_size, _difficulty, _civs.size()]
	)
	var started := Time.get_ticks_msec()
	var rows: Array[String] = []
	rows.append(",".join(BalanceMatch.COLUMNS))
	var started_match := 0
	var skipped := 0
	for index: int in range(_matches):
		var seed_value := _base_seed + index * 7919
		var civs := _pairing(seed_value)
		started_match = Time.get_ticks_msec()
		var result := BalanceMatch.run(
			seed_value, civs[0], civs[1], _difficulty, _map_size, _ticks, _islands
		)
		if result.is_empty():
			# Una partida que no se construye no debe tirar el lote entero: se
			# omite y queda anotada.
			skipped += 1
			print("OMITIDA: la partida con semilla %d (%s contra %s) no se pudo construir" % [seed_value, civs[0], civs[1]])
			continue
		var row := BalanceMatch.to_row(result)
		rows.append(row)
		print(
			"  partida %d/%d semilla %d en %d ms: %s"
			% [index + 1, _matches, seed_value, Time.get_ticks_msec() - started_match, row]
		)
	if skipped > 0:
		print("Partidas omitidas: %d de %d" % [skipped, _matches])
	if _output != "":
		var file := FileAccess.open(_output, FileAccess.WRITE)
		if file == null:
			print("ERROR: no se pudo escribir %s" % _output)
			quit(1)
			return
		for row: String in rows:
			file.store_line(row)
		file.close()
		print("CSV escrito en %s" % _output)
	print("Tiempo total: %d ms" % (Time.get_ticks_msec() - started))
	quit(0)


## La pareja sale de la semilla de la partida, no de su posición dentro del lote.
## Antes se usaba el índice (0 a partidas-1) y con 8 partidas por semilla solo
## aparecían las nueve primeras civilizaciones de la lista: las navales nunca
## entraban en el banco. Ahora cada semilla reparte la pareja de forma distinta.
func _pairing(seed_value: int) -> Array:
	var size := _civs.size()
	if size < 2:
		return [_civs[0], _civs[0]]
	var first := posmod(seed_value, size)
	var offset := 1 + posmod(seed_value / size, size - 1)
	var second := (first + offset) % size
	return [_civs[first], _civs[second]]
