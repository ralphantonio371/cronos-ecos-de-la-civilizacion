extends RefCounted

## Pruebas del terreno: geometría de rejilla compartida, normales suaves,
## mezcla de capas por bioma, desplazamiento por preset y ausencia total de
## acoplamiento con la simulación. Son las cuatro cosas que la fase 14 exige
## del terreno y las cuatro que se pueden medir sin mirar una captura.


static func run(t: TestContext) -> void:
	_test_grid_geometry(t)
	_test_smooth_normals(t)
	_test_splat_weights(t)
	_test_mesh_weights(t)
	_test_preset(t)
	_test_no_simulation_cost(t)


static func _test_grid_geometry(t: TestContext) -> void:
	t.begin("Terreno: rejilla de vértices compartidos")
	var map := MapGenerator.generate(32, 32, 424242)
	var terrain := TerrainView.new()
	terrain.build(map)
	var mesh_instance := terrain.get_child(0) as MeshInstance3D
	t.ok(mesh_instance != null, "el terreno crea una malla")
	var mesh := mesh_instance.mesh as ArrayMesh
	t.eq(mesh.get_surface_count(), 1, "una sola superficie")
	var arrays := mesh.surface_get_arrays(0)
	var vertices := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var indices := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
	t.eq(vertices.size(), (map.width + 1) * (map.height + 1), "un vértice por esquina de celda")
	t.eq(indices.size(), map.cell_count() * 6, "seis índices por celda")
	var colors := arrays[Mesh.ARRAY_COLOR] as PackedColorArray
	t.eq(colors.size(), vertices.size(), "cada vértice lleva sus pesos de capa")
	var tangents := arrays[Mesh.ARRAY_TANGENT] as PackedFloat32Array
	t.eq(tangents.size(), vertices.size() * 4, "cada vértice lleva tangente para los mapas de normales")
	var aabb := mesh.get_aabb()
	t.ok(aabb.size.y > 0.5, "el terreno tiene relieve vertical real")
	terrain.free()


static func _test_smooth_normals(t: TestContext) -> void:
	t.begin("Terreno: normales suaves derivadas de las alturas")
	var map := MapGenerator.generate(32, 32, 424242)
	var terrain := TerrainView.new()
	terrain.build(map)
	var mesh_instance := terrain.get_child(0) as MeshInstance3D
	var arrays := (mesh_instance.mesh as ArrayMesh).surface_get_arrays(0)
	var normals := arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
	var tilted := 0
	var all_unit := true
	for normal: Vector3 in normals:
		all_unit = all_unit and absf(normal.length() - 1.0) < 0.001
		if normal.y < 0.999:
			tilted += 1
	t.ok(all_unit, "todas las normales son unitarias")
	t.ok(tilted > normals.size() / 4, "buena parte del terreno no mira hacia arriba")
	t.ok(normals[0].y < 0.9999, "la primera normal no es Vector3.UP fijo")
	terrain.free()


static func _test_splat_weights(t: TestContext) -> void:
	t.begin("Terreno: mezcla de capas")
	var grass := TerrainView.splat_weights(MapDef.Terrain.HIERBA, 0.0, 0.5)
	var rock := TerrainView.splat_weights(MapDef.Terrain.ROCA, 0.0, 0.5)
	var sand := TerrainView.splat_weights(MapDef.Terrain.ARENA, 0.0, 0.5)
	t.ok(grass.x > grass.y and grass.x > grass.z, "la hierba manda en la hierba")
	t.ok(rock.z > rock.x, "la roca manda en la roca")
	t.ok(sand.w > sand.x and sand.w > sand.z, "la arena manda en la arena")
	var flat := TerrainView.splat_weights(MapDef.Terrain.HIERBA, 0.0, 0.5)
	var steep := TerrainView.splat_weights(MapDef.Terrain.HIERBA, 1.0, 0.5)
	t.ok(steep.z > flat.z, "la pendiente saca roca")
	var low := TerrainView.splat_weights(MapDef.Terrain.HIERBA, 0.0, 0.0)
	var high := TerrainView.splat_weights(MapDef.Terrain.HIERBA, 0.0, 1.0)
	t.ok(absf(low.x - high.x) > 0.01, "la variación macro mueve la mezcla")
	t.ok(high.x > low.x, "la macro alta deja más hierba")
	var sum_ok := true
	var non_negative := true
	for terrain_type: int in MapDef.TERRAIN_COUNT:
		for slope: float in [0.0, 0.35, 0.8, 1.0]:
			for macro: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
				var weights := TerrainView.splat_weights(terrain_type, slope, macro)
				var total := weights.x + weights.y + weights.z + weights.w
				sum_ok = sum_ok and absf(total - 1.0) < 0.001
				non_negative = (
					non_negative
					and weights.x >= 0.0
					and weights.y >= 0.0
					and weights.z >= 0.0
					and weights.w >= 0.0
				)
	t.ok(sum_ok, "los pesos de cualquier combinación suman uno")
	t.ok(non_negative, "ningún peso es negativo")


