class_name TerrainView
extends Node3D

## Malla del terreno generada a partir del MapDef. Una rejilla de vértices
## compartidos —no una celda suelta por celda— para que las alturas se
## interpuelen, las normales salgan suaves y el relieve se lea. El color plano
## por celda se sustituye por cuatro capas de material mezcladas por vértice
## según el bioma, la pendiente y una variación macro. La simulación no sabe que
## esto existe: aquí solo se lee el MapDef.

const SHADER_PATH := "res://shaders/terrain_splat.gdshader"

## Capas de material del suelo, en el orden en que el shader las mezcla.
const LAYERS: Array[StringName] = [&"hierba", &"tierra", &"roca", &"arena"]
const LAYER_RESOLUTION := 512

const HEIGHT_OFFSETS := {
	MapDef.Terrain.AGUA: -0.18,
	MapDef.Terrain.ARENA: 0.0,
	MapDef.Terrain.HIERBA: 0.0,
	MapDef.Terrain.BOSQUE: 0.28,
	MapDef.Terrain.ROCA: 0.42,
	MapDef.Terrain.ORO: 0.55,
}

## Peso base de cada capa por tipo de terreno: qué suelo se ve en cada bioma
## antes de mirar pendiente y variación macro.
const BASE_WEIGHTS := {
	MapDef.Terrain.AGUA: Vector4(0.05, 0.25, 0.05, 0.65),
	MapDef.Terrain.ARENA: Vector4(0.05, 0.05, 0.0, 0.90),
	MapDef.Terrain.HIERBA: Vector4(0.85, 0.15, 0.0, 0.0),
	MapDef.Terrain.BOSQUE: Vector4(0.60, 0.35, 0.05, 0.0),
	MapDef.Terrain.ROCA: Vector4(0.05, 0.15, 0.80, 0.0),
	MapDef.Terrain.ORO: Vector4(0.0, 0.45, 0.55, 0.0),
}

## Micro-relieve del suelo en unidades de mundo, por preset. El suelo nunca es
## una superficie matemáticamente plana: sin este desplazamiento la luz no
## encuentra nada que sombrear y el terreno parece una lámina de plástico.
const DISPLACEMENT := {
	GraphicsQuality.Preset.LOW: 0.0,
	GraphicsQuality.Preset.MEDIUM: 0.06,
	GraphicsQuality.Preset.HIGH: 0.12,
	GraphicsQuality.Preset.ULTRA: 0.18,
}

## Cuánto detalle de textura aguanta el preset: en Bajo el suelo conserva la
## mezcla de capas pero pierde el microdetalle que solo se aprecia de cerca.
const DETAIL_STRENGTH := {
	GraphicsQuality.Preset.LOW: 0.35,
	GraphicsQuality.Preset.MEDIUM: 0.60,
	GraphicsQuality.Preset.HIGH: 0.85,
	GraphicsQuality.Preset.ULTRA: 1.0,
}

var cell_size: float = 1.0
var preset: int = GraphicsQuality.Preset.MEDIUM


func build(map: MapDef, p_preset: int = GraphicsQuality.Preset.MEDIUM) -> void:
	for child: Node in get_children():
		child.queue_free()
	preset = clampi(p_preset, GraphicsQuality.Preset.LOW, GraphicsQuality.Preset.ULTRA)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = _build_mesh(map)
	mesh_instance.material_override = _build_material()
	# El terreno proyecta sombra: es la mitad de lo que hace que un relieve se
	# lea. En Bajo se apaga porque solo hay una cascada de sombra y no llega.
	var shadows: bool = int(
		GraphicsQuality.preset_spec(preset)[&"shadow_cascades"]
	) >= 2
	mesh_instance.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if shadows
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	add_child(mesh_instance)


## Pesos de las cuatro capas para un vértice. Es una función pura para poder
## probarla: bioma de partida, pendiente que saca roca y variación macro que
## desplaza hierba hacia tierra. Siempre devuelve pesos no negativos que suman 1.
static func splat_weights(terrain_type: int, slope: float, macro: float) -> Vector4:
	var base: Vector4 = BASE_WEIGHTS.get(terrain_type, Vector4(0.25, 0.25, 0.25, 0.25))
	var weights := base
	# La pendiente saca roca: cuanto más vertical, menos suelo blando.
	var rock_pull := clampf(slope * 2.4, 0.0, 1.0) * 0.55
	weights.z += rock_pull
	weights.x *= 1.0 - rock_pull
	weights.y *= 1.0 - rock_pull
	weights.w *= 1.0 - rock_pull
	# La variación macro mueve hierba y tierra en sentidos opuestos: rompe la
	# repetición sin cambiar de bioma.
	var shift := (macro - 0.5) * 0.30
	weights.x = maxf(weights.x + shift, 0.0)
	weights.y = maxf(weights.y - shift, 0.0)
	weights = Vector4(
		maxf(weights.x, 0.0),
		maxf(weights.y, 0.0),
		maxf(weights.z, 0.0),
		maxf(weights.w, 0.0)
	)
	var total := weights.x + weights.y + weights.z + weights.w
	if total <= 0.0001:
		return Vector4(0.25, 0.25, 0.25, 0.25)
	return weights / total


