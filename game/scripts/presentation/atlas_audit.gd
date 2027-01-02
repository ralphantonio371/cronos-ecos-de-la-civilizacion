class_name AtlasAudit
extends RefCounted

## Auditoría determinista de atlas horneados, sin inspección visual.
## Comprueba celdas declaradas, recortes dentro de la textura, estabilidad del
## ancla de pies, temblor horizontal en el paso, cobertura de la máscara de
## jugador y ritmo declarado frente a la duración de la simulación.
##
## La lógica es pura sobre un SpriteAtlas en memoria para poder llamarla tanto
## desde la herramienta de línea de comandos como desde la suite de pruebas.

const DURACIONES_ESPERADAS: Dictionary = {
	&"idle": 0.750,
	&"walk": 0.600,
	&"attack": 1.500,
	&"death": 1.200,
}
const TOLERANCIA_DURACION := 0.05
const MAX_DESPLAZAMIENTO_PIES := 2
const MAX_TIEMBLO_CENTRO := 3
const COBERTURA_MIN_MASCARA := 0.08
const COBERTURA_MAX_MASCARA := 0.20
const PASO_MUESTREO := 2


static func auditar(atlas: SpriteAtlas, opciones: Dictionary = {}) -> Dictionary:
	## Devuelve {ok, errores, avisos, medidas}. No lanza errores: quien llama
	## decide si un aviso es suficiente o si un error detiene el flujo.
	var errores: Array[String] = []
	var avisos: Array[String] = []
	var medidas: Dictionary = {}
	var imagen := atlas.textura.get_image() if atlas.textura != null else null
	if imagen == null:
		errores.append("el atlas no tiene textura legible")
		return _resultado(errores, avisos, medidas)
	var ancho := imagen.get_width()
	var alto := imagen.get_height()
	medidas["ancho"] = ancho
	medidas["alto"] = alto

	var rumbos_esperados := int(opciones.get("rumbos_esperados", 16))
	if atlas.rumbos.size() != rumbos_esperados:
		errores.append("rumbos: se esperaban %d y hay %d" % [rumbos_esperados, atlas.rumbos.size()])
	medidas["rumbos"] = atlas.rumbos.size()

	## Los atlas del horneador anterior no declaran fps y balancean el modelo
	## arriba y abajo (deuda documentada de P3): se miden y se avisan, no se
	## confunden con un atlas roto. En cuanto declaran fps, los límites son
	## errores; exigir_estabilidad permite forzarlos también sobre atlas legacy.
	var estricto := bool(opciones.get("exigir_estabilidad", _declara_fps(atlas)))
	var avisos_estabilidad := 0
	var rects: Dictionary = atlas.datos.get("rects", {})
	var peor_pies := 0
	var peor_borde := 0
	var peor_centro := 0.0
	for anim: String in atlas.animaciones():
		var por_rumbo := _rumbos_de(atlas, anim)
		for rumbo: int in atlas.rumbos:
			var lista: Variant = por_rumbo.get(str(rumbo), [])
			if not (lista is Array):
				continue
			var anclas: Array[int] = []
			var centros: Array[float] = []
			for clave: Variant in lista:
				var nombre := String(clave)
				if not rects.has(nombre):
					errores.append("celda declarada sin recorte: %s (%s/%d)" % [nombre, anim, rumbo])
					continue
				var rect := _rect_de(rects[nombre])
				if rect.size.x <= 0 or rect.size.y <= 0:
					errores.append("recorte vacío: %s" % nombre)
					continue
				if (
					rect.position.x < 0 or rect.position.y < 0
					or rect.end.x > ancho or rect.end.y > alto
				):
					errores.append("recorte fuera de la textura: %s" % nombre)
					continue
				var pie := _ancla_pies(imagen, rect)
				if pie >= 0:
					anclas.append(int(rect.end.y) - 1 - pie)
				var centro := _centro_horizontal(imagen, rect)
				if centro >= 0.0:
					centros.append(centro - (float(rect.position.x) + float(rect.size.x) * 0.5))
			if anclas.size() >= 2:
				var desplazamiento := _max_i(anclas) - _min_i(anclas)
				peor_pies = maxi(peor_pies, desplazamiento)
				peor_borde = maxi(peor_borde, _max_i(anclas))
				var desborde := _max_i(anclas)
				if desplazamiento > MAX_DESPLAZAMIENTO_PIES or desborde > MAX_DESPLAZAMIENTO_PIES:
					if estricto or avisos_estabilidad < 4:
						_marcar(
							"ancla de pies inestable en %s/%d: desplazamiento %d px, borde %d px" % [
								anim, rumbo, desplazamiento, desborde],
							estricto, errores, avisos)
					avisos_estabilidad += 1
			if anim == "walk" and centros.size() >= 2:
				var temblor := _max_f(centros) - _min_f(centros)
				peor_centro = maxf(peor_centro, temblor)
				if temblor > float(MAX_TIEMBLO_CENTRO):
					if estricto or avisos_estabilidad < 4:
						_marcar(
							"centro horizontal inestable en %s/%d: %.1f px" % [anim, rumbo, temblor],
							estricto, errores, avisos)
					avisos_estabilidad += 1
	medidas["max_desplazamiento_pies"] = peor_pies
	medidas["max_distancia_borde_pies"] = peor_borde
	medidas["max_tiemblos_centro"] = snappedf(peor_centro, 0.01)
	_auditar_ritmo(atlas, opciones, errores, avisos, medidas)
	_auditar_mascara(imagen, opciones, errores, avisos, medidas)
	return _resultado(errores, avisos, medidas)


static func _declara_fps(atlas: SpriteAtlas) -> bool:
	for anim: String in atlas.animaciones():
		if atlas.fps(StringName(anim)) > 0.0:
			return true
	return false


