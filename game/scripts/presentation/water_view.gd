class_name WaterView
extends Node3D

## Superficie de agua de los lagos y del agua costera. La simulación solo dice
## qué celdas son agua; aquí se levanta la lámina, se calcula la cercanía a
## tierra para la espuma y se empuja el tiempo de ola desde el tick de la
## partida. Nada de reloj del sistema: el agua se ve igual en todos los clientes
## que ven el mismo tick.

const SHADER_PATH := "res://shaders/water.gdshader"

## La lámina va un poco por encima de la altura del terreno de agua para no
## pelearse con él por el mismo plano. Se queda por debajo de la arena (0,0) lo
## justo para que la subida de la ola pueda rebosar sobre la playa: el agua
## invade un poco la tierra y vuelve, en vez de quedarse clavada en la orilla.
## El nivel de reposo deja la arena seca; quien moja la playa es la subida.
const WATER_LEVEL := -0.12
const MAX_SHORE_DISTANCE := 6
## La lámina se subdivide por debajo de la celda de simulación. La simulación
## sigue yendo a una celda por casilla; lo que se gana aquí es que la orilla no
## se dibuje a escalones de celda, porque la profundidad se interpola.
const SUBDIVISION := 2
## Franja, en unidades de mundo, en la que el agua pasa de orilla a dentro. El
## terreno de agua está 0,04 por debajo del nivel del agua, así que una franja
## de 0,035 da un borde suave de menos de un cuarto de celda.
const SHORE_BAND := 0.035
## Celdas de tierra que se incluyen en la lámina para que el agua pueda subir a
## la playa. Sin esta franja la malla termina en la orilla y la ola no tiene
## dónde romper.
const SPILL_CELLS := 2.5

## Fuerza de la ola por preset. En Bajo el agua se queda casi quieta porque el
## agua animada cuesta sombreado por píxel y no aporta a la lectura del mapa.
const WAVE_STRENGTH := {
	GraphicsQuality.Preset.LOW: 0.04,
	GraphicsQuality.Preset.MEDIUM: 0.14,
	GraphicsQuality.Preset.HIGH: 0.20,
	GraphicsQuality.Preset.ULTRA: 0.26,
}

## Subida de agua sobre la orilla por preset, en unidades de mundo. Es lo que
## hace que la línea del agua suba y baje por la arena.
const SWASH_STRENGTH := {
	GraphicsQuality.Preset.LOW: 0.06,
	GraphicsQuality.Preset.MEDIUM: 0.16,
	GraphicsQuality.Preset.HIGH: 0.20,
	GraphicsQuality.Preset.ULTRA: 0.25,
}

var preset: int = GraphicsQuality.Preset.MEDIUM
var wave_time: float = 0.0

var _material: ShaderMaterial


func build(map: MapDef, p_preset: int = GraphicsQuality.Preset.MEDIUM) -> void:
	for child: Node in get_children():
		child.queue_free()
	preset = clampi(p_preset, GraphicsQuality.Preset.LOW, GraphicsQuality.Preset.ULTRA)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = _build_mesh(map)
	_material = _build_material()
	mesh_instance.material_override = _material
	# El agua no proyecta sombra opaca: proyectaría una losa negra sobre el fondo.
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_instance)


## Tiempo de ola a partir del tick de la partida. Es una función pura del tick:
## mismo tick, misma ola.
func update_from_tick(tick: int) -> void:
	wave_time = float(tick) * 0.05
	if _material != null:
		_material.set_shader_parameter("wave_time", wave_time)


## Subida de agua sobre la orilla para un preset, en unidades de mundo.
static func swash_strength_for(p_preset: int) -> float:
	return float(
		SWASH_STRENGTH.get(clampi(p_preset, GraphicsQuality.Preset.LOW, GraphicsQuality.Preset.ULTRA), 0.0)
	)


## Fuerza de la ola para un preset, en unidades de mundo.
static func wave_strength_for(p_preset: int) -> float:
	return float(
		WAVE_STRENGTH.get(clampi(p_preset, GraphicsQuality.Preset.LOW, GraphicsQuality.Preset.ULTRA), 0.0)
	)


