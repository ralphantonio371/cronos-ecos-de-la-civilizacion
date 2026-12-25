class_name AssetManifest
extends RefCounted

## Manifiesto declarativo del arte del juego: qué texturas existen, de dónde
## salen, con qué licencia y cuánto ocupan. Es la entrada de `AssetValidator` y
## la fuente que `docs/creditos_assets.md` resume para el jugador.
##
## Todo el arte actual se genera por código, así que cada entrada declara su
## receta y su semilla en lugar de una URL. Si algún día entra un asset externo,
## aquí se declara con su licencia y su origen, y el validador lo exige.

## Entradas del arte generado por `ModelLibrary` para modelos y edificios.
## La resolución real es la de `ModelLibrary.TEXTURE_SIZE`: se declara la
## verdad, no la que la norma pediría, para que el validador enseñe el hueco.
static func build() -> Array:
	var entries: Array = []
	for era: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		entries.append({
			&"id": "modelo_era_%d" % era,
			&"kind": &"unit",
			&"channels": [&"albedo"],
			&"max_resolution": ModelLibrary.TEXTURE_SIZE,
			&"mipmaps": false,
			&"compressed": false,
			&"baked_light": false,
			&"license": "generado-por-codigo",
			&"origin": "game/scripts/presentation/model_library.gd",
			&"recipe": "ModelLibrary.texture: grano por hash y tinte de ArtPalette.style(era)",
			&"seed": era,
			&"referenced": true,
		})
	return entries


## Entradas externas declaradas. Vacío mientras todo el arte se genere por
## código; cualquier asset que se añada tiene que entrar aquí con su licencia.
static func external() -> Array:
	return []
