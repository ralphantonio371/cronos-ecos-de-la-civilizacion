extends RefCounted

## Pruebas del agua: una sola lámina suave sobre el mapa, distancia a la orilla
## interpolada entre vértices, oleaje empujado por el tick de la partida y fuerza
## por preset. Lo que se mide aquí es lo que la fase 14 exige del agua: que no
## dependa del reloj del sistema y que la costa no se dibuje a escalones.


static func run(t: TestContext) -> void:
	_test_surface_mesh(t)
	_test_shore_distance(t)
	_test_wave_strength(t)
	_test_tick_driven(t)
	_test_land_distance(t)
	_test_spill(t)


static func _test_surface_mesh(t: TestContext) -> void:
	t.begin("Agua: una lámina continua sobre el mapa")
	var map := MapGenerator.generate(32, 32, 424242)
	var water := WaterView.new()
	water.build(map)
	var mesh_instance := water.get_child(0) as MeshInstance3D
	t.ok(mesh_instance != null, "el agua crea una malla")
	var mesh := mesh_instance.mesh as ArrayMesh
	t.eq(mesh.get_surface_count(), 1, "una sola superficie")
	var arrays := mesh.surface_get_arrays(0)
	var vertices := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var uvs := arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array
	var indices := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
	t.ok(vertices.size() > 0, "la malla tiene vértices (%d)" % vertices.size())
	t.ok(indices.size() % 6 == 0, "los triángulos vienen en pares por celda")
	# Compartir vértices es lo que convierte la costa en una franja y no en
	# cuadrados sueltos: un vértice pertenece a varias celdas a la vez.
	t.ok(
		vertices.size() < indices.size() / 2,
		"los vértices se comparten entre celdas (%d vértices, %d triángulos)"
		% [vertices.size(), indices.size() / 3]
	)
	var flat := true
	var inside := true
	for vertex: Vector3 in vertices:
		if not is_equal_approx(vertex.y, WaterView.WATER_LEVEL):
			flat = false
		if vertex.x < 0.0 or vertex.x > float(map.width) or vertex.z < 0.0 or vertex.z > float(map.height):
			inside = false
	t.ok(flat, "la lámina es plana: todos los vértices a la altura del agua")
	t.ok(inside, "la lámina no se sale del mapa")
	# UV.x va con signo: positivo dentro del agua, negativo tierra adentro. El
	# signo es lo que deja que la ola sepa cuánta playa le queda por subir.
	var uv_ok := true
	for uv: Vector2 in uvs:
		if absf(uv.x) > float(WaterView.MAX_SHORE_DISTANCE) or uv.y < 0.0 or uv.y > 1.0:
			uv_ok = false
	t.ok(uv_ok, "cada vértice lleva distancia a la orilla y proporción de agua válidas")
	var ground_uvs := arrays[Mesh.ARRAY_TEX_UV2] as PackedVector2Array
	t.eq(ground_uvs.size(), vertices.size(), "cada vértice lleva la altura del terreno que tiene debajo")
	var highest := -100.0
	for ground_uv: Vector2 in ground_uvs:
		highest = maxf(highest, ground_uv.x)
	t.ok(
		highest >= 0.0,
		"la lámina llega a tierra firme donde la ola rompe (altura máxima %.2f)" % highest
	)
	water.free()


static func _test_shore_distance(t: TestContext) -> void:
	t.begin("Agua: distancia a la orilla")
	var map := MapDef.new(16, 16)
	for y: int in range(16):
		for x: int in range(16):
			map.set_cell(x, y, MapDef.Terrain.HIERBA, true)
	# Un lago de 6x6 en el centro: su celda central está lejos de la orilla y la
	# celda del borde mojado toca tierra a una celda de distancia.
	for y: int in range(5, 11):
		for x: int in range(5, 11):
			map.set_cell(x, y, MapDef.Terrain.AGUA, false)
	var center := map.index(8, 8)
	t.eq(WaterView.shore_distance(map, center), 3, "el centro del lago está a tres celdas de tierra")
	var edge := map.index(5, 8)
	t.eq(WaterView.shore_distance(map, edge), 1, "el borde del lago toca tierra a una celda")
	# Lejos de cualquier costa se recorta al máximo: no hace falta más precisión.
	var wide := MapDef.new(64, 64)
	for y: int in range(64):
		for x: int in range(64):
			wide.set_cell(x, y, MapDef.Terrain.AGUA, false)
	t.eq(
		WaterView.shore_distance(wide, wide.index(32, 32)),
		WaterView.MAX_SHORE_DISTANCE,
		"en mar abierto la distancia se recorta al máximo"
	)


