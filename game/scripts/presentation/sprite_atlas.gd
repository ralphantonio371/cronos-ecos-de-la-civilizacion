class_name SpriteAtlas
extends RefCounted

## Atlas de sprites direccionales con el formato que produce
## plantillas/quantize_and_atlas.py: un PNG con todos los fotogramas y un JSON
## con los rectángulos, el orden de animaciones y los rumbos.
##
## El atlas se puede cargar desde disco con `cargar()` o construir en memoria
## con `desde_datos()`, que es lo que usan las pruebas.

## Textura completa del atlas.
var textura: Texture2D
## Diccionario original del JSON, por si hace falta consultarlo.
var datos: Dictionary = {}
## Rumbos disponibles, ordenados.
var rumbos: Array[int] = []
## Rectángulos por clave de fotograma.
var _rects: Dictionary = {}
## Caché de AtlasTexture por clave, para no crear una por cuadro.
var _cache: Dictionary = {}


static func cargar(ruta_json: String) -> SpriteAtlas:
	## Carga el atlas desde el JSON y busca el PNG hermano. Devuelve null si
	## falta cualquiera de los dos, para que quien llame pueda seguir con el
	## modelo procedural sin romperse.
	if not FileAccess.file_exists(ruta_json):
		return null
	var texto := FileAccess.get_file_as_string(ruta_json)
	var json := JSON.new()
	if json.parse(texto) != OK or not (json.data is Dictionary):
		return null
	var carpeta := ruta_json.get_base_dir()
	var ruta_png := carpeta.path_join("atlas.png")
	if not ResourceLoader.exists(ruta_png):
		return null
	var textura_cargada := load(ruta_png) as Texture2D
	if textura_cargada == null:
		return null
	var atlas := SpriteAtlas.new()
	atlas.configurar(textura_cargada, json.data)
	return atlas


func configurar(textura_atlas: Texture2D, diccionario: Dictionary) -> void:
	textura = textura_atlas
	datos = diccionario
	_rects = diccionario.get("rects", {})
	_cache.clear()
	rumbos.clear()
	for valor: Variant in diccionario.get("rumbos", []):
		rumbos.append(int(valor))
	rumbos.sort()


func tiene_animacion(nombre: StringName) -> bool:
	var animaciones: Dictionary = datos.get("animaciones", {})
	return animaciones.has(String(nombre))


func animaciones() -> Array[String]:
	## Nombres de animación que trae el atlas, ordenados.
	var lista: Array[String] = []
	var animaciones_json: Dictionary = datos.get("animaciones", {})
	for clave: Variant in animaciones_json.keys():
		lista.append(String(clave))
	lista.sort()
	return lista


func primera_animacion() -> StringName:
	var lista := animaciones()
	return StringName(lista[0]) if not lista.is_empty() else &""


func fotogramas(nombre: StringName, rumbo: int) -> int:
	## Número de fotogramas de una animación en un rumbo. Cero si no existe.
	var lista := _claves(nombre, rumbo)
	return lista.size()


func duracion(nombre: StringName) -> float:
	## Duración en segundos de la animación más larga del atlas. Sirve para
	## avisar de desajustes entre animaciones, no para el reloj de juego.
	var maxima := 0
	for rumbo: int in rumbos:
		maxima = maxi(maxima, fotogramas(nombre, rumbo))
	return float(maxima)


func fps(nombre: StringName) -> float:
	## Velocidad propia de la animación, en fotogramas por segundo. Cero si el
	## atlas no la declara: el nodo decide entonces con su valor por defecto.
	## Cada animación tiene su ritmo porque cada una está atada a un tiempo de
	## la simulación distinto, y usar el mismo para todas desincroniza los pies.
	var entrada := _entrada(nombre)
	return float(entrada.get(&"fps", 0.0))


func textura_fotograma(nombre: StringName, rumbo: int, indice: int) -> AtlasTexture:
	## Devuelve el AtlasTexture del fotograma pedido, con caché. Si el rumbo o
	## el índice se salen de rango, cae al primero disponible: un sprite mal
	## pedido se ve raro, pero nunca deja un hueco invisible.
	var lista := _claves(nombre, rumbo)
	if lista.is_empty():
		return null
	var clave: String = lista[clampi(indice, 0, lista.size() - 1)]
	if _cache.has(clave):
		return _cache[clave]
	var rect: Dictionary = _rects.get(clave, {})
	if rect.is_empty():
		return null
	var atlas_texture := AtlasTexture.new()
	atlas_texture.atlas = textura
	atlas_texture.region = Rect2(
		float(rect.get("x", 0)),
		float(rect.get("y", 0)),
		float(rect.get("w", 0)),
		float(rect.get("h", 0))
	)
	_cache[clave] = atlas_texture
	return atlas_texture


func rect_fotograma(nombre: StringName, rumbo: int, indice: int) -> Rect2:
	var frame := textura_fotograma(nombre, rumbo, indice)
	return frame.region if frame != null else Rect2()


func _claves(nombre: StringName, rumbo: int) -> Array:
	var entrada := _entrada(nombre)
	var por_rumbo: Dictionary = entrada.get(&"rumbos", {})
	var lista: Variant = por_rumbo.get(str(rumbo), [])
	if lista is Array:
		return lista
	return []


func _entrada(nombre: StringName) -> Dictionary:
	## Normaliza la animación venga en el formato con `fps` y `rumbos` o en el
	## anterior, que era directamente el mapa de rumbos. Los atlas ya horneados
	## siguen funcionando sin tocarlos.
	var animaciones: Dictionary = datos.get("animaciones", {})
	var crudo: Variant = animaciones.get(String(nombre), {})
	if not (crudo is Dictionary):
		return {}
	var entrada: Dictionary = crudo
	if not entrada.has("rumbos"):
		return {&"fps": 0.0, &"rumbos": entrada}
	var mapa: Variant = entrada.get("rumbos", {})
	return {
		&"fps": float(entrada.get("fps", 0.0)),
		&"rumbos": mapa if mapa is Dictionary else {},
	}


static func rumbo_para(direccion: Vector3, cantidad: int) -> int:
	## Convierte una dirección de avance en el índice de rumbo del atlas. El
	## modelo del atlas mira hacia la cámara (+Z) en el rumbo 0, que es como lo
	## deja el horneador sin girar. Una dirección nula devuelve el rumbo 0.
	if cantidad <= 0:
		return 0
	if is_zero_approx(direccion.x) and is_zero_approx(direccion.z):
		return 0
	var paso := TAU / float(cantidad)
	var angulo := atan2(direccion.x, direccion.z)
	var indice := int(round(angulo / paso))
	return posmod(indice, cantidad)


static func desde_datos(textura_atlas: Texture2D, diccionario: Dictionary) -> SpriteAtlas:
	## Construye un atlas en memoria. Útil para pruebas y para herramientas que
	## generan sprites sin pasar por disco.
	var atlas := SpriteAtlas.new()
	atlas.configurar(textura_atlas, diccionario)
	return atlas
