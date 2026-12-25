class_name WaterView
extends Node3D

## Superficie de agua de los lagos y del agua costera. La simulación solo dice
## qué celdas son agua; aquí se levanta la lámina, se calcula la cercanía a
## tierra para la espuma y se empuja el tiempo de ola desde el tick de la
## partida. Nada de reloj del sistema: el agua se ve igual en todos los clientes
## que ven el mismo tick.

const SHADER_PATH := "res://shaders/water.gdshader"

## La lámina va un poco por encima de la altura del terreno de agua para no
## pelearse con él por el mismo plano.
const WATER_LEVEL := -0.14
const MAX_SHORE_DISTANCE := 6

## Fuerza de la ola por preset. En Bajo el agua se queda casi quieta porque el
## agua animada cuesta sombreado por píxel y no aporta a la lectura del mapa.
const WAVE_STRENGTH := {
	GraphicsQuality.Preset.LOW: 0.04,
	GraphicsQuality.Preset.MEDIUM: 0.14,
	GraphicsQuality.Preset.HIGH: 0.20,
	GraphicsQuality.Preset.ULTRA: 0.26,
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


func _build_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(SHADER_PATH) as Shader
	material.set_shader_parameter("wave_strength", wave_strength_for(preset))
	return material


func _build_mesh(map: MapDef) -> ArrayMesh:
	## Una sola lámina de agua para todo el mapa, con los mismos vértices
	## compartidos que el terreno. La orilla no se dibuja como una fila de
	## cuadrados: la cercanía a tierra y la proporción de agua se interpolan
	## entre vértices, así que el borde del lago es una franja continua que
	## sigue la costa. Solo se emiten las celdas que tocan agua.
	var columns := map.width + 1
	var rows := map.height + 1
	var vertex_count := columns * rows
	var shore := PackedFloat32Array()
	var weight := PackedFloat32Array()
	shore.resize(vertex_count)
	weight.resize(vertex_count)
	for row: int in rows:
		for column: int in columns:
			var index := row * columns + column
			var total := 0.0
			var water := 0
			for offset_y: int in [-1, 0]:
				for offset_x: int in [-1, 0]:
					var cell_x := column + offset_x
					var cell_y := row + offset_y
					if not map.in_bounds(cell_x, cell_y):
						continue
					var cell := map.index(cell_x, cell_y)
					if map.terrain[cell] != MapDef.Terrain.AGUA:
						continue
					total += float(shore_distance(map, cell))
					water += 1
			if water == 0:
				continue
			shore[index] = total / float(water)
			weight[index] = float(water) / 4.0
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var vertex_index := 0
	var remap := {}
	for row: int in map.height:
		for column: int in map.width:
			var corners := [
				row * columns + column,
				row * columns + column + 1,
				(row + 1) * columns + column + 1,
				(row + 1) * columns + column,
			]
			var touched := false
			for corner: int in corners:
				if weight[corner] > 0.0:
					touched = true
					break
			if not touched:
				continue
			var local: Array[int] = []
			for corner: int in corners:
				if not remap.has(corner):
					remap[corner] = vertex_index
					vertex_index += 1
				local.append(remap[corner])
			for corner: int in corners:
				var source: int = corner
				var target: int = remap[source]
				while vertices.size() <= target:
					vertices.append(Vector3.ZERO)
					normals.append(Vector3.UP)
					uvs.append(Vector2.ZERO)
				vertices[target] = Vector3(
					float(source % columns), WATER_LEVEL, float(source / columns)
				)
				# UV.x son celdas hasta la orilla —dibuja espuma y color— y UV.y la
				# proporción del vértice que es agua, que difumina el borde.
				uvs[target] = Vector2(shore[source], weight[source])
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
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
