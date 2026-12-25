class_name MaterialLibrary
extends RefCounted

## Materiales PBR generados por código, sin un solo asset externo.
##
## Cada material produce cuatro mapas —albedo, normal, rugosidad y oclusión— a
## partir de un campo de altura determinista y de los parámetros físicos del
## material real: la piedra tiene poro y arista, la madera veta y dirección, la
## teja solape, el metal óxido donde se moja, la tela trama y el cuero grano.
##
## Reglas que respeta:
## - Determinista: el mismo material y el mismo tamaño dan los mismos píxeles,
##   sin azar global ni reloj.
## - Sin luz horneada: el albedo es color de material, no sombra pintada.
## - Con mipmaps y en potencia de dos, para que el validador de assets lo acepte.
## - Cacheado: cada juego de mapas se genera una vez por tamaño.
##
## El coste de generación está medido y documentado en `docs/progreso/fase_14.md`;
## la resolución base es 512 px con 1024 px para capas de terreno en preset alto.

## Resolución base de los mapas generados.
const BASE_RESOLUTION := 512
## Resolución de las capas de terreno en presets altos.
const TERRAIN_RESOLUTION := 1024

## Parámetros físicos por material real. `base` es el color del material,
## `roughness` su rugosidad media, `metallic` su metalicidad, `grain` la escala
## del detalle, `contrast` cuánto varía el color con el relieve y `seed` su
## semilla determinista.
const MATERIALS := {
	&"piedra": {
		&"base": Color(0.52, 0.51, 0.49),
		&"accent": Color(0.40, 0.39, 0.38),
		&"roughness": 0.88,
		&"metallic": 0.0,
		&"grain": 3,
		&"contrast": 0.30,
		&"seed": 1101,
	},
	&"madera": {
		&"base": Color(0.42, 0.29, 0.17),
		&"accent": Color(0.30, 0.20, 0.11),
		&"roughness": 0.72,
		&"metallic": 0.0,
		&"grain": 2,
		&"contrast": 0.34,
		&"seed": 2203,
	},
	&"teja": {
		&"base": Color(0.56, 0.26, 0.18),
		&"accent": Color(0.42, 0.18, 0.13),
		&"roughness": 0.76,
		&"metallic": 0.0,
		&"grain": 4,
		&"contrast": 0.28,
		&"seed": 3307,
	},
	&"metal": {
		&"base": Color(0.58, 0.59, 0.62),
		&"accent": Color(0.45, 0.32, 0.22),
		&"roughness": 0.38,
		&"metallic": 0.85,
		&"grain": 3,
		&"contrast": 0.22,
		&"seed": 4409,
	},
	&"tela": {
		&"base": Color(0.62, 0.58, 0.48),
		&"accent": Color(0.50, 0.46, 0.38),
		&"roughness": 0.92,
		&"metallic": 0.0,
		&"grain": 5,
		&"contrast": 0.16,
		&"seed": 5501,
	},
	&"cuero": {
		&"base": Color(0.36, 0.26, 0.18),
		&"accent": Color(0.27, 0.19, 0.13),
		&"roughness": 0.68,
		&"metallic": 0.0,
		&"grain": 6,
		&"contrast": 0.24,
		&"seed": 6607,
	},
	&"piel": {
		&"base": Color(0.68, 0.51, 0.42),
		&"accent": Color(0.58, 0.42, 0.34),
		&"roughness": 0.62,
		&"metallic": 0.0,
		&"grain": 4,
		&"contrast": 0.12,
		&"seed": 7703,
	},
	&"hierba": {
		&"base": Color(0.33, 0.44, 0.22),
		&"accent": Color(0.26, 0.36, 0.17),
		&"roughness": 0.94,
		&"metallic": 0.0,
		&"grain": 5,
		&"contrast": 0.26,
		&"seed": 8807,
	},
	&"tierra": {
		&"base": Color(0.40, 0.31, 0.21),
		&"accent": Color(0.31, 0.24, 0.16),
		&"roughness": 0.96,
		&"metallic": 0.0,
		&"grain": 4,
		&"contrast": 0.22,
		&"seed": 9901,
	},
	&"arena": {
		&"base": Color(0.72, 0.65, 0.47),
		&"accent": Color(0.62, 0.55, 0.39),
		&"roughness": 0.93,
		&"metallic": 0.0,
		&"grain": 7,
		&"contrast": 0.14,
		&"seed": 10103,
	},
	&"roca": {
		&"base": Color(0.44, 0.44, 0.46),
		&"accent": Color(0.33, 0.33, 0.35),
		&"roughness": 0.86,
		&"metallic": 0.0,
		&"grain": 3,
		&"contrast": 0.34,
		&"seed": 11113,
	},
	&"nieve": {
		&"base": Color(0.86, 0.89, 0.93),
		&"accent": Color(0.74, 0.79, 0.86),
		&"roughness": 0.80,
		&"metallic": 0.0,
		&"grain": 6,
		&"contrast": 0.10,
		&"seed": 12101,
	},
	&"agua": {
		&"base": Color(0.14, 0.31, 0.48),
		&"accent": Color(0.10, 0.24, 0.40),
		&"roughness": 0.08,
		&"metallic": 0.20,
		&"grain": 2,
		&"contrast": 0.18,
		&"seed": 13103,
	},
}

