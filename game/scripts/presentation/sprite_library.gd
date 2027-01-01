class_name SpriteLibrary
extends RefCounted

## Descubre los atlas de sprites horneados que hay en el proyecto. La idea es
## que el juego use arte pre-renderizado en cuanto exista, sin tocar código: si
## hay atlas para una era y un rol, se usa; si no, se sigue con el modelo
## procedural de siempre.
##
## Convención de carpetas dentro de res://assets/sprites/:
##   unidad_<id>_era<era>_<civilizacion>/atlas.json
##   unidad_<id>_era<era>/atlas.json
##   unidad_<rol>_era<era>_<civilizacion>/atlas.json
##   unidad_<rol>_era<era>/atlas.json
##   unidad_<rol>/atlas.json
##
## Se prueba de la más específica a la más general. El identificador de unidad
## permite que dos unidades del mismo rol (guerrero y lancero, ambos infantería)
## tengan atlas distintos; si no hay arte por unidad, se cae al respaldo por rol.

const RAIZ: String = "res://assets/sprites"
## Atlas de ejemplo incluido en el repositorio. Sirve de referencia viva del
## formato y de banco de pruebas del pipeline de horneado.
const ATLAS_EJEMPLO: String = "res://assets/sprites/unidad_infanteria_era3/atlas.png"

static var _cache: Dictionary = {}


static func activo() -> bool:
	## Interruptor global. Apagado por defecto: mientras no haya arte para todos
	## los roles, encenderlo dejaría unas unidades con sprite y otras con malla.
	return bool(ProjectSettings.get_setting("visual/sprites_horneados", false))


static func rutas_candidatas(era: int, civilizacion: StringName, rol: StringName,
		unidad: StringName = &"") -> Array[String]:
	## Orden de búsqueda, del atlas más específico al más general. La lista es
	## pura para poder comprobarla en las pruebas sin crear archivos.
	var nombre_rol := String(rol) if rol != &"" else "civil"
	var nombre_unidad := String(unidad)
	var candidatos: Array[String] = []
	if nombre_unidad != "":
		candidatos.append("%s/unidad_%s_era%d_%s/atlas.json" % [
			RAIZ, nombre_unidad, era, String(civilizacion)])
		candidatos.append("%s/unidad_%s_era%d/atlas.json" % [RAIZ, nombre_unidad, era])
	if String(civilizacion) != "":
		candidatos.append("%s/unidad_%s_era%d_%s/atlas.json" % [
			RAIZ, nombre_rol, era, String(civilizacion)])
	candidatos.append("%s/unidad_%s_era%d/atlas.json" % [RAIZ, nombre_rol, era])
	candidatos.append("%s/unidad_%s/atlas.json" % [RAIZ, nombre_rol])
	return candidatos


static func atlas_unidad(era: int, civilizacion: StringName, rol: StringName,
		unidad: StringName = &"") -> SpriteAtlas:
	## Devuelve el atlas que corresponde a esa unidad, o null si no hay arte.
	for ruta: String in rutas_candidatas(era, civilizacion, rol, unidad):
		if _cache.has(ruta):
			var guardado: Variant = _cache[ruta]
			if guardado is SpriteAtlas:
				return guardado
			continue
		var atlas := SpriteAtlas.cargar(ruta)
		_cache[ruta] = atlas
		if atlas != null:
			return atlas
	return null


static func hay_arte(era: int, civilizacion: StringName, rol: StringName,
		unidad: StringName = &"") -> bool:
	return atlas_unidad(era, civilizacion, rol, unidad) != null


static func limpiar_cache() -> void:
	## Solo para pruebas y para recargar arte en caliente desde el editor.
	_cache.clear()