## Desplazamiento vertical máximo del micro-relieve para un preset.
static func displacement_for(p_preset: int) -> float:
	return float(
		DISPLACEMENT.get(clampi(p_preset, GraphicsQuality.Preset.LOW, GraphicsQuality.Preset.ULTRA), 0.0)
	)


func _build_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	var shader := load(SHADER_PATH) as Shader
	material.shader = shader
	var albedo_uniforms := ["layer_grass", "layer_dirt", "layer_rock", "layer_sand"]
	var normal_uniforms := ["normal_grass", "normal_dirt", "normal_rock", "normal_sand"]
	for index: int in LAYERS.size():
		var maps := MaterialLibrary.texture_set(LAYERS[index], LAYER_RESOLUTION)
		var albedo := maps.get(&"albedo", null) as Texture2D
		if albedo != null:
			material.set_shader_parameter(albedo_uniforms[index], albedo)
		var normal := maps.get(&"normal", null) as Texture2D
		if normal != null:
			material.set_shader_parameter(normal_uniforms[index], normal)
	material.set_shader_parameter("detail_strength", float(DETAIL_STRENGTH[preset]))
	return material


func _build_mesh(map: MapDef) -> ArrayMesh:
	var columns := map.width + 1
	var rows := map.height + 1
	var vertex_count := columns * rows
	var heights := _build_heights(map)
	var normals := _build_normals(heights, columns, rows)
	var vertices := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	vertices.resize(vertex_count)
	tangents.resize(vertex_count * 4)
	colors.resize(vertex_count)
	for row: int in rows:
		for column: int in columns:
			var index := row * columns + column
			vertices[index] = Vector3(float(column) * cell_size, heights[index], float(row) * cell_size)
			colors[index] = _weights_at(map, column, row, normals[index], heights[index])
			# Tangente analítica del campo de alturas: sin ella el motor no puede
			# orientar los mapas de normales del suelo.
			var left := heights[row * columns + maxi(column - 1, 0)]
			var right := heights[row * columns + mini(column + 1, columns - 1)]
			var tangent := Vector3(2.0 * cell_size, right - left, 0.0).normalized()
			tangents[index * 4 + 0] = tangent.x
			tangents[index * 4 + 1] = tangent.y
			tangents[index * 4 + 2] = tangent.z
			tangents[index * 4 + 3] = 1.0
	indices.resize(map.cell_count() * 6)
	var index_index := 0
	for row: int in map.height:
		for column: int in map.width:
			var top_left := row * columns + column
			var top_right := top_left + 1
			var bottom_left := top_left + columns
			var bottom_right := bottom_left + 1
			indices[index_index + 0] = top_left
			indices[index_index + 1] = top_right
			indices[index_index + 2] = bottom_right
			indices[index_index + 3] = top_left
			indices[index_index + 4] = bottom_right
			indices[index_index + 5] = bottom_left
			index_index += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _build_heights(map: MapDef) -> PackedFloat32Array:
	## Altura de cada vértice de la rejilla: la media de las celdas que lo rodean.
	## Al compartir vértices, el escalón entre dos biomas deja de ser un corte
	## vertical y pasa a ser una cuesta, que es lo que se ve en un terreno real.
	var columns := map.width + 1
	var heights := PackedFloat32Array()
	heights.resize(columns * (map.height + 1))
	var relief := displacement_for(preset)
	for row: int in map.height + 1:
		for column: int in columns:
			var sum := 0.0
			var count := 0
			var wet := false
			for offset_y: int in [-1, 0]:
				for offset_x: int in [-1, 0]:
					var cell_x := column + offset_x
					var cell_y := row + offset_y
					if not map.in_bounds(cell_x, cell_y):
						continue
					var terrain_type := map.terrain[map.index(cell_x, cell_y)]
					if terrain_type == MapDef.Terrain.AGUA:
						wet = true
					sum += float(HEIGHT_OFFSETS.get(terrain_type, 0.0))
					count += 1
			var height := sum / float(maxi(count, 1))
			if not wet and relief > 0.0:
				height += _relief_at(column, row) * relief
			heights[row * columns + column] = height
	return heights