## Distancia a tierra de una celda de agua, recortada a `MAX_SHORE_DISTANCE`.
## Es lo que decide dónde hay espuma.
static func shore_distance(map: MapDef, cell: int) -> int:
	var cell_x := map.cell_x(cell)
	var cell_y := map.cell_y(cell)
	var best := MAX_SHORE_DISTANCE
	for radius: int in range(1, MAX_SHORE_DISTANCE + 1):
		for offset_y: int in range(-radius, radius + 1):
			for offset_x: int in range(-radius, radius + 1):
				if maxi(absi(offset_x), absi(offset_y)) != radius:
					continue
				var x := cell_x + offset_x
				var y := cell_y + offset_y
				if not map.in_bounds(x, y):
					continue
				if map.terrain[map.index(x, y)] != MapDef.Terrain.AGUA:
					return radius
		best = radius + 1
	return mini(best, MAX_SHORE_DISTANCE)


## Celdas de tierra hasta el agua más cercana, recortadas a `MAX_SHORE_DISTANCE`.
## Es la mitad que falta de `shore_distance`: allí se mide hacia dentro del agua
## y aquí hacia dentro de la playa, para que la ola sepa cuánto puede subir.
static func land_distance(map: MapDef, cell: int) -> int:
	if map.terrain[cell] == MapDef.Terrain.AGUA:
		return 0
	var cell_x := map.cell_x(cell)
	var cell_y := map.cell_y(cell)
	for radius: int in range(1, MAX_SHORE_DISTANCE + 1):
		for offset_y: int in range(-radius, radius + 1):
			for offset_x: int in range(-radius, radius + 1):
				if maxi(absi(offset_x), absi(offset_y)) != radius:
					continue
				var x := cell_x + offset_x
				var y := cell_y + offset_y
				if not map.in_bounds(x, y):
					continue
				if map.terrain[map.index(x, y)] == MapDef.Terrain.AGUA:
					return radius
	return MAX_SHORE_DISTANCE


func _build_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(SHADER_PATH) as Shader
	material.set_shader_parameter("wave_strength", wave_strength_for(preset))
	material.set_shader_parameter("swash_strength", swash_strength_for(preset))
	return material


