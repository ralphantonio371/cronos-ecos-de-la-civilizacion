class_name SceneryField
extends Node3D

## Decoración del terreno dibujada con MultiMesh: cada tipo de adorno entra en
## una sola llamada de dibujo, así que miles de matas y piedras cuestan lo mismo
## que un puñado de mallas. Las posiciones salen del mapa y de una semilla, no
## del azar global, para que la partida se vea igual siempre.

## Cada cuántas celdas se prueba a poner decoración.
const CELL_STEP := 2
## Frecuencia de aparición, una de cada N pruebas.
const GRASS_EVERY := 3
const ROCK_EVERY := 7
## Los árboles solo salen en celdas de bosque, una de cada N pruebas. Son la
## decoración más grande del mapa y la que da volumen a los bosques.
const TREE_EVERY := 2
## Fuera del bosque también hay árboles sueltos, mucho más espaciados: una llanura
## sin un solo árbol se lee como una alfombra verde.
const SCATTER_TREE_EVERY := 13
## Tamaño del adorno, para que no estorbe la lectura de las unidades.
const GRASS_SCALE := 0.9
const ROCK_SCALE := 0.7
const TREE_SCALE := 1.0

## Fase de viento y flexibilidad por tipo de adorno: la hierba se dobla, la
## piedra no. La fase sale del hash de la celda, nunca del azar global.
const FOLIAGE_SHADER := "res://shaders/foliage.gdshader"

var _instances := {&"grass": 0, &"rock": 0, &"tree": 0}
var _materials: Array[ShaderMaterial] = []
var _wind_time: float = 0.0
var _nodes: Array[MultiMeshInstance3D] = []
var _map: MapDef
var _era: int = 1
var _seed_value: int = 0
var _density: float = 1.0
var _preset: int = GraphicsQuality.Preset.HIGH


func setup(map: MapDef, era: int, seed_value: int = 0, density: float = 1.0) -> void:
	## Recorre el mapa y reparte la decoración de forma determinista: la misma
	## entrada da exactamente las mismas posiciones.
	_map = map
	_era = era
	_seed_value = seed_value
	_density = clampf(density, 0.0, 1.0)
	for node: MultiMeshInstance3D in _nodes:
		remove_child(node)
		node.queue_free()
	_nodes.clear()
	_materials.clear()
	_instances = {&"grass": 0, &"rock": 0, &"tree": 0}
	if map == null:
		return
	var transforms := {&"grass": [], &"rock": [], &"tree": []}
	var y := 0
	var clamped_density := clampf(density, 0.0, 1.0)
	var density_percent := int(round(clamped_density * 100.0))
	while y < map.height:
		var x := 0
		while x < map.width:
			if map.is_walkable_xy(x, y):
				var cell_hash := _hash(x * 73 + seed_value, y * 151 + era)
				if clamped_density < 0.999 and ((cell_hash / 17) % 100) >= density_percent:
					x += CELL_STEP
					continue
				# En el bosque manda el árbol: es lo que convierte una mancha
				# verde en un bosque que se ve desde lejos.
				var forest := map.terrain[map.index(x, y)] == MapDef.Terrain.BOSQUE
				if forest and cell_hash % TREE_EVERY == 0:
					transforms[&"tree"].append(_transform(x, y, cell_hash, TREE_SCALE))
				elif not forest and cell_hash % SCATTER_TREE_EVERY == 0:
					# Árbol suelto, algo más pequeño que el del bosque.
					transforms[&"tree"].append(_transform(x, y, cell_hash, TREE_SCALE * 0.85))
				elif cell_hash % GRASS_EVERY == 0:
					transforms[&"grass"].append(_transform(x, y, cell_hash, GRASS_SCALE))
				elif cell_hash % ROCK_EVERY == 0:
					transforms[&"rock"].append(_transform(x, y, cell_hash, ROCK_SCALE))
			x += CELL_STEP
		y += CELL_STEP
	for kind: StringName in [&"grass", &"rock", &"tree"]:
		var list: Array = transforms[kind]
		if list.is_empty():
			continue
		var node := MultiMeshInstance3D.new()
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = ModelLibrary.scenery_mesh(kind)
		multimesh.instance_count = list.size()
		multimesh.use_custom_data = true
		for index: int in list.size():
			multimesh.set_instance_transform(index, list[index])
			# Fase de viento propia por instancia, repartida en el círculo.
			var phase := float(_hash(index * 37 + seed_value, era * 91) % 1000) / 1000.0
			multimesh.set_instance_custom_data(index, Color(phase, 0.0, 0.0, 0.0))
		node.multimesh = multimesh
		node.material_override = _material(kind, era, _preset)
		add_child(node)
		_nodes.append(node)
		_instances[kind] = list.size()


