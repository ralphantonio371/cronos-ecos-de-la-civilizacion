extends SceneTree

## Hornea un modelo del juego a sprites direccionales con la cámara ortográfica
## y la luz fija que usa Age of Empires II. Escribe un PNG por rumbo y
## fotograma, listos para empaquetar con quantize_and_atlas.py, que vive en
## esta misma carpeta, y un `fps.json` con el ritmo de la animación para que el
## empaquetador lo incluya en el atlas sin pasar banderas a mano.
##
## Uso:
##   godot --path game --rendering-driver opengl3 --script res://scripts/tools/bake_sprites.gd -- \
##       --salida /ruta/frames --era 3 --civilizacion europa --rol infanteria \
##       --animacion walk --rumbos 16 --resolucion 256
##
## En una máquina sin GPU hace falta un servidor X virtual:
##   xvfb-run -a godot --path game --rendering-driver opengl3 --script ...
##
## Animaciones y ritmos de la simulación: idle 0.750 s, walk 0.600 s,
## attack 1.500 s, death 1.200 s. Los fotogramas se posean con el cuerpo
## articulado del juego, no con un balanceo vertical, y se asientan en el
## suelo en cada cuadro para que el ancla de pies no se mueva.

const ELEVACION := 30.0
const MARGEN := 1.25
const ALTURA_CAMARA := 1.0
const TICKS_CICLO_PASO := 12
const INCLINACION_MUERTE := 1.35

const FPS_POR_ANIMACION := {
	&"idle": 8.0,
	&"walk": 10.0,
	&"attack": 8.0,
	&"death": 10.0,
}
const FOTOGRAMAS_POR_ANIMACION := {
	&"idle": 6,
	&"walk": 6,
	&"attack": 12,
	&"death": 12,
}


func _initialize() -> void:
	var args := _argumentos()
	if args.is_empty() or not args.has("salida"):
		print("Falta --salida. Ejemplo: --salida /tmp/frames --era 3 --rol infanteria --animacion walk")
		quit(1)
		return
	var ok := await _hornear(args)
	quit(0 if ok else 1)


func _argumentos() -> Dictionary:
	var argv := OS.get_cmdline_user_args()
	var salida := {}
	for i in range(0, argv.size() - 1, 2):
		if argv[i].begins_with("--"):
			salida[argv[i].substr(2)] = argv[i + 1]
	return salida