func _build_mesh(map: MapDef) -> ArrayMesh:
	## Una sola lámina de agua para todo el mapa, con los vértices compartidos en
	## una rejilla más fina que la de simulación. La profundidad de cada vértice
	## sale de la altura del terreno interpolada, así que la orilla es una curva
	## continua y no una fila de cuadrados. Solo se emiten las celdas que tocan
	## agua.
	var columns := map.width + 1
	var rows := map.height + 1
	var heights := _height_field(map, columns, rows)
	var shore := _shore_field(map, columns, rows)
	var fine_columns := (columns - 1) * SUBDIVISION + 1
	var fine_rows := (rows - 1) * SUBDIVISION + 1
	var coverage := PackedFloat32Array()
	var distance := PackedFloat32Array()
	var ground := PackedFloat32Array()
	coverage.resize(fine_columns * fine_rows)
	distance.resize(fine_columns * fine_rows)
	ground.resize(fine_columns * fine_rows)
	for row: int in fine_rows:
		for column: int in fine_columns:
			var source := Vector2(float(column) / float(SUBDIVISION), float(row) / float(SUBDIVISION))
			var height := _sample(heights, columns, rows, source)
			var index := row * fine_columns + column
			coverage[index] = clampf((WATER_LEVEL - height) / SHORE_BAND, 0.0, 1.0)
			distance[index] = _sample(shore, columns, rows, source)
			# Altura del terreno bajo cada vértice. El sombreado la usa para
			# apagar la lámina justo cuando se queda a ras de suelo, y así el
			# agua que sube a la playa adelgaza en vez de cortarse a dientes.
			ground[index] = height
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var ground_uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var remap := {}
	for row: int in fine_rows - 1:
		for column: int in fine_columns - 1:
			var corners: Array[int] = [
				row * fine_columns + column,
				row * fine_columns + column + 1,
				(row + 1) * fine_columns + column + 1,
				(row + 1) * fine_columns + column,
			]
			var touched := false
			for corner: int in corners:
				## Se emite la celda si toca agua o si está en la franja de tierra
				## junto al agua, que es donde la subida de la ola rompe.
				if coverage[corner] > 0.001 or distance[corner] > -SPILL_CELLS:
					touched = true
					break
			if not touched:
				continue
			var local: Array[int] = []
			for corner: int in corners:
				if not remap.has(corner):
					remap[corner] = vertices.size()
					var source_column := corner % fine_columns
					var source_row := corner / fine_columns
					vertices.append(
						Vector3(
							float(source_column) / float(SUBDIVISION),
							WATER_LEVEL,
							float(source_row) / float(SUBDIVISION)
						)
					)
					normals.append(Vector3.UP)
					# UV.x son celdas hasta la orilla —dibuja color y espuma— y
					# UV.y la profundidad relativa, que suaviza el borde.
					uvs.append(Vector2(distance[corner], coverage[corner]))
					ground_uvs.append(Vector2(ground[corner], 0.0))
				local.append(remap[corner])
			# Mismo orden de triángulos que el terreno: si se invierte, la cara
			# queda oculta por el descarte de caras traseras.
			indices.append(local[0])
			indices.append(local[1])
			indices.append(local[2])
			indices.append(local[0])
			indices.append(local[2])
			indices.append(local[3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = ground_uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _height_field(map: MapDef, columns: int, rows: int) -> PackedFloat32Array:
	## Altura del terreno en cada esquina de celda, con la misma media de las
	## celdas vecinas que usa el terreno. El micro-relieve se omite a propósito:
	## solo levanta tierra firme, así que no puede cambiar dónde llega el agua.
	var field := PackedFloat32Array()
	field.resize(columns * rows)
	for row: int in rows:
		for column: int in columns:
			var sum := 0.0
			var count := 0
			for offset_y: int in [-1, 0]:
				for offset_x: int in [-1, 0]:
					var cell_x := column + offset_x
					var cell_y := row + offset_y
					if not map.in_bounds(cell_x, cell_y):
						continue
					var terrain_type := map.terrain[map.index(cell_x, cell_y)]
					sum += float(TerrainView.HEIGHT_OFFSETS.get(terrain_type, 0.0))
					count += 1
			field[row * columns + column] = sum / float(maxi(count, 1))
	return field


func _shore_field(map: MapDef, columns: int, rows: int) -> PackedFloat32Array:
	## Distancia con signo en cada esquina de celda: positiva hacia dentro del
	## agua, negativa hacia dentro de la tierra. El signo es lo que deja que la
	## ola sepa cuánto le queda de playa para subir y baje al alejarse.
	var field := PackedFloat32Array()
	field.resize(columns * rows)
	for row: int in rows:
		for column: int in columns:
			var total := 0.0
			var water := 0
			var count := 0
			for offset_y: int in [-1, 0]:
				for offset_x: int in [-1, 0]:
					var cell_x := column + offset_x
					var cell_y := row + offset_y
					if not map.in_bounds(cell_x, cell_y):
						continue
					var cell := map.index(cell_x, cell_y)
					if map.terrain[cell] != MapDef.Terrain.AGUA:
						total -= float(land_distance(map, cell))
						count += 1
						continue
					total += float(shore_distance(map, cell))
					water += 1
					count += 1
			field[row * columns + column] = total / float(count) if count > 0 else 0.0
	return field


func _sample(
	field: PackedFloat32Array, columns: int, rows: int, point: Vector2
) -> float:
	## Lectura bilineal del campo en coordenadas de celda.
	var x0 := clampi(int(floor(point.x)), 0, columns - 1)
	var y0 := clampi(int(floor(point.y)), 0, rows - 1)
	var x1 := mini(x0 + 1, columns - 1)
	var y1 := mini(y0 + 1, rows - 1)
	var fx := clampf(point.x - float(x0), 0.0, 1.0)
	var fy := clampf(point.y - float(y0), 0.0, 1.0)
	var top := lerpf(field[y0 * columns + x0], field[y0 * columns + x1], fx)
	var bottom := lerpf(field[y1 * columns + x0], field[y1 * columns + x1], fx)
	return lerpf(top, bottom, fy)