## Tiempo de viento a partir del tick de la partida: función pura del tick, no
## del reloj del sistema, para que el viento sea igual en todos los clientes.
func update_wind_from_tick(tick: int) -> void:
	_wind_time = float(tick) * 0.05
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter("wind_time", _wind_time)


func wind_time() -> float:
	return _wind_time


## Fuerza del viento por preset: en Bajo la decoración se queda casi quieta.
static func wind_strength_for(preset: int) -> float:
	match clampi(preset, GraphicsQuality.Preset.LOW, GraphicsQuality.Preset.ULTRA):
		GraphicsQuality.Preset.LOW:
			return 0.06
		GraphicsQuality.Preset.HIGH:
			return 0.26
		GraphicsQuality.Preset.ULTRA:
			return 0.32
		_:
			return 0.18


func set_density(density: float) -> void:
	var clamped := clampf(density, 0.0, 1.0)
	if is_equal_approx(clamped, _density) or _map == null:
		return
	setup(_map, _era, _seed_value, clamped)


func apply_graphics_preset(preset: int) -> void:
	_preset = clampi(preset, GraphicsQuality.Preset.LOW, GraphicsQuality.Preset.ULTRA)
	var spec := GraphicsQuality.preset_spec(_preset)
	set_density(float(spec[&"vegetation_density"]))


func instance_count() -> int:
	## Total de adornos dibujados, sumando los dos tipos.
	return int(_instances[&"grass"]) + int(_instances[&"rock"]) + int(_instances[&"tree"])


func instance_count_of(kind: StringName) -> int:
	return int(_instances.get(kind, 0))


func draw_call_count() -> int:
	## Cada tipo de adorno es una sola llamada de dibujo.
	return _nodes.size()


func _transform(x: int, y: int, hash: int, prop_scale: float) -> Transform3D:
	## Posición dentro de la celda con un desplazamiento pequeño y giro variado,
	## todo derivado del hash para que sea reproducible.
	var jitter_x := float(hash % 100) / 1000.0
	var jitter_y := float((hash / 100) % 100) / 1000.0
	var yaw := float((hash / 1000) % 360)
	var size := prop_scale * (0.8 + float(hash % 40) / 100.0)
	var basis := Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3(size, size, size))
	return Transform3D(basis, Vector3(float(x) + jitter_x, 0.0, float(y) + jitter_y))


func _material(kind: StringName, era: int, preset: int = GraphicsQuality.Preset.HIGH) -> ShaderMaterial:
	## Color del adorno mezclado con el de la era, para que la decoración
	## acompañe la paleta sin tapar unidades ni edificios. El viento entra por
	## shader: la hierba se dobla desde la base y la piedra no se mueve.
	var material := ShaderMaterial.new()
	material.shader = load(FOLIAGE_SHADER) as Shader
	var base := Color(0.26, 0.40, 0.17)
	if kind == &"rock":
		base = Color(0.34, 0.33, 0.30)
	elif kind == &"tree":
		base = Color(0.18, 0.33, 0.16)
	if ArtPalette.has_era(era):
		base = base.lerp(ArtPalette.style(era)[&"primary"], 0.18)
	material.set_shader_parameter("albedo_tint", base)
	var flexibility := 0.0
	if kind == &"grass":
		flexibility = 0.8
	elif kind == &"tree":
		# El árbol se mece poco: la copa se mueve, el tronco casi no.
		flexibility = 0.32
	material.set_shader_parameter("flexibility", flexibility)
	material.set_shader_parameter("wind_strength", wind_strength_for(preset))
	material.set_shader_parameter("wind_time", _wind_time)
	_materials.append(material)
	return material


func _hash(a: int, b: int) -> int:
	var h := (a * 374761393 + b * 668265263) & 0x7FFFFFFF
	h = (h ^ (h >> 13)) * 1274126177
	return h & 0x7FFFFFFF