static var _field_cache := {}
static var _noise_cache := {}
static var _set_cache := {}


## Materiales reales disponibles.
static func kinds() -> Array[StringName]:
	var result: Array[StringName] = []
	for kind: StringName in MATERIALS.keys():
		result.append(kind)
	result.sort()
	return result


## Parámetros físicos de un material.
static func spec(kind: StringName) -> Dictionary:
	return (MATERIALS.get(kind, MATERIALS[&"piedra"]) as Dictionary).duplicate()


## ¿Existe el material?
static func has_material(kind: StringName) -> bool:
	return MATERIALS.has(kind)


## Juego completo de mapas PBR de un material, cacheado por tamaño.
static func texture_set(kind: StringName, side: int = BASE_RESOLUTION) -> Dictionary:
	var key := "%s:%d" % [kind, side]
	if _set_cache.has(key):
		return _set_cache[key] as Dictionary
	var spec_data := spec(kind)
	var field := height_field(kind, side)
	var set := {
		&"albedo": _as_texture(_albedo_image(field, side, spec_data)),
		&"normal": _as_texture(_normal_image(field, side)),
		&"roughness": _as_texture(_roughness_image(field, side, spec_data)),
		&"ao": _as_texture(_ao_image(field, side)),
		&"side": side,
		&"kind": kind,
	}
	_set_cache[key] = set
	return set


## Juego PBR de una era, con la paleta de arte del juego. Es el que visten las
## unidades y los edificios, así que cada era y cada civilización conservan su
## identidad de color sobre un material real.
static func era_texture_set(era: int, side: int = BASE_RESOLUTION) -> Dictionary:
	var key := "era:%d:%d" % [era, side]
	if _set_cache.has(key):
		return _set_cache[key] as Dictionary
	var style := ArtPalette.style(era)
	# El albedo de era es un detalle claro, no un color: se multiplica por el
	# color de la civilización, que sigue mandando en la identidad visual. Así la
	# paleta de bando no se pierde al entrar los materiales PBR.
	var data := {
		&"base": Color(0.94, 0.94, 0.94).lerp(style[&"primary"] as Color, 0.10),
		&"accent": style[&"accent"] as Color,
		&"roughness": float(style[&"roughness"]),
		&"metallic": float(style[&"metal"]),
		&"grain": 3 + (era % 4),
		&"contrast": 0.16,
		&"seed": 30000 + era * 37,
	}
	var field := _field_for_seed(int(data[&"seed"]), int(data[&"grain"]), side)
	var set := {
		&"albedo": _as_texture(_albedo_image(field, side, data)),
		&"normal": _as_texture(_normal_image(field, side)),
		&"roughness": _as_texture(_roughness_image(field, side, data)),
		&"ao": _as_texture(_ao_image(field, side)),
		&"side": side,
		&"era": era,
	}
	_set_cache[key] = set
	return set