static func _test_mesh_weights(t: TestContext) -> void:
	t.begin("Terreno: los pesos del vértice son válidos")
	# La malla guarda el color de vértice en 8 bits por canal, así que la suma se
	# desvía como mucho un par de escalones; el shader renormaliza al mezclar.
	var map := MapGenerator.generate(32, 32, 424242)
	var terrain := TerrainView.new()
	terrain.build(map)
	var arrays := ((terrain.get_child(0) as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)
	var colors := arrays[Mesh.ARRAY_COLOR] as PackedColorArray
	var valid := true
	var distinct := 0
	for color: Color in colors:
		var total := color.r + color.g + color.b + color.a
		valid = (
			valid
			and absf(total - 1.0) < 0.02
			and color.r >= 0.0
			and color.g >= 0.0
			and color.b >= 0.0
			and color.a >= 0.0
		)
		if color.b > 0.5:
			distinct += 1
	t.ok(valid, "todos los vértices llevan pesos normalizados")
	t.ok(distinct > 0, "hay vértices dominados por la capa de roca")
	terrain.free()


static func _test_preset(t: TestContext) -> void:
	t.begin("Terreno: el preset cambia el desplazamiento y las sombras")
	t.eq(TerrainView.displacement_for(GraphicsQuality.Preset.LOW), 0.0, "Bajo no desplaza")
	t.ok(
		TerrainView.displacement_for(GraphicsQuality.Preset.HIGH)
		> TerrainView.displacement_for(GraphicsQuality.Preset.MEDIUM),
		"Alto desplaza más que Medio"
	)
	t.ok(
		TerrainView.displacement_for(GraphicsQuality.Preset.ULTRA)
		> TerrainView.displacement_for(GraphicsQuality.Preset.HIGH),
		"Ultra desplaza más que Alto"
	)
	var map := MapGenerator.generate(32, 32, 424242)
	var low := TerrainView.new()
	low.build(map, GraphicsQuality.Preset.LOW)
	var ultra := TerrainView.new()
	ultra.build(map, GraphicsQuality.Preset.ULTRA)
	var low_mesh := (low.get_child(0) as MeshInstance3D)
	var ultra_mesh := (ultra.get_child(0) as MeshInstance3D)
	var low_heights := (low_mesh.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var ultra_heights := (ultra_mesh.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var differing := 0
	for index: int in low_heights.size():
		if absf(low_heights[index].y - ultra_heights[index].y) > 0.001:
			differing += 1
	t.ok(differing > low_heights.size() / 4, "Ultra cambia la altura de buena parte de los vértices")
	t.eq(
		low_mesh.cast_shadow,
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"Bajo no proyecta sombra de terreno"
	)
	t.eq(
		ultra_mesh.cast_shadow,
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
		"Ultra proyecta sombra de terreno"
	)
	var low_material := low_mesh.material_override as ShaderMaterial
	var ultra_material := ultra_mesh.material_override as ShaderMaterial
	t.ok(
		float(low_material.get_shader_parameter("detail_strength"))
		< float(ultra_material.get_shader_parameter("detail_strength")),
		"Ultra mantiene más detalle de textura que Bajo"
	)
	low.free()
	ultra.free()


static func _test_no_simulation_cost(t: TestContext) -> void:
	t.begin("Terreno: cero acoplamiento con la simulación")
	var offenders: Array[String] = []
	for path: String in _sim_scripts():
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			continue
		var contents := file.get_as_text()
		file.close()
		if contents.contains("TerrainView") or contents.contains("terrain_view"):
			offenders.append(path)
	t.eq(offenders.size(), 0, "ningún script de simulación menciona el terreno")
	var terrain := TerrainView.new()
	t.ok(terrain is Node3D, "el terreno es presentación pura")
	terrain.free()


static func _sim_scripts() -> Array[String]:
	var paths: Array[String] = []
	var directory := DirAccess.open("res://scripts/sim")
	if directory == null:
		return paths
	for name: String in directory.get_files():
		if name.ends_with(".gd"):
			paths.append("res://scripts/sim/" + name)
	return paths
