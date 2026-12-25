class_name AssetManifest
extends RefCounted

## Manifiesto declarativo del arte del juego: qué texturas existen, de dónde
## salen, con qué licencia y cuánto ocupan. Es la entrada de `AssetValidator` y
## la fuente que `docs/creditos_assets.md` resume para el jugador.
##
## Todo el arte actual se genera por código, así que cada entrada declara su
## receta y su semilla en lugar de una URL. Si algún día entra un asset externo,
## aquí se declara con su licencia y su origen, y el validador lo exige.

## Tipo de elemento de cada material real, que fija su resolución mínima.
const MATERIAL_KINDS := {
	&"piedra": &"building",
	&"madera": &"building",
	&"teja": &"building",
	&"metal": &"building",
	&"tela": &"unit",
	&"cuero": &"unit",
	&"piel": &"unit",
	&"hierba": &"terrain",
	&"tierra": &"terrain",
	&"arena": &"terrain",
	&"roca": &"terrain",
	&"nieve": &"terrain",
	&"agua": &"water",
}

## Juego completo de mapas PBR de cada material real.
static func materials() -> Array:
	var entries: Array = []
	for kind: StringName in MaterialLibrary.kinds():
		entries.append({
			&"id": "material_%s" % kind,
			&"kind": StringName(MATERIAL_KINDS.get(kind, &"building")),
			&"channels": [&"albedo", &"normal", &"roughness", &"ao"],
			&"max_resolution": MaterialLibrary.BASE_RESOLUTION,
			&"mipmaps": true,
			&"compressed": false,
			&"baked_light": false,
			&"license": "generado-por-codigo",
			&"origin": "game/scripts/presentation/material_library.gd",
			&"recipe": "FastNoiseLite FBM de 4 octavas sobre campo de altura; normal por gradiente, rugosidad y oclusión derivadas",
			&"seed": int(MaterialLibrary.spec(kind)[&"seed"]),
			&"referenced": true,
		})
	return entries


## Juego PBR por era que visten unidades y edificios.
static func eras() -> Array:
	var entries: Array = []
	for era: int in range(EraDef.MIN_INDEX, EraDef.MAX_INDEX + 1):
		entries.append({
			&"id": "era_%d" % era,
			&"kind": &"unit",
			&"channels": [&"albedo", &"normal", &"roughness", &"ao"],
			&"max_resolution": ModelLibrary.TEXTURE_SIZE,
			&"mipmaps": true,
			&"compressed": false,
			&"baked_light": false,
			&"license": "generado-por-codigo",
			&"origin": "game/scripts/presentation/material_library.gd",
			&"recipe": "MaterialLibrary.era_texture_set: detalle neutro teñido con ArtPalette.style(era)",
			&"seed": 30000 + era * 37,
			&"referenced": true,
		})
	return entries


## Entradas del arte generado por código que usa el juego.
static func build() -> Array:
	var entries := materials()
	entries.append_array(eras())
	return entries


## Entradas externas declaradas. Vacío mientras todo el arte se genere por
## código; cualquier asset que se añada tiene que entrar aquí con su licencia.
static func external() -> Array:
	return []
