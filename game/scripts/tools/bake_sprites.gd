extends SceneTree

## Hornea un modelo del juego a sprites direccionales con la cámara ortográfica
## y la luz fija que usa Age of Empires II. Escribe un PNG por rumbo y
## fotograma, listos para empaquetar con quantize_and_atlas.py, que vive en
## esta misma carpeta.
##
## Uso:
##   godot --path game --rendering-driver opengl3 --script res://scripts/tools/bake_sprites.gd -- \
##       --salida /ruta/frames --era 3 --civilizacion europa --rol infanteria \
##       --rumbos 16 --fotogramas 4 --resolucion 256
##
## En una máquina sin GPU hace falta un servidor X virtual:
##   xvfb-run -a godot --path game --rendering-driver opengl3 --script ...

const ELEVACION := 30.0
const MARGEN := 1.25
const ALTURA_CAMARA := 1.0


func _initialize() -> void:
	var args := _argumentos()
	if args.is_empty() or not args.has("salida"):
		print("Falta --salida. Ejemplo: --salida /tmp/frames --era 3 --rol infanteria")
		quit(1)
		return
	await _hornear(args)
	quit(0)


func _argumentos() -> Dictionary:
	var argv := OS.get_cmdline_user_args()
	var salida := {}
	for i in range(0, argv.size() - 1, 2):
		if argv[i].begins_with("--"):
			salida[argv[i].substr(2)] = argv[i + 1]
	return salida


func _hornear(args: Dictionary) -> void:
	var carpeta := str(args["salida"])
	var rumbos := int(args.get("rumbos", "16"))
	var fotogramas := maxi(int(args.get("fotogramas", "1")), 1)
	var resolucion := int(args.get("resolucion", "256"))
	var era := int(args.get("era", "3"))
	var civilizacion := StringName(args.get("civilizacion", ""))
	var rol := StringName(args.get("rol", ""))
	var nombre := str(args.get("nombre", "unidad"))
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

	var modelo := MeshInstance3D.new()
	var malla := ModelLibrary.unit_mesh(era, civilizacion, rol)
	modelo.mesh = malla
	var material := ModelLibrary.material(era, civilizacion, false, 0.0)
	modelo.material_override = material
	viewport.add_child(modelo)

	var caja := modelo.get_aabb()
	var altura := caja.size.y
	var centro := caja.get_center()
	## Se ancla el modelo en el suelo para que gire sobre su base, no sobre el
	## centro geométrico: si gira sobre el centro, los pies se hunden.
	modelo.position = Vector3(-centro.x, -caja.position.y, -centro.z)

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
	print("Horneando %s: era %d, rol %s, %d rumbos x %d fotogramas a %d px" % [
		nombre, era, String(rol), rumbos, fotogramas, resolucion
	])
	for rumbo in range(rumbos):
		modelo.rotation.y = paso * float(rumbo)
		for fotograma in range(fotogramas):
			## Respiración sutil: sube y baja un 1,5 % de la altura. Da vida sin
			## necesitar un esqueleto y mantiene la silueta reconocible.
			var fase := TAU * float(fotograma) / float(maxi(fotogramas, 2))
			modelo.position.y = -caja.position.y + sin(fase) * altura * 0.015
			await process_frame
			await RenderingServer.frame_post_draw
			var imagen := viewport.get_texture().get_image()
			var ruta := carpeta.path_join("%s_%02d_%03d.png" % [nombre, rumbo, fotograma])
			imagen.save_png(ruta)
		if rumbo % 4 == 3:
			print("  rumbo %d/%d" % [rumbo + 1, rumbos])
	print("Listo: %d imágenes en %s" % [rumbos * fotogramas, carpeta])


func _entorno() -> Environment:
	var entorno := Environment.new()
	entorno.background_mode = Environment.BG_CANVAS
	entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.ambient_light_color = Color(0.55, 0.6, 0.7)
	entorno.ambient_light_energy = 0.35
	entorno.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	return entorno