func _hornear(args: Dictionary) -> bool:
	var carpeta := str(args["salida"])
	var rumbos := maxi(int(args.get("rumbos", "16")), 1)
	var era := int(args.get("era", "3"))
	var civilizacion := StringName(args.get("civilizacion", ""))
	var rol := StringName(args.get("rol", ""))
	var animacion := StringName(args.get("animacion", "idle"))
	var fotogramas := maxi(int(args.get("fotogramas", str(_fotogramas_por_defecto(animacion)))), 1)
	var resolucion := maxi(int(args.get("resolucion", "256")), 16)
	var nombre := str(args.get("nombre", String(animacion)))
	var fps := float(args.get("fps", str(_fps_por_defecto(animacion))))
	if fps <= 0.0:
		print("[FALLO] --fps tiene que ser mayor que cero")
		return false
	DirAccess.make_dir_recursive_absolute(carpeta)

	var viewport := SubViewport.new()
	viewport.size = Vector2i(resolucion, resolucion)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	root.add_child(viewport)

	var entorno := WorldEnvironment.new()
	entorno.environment = _entorno()
	viewport.add_child(entorno)

	var material := ModelLibrary.material(era, civilizacion, false, 0.0)
	var cuerpo := _montar_cuerpo(viewport, era, civilizacion, rol, material)
	if cuerpo.is_empty():
		print("[FALLO] no se pudo montar el modelo para rol %s" % String(rol))
		return false

	## Se encuadra con la pose inicial, sin mutar la cámara entre fotogramas:
	## cambiar el encuadre haría que la misma altura ocupara píxeles distintos.
	_aplicar_pose(cuerpo, era, rol, animacion, 0, fotogramas)
	var caja_inicial := _aabb_cuerpo(cuerpo)
	var altura := maxf(caja_inicial.size.y, 0.5)
	var camara := Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	var elevacion := deg_to_rad(ELEVACION)
	var distancia := altura * 4.0 + 4.0
	camara.size = altura * MARGEN
	viewport.add_child(camara)
	camara.look_at_from_position(
		Vector3(0.0, altura * 0.5 + sin(elevacion) * distancia, cos(elevacion) * distancia),
		Vector3(0.0, altura * 0.5, 0.0),
		Vector3.UP
	)

	var sol := DirectionalLight3D.new()
	sol.light_energy = 1.0
	sol.light_angular_distance = 2.0
	sol.shadow_enabled = false
	viewport.add_child(sol)
	sol.look_at_from_position(Vector3(-altura * 3.0, altura * 5.0, altura * 4.0), Vector3.ZERO, Vector3.UP)

	var paso := TAU / float(rumbos)
	print("Horneando %s (%s): era %d, rol %s, %d rumbos x %d fotogramas, %.3f s a %.3f fps, %d px" % [
		nombre, String(animacion), era, String(rol), rumbos, fotogramas,
		float(fotogramas) / fps, fps, resolucion
	])
	for rumbo in range(rumbos):
		var raiz: Node3D = cuerpo[&"raiz"]
		raiz.rotation.y = paso * float(rumbo)
		for fotograma in range(fotogramas):
			_aplicar_pose(cuerpo, era, rol, animacion, fotograma, fotogramas)
			await process_frame
			await RenderingServer.frame_post_draw
			var imagen := viewport.get_texture().get_image()
			var ruta := carpeta.path_join("%s_%02d_%03d.png" % [nombre, rumbo, fotograma])
			imagen.save_png(ruta)
		if rumbo % 4 == 3:
			print("  rumbo %d/%d" % [rumbo + 1, rumbos])
	var archivo_fps := FileAccess.open(carpeta.path_join("fps.json"), FileAccess.WRITE)
	if archivo_fps == null:
		print("[FALLO] no se pudo escribir fps.json en %s" % carpeta)
		return false
	archivo_fps.store_string(JSON.stringify({String(animacion): fps}, "  ") + "\n")
	archivo_fps.close()
	print("Listo: %d imágenes en %s (--fps %s=%.4f)" % [rumbos * fotogramas, carpeta, String(animacion), fps])
	return true


func _fps_por_defecto(animacion: StringName) -> float:
	return float(FPS_POR_ANIMACION.get(animacion, 8.0))


func _fotogramas_por_defecto(animacion: StringName) -> int:
	return int(FOTOGRAMAS_POR_ANIMACION.get(animacion, 6))


func _montar_cuerpo(
	viewport: SubViewport, era: int, civilizacion: StringName,
	rol: StringName, material: StandardMaterial3D
) -> Dictionary:
	## Monta un cuerpo articulado por piezas cuando el rol tiene esqueleto, o
	## una malla única como respaldo. En ambos casos las piezas quedan dentro de
	## `raiz`, que gira sobre el suelo.
	var raiz := Node3D.new()
	viewport.add_child(raiz)
	var piezas: Dictionary = {}
	var descanso: Dictionary = {}
	var escala := 1.0
	var cuerpo := ModelLibrary.rig_body(era, civilizacion, rol)
	if not cuerpo.is_empty():
		escala = float(cuerpo[&"scale"])
		raiz.scale = Vector3(escala, escala, escala)
		for parte: Dictionary in cuerpo[&"parts"]:
			var padre: Node3D = raiz
			var nombre_padre := parte[&"parent"] as StringName
			if nombre_padre != &"" and piezas.has(nombre_padre):
				padre = piezas[nombre_padre] as Node3D
			var pieza := MeshInstance3D.new()
			pieza.mesh = parte[&"mesh"]
			pieza.material_override = material
			pieza.position = parte[&"position"]
			padre.add_child(pieza)
			var nombre := parte[&"name"] as StringName
			piezas[nombre] = pieza
			descanso[nombre] = parte[&"position"]
	if piezas.is_empty():
		var una := MeshInstance3D.new()
		una.mesh = ModelLibrary.unit_mesh(era, civilizacion, rol)
		una.material_override = material
		raiz.add_child(una)
		piezas[&"cuerpo"] = una
		descanso[&"cuerpo"] = Vector3.ZERO
	return {
		&"raiz": raiz,
		&"piezas": piezas,
		&"descanso": descanso,
		&"escala": escala,
	}