static func _test_land_distance(t: TestContext) -> void:
	t.begin("Agua: distancia a la orilla medida hacia dentro de la playa")
	var map := MapDef.new(16, 16)
	for y: int in range(16):
		for x: int in range(16):
			map.set_cell(x, y, MapDef.Terrain.HIERBA, true)
	for y: int in range(8, 13):
		for x: int in range(8, 13):
			map.set_cell(x, y, MapDef.Terrain.AGUA, true)
	t.eq(WaterView.land_distance(map, map.index(13, 8)), 1, "la arena junto al agua está a una celda")
	t.eq(
		WaterView.land_distance(map, map.index(0, 0)),
		WaterView.MAX_SHORE_DISTANCE,
		"el que está lejos se recorta al máximo"
	)
	t.eq(WaterView.land_distance(map, map.index(9, 9)), 0, "dentro del agua no hay distancia a tierra")


static func _test_spill(t: TestContext) -> void:
	t.begin("Agua: la ola sube a la playa y se retira")
	var map := MapGenerator.generate(32, 32, 424242)
	var water := WaterView.new()
	water.build(map)
	var mesh_instance := water.get_child(0) as MeshInstance3D
	var mesh := mesh_instance.mesh as ArrayMesh
	var arrays := mesh.surface_get_arrays(0)
	var uvs := arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array
	var on_land := 0
	var deepest := 0.0
	for uv: Vector2 in uvs:
		# Franja de tierra metida en la lámina: sin ella la ola no tiene playa
		# donde romper y el agua quedaría clavada en la orilla.
		if uv.x < 0.0:
			on_land += 1
			deepest = maxf(deepest, -uv.x)
	t.ok(on_land > 0, "la lámina incluye tierra junto a la orilla (%d vértices)" % on_land)
	t.ok(
		deepest <= WaterView.SPILL_CELLS + 1.0,
		"la franja de tierra no se mete más de lo previsto (%.2f celdas)" % deepest
	)
	var low := WaterView.swash_strength_for(GraphicsQuality.Preset.LOW)
	var ultra := WaterView.swash_strength_for(GraphicsQuality.Preset.ULTRA)
	t.ok(ultra > low, "la subida de la ola crece con el preset (%.2f -> %.2f)" % [low, ultra])
	# Dos condiciones a la vez: en reposo la arena queda seca (el agua está por
	# debajo del suelo) y en la cresta la ola sí la moja. Si no, o la playa
	# desaparece bajo el agua o la costa no se mueve nunca.
	t.ok(WaterView.WATER_LEVEL < 0.0, "en reposo el agua queda por debajo de la arena")
	t.ok(
		WaterView.WATER_LEVEL + ultra > 0.0,
		"en la cresta la ola rebosa sobre la playa (%.2f)" % (WaterView.WATER_LEVEL + ultra)
	)
	water.free()


static func _test_wave_strength(t: TestContext) -> void:
	t.begin("Agua: fuerza de la ola por preset")
	var low := WaterView.wave_strength_for(GraphicsQuality.Preset.LOW)
	var medium := WaterView.wave_strength_for(GraphicsQuality.Preset.MEDIUM)
	var high := WaterView.wave_strength_for(GraphicsQuality.Preset.HIGH)
	var ultra := WaterView.wave_strength_for(GraphicsQuality.Preset.ULTRA)
	t.ok(low < medium and medium < high and high < ultra, "más preset, más ola")
	t.ok(ultra <= 0.30, "la ola se queda dentro de una altura razonable (%.2f)" % ultra)
	t.eq(
		WaterView.wave_strength_for(-5),
		low,
		"un preset por debajo del mínimo se recorta al más bajo"
	)
	t.eq(
		WaterView.wave_strength_for(99),
		ultra,
		"un preset por encima del máximo se recorta al más alto"
	)


static func _test_tick_driven(t: TestContext) -> void:
	t.begin("Agua: el oleaje lo empuja el tick, no el reloj")
	var map := MapGenerator.generate(32, 32, 424242)
	var first := WaterView.new()
	var second := WaterView.new()
	first.build(map)
	second.build(map)
	t.eq(first.wave_time, 0.0, "el agua nace parada")
	first.update_from_tick(120)
	second.update_from_tick(120)
	t.eq(first.wave_time, second.wave_time, "el mismo tick da el mismo oleaje")
	t.ok(first.wave_time > 0.0, "el tick avanza el oleaje (%.2f)" % first.wave_time)
	second.update_from_tick(240)
	t.ok(second.wave_time > first.wave_time, "otro tick da otro oleaje")
	# Repetir el tick tiene que devolver exactamente lo mismo: es lo que evita
	# que dos clientes vean el agua desfasada.
	second.update_from_tick(120)
	t.eq(second.wave_time, first.wave_time, "volver al mismo tick devuelve el mismo oleaje")
	first.free()
	second.free()