func _build_normals(
	heights: PackedFloat32Array, columns: int, rows: int
) -> PackedVector3Array:
	## Normales suaves por diferencias centrales sobre la rejilla de alturas. Es
	## lo que hace que la luz escriba el relieve: con Vector3.UP fijo el terreno
	## es una superficie lisa por mucho que tenga alturas distintas.
	var normals := PackedVector3Array()
	normals.resize(columns * rows)
	for row: int in rows:
		for column: int in columns:
			var left := heights[row * columns + maxi(column - 1, 0)]
			var right := heights[row * columns + mini(column + 1, columns - 1)]
			var up := heights[maxi(row - 1, 0) * columns + column]
			var down := heights[mini(row + 1, rows - 1) * columns + column]
			var normal := Vector3(left - right, 2.0 * cell_size, up - down)
			normals[row * columns + column] = normal.normalized()
	return normals


func _weights_at(
	map: MapDef, column: int, row: int, normal: Vector3, _height: float
) -> Color:
	var slope := clampf(1.0 - normal.y, 0.0, 1.0)
	var macro := _macro_at(column, row)
	var weights := Vector4.ZERO
	var count := 0
	for offset_y: int in [-1, 0]:
		for offset_x: int in [-1, 0]:
			var cell_x := column + offset_x
			var cell_y := row + offset_y
			if not map.in_bounds(cell_x, cell_y):
				continue
			var terrain_type := map.terrain[map.index(cell_x, cell_y)]
			weights += splat_weights(terrain_type, slope, macro)
			count += 1
	if count == 0:
		weights = Vector4(0.25, 0.25, 0.25, 0.25)
	else:
		weights /= float(count)
	weights = Vector4(
		maxf(weights.x, 0.0),
		maxf(weights.y, 0.0),
		maxf(weights.z, 0.0),
		maxf(weights.w, 0.0)
	)
	var total := weights.x + weights.y + weights.z + weights.w
	if total > 0.0001:
		weights /= total
	# Afinar la mezcla: sin esto la transición entre dos biomas se extiende
	# varios metros y el suelo parece una acuarela en vez de terreno.
	weights = Vector4(
		pow(weights.x, 1.6),
		pow(weights.y, 1.6),
		pow(weights.z, 1.6),
		pow(weights.w, 1.6)
	)
	total = weights.x + weights.y + weights.z + weights.w
	if total > 0.0001:
		weights /= total
	return Color(weights.x, weights.y, weights.z, weights.w)


func _relief_at(column: int, row: int) -> float:
	## Micro-relieve determinista por posición de la rejilla: nunca cambia entre
	## partidas con el mismo mapa, y no depende de ningún generador aleatorio.
	return _hash01(column, row, 17) * 2.0 - 1.0


func _macro_at(column: int, row: int) -> float:
	## Variación macro a dos escalas: manchas grandes de bioma y grano medio.
	var large := _value_noise(float(column) / 9.0, float(row) / 9.0, 31)
	var medium := _value_noise(float(column) / 3.5, float(row) / 3.5, 57)
	return clampf(large * 0.62 + medium * 0.38, 0.0, 1.0)


static func _hash01(x: int, y: int, salt: int) -> float:
	var value := ((x * 73856093) ^ (y * 19349663) ^ (salt * 83492791)) & 0x7fffffff
	return float(value % 65536) / 65535.0


static func _value_noise(x: float, y: float, salt: int) -> float:
	var x0 := int(floor(x))
	var y0 := int(floor(y))
	var fx := x - float(x0)
	var fy := y - float(y0)
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var v00 := _hash01(x0, y0, salt)
	var v10 := _hash01(x0 + 1, y0, salt)
	var v01 := _hash01(x0, y0 + 1, salt)
	var v11 := _hash01(x0 + 1, y0 + 1, salt)
	var top := lerpf(v00, v10, fx)
	var bottom := lerpf(v01, v11, fx)
	return lerpf(top, bottom, fy)


func world_to_cell(map: MapDef, world: Vector3) -> int:
	var x := int(floor(world.x / cell_size))
	var z := int(floor(world.z / cell_size))
	if not map.in_bounds(x, z):
		return -1
	return map.index(x, z)