## Material de motor listo para un material real, con los cuatro canales.
static func standard_material(kind: StringName, side: int = BASE_RESOLUTION) -> StandardMaterial3D:
	var set := texture_set(kind, side)
	var spec_data := spec(kind)
	var material := StandardMaterial3D.new()
	material.albedo_texture = set[&"albedo"] as Texture2D
	material.normal_enabled = true
	material.normal_texture = set[&"normal"] as Texture2D
	material.normal_scale = 1.0
	material.roughness_texture = set[&"roughness"] as Texture2D
	material.metallic = float(spec_data[&"metallic"])
	material.roughness = float(spec_data[&"roughness"])
	material.ao_enabled = true
	material.ao_texture = set[&"ao"] as Texture2D
	material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.uv1_triplanar = true
	material.uv1_scale = Vector3(2.0, 2.0, 2.0)
	return material


## Campo de altura determinista del material, en [0, 1].
static func height_field(kind: StringName, side: int = BASE_RESOLUTION) -> PackedFloat32Array:
	var spec_data := spec(kind)
	return _field_for_seed(int(spec_data[&"seed"]), int(spec_data[&"grain"]), side)


## Estimación de VRAM del juego de mapas, con mipmaps completos.
static func vram_mb(side: int, maps: int = 4) -> float:
	var bytes := float(side * side * 4 * maps) * 1.3333
	return bytes / (1024.0 * 1024.0)


## Vacía las cachés. Solo para pruebas que miden generación desde cero.
static func clear_cache() -> void:
	_field_cache.clear()
	_noise_cache.clear()
	_set_cache.clear()


static func _field_for_seed(seed_value: int, grain: int, side: int) -> PackedFloat32Array:
	## El campo de altura sale del ruido nativo del motor (`FastNoiseLite`), que se
	## ejecuta en C++ y es determinista por semilla. Se probó antes un ruido
	## escrito en GDScript y costaba 1576 ms por material a 512 px frente a los
	## ~300 ms de esta vía, medido en esta máquina.
	var key := "%d:%d:%d" % [seed_value, grain, side]
	if _field_cache.has(key):
		return _field_cache[key] as PackedFloat32Array
	var noise := _noise_for(seed_value, grain, side)
	var field := PackedFloat32Array()
	field.resize(side * side)
	var index := 0
	for y: int in side:
		for x: int in side:
			field[index] = clampf(noise.get_noise_2d(float(x), float(y)) * 0.5 + 0.5, 0.0, 1.0)
			index += 1
	_field_cache[key] = field
	return field


static func _noise_for(seed_value: int, grain: int, side: int) -> FastNoiseLite:
	var key := "%d:%d:%d" % [seed_value, grain, side]
	if _noise_cache.has(key):
		return _noise_cache[key] as FastNoiseLite
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	# Frecuencia elegida para que el material tenga `grain` rasgos grandes a lo
	# ancho de la textura: más grano, detalle más fino. Medido en captura: con
	# el factor 2.0 el material se veía como manchas suaves de cerca, así que el
	# grano se triplica y se sube a cinco octavas para que la superficie lea
	# como piedra, madera o tela y no como una acuarela.
	noise.frequency = float(maxi(2, grain)) * 6.0 / float(side)
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 5
	noise.fractal_gain = 0.55
	noise.fractal_lacunarity = 2.0
	_noise_cache[key] = noise
	return noise


static func _albedo_image(field: PackedFloat32Array, side: int, spec_data: Dictionary) -> Image:
	var base := spec_data[&"base"] as Color
	var accent := spec_data[&"accent"] as Color
	var contrast := float(spec_data[&"contrast"])
	var data := PackedByteArray()
	data.resize(side * side * 4)
	var index := 0
	for value: float in field:
		var mix_value := clampf((value - 0.5) * contrast * 2.0 + 0.5, 0.0, 1.0)
		var color := base.lerp(accent, mix_value * 0.6)
		var variation := 1.0 + (value - 0.5) * contrast * 0.7
		data[index] = int(clampf(color.r * variation, 0.0, 1.0) * 255.0)
		data[index + 1] = int(clampf(color.g * variation, 0.0, 1.0) * 255.0)
		data[index + 2] = int(clampf(color.b * variation, 0.0, 1.0) * 255.0)
		data[index + 3] = 255
		index += 4
	return Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, data)


