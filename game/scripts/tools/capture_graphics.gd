extends SceneTree

## Capturas comparativas del arte, con render real y medidas sobre la imagen
## capturada. Es la herramienta con la que la fase 14 demuestra cada cambio
## visual: no vale decir que algo se ve mejor, hay que enseñarlo y medirlo.
##
## Uso:
##   xvfb-run -a godot --path game --rendering-driver opengl3 \
##     --script res://scripts/tools/capture_graphics.gd -- \
##     --caso=materiales --salida=../docs/capturas/fase_14 --nombre=materiales
##
## Casos: `materiales`, `terreno`, `agua`, `vegetacion`.
## Escribe un PNG y una línea con las medidas de la imagen capturada.

const WARMUP_FRAMES := 4
const CAPTURE_FRAME := 8

var _case := "materiales"
var _output_dir := "../docs/capturas/fase_14"
var _name := ""
var _tick := WeatherView.DAY_PERIOD_TICKS / 2
var _sun: DirectionalLight3D
var _environment: Environment
var _root: Node3D
var _frame := 0
var _saved := false


func _initialize() -> void:
	_parse_args()
	if _name.is_empty():
		_name = _case
	_root = Node3D.new()
	root.add_child(_root)
	_build_world()
	_build_case()
	print("CASO %s: capturando en el cuadro %d" % [_case, CAPTURE_FRAME])


func _parse_args() -> void:
	for argument: String in OS.get_cmdline_user_args():
		var parts := argument.split("=", true, 1)
		if parts.size() != 2:
			continue
		match parts[0]:
			"--caso":
				_case = parts[1]
			"--salida":
				_output_dir = parts[1]
			"--nombre":
				_name = parts[1]
			"--tick":
				_tick = maxi(parts[1].to_int(), 0)


func _build_world() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	# Exposición de la escena de captura: sol de energía 1 y ambiente moderado.
	# Con más ambiente la imagen se lava y ningún material se puede juzgar.
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	_root.add_child(sun)
	_sun = sun
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.22, 0.38, 0.60)
	sky_material.sky_horizon_color = Color(0.68, 0.76, 0.85)
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.62, 0.72)
	environment.ambient_light_energy = 0.35
	GraphicsQuality.apply_to_environment(environment, GraphicsQuality.Preset.MEDIUM)
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	_root.add_child(world_environment)
	_environment = environment


func _build_case() -> void:
	match _case:
		"materiales":
			_build_materials()
		"terreno":
			_build_terrain()
		"terreno_cerca":
			_build_terrain_close()
		"agua":
			_build_water()
		"vegetacion":
			_build_vegetation()
		"unidades":
			_build_units()
		"decoracion":
			_build_decoration()
		"animacion":
			_build_animation()
		"animacion_roles":
			_build_role_animation()
		"edificios":
			_build_buildings()
		"iluminacion":
			_build_iluminacion()
		_:
			push_error("caso desconocido: " + _case)


func _add_camera(position: Vector3, target: Vector3) -> void:
	var camera := Camera3D.new()
	camera.look_at_from_position(position, target)
	camera.fov = 55.0
	camera.current = true
	_root.add_child(camera)


func _build_materials() -> void:
	## La misma geometría y la misma luz con dos materiales: a la izquierda el
	## plano de una sola capa que había antes, a la derecha el juego PBR completo.
	_add_camera(Vector3(3.4, 2.4, 6.2), Vector3(0.0, 1.0, 0.0))
	var flat := StandardMaterial3D.new()
	flat.albedo_color = Color(0.52, 0.51, 0.49)
	flat.roughness = 0.88
	flat.metallic = 0.0
	var layered := MaterialLibrary.standard_material(&"piedra", MaterialLibrary.BASE_RESOLUTION)
	layered.albedo_color = Color(1.0, 1.0, 1.0)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(2.0, 2.0, 1.2)
	for index: int in 2:
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.material_override = flat if index == 0 else layered
		instance.position = Vector3(-1.6 if index == 0 else 1.6, 1.1, 0.0)
		instance.rotation_degrees = Vector3(0.0, -18.0 if index == 0 else 18.0, 0.0)
		_root.add_child(instance)


