class_name AssetValidator
extends RefCounted

## Validador de assets del pipeline visual de `docs/17_direccion_visual_realista.md`.
##
## Comprueba, sobre un manifiesto de entradas declarativas, que cada textura o
## juego de mapas cumple la norma: resolución mínima por tipo de elemento,
## potencia de dos, canales PBR presentes, albedo sin luz horneada, licencia
## acreditada, receta declarada si se genera por código, compresión por encima
## de 1K, mipmaps y referencia real desde los datos del juego.
##
## No toca el sistema de archivos ni el motor: recibe diccionarios y devuelve la
## lista de problemas encontrados, en español, para que la suite y la
## herramienta de línea de comandos informen lo mismo.

## Canales que exige la norma para todo material.
const REQUIRED_CHANNELS: Array[StringName] = [&"albedo", &"normal", &"roughness", &"ao"]

## Resolución mínima en píxeles por tipo de elemento (lado mayor).
const MIN_RESOLUTION := {
	&"terrain": 512,
	&"building": 512,
	&"unit": 512,
	&"water": 512,
	&"singular": 512,
}

## Resolución máxima sin contar los elementos singulares.
const MAX_RESOLUTION := 2048
## Resolución máxima permitida a un elemento singular.
const MAX_RESOLUTION_SINGULAR := 4096
## A partir de esta resolución la norma exige compresión para GPU.
const COMPRESSION_THRESHOLD := 1024

## Licencias aceptadas. `generado-por-codigo` exige receta y semilla.
const ALLOWED_LICENSES: Array[String] = [
	"generado-por-codigo",
	"CC0-1.0",
	"CC-BY-4.0",
	"MIT",
]

## Tipos de elemento conocidos.
const KINDS: Array[StringName] = [&"terrain", &"building", &"unit", &"water", &"singular"]


## Valida una entrada y devuelve los problemas encontrados.
static func validate_entry(entry: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var id := String(entry.get(&"id", ""))
	var label := id if not id.is_empty() else "<sin id>"

	if id.is_empty():
		problems.append("entrada sin id")
	if not entry.has(&"kind"):
		problems.append("%s: sin tipo de elemento" % label)
		return problems
	var kind := StringName(entry[&"kind"])
	if not KINDS.has(kind):
		problems.append("%s: tipo desconocido '%s'" % [label, kind])

	var resolution := int(entry.get(&"max_resolution", 0))
	var minimum := int(MIN_RESOLUTION.get(kind, 512))
	if resolution < minimum:
		problems.append(
			"%s: resolución %d por debajo del mínimo %d para %s" % [label, resolution, minimum, kind]
		)
	var maximum := MAX_RESOLUTION_SINGULAR if kind == &"singular" else MAX_RESOLUTION
	if resolution > maximum:
		problems.append(
			"%s: resolución %d por encima del máximo %d para %s" % [label, resolution, maximum, kind]
		)
	if resolution > 0 and not _is_power_of_two(resolution):
		problems.append("%s: resolución %d no es potencia de dos" % [label, resolution])

	var channels: Array = entry.get(&"channels", [])
	for required: StringName in REQUIRED_CHANNELS:
		if not channels.has(required):
			problems.append("%s: falta el canal %s" % [label, required])

	if bool(entry.get(&"baked_light", false)):
		problems.append("%s: albedo con luz horneada" % label)
	if not entry.has(&"baked_light"):
		problems.append("%s: no declara si el albedo lleva luz horneada" % label)

	if not bool(entry.get(&"mipmaps", false)):
		problems.append("%s: sin mipmaps" % label)

	if resolution > COMPRESSION_THRESHOLD and not bool(entry.get(&"compressed", false)):
		problems.append("%s: %d px sin compresión para GPU" % [label, resolution])

	var license := String(entry.get(&"license", ""))
	if license.is_empty():
		problems.append("%s: sin licencia acreditada" % label)
	elif not ALLOWED_LICENSES.has(license):
		problems.append("%s: licencia no admitida '%s'" % [label, license])
	elif license == "generado-por-codigo":
		if String(entry.get(&"recipe", "")).is_empty():
			problems.append("%s: generado por código sin receta declarada" % label)
		if not entry.has(&"seed"):
			problems.append("%s: generado por código sin semilla declarada" % label)

	if String(entry.get(&"origin", "")).is_empty():
		problems.append("%s: sin origen declarado" % label)

	if not bool(entry.get(&"referenced", false)):
		problems.append("%s: no está referenciado desde los datos del juego" % label)

	return problems


## Valida el manifiesto completo: entradas repetidas y suma de problemas.
static func validate_manifest(entries: Array) -> Array[String]:
	var problems: Array[String] = []
	var seen := {}
	for raw: Variant in entries:
		if typeof(raw) != TYPE_DICTIONARY:
			problems.append("entrada del manifiesto que no es un diccionario")
			continue
		var entry := raw as Dictionary
		var id := String(entry.get(&"id", ""))
		if not id.is_empty():
			if seen.has(id):
				problems.append("%s: id repetido en el manifiesto" % id)
			seen[id] = true
		problems.append_array(validate_entry(entry))
	return problems


## Estimación de VRAM en megabytes: cuatro bytes por píxel y canal, con mipmaps
## completos (un tercio adicional) para cada mapa declarado.
static func estimate_vram_mb(entries: Array) -> float:
	var bytes := 0.0
	for raw: Variant in entries:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var entry := raw as Dictionary
		var side := float(int(entry.get(&"max_resolution", 0)))
		var channel_count := float((entry.get(&"channels", []) as Array).size())
		var base := side * side * 4.0 * channel_count
		bytes += base * 1.3333
	return bytes / (1024.0 * 1024.0)


## Comprueba que la estimación cabe en el presupuesto de VRAM del preset dado.
static func check_vram_budget(entries: Array, preset: int) -> Array[String]:
	var problems: Array[String] = []
	var spec := GraphicsQuality.preset_spec(preset)
	var budget := float(spec[&"vram_budget_mb"])
	var estimated := estimate_vram_mb(entries)
	if estimated > budget:
		problems.append(
			"las texturas piden %.1f MB y el preset %s admite %.0f MB"
			% [estimated, GraphicsQuality.preset_name(preset), budget]
		)
	return problems


static func _is_power_of_two(value: int) -> bool:
	return value > 0 and (value & (value - 1)) == 0