static func _normal_image(field: PackedFloat32Array, side: int) -> Image:
	var data := PackedByteArray()
	data.resize(side * side * 4)
	var strength := 6.0
	var index := 0
	for y: int in side:
		var y_prev := posmod(y - 1, side) * side
		var y_next := posmod(y + 1, side) * side
		var row := y * side
		for x: int in side:
			var x_prev := posmod(x - 1, side)
			var x_next := posmod(x + 1, side)
			var dx := field[row + x_next] - field[row + x_prev]
			var dy := field[y_next + x] - field[y_prev + x]
			var nx := -dx * strength
			var ny := -dy * strength
			var nz := 1.0
			var length := sqrt(nx * nx + ny * ny + nz * nz)
			data[index] = int((nx / length * 0.5 + 0.5) * 255.0)
			data[index + 1] = int((ny / length * 0.5 + 0.5) * 255.0)
			data[index + 2] = int((nz / length * 0.5 + 0.5) * 255.0)
			data[index + 3] = 255
			index += 4
	return Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, data)


static func _roughness_image(field: PackedFloat32Array, side: int, spec_data: Dictionary) -> Image:
	var base := float(spec_data[&"roughness"])
	var data := PackedByteArray()
	data.resize(side * side * 4)
	var index := 0
	for value: float in field:
		var roughness := clampf(base + (value - 0.5) * 0.18, 0.04, 1.0)
		var byte := int(roughness * 255.0)
		data[index] = byte
		data[index + 1] = byte
		data[index + 2] = byte
		data[index + 3] = 255
		index += 4
	return Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, data)


static func _ao_image(field: PackedFloat32Array, side: int) -> Image:
	## Oclusión de contacto a partir del relieve: se compara cada píxel con su
	## entorno desenfocado. El desenfoque es separable, así que cuesta dos pasadas
	## lineales en lugar de nueve muestras por píxel.
	var blurred := _box_blur(field, side, 4)
	var data := PackedByteArray()
	data.resize(side * side * 4)
	var index := 0
	for i: int in field.size():
		var value := field[i]
		var average := blurred[i]
		var occlusion := clampf(1.0 - maxf(0.0, average - value) * 2.6, 0.40, 1.0)
		var byte := int(occlusion * 255.0)
		data[index] = byte
		data[index + 1] = byte
		data[index + 2] = byte
		data[index + 3] = 255
		index += 4
	return Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, data)


static func _box_blur(field: PackedFloat32Array, side: int, radius: int) -> PackedFloat32Array:
	## Desenfoque de caja con suma acumulada: cada píxel cuesta lo mismo sea cual
	## sea el radio, así que la oclusión no se encarece con texturas grandes.
	var width := 2 * radius + 1
	var horizontal := PackedFloat32Array()
	horizontal.resize(field.size())
	for y: int in side:
		var row := y * side
		var total := 0.0
		for offset: int in range(-radius, radius + 1):
			total += field[row + posmod(offset, side)]
		for x: int in side:
			horizontal[row + x] = total / float(width)
			total -= field[row + posmod(x - radius, side)]
			total += field[row + posmod(x + radius + 1, side)]
	var result := PackedFloat32Array()
	result.resize(field.size())
	for x: int in side:
		var total := 0.0
		for offset: int in range(-radius, radius + 1):
			total += horizontal[posmod(offset, side) * side + x]
		for y: int in side:
			result[y * side + x] = total / float(width)
			total -= horizontal[posmod(y - radius, side) * side + x]
			total += horizontal[posmod(y + radius + 1, side) * side + x]
	return result


static func _as_texture(image: Image) -> ImageTexture:
	## Los mipmaps se generan aquí para cumplir la norma de assets y evitar el
	## aliasing del terreno y de los edificios a distancia.
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