func _build_terrain() -> void:
	var map := MapGenerator.generate(48, 48, 424242)
	var terrain := TerrainView.new()
	_root.add_child(terrain)
	terrain.build(map)
	_add_camera(Vector3(24.0, 42.0, 62.0), Vector3(24.0, 0.0, 28.0))


func _build_terrain_close() -> void:
	## Vista a ras de suelo: es la que revela la textura, el relieve y cómo
	## responde el suelo a la luz. A la distancia de juego el detalle se pierde
	## por mipmaps, así que sin esta toma no se puede juzgar el material.
	var map := MapGenerator.generate(48, 48, 424242)
	var terrain := TerrainView.new()
	_root.add_child(terrain)
	terrain.build(map)
	_add_camera(Vector3(20.0, 5.5, 34.0), Vector3(26.0, 0.4, 26.0))


func _build_water() -> void:
	var map := MapGenerator.generate(48, 48, 424242)
	var terrain := TerrainView.new()
	_root.add_child(terrain)
	terrain.build(map)
	var water := WaterView.new()
	_root.add_child(water)
	water.build(map)
	# El tick es de presentación: aquí se adelanta el tiempo de ola para que la
	# captura enseñe el agua en movimiento y no una lámina quieta.
	water.update_from_tick(74)
	var lake := _largest_water_center(map)
	# Cámara un poco más cerca y más alta que en la primera versión: con la anterior
	# entraba una roca de decoración pegada al objetivo y se veía como un manchón
	# gris borroso en la esquina, que no dejaba juzgar el agua.
	_add_camera(lake + Vector3(0.4, 4.6, 8.8), lake + Vector3(0.0, 0.3, -1.4))


func _build_vegetation() -> void:
	var map := MapGenerator.generate(48, 48, 424242)
	var terrain := TerrainView.new()
	_root.add_child(terrain)
	terrain.build(map)
	var water := WaterView.new()
	_root.add_child(water)
	water.build(map)
	var scenery := SceneryField.new()
	_root.add_child(scenery)
	scenery.setup(map, 3, 99, 1.0)
	scenery.update_wind_from_tick(74)
	var meadow := _largest_water_center(map)
	# La cámara se queda un poco más atrás y más alta que antes: con los árboles
	# nuevos, una toma demasiado baja metía un abeto en el plano cercano y se veía
	# su interior recortado en el borde inferior del cuadro.
	_add_camera(meadow + Vector3(-4.0, 6.6, 13.0), meadow + Vector3(0.0, 0.0, 2.6))


func _ground(size: float, color: Color) -> void:
	## Suelo neutro para las capturas de modelos: sin él los modelos flotan en el
	## vacío y no se puede juzgar ni el apoyo ni la sombra.
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	var instance := MeshInstance3D.new()
	instance.mesh = plane
	instance.material_override = material
	_root.add_child(instance)


func _build_iluminacion() -> void:
	## Luz y cielo de verdad, no de estudio: aquí manda `WeatherView`, el mismo
	## nodo que juega la partida, así que lo que sale en la captura es lo que se ve
	## jugando a esa hora. El tick se pasa por argumento para poder repetir la
	## misma hora todas las veces.
	var map := MapGenerator.generate(48, 48, 424242)
	var terrain := TerrainView.new()
	_root.add_child(terrain)
	terrain.build(map)
	var water := WaterView.new()
	_root.add_child(water)
	water.build(map)
	water.update_from_tick(74)
	var scenery := SceneryField.new()
	_root.add_child(scenery)
	scenery.setup(map, 3, 99, 1.0)
	scenery.update_wind_from_tick(74)
	var weather := WeatherView.new()
	_root.add_child(weather)
	weather.setup(_sun, _environment, 5, GraphicsQuality.Preset.MEDIUM)
	weather.update_from_tick(_tick)
	var lake := _largest_water_center(map)
	# Cámara baja, cerca del agua y mirando poco hacia abajo: así entra el horizonte
	# de verdad en el cuadro. Con la cámara anterior, más inclinada, lo que se veía
	# sobre la isla era la mitad baja de la bóveda celeste —una pared de bruma— y no
	# el cielo con su degradado y su resplandor.
	_add_camera(lake + Vector3(-5.5, 4.4, 10.5), lake + Vector3(0.0, 2.2, 0.5))


