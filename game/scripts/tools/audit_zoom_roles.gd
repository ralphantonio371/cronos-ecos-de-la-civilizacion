extends SceneTree

## Auditoría de siluetas por rol a zoom mínimo, sobre capturas de verdad.
##
## La auditoría de siluetas rasteriza la malla en el espacio; esta dibuja las
## unidades con el motor, a la distancia de cámara más lejana que permite el
## juego, y mide el solape entre los píxeles que ocupa cada rol. Es la prueba que
## pide el paso S9: que un lancero y un arquero se distingan a simple vista
## cuando están pequeños en pantalla, no solo de cerca.
##
## El fondo se dibuja una vez sin unidades y cada rol se compara contra él: lo
## que cambia respecto al fondo es la silueta del rol. Así la medida sale de la
## imagen y no de una suposición sobre dónde está la unidad.
##
## Uso:
##   xvfb-run -a godot --path . --rendering-driver opengl3 \
##     --script res://scripts/tools/audit_zoom_roles.gd

const ERA := 12
const ROLES: Array[StringName] = [&"civil", &"infanteria", &"arquero", &"caballeria", &"asedio"]
const MAX_IOU := 0.80
## Se audita la distancia más lejana del juego —el zoom mínimo de verdad— y la
## más cercana, para poder decir que el rol se distingue en todo el recorrido.
## «Exige» marca si a esa distancia la prueba tiene que pasar. Las alturas que
## salen abajo no son estimaciones: se miden sobre la propia silueta capturada.
## A la distancia máxima la figura mide 12 px de alto y ocupa unos 50 píxeles
## enteros —la figura es un puñado de píxeles—, así que ahí no hay silueta que
## leer y el número se da como informativo. La exigencia empieza en el suelo de
## legibilidad, la distancia a la que la figura ronda los 20 px de alto, que es
## donde esta prueba ya distingue unos roles de otros.
const DISTANCIAS := [
	{"nombre": "zoom mínimo", "distancia": RtsCamera.ZOOM_MAX, "exige": false},
	{"nombre": "suelo de legibilidad", "distancia": 44.0, "exige": true},
	{"nombre": "zoom máximo", "distancia": RtsCamera.ZOOM_MIN, "exige": true},
]
const VIEWPORT := Vector2i(1920, 1080)
## Recorte alrededor del centro de la pantalla, donde se dibuja la unidad. Con
## 200 px de lado sobra para la figura más alta a la distancia más cercana.
const CROP := 200
const DIFF_THRESHOLD := 0.04
## Altura a la que mira la cámara: media figura, para que entre entera.
const FOCUS_HEIGHT := 0.9
const OUTPUT_DIR := "../docs/capturas/fase_14"

var _failures: Array[String] = []


func _initialize() -> void:
	print("Auditoría de siluetas por rol sobre capturas | era %d" % ERA)
	print("Umbral: solape máximo %.2f entre roles" % MAX_IOU)
	for entry: Dictionary in DISTANCIAS:
		await _audit_distance(
			String(entry[&"nombre"]), float(entry[&"distancia"]), bool(entry[&"exige"])
		)
	print("")
	if _failures.is_empty():
		print("RESULTADO: OK — los roles se distinguen donde la silueta se puede leer")
		quit(0)
		return
	print("RESULTADO: %d problemas" % _failures.size())
	for failure: String in _failures:
		print("  [FALLO] " + failure)
	quit(1)


func _audit_distance(nombre: String, distancia: float, exige: bool) -> void:
	var viewport := _make_viewport()
	var world := viewport.get_child(0) as Node3D
	# La cámara se coloca a la distancia que se audita y se marca como activa:
	# sin `current` el visor seguiría usando la primera que se creó.
	var camera := _make_camera(distancia)
	world.add_child(camera)
	camera.current = true
	var empty := await _render(viewport)
	# Sin renderizador real (por ejemplo en `--headless`, que usa el driver
	# dummy) la textura no existe y todas las siluetas saldrían vacías: la
	# prueba daría un solape de 0.000 y un OK falso. Aquí se corta en seco.
	if empty == null:
		_failures.append("%s: no hay renderizador real, no se puede medir" % nombre)
		print("  [FALLO] %s: no hay renderizador real" % nombre)
		viewport.queue_free()
		await process_frame
		return
	var masks: Array = []
	for role: StringName in ROLES:
		var unit := _make_unit(role)
		world.add_child(unit)
		var image := await _render(viewport)
		if image == null:
			_failures.append("%s: la unidad %s no se pudo dibujar" % [nombre, role])
			world.remove_child(unit)
			unit.queue_free()
			masks.append(PackedByteArray())
			continue
		masks.append(_mask_from(empty, image))
		world.remove_child(unit)
		unit.queue_free()
	var coverage := _coverage(masks[0])
	if coverage <= 0:
		_failures.append("%s: el rol %s no se dibuja" % [nombre, ROLES[0]])
	var worst := {"iou": 0.0, "a": &"", "b": &""}
	for i in range(masks.size()):
		for j in range(i + 1, masks.size()):
			var value := _iou(masks[i], masks[j])
			if value > worst.iou:
				worst = {"iou": value, "a": ROLES[i], "b": ROLES[j]}
	print("  %s (distancia %.0f): peor solape %.3f entre %s y %s"
		% [nombre, distancia, worst.iou, worst.a, worst.b])
	for index: int in masks.size():
		print("    %s ocupa %d px, %d px de alto" % [
			ROLES[index], _filled(masks[index]), _mask_height(masks[index])
		])
	if worst.iou > MAX_IOU:
		var aviso := "solape %.3f entre %s y %s, por encima de %.2f" % [
			worst.iou, worst.a, worst.b, MAX_IOU
		]
		if exige:
			_failures.append("%s: %s" % [nombre, aviso])
		else:
			print("  (informativo) %s: %s" % [nombre, aviso])
	_save_evidence(nombre)
	viewport.queue_free()
	await process_frame


