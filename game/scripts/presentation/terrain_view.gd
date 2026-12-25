class_name TerrainView
extends Node3D

## Malla del terreno generada a partir del MapDef. Una celda, dos triángulos,
## color plano por tipo de terreno. La simulación no sabe que esto existe.

const HEIGHT_OFFSETS := {
	MapDef.Terrain.AGUA: -0.18,
	MapDef.Terrain.ARENA: 0.0,
	MapDef.Terrain.HIERBA: 0.0,
	MapDef.Terrain.BOSQUE: 0.28,
	MapDef.Terrain.ROCA: 0.42,
	MapDef.Terrain.ORO: 0.55,
}

const COLORS := {
	MapDef.Terrain.AGUA: Color(0.16, 0.34, 0.56),
	MapDef.Terrain.ARENA: Color(0.72, 0.66, 0.48),
	MapDef.Terrain.HIERBA: Color(0.34, 0.52, 0.25),
	MapDef.Terrain.BOSQUE: Color(0.16, 0.34, 0.16),
	MapDef.Terrain.ROCA: Color(0.42, 0.42, 0.45),
	MapDef.Terrain.ORO: Color(0.78, 0.66, 0.24),
}

var cell_size: float = 1.0


func build(map: MapDef) -> void:
	for child: Node in get_children():
		child.queue_free()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = _build_mesh(map)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	material.roughness = 0.92
	material.metallic = 0.0
	mesh_instance.material_override = material
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_instance)


func _build_mesh(map: MapDef) -> ArrayMesh:
	var vertex_count := map.cell_count() * 4
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	vertices.resize(vertex_count)
	normals.resize(vertex_count)
	colors.resize(vertex_count)
	indices.resize(map.cell_count() * 6)

	var vertex_index := 0
	var index_index := 0
	for cell: int in range(map.cell_count()):
		var x := float(map.cell_x(cell)) * cell_size
		var z := float(map.cell_y(cell)) * cell_size
		var terrain_type := map.terrain[cell]
		var height: float = HEIGHT_OFFSETS.get(terrain_type, 0.0)
		var color: Color = COLORS.get(terrain_type, Color.MAGENTA)
		# Variación de tono por celda con un hash de coordenadas: si se usara el
		# índice lineal saldrían rayas verticales muy visibles.
		var cell_x := cell % map.width
		var cell_y := cell / map.width
		var tonal_hash := ((cell_x * 73856093) ^ (cell_y * 19349663)) & 1023
		var variation := float(tonal_hash % 9) * 0.006 - 0.024
		color = Color(color.r + variation, color.g + variation, color.b + variation)
		vertices[vertex_index + 0] = Vector3(x, height, z)
		vertices[vertex_index + 1] = Vector3(x + cell_size, height, z)
		vertices[vertex_index + 2] = Vector3(x + cell_size, height, z + cell_size)
		vertices[vertex_index + 3] = Vector3(x, height, z + cell_size)
		for offset: int in range(4):
			normals[vertex_index + offset] = Vector3.UP
			colors[vertex_index + offset] = color
		indices[index_index + 0] = vertex_index + 0
		indices[index_index + 1] = vertex_index + 1
		indices[index_index + 2] = vertex_index + 2
		indices[index_index + 3] = vertex_index + 0
		indices[index_index + 4] = vertex_index + 2
		indices[index_index + 5] = vertex_index + 3
		vertex_index += 4
		index_index += 6

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func world_to_cell(map: MapDef, world: Vector3) -> int:
	var x := int(floor(world.x / cell_size))
	var z := int(floor(world.z / cell_size))
	if not map.in_bounds(x, z):
		return -1
	return map.index(x, z)