func _build_units() -> void:
	## Los cinco roles uno al lado del otro, con la misma luz y el mismo suelo.
	## Es la toma que demuestra que la silueta cambia por rol y que las
	## proporciones son de persona y no de bloque.
	_ground(80.0, Color(0.30, 0.35, 0.26))
	var roles: Array[StringName] = [&"civil", &"infanteria", &"arquero", &"caballeria", &"asedio"]
	var material := ModelLibrary.material(5, &"", false)
	# El material del juego va teñido con el color de bando; aquí se le da un
	# tono neutro para poder juzgar la forma y el volumen sin ese tinte.
	material.albedo_color = Color(0.72, 0.66, 0.58)
	var index := 0
	for role: StringName in roles:
		var instance := MeshInstance3D.new()
		instance.mesh = ModelLibrary.unit_mesh(5, &"", role)
		instance.material_override = material
		instance.position = Vector3(-3.2 + 1.6 * float(index), 0.0, 0.0)
		instance.rotation_degrees = Vector3(0.0, 18.0, 0.0)
		_root.add_child(instance)
		index += 1
	# Cámara cerca y baja: a diez unidades de distancia las figuras de un metro
	# ocupaban cuarenta píxeles y no se podía juzgar ni la cara ni las manos.
	_add_camera(Vector3(0.0, 1.25, 4.6), Vector3(0.0, 0.55, 0.0))


func _build_decoration() -> void:
	## Decoración de cerca: matas, piedras y árboles, que es donde se ve si la
	## vegetación tiene forma o son palitos.
	_ground(60.0, Color(0.28, 0.34, 0.22))
	var kinds: Array[StringName] = [&"grass", &"rock", &"tree"]
	# En el juego la decoración lleva el shader de follaje con su tono verde; aquí
	# se usa un material verde equivalente para juzgar la forma.
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.24, 0.38, 0.16)
	material.roughness = 0.85
	var index := 0
	for kind: StringName in kinds:
		var instance := MeshInstance3D.new()
		instance.mesh = ModelLibrary.scenery_mesh(kind)
		instance.material_override = material
		instance.position = Vector3(-1.7 + 1.7 * float(index), 0.0, 0.0)
		_root.add_child(instance)
		index += 1
	# Las tres piezas ocupan poco: de cerca se ve la forma de la mata y del
	# abeto, que es lo que hay que juzgar.
	_add_camera(Vector3(0.0, 1.15, 4.0), Vector3(0.0, 0.5, 0.0))