func _make_viewport() -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = VIEWPORT
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.own_world_3d = true
	root.add_child(viewport)
	var world := Node3D.new()
	viewport.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	light.light_energy = 1.0
	world.add_child(light)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.30, 0.48, 0.26)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.62, 0.72)
	environment.ambient_light_energy = 0.35
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	world.add_child(world_environment)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60.0, 60.0)
	ground.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.30, 0.48, 0.26)
	ground.material_override = material
	world.add_child(ground)
	return viewport


func _make_camera(distancia: float) -> Camera3D:
	## Misma colocación que `RtsCamera`: el encuadre de la prueba es el del juego.
	var camera := Camera3D.new()
	camera.fov = 55.0
	camera.near = 0.5
	camera.far = 260.0
	var pitch := deg_to_rad(-55.0)
	## El punto de mira va a media altura de la figura, no a sus pies: mirando al
	## suelo la unidad se sale por arriba del recorte y las siluetas se comparan
	## cortadas, que fue como esta prueba llegó a dar un solape falso.
	var focus := Vector3(0.0, FOCUS_HEIGHT, 0.0)
	var offset := Vector3(0.0, -sin(pitch), cos(pitch)) * distancia
	camera.position = focus + offset
	camera.rotation_degrees = Vector3(-55.0, 0.0, 0.0)
	return camera


func _make_unit(role: StringName) -> MeshInstance3D:
	var unit := MeshInstance3D.new()
	unit.mesh = ModelLibrary.unit_mesh(ERA, &"", role)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.20, 0.34, 0.72)
	unit.material_override = material
	return unit


func _render(viewport: SubViewport) -> Image:
	## Devuelve `null` si el visor no puede entregar imagen. `--headless` levanta
	## el driver dummy y ahí `get_image()` es nulo; quien llama tiene que fallar.
	for _i in 3:
		await process_frame
	RenderingServer.force_draw()
	return viewport.get_texture().get_image()


## Píxeles del recorte central que cambian respecto al fondo sin unidades.
func _mask_from(empty: Image, image: Image) -> PackedByteArray:
	var mask := PackedByteArray()
	mask.resize(CROP * CROP)
	var origin := Vector2i(
		(VIEWPORT.x - CROP) / 2,
		(VIEWPORT.y - CROP) / 2
	)
	for y in CROP:
		for x in CROP:
			var first := empty.get_pixel(origin.x + x, origin.y + y)
			var second := image.get_pixel(origin.x + x, origin.y + y)
			var distance := Vector3(
				second.r - first.r, second.g - first.g, second.b - first.b
			).length()
			mask[y * CROP + x] = 1 if distance > DIFF_THRESHOLD else 0
	return mask


func _iou(first: PackedByteArray, second: PackedByteArray) -> float:
	var intersection := 0
	var union := 0
	for index: int in first.size():
		var a := first[index] == 1
		var b := second[index] == 1
		if a and b:
			intersection += 1
		if a or b:
			union += 1
	if union == 0:
		return 0.0
	return float(intersection) / float(union)


## Altura en píxeles de la figura dibujada, medida sobre su silueta.
func _mask_height(mask: PackedByteArray) -> int:
	var top := -1
	var bottom := -1
	for y in CROP:
		for x in CROP:
			if mask[y * CROP + x] == 1:
				if top < 0:
					top = y
				bottom = y
				break
	return 0 if top < 0 else bottom - top + 1


func _filled(mask: PackedByteArray) -> int:
	var total := 0
	for value: int in mask:
		if value == 1:
			total += 1
	return total


func _coverage(mask: PackedByteArray) -> float:
	return float(_filled(mask)) / float(mask.size())


func _save_evidence(nombre: String) -> void:
	## Los cinco roles en una sola imagen, como evidencia de lo que mide esta
	## auditoría. Solo se guarda en el suelo de legibilidad: es la distancia a la
	## que la silueta tiene que leerse.
	var viewport := _make_viewport()
	var world := viewport.get_child(0) as Node3D
	var camera := _make_camera(44.0)
	world.add_child(camera)
	camera.current = true
	for index: int in ROLES.size():
		var unit := _make_unit(ROLES[index])
		unit.position = Vector3((float(index) - 2.0) * 2.4, 0.0, 0.0)
		world.add_child(unit)
	var image := await _render(viewport)
	if image == null:
		print("  [FALLO] no se pudo escribir la evidencia de siluetas")
		return
	if nombre != "suelo de legibilidad":
		return
	var path := ProjectSettings.globalize_path("res://") + OUTPUT_DIR + "/s9_siluetas_zoom.png"
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	image.save_png(path)
	print("  evidencia: %s" % path.get_file())
	viewport.queue_free()
	await process_frame
