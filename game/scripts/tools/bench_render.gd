extends SceneTree

## Banco de pruebas de render. Monta un caso, dibuja cuadros reales y mide el
## tiempo medio por cuadro. Sirve para comparar antes y después de un cambio de
## arte o de una técnica de dibujo con números, no con impresiones.
##
## Uso:
##   godot --path . --rendering-driver opengl3 --script res://scripts/tools/bench_render.gd -- --caso=unidades&lod=0

const WARMUP_FRAMES := 20
const MEASURED_FRAMES := 120

var _case := "unidades"
var _use_lod := false
var _count := 400
var _root: Node3D
var _previous_usec := 0
var _frame := 0
var _total_ms := 0.0


func _initialize() -> void:
	_parse_args()
	_build_world()
	_spawn()
	_previous_usec = Time.get_ticks_usec()


func _parse_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=")
		if parts.size() != 2:
			continue
		match parts[0].trim_prefix("--"):
			"caso":
				_case = parts[1]
			"lod":
				_use_lod = parts[1] == "1"
			"cuenta":
				_count = maxi(1, int(parts[1]))


func _build_world() -> void:
	_root = Node3D.new()
	root.add_child(_root)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58.0, -35.0, 0.0)
	sun.light_energy = 1.15
	_root.add_child(sun)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.16, 0.20, 0.24)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.60, 0.66)
	environment.ambient_light_energy = 0.6
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	_root.add_child(world_environment)
	var camera := Camera3D.new()
	## `look_at` exige que el nodo esté dentro del árbol y aquí todavía no lo
	## está, así que Godot registraba un ERROR en consola («Node not inside
	## tree») en cada ejecución del banco. `look_at_from_position` fija posición
	## y orientación en una sola llamada y no necesita el árbol.
	camera.look_at_from_position(Vector3(0.0, 34.0, 46.0), Vector3(0.0, 0.0, 0.0))
	camera.fov = 55.0
	camera.current = true
	_root.add_child(camera)


func _spawn() -> void:
	match _case:
		"unidades":
			_spawn_units()
		"adornos":
			_spawn_props()
		_:
			push_error("caso desconocido: " + _case)


func _spawn_units() -> void:
	## Unidades repartidas en rejilla, a la distancia de la cámara de una partida
	## normal. Con LOD activo, cada unidad lleva sus tres niveles por distancia.
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.42, 0.55, 0.90)
	material.roughness = 0.7
	var mesh := ModelLibrary.unit_mesh(9)
	var side := int(ceil(sqrt(float(_count))))
	for index: int in _count:
		var x := float(index % side) * 1.4 - float(side) * 0.7
		var z := float(index / side) * 1.4 - float(side) * 0.7
		var position := Vector3(x, 0.0, z)
		if _use_lod:
			var view := UnitView.new()
			view.setup(Color(0.42, 0.55, 0.90))
			view.apply_era_style(9, &"romanos")
			view.position = position
			_root.add_child(view)
		else:
			var instance := MeshInstance3D.new()
			instance.mesh = mesh
			instance.material_override = material
			instance.position = position
			_root.add_child(instance)


func _spawn_props() -> void:
	## El mismo número de adornos de dos formas: una malla por adorno o un
	## MultiMesh. Es la comparación que justifica la técnica instanciada.
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.26, 0.40, 0.17)
	material.roughness = 0.9
	var mesh := ModelLibrary.scenery_mesh(&"grass")
	var side := int(ceil(sqrt(float(_count))))
	if _use_lod:
		var map := MapGenerator.generate(96, 96, 4242)
		var field := SceneryField.new()
		_root.add_child(field)
		field.setup(map, 3, 7)
		_count = field.instance_count()
	else:
		for index: int in _count:
			var instance := MeshInstance3D.new()
			instance.mesh = mesh
			instance.material_override = material
			instance.position = Vector3(
				float(index % side) * 1.1 - float(side) * 0.55,
				0.0,
				float(index / side) * 1.1 - float(side) * 0.55
			)
			instance.rotation.y = float(index % 360)
			_root.add_child(instance)


func _process(_delta: float) -> bool:
	var now := Time.get_ticks_usec()
	var elapsed_ms := float(now - _previous_usec) / 1000.0
	_previous_usec = now
	_frame += 1
	if _frame > WARMUP_FRAMES and _frame <= WARMUP_FRAMES + MEASURED_FRAMES:
		_total_ms += elapsed_ms
	if _frame >= WARMUP_FRAMES + MEASURED_FRAMES:
		var average := _total_ms / float(MEASURED_FRAMES)
		print(
			"CASO %s lod=%d objetos=%d: %.2f ms por cuadro (%.1f cuadros por segundo)"
			% [_case, 1 if _use_lod else 0, _count, average, 1000.0 / maxf(average, 0.001)]
		)
		return true
	return false