func _build_role_animation() -> void:
	## Galope del jinete y avance y disparo de la máquina de asedio. Son los dos
	## roles que antes iban de una pieza: aquí se ve que el caballo mueve las
	## cuatro patas y que la máquina gira las ruedas y descarga el brazo.
	_ground(40.0, Color(0.30, 0.35, 0.26))
	var poses := [
		{"role": &"caballeria", "tick": 0, "moving": true, "attack": -1.0},
		{"role": &"caballeria", "tick": 3, "moving": true, "attack": -1.0},
		{"role": &"caballeria", "tick": 9, "moving": true, "attack": -1.0},
		{"role": &"caballeria", "tick": 0, "moving": false, "attack": 0.55},
		{"role": &"asedio", "tick": 16, "moving": true, "attack": -1.0},
		{"role": &"asedio", "tick": 0, "moving": false, "attack": 0.5},
	]
	var index := 0
	for pose: Dictionary in poses:
		var unit := UnitView.new()
		unit.setup(Color(0.32, 0.48, 0.86))
		unit.apply_era_style(5, &"romanos", pose["role"])
		unit.entity_id = index
		unit.position = Vector3(-4.4 + 1.76 * float(index), 0.0, 0.0)
		## Un giro menor que en el cuerpo de a pie: al jinete hay que verle la
		## cabeza y al caballo el cuello, y de perfil se pierden los dos.
		unit.rotation.y = -0.55
		_root.add_child(unit)
		unit.pose_rig(int(pose["tick"]), bool(pose["moving"]), float(pose["attack"]))
		index += 1
	_add_camera(Vector3(0.0, 1.45, 6.0), Vector3(0.0, 0.62, 0.0))


func _build_buildings() -> void:
	## Edificios con su banderín, cada uno en un momento distinto del ondeo: es la
	## toma que demuestra que también los edificios se mueven. La bandera lleva el
	## color del bando, que es lo que deja saber de quién es el edificio.
	_ground(40.0, Color(0.30, 0.35, 0.26))
	var ticks: Array[int] = [0, 9, 18, 27]
	var index := 0
	for tick: int in ticks:
		var building := UnitView.new()
		building.setup_building(Color(0.32, 0.48, 0.86), 2)
		building.entity_id = index
		building.apply_era_style(5, &"romanos", &"")
		building.position = Vector3(-3.3 + 2.2 * float(index), 0.0, 0.0)
		building.rotation.y = -0.35
		_root.add_child(building)
		building.update_banner(tick)
		index += 1
	_add_camera(Vector3(0.0, 3.4, 9.4), Vector3(0.0, 1.15, 0.0))


func _build_animation() -> void:
	## Paso y golpe cuadro a cuadro. Cuatro momentos del paso y dos del golpe,
	## todos con el mismo modelo: si la animación funciona, se ve la pierna
	## adelantada y el brazo contrario, y el brazo del golpe clavado adelante.
	## Las figuras van de perfil: de frente el paso y el golpe se ven acortados y
	## no se distingue si el brazo sube, baja o empuja.
	_ground(40.0, Color(0.30, 0.35, 0.26))
	var poses := [
		{"tick": 0, "moving": true, "attack": -1.0},
		{"tick": 3, "moving": true, "attack": -1.0},
		{"tick": 6, "moving": true, "attack": -1.0},
		{"tick": 9, "moving": true, "attack": -1.0},
		{"tick": 0, "moving": false, "attack": 0.25},
		{"tick": 0, "moving": false, "attack": 0.55},
	]
	var index := 0
	for pose: Dictionary in poses:
		var unit := UnitView.new()
		unit.setup(Color(0.32, 0.48, 0.86))
		unit.apply_era_style(5, &"romanos", &"infanteria")
		unit.entity_id = index
		unit.position = Vector3(-2.8 + 1.12 * float(index), 0.0, 0.0)
		## Tres cuartos desde el frente y por el lado derecho: así se ve la cara y
		## el brazo del golpe, que es el que empuja. De frente el empuje se
		## acorta y no se lee.
		unit.rotation.y = -0.85
		_root.add_child(unit)
		unit.pose_rig(int(pose["tick"]), bool(pose["moving"]), float(pose["attack"]))
		index += 1
	_add_camera(Vector3(0.0, 1.15, 4.6), Vector3(0.0, 0.5, 0.0))