func _aplicar_pose(
	cuerpo: Dictionary, era: int, rol: StringName,
	animacion: StringName, fotograma: int, fotogramas: int
) -> void:
	var raiz: Node3D = cuerpo[&"raiz"]
	var piezas: Dictionary = cuerpo[&"piezas"]
	var descanso: Dictionary = cuerpo[&"descanso"]
	var fase := TAU * float(fotograma) / float(maxi(fotogramas, 2))
	var progreso := float(fotograma) / float(maxi(fotogramas - 1, 1))
	var tick := 0
	var moviendo := false
	var ataque := -1.0
	match animacion:
		&"walk":
			## El paso completo de la simulación dura 12 ticks (0.600 s).
			tick = int(round(progreso * float(TICKS_CICLO_PASO))) % TICKS_CICLO_PASO
			moviendo = true
		&"attack":
			## Anticipación al principio y golpe al final, con el mismo arco que
			## usa la vista cuando la entidad ataca en la partida.
			ataque = progreso
		&"death":
			pass
		_:
			pass
	var pose := UnitAnimation.pose_body(rol, era, tick, moviendo, 0, ataque)
	var partes: Dictionary = pose[&"parts"]
	for nombre: StringName in partes:
		var pieza := piezas.get(nombre) as Node3D
		if pieza == null or not descanso.has(nombre):
			continue
		var entrada: Dictionary = partes[nombre]
		pieza.rotation = entrada[&"rotation"] as Vector3
		pieza.position = (descanso[nombre] as Vector3) + (entrada[&"offset"] as Vector3)
	var root := pose[&"root"] as Vector3
	raiz.rotation = Vector3.ZERO
	raiz.position = Vector3.ZERO
	if piezas.has(&"cuerpo"):
		## Respaldo para roles sin esqueleto: se mantiene el balanceo suave.
		var una := piezas[&"cuerpo"] as MeshInstance3D
		var caja := una.mesh.get_aabb()
		var centro := caja.get_center()
		una.position = Vector3(-centro.x, -caja.position.y, -centro.z)
		una.position.y += sin(fase) * caja.size.y * 0.015
	else:
		raiz.position.z = root.z
		if animacion == &"idle":
			var izquierda := piezas.get(&"arm_left") as Node3D
			if izquierda != null:
				izquierda.rotation.z += sin(fase) * 0.04
			var derecha := piezas.get(&"arm_right") as Node3D
			if derecha != null:
				derecha.rotation.z -= sin(fase) * 0.04
		elif animacion == &"death":
			## Caída progresiva hacia atrás con easing; el asentamiento posterior
			## mantiene el cuerpo sobre el suelo en todo momento.
			var caida := 1.0 - pow(1.0 - progreso, 2.0)
			raiz.rotation.x = -caida * INCLINACION_MUERTE
	_asentar_suelo(cuerpo)


func _asentar_suelo(cuerpo: Dictionary) -> void:
	## Lleva el punto más bajo del cuerpo articulado a y=0 y lo centra en X/Z.
	## Sin este paso, al doblar las piernas o caerse la unidad los pies suben y
	## bajan en pantalla y el atlas no pasa la auditoría de ancla.
	var raiz: Node3D = cuerpo[&"raiz"]
	var caja := _aabb_cuerpo(cuerpo)
	if caja.size.x <= 0.0 or caja.size.y <= 0.0:
		return
	var escala := float(cuerpo[&"escala"])
	var z_actual := raiz.position.z
	var centro := caja.get_center()
	raiz.position = Vector3(
		-centro.x * escala,
		-caja.position.y * escala,
		z_actual - centro.z * escala
	)


func _aabb_cuerpo(cuerpo: Dictionary) -> AABB:
	var raiz: Node3D = cuerpo[&"raiz"]
	var piezas: Dictionary = cuerpo[&"piezas"]
	var caja := AABB()
	var primera := true
	for pieza: MeshInstance3D in piezas.values():
		if pieza.mesh == null:
			continue
		var transformacion := Transform3D.IDENTITY
		var nodo: Node3D = pieza
		while nodo != null and nodo != raiz:
			transformacion = nodo.transform * transformacion
			nodo = nodo.get_parent() as Node3D
		var local: AABB = transformacion * pieza.mesh.get_aabb()
		caja = local if primera else caja.merge(local)
		primera = false
	return caja


func _entorno() -> Environment:
	var entorno := Environment.new()
	entorno.background_mode = Environment.BG_CANVAS
	entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.ambient_light_color = Color(0.55, 0.6, 0.7)
	entorno.ambient_light_energy = 0.35
	entorno.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	return entorno