static func _marcar(texto: String, estricto: bool, errores: Array[String],
		avisos: Array[String]) -> void:
	if estricto:
		errores.append(texto)
	else:
		avisos.append("deuda del horneador anterior: " + texto)


static func _resultado(errores: Array[String], avisos: Array[String], medidas: Dictionary) -> Dictionary:
	return {
		&"ok": errores.is_empty(),
		&"errores": errores,
		&"avisos": avisos,
		&"medidas": medidas,
	}


static func _rumbos_de(atlas: SpriteAtlas, anim: String) -> Dictionary:
	var animaciones: Dictionary = atlas.datos.get("animaciones", {})
	var crudo: Variant = animaciones.get(anim, {})
	if not (crudo is Dictionary):
		return {}
	var entrada: Dictionary = crudo
	if entrada.has("rumbos"):
		var mapa: Variant = entrada.get("rumbos", {})
		return mapa if mapa is Dictionary else {}
	return entrada


static func _rect_de(valor: Variant) -> Rect2i:
	if not (valor is Dictionary):
		return Rect2i()
	var d := valor as Dictionary
	return Rect2i(
		int(d.get("x", 0)),
		int(d.get("y", 0)),
		int(d.get("w", 0)),
		int(d.get("h", 0))
	)


static func _ancla_pies(imagen: Image, rect: Rect2i) -> int:
	## Fila absoluta del píxel opaco más bajo del recorte, o -1 si está vacío.
	for y: int in range(rect.end.y - 1, rect.position.y - 1, -1):
		for x: int in range(rect.position.x, rect.end.x):
			if imagen.get_pixel(x, y).a8 > 0:
				return y
	return -1


static func _centro_horizontal(imagen: Image, rect: Rect2i) -> float:
	## Centro de masa horizontal de los píxeles opacos, muestreado cada dos
	## píxeles para mantener la auditoría rápida sobre atlas de miles de celdas.
	var suma := 0.0
	var total := 0
	for y: int in range(rect.position.y, rect.end.y, PASO_MUESTREO):
		for x: int in range(rect.position.x, rect.end.x, PASO_MUESTREO):
			if imagen.get_pixel(x, y).a8 > 0:
				suma += float(x)
				total += 1
	return suma / float(total) if total > 0 else -1.0


static func _auditar_ritmo(atlas: SpriteAtlas, opciones: Dictionary,
		errores: Array[String], avisos: Array[String], medidas: Dictionary) -> void:
	var duraciones: Dictionary = opciones.get("duraciones", DURACIONES_ESPERADAS)
	var exigir_fps := bool(opciones.get("exigir_fps", false))
	for anim: String in atlas.animaciones():
		var fps := atlas.fps(StringName(anim))
		var esperada: Variant = duraciones.get(StringName(anim), null)
		if fps <= 0.0:
			if exigir_fps:
				errores.append("ritmo no declarado: %s" % anim)
			else:
				avisos.append("ritmo no declarado: %s" % anim)
			continue
		var fotogramas := int(atlas.duracion(StringName(anim)))
		var duracion := float(fotogramas) / fps
		medidas["fps_" + anim] = fps
		medidas["duracion_" + anim] = snappedf(duracion, 0.001)
		if esperada != null and absf(duracion - float(esperada)) > TOLERANCIA_DURACION:
			errores.append("ritmo de %s: %.3f s frente a %.3f s esperados" % [
				anim, duracion, float(esperada)])


static func _auditar_mascara(imagen: Image, opciones: Dictionary,
		errores: Array[String], avisos: Array[String], medidas: Dictionary) -> void:
	var mascara: Variant = opciones.get("mascara", null)
	if mascara == null and opciones.has("ruta_json"):
		var ruta_mascara := String(opciones["ruta_json"]).get_base_dir().path_join("player_mask.png")
		if FileAccess.file_exists(ruta_mascara):
			var textura := load(ruta_mascara) as Texture2D
			mascara = textura.get_image() if textura != null else null
	if not (mascara is Image):
		avisos.append("sin máscara de jugador")
		return
	var img_mascara := mascara as Image
	var ancho := imagen.get_width()
	var alto := imagen.get_height()
	if img_mascara.get_width() != ancho or img_mascara.get_height() != alto:
		errores.append("la máscara mide %dx%d y el atlas %dx%d" % [
			img_mascara.get_width(), img_mascara.get_height(), ancho, alto])
		return
	var opacos := 0
	var pintados := 0
	for y: int in range(0, alto, PASO_MUESTREO):
		for x: int in range(0, ancho, PASO_MUESTREO):
			if imagen.get_pixel(x, y).a8 > 0:
				opacos += 1
				if img_mascara.get_pixel(x, y).r8 > 127:
					pintados += 1
	var cobertura := float(pintados) / float(opacos) if opacos > 0 else 0.0
	medidas["cobertura_mascara"] = snappedf(cobertura, 0.0001)
	if cobertura < COBERTURA_MIN_MASCARA or cobertura > COBERTURA_MAX_MASCARA:
		errores.append("máscara de jugador cubre %.1f%%, fuera del 8–20%%" % [cobertura * 100.0])


static func _min_i(valores: Array[int]) -> int:
	var minimo := valores[0]
	for v: int in valores:
		minimo = mini(minimo, v)
	return minimo


static func _max_i(valores: Array[int]) -> int:
	var maximo := valores[0]
	for v: int in valores:
		maximo = maxi(maximo, v)
	return maximo


static func _min_f(valores: Array[float]) -> float:
	var minimo := valores[0]
	for v: float in valores:
		minimo = minf(minimo, v)
	return minimo


static func _max_f(valores: Array[float]) -> float:
	var maximo := valores[0]
	for v: float in valores:
		maximo = maxf(maximo, v)
	return maximo