func _largest_water_center(map: MapDef) -> Vector3:
	## Centro del lago más grande del mapa: sin esto la cámara puede acabar
	## mirando hierba y la captura no enseña el agua.
	var best := Vector3.ZERO
	var best_size := 0
	var visited := PackedByteArray()
	visited.resize(map.cell_count())
	for cell: int in range(map.cell_count()):
		if visited[cell] == 1 or map.terrain[cell] != MapDef.Terrain.AGUA:
			continue
		var queue: Array[int] = [cell]
		visited[cell] = 1
		var sum := Vector2.ZERO
		var size := 0
		while not queue.is_empty():
			var current: int = queue.pop_back()
			sum += Vector2(float(map.cell_x(current)), float(map.cell_y(current)))
			size += 1
			for offset: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var x := map.cell_x(current) + offset.x
				var y := map.cell_y(current) + offset.y
				if not map.in_bounds(x, y):
					continue
				var next := map.index(x, y)
				if visited[next] == 1 or map.terrain[next] != MapDef.Terrain.AGUA:
					continue
				visited[next] = 1
				queue.append(next)
		if size > best_size:
			best_size = size
			best = Vector3(sum.x / float(size), 0.0, sum.y / float(size))
	return best


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame >= WARMUP_FRAMES and _frame < CAPTURE_FRAME:
		return false
	if _frame < CAPTURE_FRAME:
		return false
	if _saved:
		return true
	_saved = true
	_capture()
	return true


func _capture() -> void:
	var viewport_texture := root.get_texture()
	var image := viewport_texture.get_image()
	if image == null:
		push_error("no se pudo leer la imagen del viewport")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_output_dir)
	var path := "%s/%s.png" % [_output_dir, _name]
	var error := image.save_png(path)
	if error != OK:
		push_error("no se pudo guardar la captura en %s (error %d)" % [path, error])
		quit(1)
		return
	print("CAPTURA %s -> %s (%dx%d)" % [_name, path, image.get_width(), image.get_height()])
	_measure(image)
	quit(0)


func _measure(image: Image) -> void:
	## Medida sobre la imagen capturada: brillo medio, desviación del brillo y
	## diferencia entre mitades. El detalle de un material sube la desviación; una
	## luz horneada o mal puesta, el degradado entre mitades.
	var width := image.get_width()
	var height := image.get_height()
	var total := 0.0
	var total_squared := 0.0
	var left := 0.0
	var right := 0.0
	var count := 0
	var left_count := 0
	var right_count := 0
	var left_detail := 0.0
	var right_detail := 0.0
	var step := maxi(1, width / 160)
	for y: int in range(0, height, step):
		for x: int in range(0, width, step):
			var luminance := image.get_pixel(x, y).get_luminance()
			total += luminance
			total_squared += luminance * luminance
			count += 1
			# Energía de alta frecuencia: cuánto cambia el píxel respecto al de al
			# lado. Es la firma medible de un material con relieve frente a uno plano.
			var detail := absf(image.get_pixel(mini(x + 1, width - 1), y).get_luminance() - luminance)
			if x < width / 2:
				left += luminance
				left_count += 1
				left_detail += detail
			else:
				right += luminance
				right_count += 1
				right_detail += detail
	var mean := total / float(maxi(count, 1))
	var variance := maxf(total_squared / float(maxi(count, 1)) - mean * mean, 0.0)
	print(
		"MEDIDA %s: brillo medio %.4f, desviación %.4f, muestras %d"
		% [_name, mean, sqrt(variance), count]
	)
	if left_count > 0 and right_count > 0:
		var left_mean := left / float(left_count)
		var right_mean := right / float(right_count)
		var left_high := left_detail / float(left_count)
		var right_high := right_detail / float(right_count)
		print(
			"MEDIDA %s: brillo mitad izquierda %.4f, mitad derecha %.4f, diferencia %.4f"
			% [_name, left_mean, right_mean, absf(left_mean - right_mean)]
		)
		print(
			"MEDIDA %s: alta frecuencia izquierda %.5f, derecha %.5f, relación %.2f"
			% [_name, left_high, right_high, right_high / maxf(left_high, 0.000001)]
		)
