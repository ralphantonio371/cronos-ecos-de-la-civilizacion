class_name SpriteLibrary
extends RefCounted

## Descubre los atlas de sprites horneados que hay en el proyecto. La idea es
## que el juego use arte pre-renderizado en cuanto exista, sin tocar código: si
## hay atlas para una era y un rol, se usa; si no, se sigue con el modelo
## procedural de siempre.
##
## Convención de carpetas dentro de res://assets/sprites/:
##   unidad_<rol>_era<era>_<civilizacion>/atlas.json
##   unidad_<rol>_era<era>/atlas.json
##   unidad_<rol>/atlas.json
##
## Se prueba de la más específica a la más general.

const RAIZ: String = "res://assets/sprites"
## Atlas de ejemplo incluido en el repositorio. Sirve de referencia viva del
## formato y de banco de pruebas del pipeline de horneado.
const ATLAS_EJEMPLO: String = "res://assets/sprites/unidad_infanteria_era3/atlas.png"

static var _cache: Dictionary = {}


static func activo() -> bool:
	## Interruptor global. Apagado por defecto: mientras no haya arte para todos
	## los roles, encenderlo dejaría unas unidades con sprite y otras con malla.
	return bool(ProjectSettings.get_setting("visual/sprites_horneados", false))


static func atlas_unidad(era: int, civilizacion: StringName, rol: StringName) -> SpriteAtlas:
	## Devuelve el atlas que corresponde a esa unidad, o null si no hay arte.
	var nombre_rol := String(rol) if rol != &"" else "civil"
	var candidatos: Array[String] = [
		"%s/unidad_%s_era%d_%s/atlas.json" % [RAIZ, nombre_rol, era, String(civilizacion)],
		"%s/unidad_%s_era%d/atlas.json" % [RAIZ, nombre_rol, era],
		"%s/unidad_%s/atlas.json" % [RAIZ, nombre_rol],
	]
	for ruta: String in candidatos:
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


static func hay_arte(era: int, civilizacion: StringName, rol: StringName) -> bool:
	return atlas_unidad(era, civilizacion, rol) != null


static func limpiar_cache() -> void:
	## Solo para pruebas y para recargar arte en caliente desde el editor.
	_cache.clear()
