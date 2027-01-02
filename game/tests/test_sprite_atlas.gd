extends RefCounted

## Pruebas del sistema de sprites direccionales: selección de rumbo, carga del
## atlas, recorte de fotogramas, caché y reloj de animación. No miden píxeles:
## comprueban la aritmética que decide qué imagen se ve y cuándo.


static func run(t: TestContext) -> void:
	_test_rumbos(t)
	_test_atlas_en_memoria(t)
	_test_fotogramas_fuera_de_rango(t)
	_test_animaciones(t)
	_test_fps(t)
	_test_sprite(t)
	_test_tinte_luz(t)
	_test_biblioteca(t)
	_test_clave_unidad(t)
	_test_auditoria_atlas(t)
	_test_animaciones_reales(t)


static func _test_rumbos(t: TestContext) -> void:
	t.begin("Sprites: selección de rumbo")
	t.eq(SpriteAtlas.rumbo_para(Vector3(0, 0, 1), 16), 0, "mirando a cámara da rumbo 0")
	t.eq(SpriteAtlas.rumbo_para(Vector3(1, 0, 0), 16), 4, "mirando a la derecha da rumbo 4")
	t.eq(SpriteAtlas.rumbo_para(Vector3(0, 0, -1), 16), 8, "mirando al fondo da rumbo 8")
	t.eq(SpriteAtlas.rumbo_para(Vector3(-1, 0, 0), 16), 12, "mirando a la izquierda da rumbo 12")
	t.eq(SpriteAtlas.rumbo_para(Vector3(1, 0, 1), 16), 2, "la diagonal derecha cae en rumbo 2")
	t.eq(SpriteAtlas.rumbo_para(Vector3(-0.7071, 0, -0.7071), 16), 10,
		"la diagonal izquierda-atrás cae entre el fondo y la izquierda")
	t.eq(SpriteAtlas.rumbo_para(Vector3.ZERO, 16), 0, "una dirección nula no rompe el índice")
	t.eq(SpriteAtlas.rumbo_para(Vector3(0, 0, 1), 0), 0, "sin rumbos devuelve 0 en vez de dividir por cero")
	t.eq(SpriteAtlas.rumbo_para(Vector3(0, 0, 1), 32), 0, "con 32 rumbos el frente sigue siendo 0")


static func _atlas_de_prueba() -> SpriteAtlas:
	var imagen := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	imagen.fill(Color(1, 0, 0, 1))
	var textura := ImageTexture.create_from_image(imagen)
	var datos := {
		"rumbos": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
		"animaciones": {
			"walk": {"0": ["walk_00_000", "walk_00_001"], "1": ["walk_01_000"]},
			"idle": {"0": ["idle_00_000"]},
		},
		"rects": {
			"walk_00_000": {"x": 0, "y": 0, "w": 16, "h": 16},
			"walk_00_001": {"x": 16, "y": 0, "w": 16, "h": 16},
			"walk_01_000": {"x": 0, "y": 16, "w": 16, "h": 16},
			"idle_00_000": {"x": 16, "y": 16, "w": 16, "h": 16},
		},
	}
	return SpriteAtlas.desde_datos(textura, datos)


static func _test_atlas_en_memoria(t: TestContext) -> void:
	t.begin("Sprites: atlas en memoria")
	var atlas := _atlas_de_prueba()
	t.eq(atlas.rumbos.size(), 16, "los rumbos se leen y se ordenan")
	t.eq(atlas.rumbos[0], 0, "el primer rumbo es el 0")
	t.eq(atlas.rumbos[15], 15, "el último rumbo es el 15")
	t.eq(atlas.fotogramas(&"walk", 0), 2, "el rumbo 0 tiene dos fotogramas")
	t.eq(atlas.fotogramas(&"walk", 1), 1, "el rumbo 1 tiene uno")
	t.ok(atlas.tiene_animacion(&"idle"), "la animación idle existe")
	t.ok(not atlas.tiene_animacion(&"ataque"), "una animación ausente se detecta")
	var rect := atlas.rect_fotograma(&"walk", 0, 1)
	t.eq(rect, Rect2(16, 0, 16, 16), "el recorte apunta al fotograma correcto")
	var primero := atlas.textura_fotograma(&"walk", 0, 0)
	var segundo := atlas.textura_fotograma(&"walk", 0, 0)
	t.ok(primero == segundo, "el fotograma se cachea: no se crea una textura por cuadro")
	t.ok(atlas.textura_fotograma(&"noexiste", 0, 0) == null, "una animación ausente no devuelve textura")


static func _test_fotogramas_fuera_de_rango(t: TestContext) -> void:
	t.begin("Sprites: índices fuera de rango")
	var atlas := _atlas_de_prueba()
	t.eq(atlas.rect_fotograma(&"walk", 0, 99), Rect2(16, 0, 16, 16),
		"un índice pasado de largo cae al último fotograma")
	t.eq(atlas.rect_fotograma(&"walk", 0, -5), Rect2(0, 0, 16, 16),
		"un índice negativo cae al primero")
	t.eq(atlas.fotogramas(&"walk", 9), 0, "un rumbo inexistente no tiene fotogramas")


static func _test_animaciones(t: TestContext) -> void:
	t.begin("Sprites: catálogo de animaciones")
	var atlas := _atlas_de_prueba()
	var lista := atlas.animaciones()
	t.eq(lista, ["idle", "walk"] as Array[String], "las animaciones salen ordenadas")
	t.eq(atlas.primera_animacion(), &"idle", "la primera animación es la de reposo")
	t.eq(atlas.duracion(&"walk"), 2.0, "la duración usa la animación más larga")


static func _atlas_con_fps() -> SpriteAtlas:
	## Atlas en el formato actual: cada animación declara su ritmo y sus rumbos.
	var imagen := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	imagen.fill(Color(0, 1, 0, 1))
	var textura := ImageTexture.create_from_image(imagen)
	var datos := {
		"rumbos": [0, 1],
		"animaciones": {
			"walk": {"fps": 13.33, "rumbos": {"0": ["walk_00_000", "walk_00_001"]}},
			"idle": {"fps": 8.0, "rumbos": {"0": ["idle_00_000"]}},
			"ataque": {"rumbos": {"0": ["walk_00_000"]}},
		},
		"rects": {
			"walk_00_000": {"x": 0, "y": 0, "w": 16, "h": 16},
			"walk_00_001": {"x": 16, "y": 0, "w": 16, "h": 16},
			"idle_00_000": {"x": 16, "y": 16, "w": 16, "h": 16},
		},
	}
	return SpriteAtlas.desde_datos(textura, datos)


static func _test_fps(t: TestContext) -> void:
	t.begin("Sprites: fps por animación")
	var atlas := _atlas_con_fps()
	t.ok(absf(atlas.fps(&"walk") - 13.33) < 0.01, "el atlas declara el ritmo del paso")
	t.ok(absf(atlas.fps(&"idle") - 8.0) < 0.01, "cada animación tiene su propio ritmo")
	t.eq(atlas.fps(&"ataque"), 0.0, "una animación sin ritmo declarado devuelve cero")
	t.eq(atlas.fotogramas(&"walk", 0), 2, "el formato con ritmo no pierde fotogramas")
	t.eq(atlas.rect_fotograma(&"walk", 0, 1), Rect2(16, 0, 16, 16),
		"el recorte sigue funcionando con el formato nuevo")
	t.eq(_atlas_de_prueba().fps(&"walk"), 0.0, "un atlas antiguo no inventa ritmo")

	var sprite := DirectionalSprite.new()
	sprite.configurar(atlas, &"walk")
	t.ok(absf(sprite.fps - 13.33) < 0.01, "el nodo adopta el ritmo del atlas al montarse")
	sprite.reproducir(&"idle")
	t.ok(absf(sprite.fps - 8.0) < 0.01, "cambiar de animación cambia el ritmo")
	sprite.reproducir(&"walk", 20.0)
	t.ok(absf(sprite.fps - 20.0) < 0.01, "quien reproduce puede imponer su ritmo")
	sprite.reproducir(&"walk")
	t.ok(absf(sprite.fps - 13.33) < 0.01, "sin ritmo explícito vuelve al del atlas")
	sprite.free()

	var antiguo := DirectionalSprite.new()
	antiguo.configurar(_atlas_de_prueba(), &"walk")
	t.ok(absf(antiguo.fps - DirectionalSprite.FPS_POR_DEFECTO) < 0.01,
		"un atlas sin ritmo usa el valor por defecto")
	antiguo.free()

	var reloj := DirectionalSprite.new()
	reloj.configurar(atlas, &"walk")
	reloj.avanzar(0.08)
	t.eq(reloj.indice, 1, "a 13.33 fps, 0.08 s avanza un fotograma")
	reloj.avanzar(0.08)
	t.eq(reloj.indice, 0, "el ciclo de dos fotogramas vuelve al principio")
	reloj.free()


static func _test_sprite(t: TestContext) -> void:
	t.begin("Sprites: nodo direccional")
	var atlas := _atlas_de_prueba()
	var sprite := DirectionalSprite.new()
	sprite.configurar(atlas, &"walk")
	t.eq(sprite.rumbo, 0, "empieza en el rumbo 0")
	t.eq(sprite.indice, 0, "empieza en el primer fotograma")
	sprite.fijar_rumbo(18)
	t.eq(sprite.rumbo, 2, "el rumbo da la vuelta con el número de rumbos")
	sprite.fijar_direccion(Vector3(1, 0, 0))
	t.eq(sprite.rumbo, 4, "la dirección fija el rumbo de 16")
	sprite.fijar_rumbo(0)
	sprite.fps = 10.0
	sprite.avanzar(0.05)
	t.eq(sprite.indice, 0, "menos de un fotograma no avanza")
	sprite.avanzar(0.1)
	t.eq(sprite.indice, 1, "un décimo de segundo a 10 fps avanza uno")
	sprite.avanzar(0.1)
	t.eq(sprite.indice, 0, "al llegar al final vuelve al principio en bucle")
	sprite.ajustar_altura(2.0)
	t.ok(sprite.pixel_size > 0.0, "la altura de mundo se traduce en tamaño de píxel")
	t.ok(sprite.offset.y > 0.0, "el sprite se ancla por los pies")
	t.eq(sprite.alto_mundo(), 2.0, "la altura pedida se conserva")
	sprite.reproducir(&"noexiste")
	t.eq(sprite.animacion, &"walk", "una animación ausente no cambia la actual")
	sprite.free()


static func _test_tinte_luz(t: TestContext) -> void:
	t.begin("Sprites: tinte del ciclo de día")
	var atlas := _atlas_de_prueba()
	var sprite := DirectionalSprite.new()
	sprite.configurar(atlas, &"walk")
	t.eq(sprite.tinte_luz(), Color.WHITE, "sin clima el sprite queda en blanco neutro")
	sprite.fijar_tinte_luz(Color(0.4, 0.5, 0.7))
	t.eq(sprite.tinte_luz(), Color(0.4, 0.5, 0.7), "el tinte se conserva en el nodo")
	var material := sprite.material_override as ShaderMaterial
	t.ok(material != null, "el sprite monta un ShaderMaterial")
	t.eq(material.get_shader_parameter("tinte_luz"), Color(0.4, 0.5, 0.7),
		"el tinte llega al uniforme del shader")
	sprite.fijar_tinte_luz(Color.WHITE)
	t.eq(material.get_shader_parameter("tinte_luz"), Color.WHITE,
		"volver al blanco devuelve el color horneado sin residuo")
	sprite.free()


static func _test_biblioteca(t: TestContext) -> void:
	t.begin("Sprites: biblioteca de arte")
	SpriteLibrary.limpiar_cache()
	t.ok(not SpriteLibrary.activo(), "el modo sprite llega apagado por defecto")
	t.ok(FileAccess.file_exists(SpriteLibrary.ATLAS_EJEMPLO), "el atlas de ejemplo existe en el repositorio")
	t.ok(FileAccess.file_exists("res://scripts/tools/bake_sprites.gd"), "el horneador de sprites vive en el repositorio")
	t.ok(FileAccess.file_exists("res://scripts/tools/quantize_and_atlas.py"),
		"el empaquetador de sprites vive junto al horneador")
	t.ok(SpriteLibrary.hay_arte(3, &"", &"infanteria"), "encuentra el atlas horneado de infantería")
	t.ok(not SpriteLibrary.hay_arte(3, &"", &"caballeria"), "no inventa arte que no existe")
	var primero := SpriteLibrary.atlas_unidad(3, &"", &"infanteria")
	var segundo := SpriteLibrary.atlas_unidad(3, &"", &"infanteria")
	t.ok(primero == segundo, "la biblioteca cachea el atlas cargado")
	if primero != null:
		t.ok(primero.rumbos.size() == 16, "el atlas horneado trae 16 rumbos")
		t.ok(primero.fotogramas(&"walk", 0) > 0, "el atlas horneado trae animación de paso")
	SpriteLibrary.limpiar_cache()


static func _test_clave_unidad(t: TestContext) -> void:
	t.begin("Sprites: clave de atlas por unidad")
	## Se comparan rutas relativas a la raíz para no escribir literals res://
	## hacia atlas que todavía no existen: la auditoría de referencias de
	## test_assets.gd exige que todo res:// del repositorio apunte a un archivo.
	var prefijo := SpriteLibrary.RAIZ + "/"
	var rutas := SpriteLibrary.rutas_candidatas(3, &"griegos", &"infanteria", &"guerrero")
	var relativas: Array[String] = []
	for ruta: String in rutas:
		relativas.append(ruta.trim_prefix(prefijo))
	t.eq(relativas, [
		"unidad_guerrero_era3_griegos/atlas.json",
		"unidad_guerrero_era3/atlas.json",
		"unidad_infanteria_era3_griegos/atlas.json",
		"unidad_infanteria_era3/atlas.json",
		"unidad_infanteria/atlas.json",
	] as Array[String], "la unidad se prueba antes que el rol, de lo más específico a lo más general")
	var respaldo: Array[String] = []
	for ruta: String in SpriteLibrary.rutas_candidatas(3, &"", &"infanteria"):
		respaldo.append(ruta.trim_prefix(prefijo))
	t.eq(respaldo, [
		"unidad_infanteria_era3/atlas.json",
		"unidad_infanteria/atlas.json",
	] as Array[String], "sin identificador ni civilización se mantienen las rutas de respaldo")

	SpriteLibrary.limpiar_cache()
	var atlas_guerrero := _atlas_de_prueba()
	var atlas_lancero := _atlas_de_prueba()
	var atlas_rol := _atlas_de_prueba()
	SpriteLibrary._cache[prefijo + "unidad_guerrero_era3/atlas.json"] = atlas_guerrero
	SpriteLibrary._cache[prefijo + "unidad_lancero_era3/atlas.json"] = atlas_lancero
	SpriteLibrary._cache[prefijo + "unidad_infanteria_era3/atlas.json"] = atlas_rol
	t.ok(SpriteLibrary.hay_arte(3, &"", &"infanteria", &"guerrero"), "encuentra el atlas del guerrero")
	t.ok(SpriteLibrary.hay_arte(3, &"", &"infanteria", &"lancero"), "encuentra el atlas del lancero")
	t.ok(SpriteLibrary.atlas_unidad(3, &"", &"infanteria", &"guerrero") == atlas_guerrero,
		"guerrero y lancero comparten rol pero cargan atlas distintos")
	t.ok(SpriteLibrary.atlas_unidad(3, &"", &"infanteria", &"lancero") == atlas_lancero,
		"el lancero no reutiliza el atlas del guerrero")
	t.ok(SpriteLibrary.atlas_unidad(3, &"", &"infanteria", &"arquero") == atlas_rol,
		"una unidad sin atlas propio cae al respaldo por rol")
	t.ok(SpriteLibrary.atlas_unidad(3, &"", &"infanteria") == atlas_rol,
		"la llamada sin identificador sigue funcionando")
	t.ok(SpriteLibrary.hay_arte(3, &"", &"infanteria"), "el atlas de ejemplo se sigue encontrando")
	SpriteLibrary.limpiar_cache()


static func _test_auditoria_atlas(t: TestContext) -> void:
	t.begin("Sprites: auditoría automática de atlas")
	## El atlas horneado de ejemplo es legacy: informa medidas reales y avisa
	## de la deuda de ancla que resolverá P3, sin fallar la suite.
	var ejemplo := SpriteAtlas.cargar("res://assets/sprites/unidad_infanteria_era3/atlas.json")
	t.ok(ejemplo != null, "el atlas de ejemplo se carga para la auditoría")
	if ejemplo != null:
		var real := AtlasAudit.auditar(ejemplo, {
			&"ruta_json": "res://assets/sprites/unidad_infanteria_era3/atlas.json",
		})
		t.ok(real["ok"], "la auditoría aprueba el atlas de ejemplo con avisos: %s" % str(real["errores"]))
		var reales: Dictionary = real["medidas"]
		t.eq(int(reales["ancho"]), 1120, "informa el ancho real del atlas de ejemplo")
		t.eq(int(reales["alto"]), 3488, "informa el alto real del atlas de ejemplo")
		t.eq(int(reales["rumbos"]), 16, "informa los 16 rumbos reales")
		t.ok(float(reales["max_desplazamiento_pies"]) > 0.0,
			"mide y reporta el balanceo heredado del ancla de pies")
		t.ok(not real["avisos"].is_empty(), "avisa de la deuda del horneador anterior")

	var opciones := {
		&"rumbos_esperados": 1,
		&"duraciones": {&"walk": 0.2},
	}
	var datos_sanos := _datos_auditoria()
	var sano := SpriteAtlas.desde_datos(
		ImageTexture.create_from_image(_imagen_auditoria()), datos_sanos)
	var mascara_sana := _mascara_auditoria()
	opciones[&"mascara"] = mascara_sana
	var resultado := AtlasAudit.auditar(sano, opciones)
	t.ok(resultado["ok"], "un atlas bien formado pasa la auditoría: %s" % str(resultado["errores"]))
	var medidas: Dictionary = resultado["medidas"]
	t.eq(int(medidas["ancho"]), 64, "informa el ancho real")
	t.eq(int(medidas["alto"]), 64, "informa el alto real")
	t.eq(int(medidas["max_desplazamiento_pies"]), 0, "el ancla de pies no se mueve")
	t.ok(float(medidas["cobertura_mascara"]) > 0.08
		and float(medidas["cobertura_mascara"]) < 0.20, "informa cobertura real de la máscara")
	t.ok(absf(float(medidas["duracion_walk"]) - 0.2) < 0.001, "informa la duración real del ritmo")

	# Cada defecto se inyecta a propósito sobre una copia del atlas sano.
	var sin_celda := _datos_auditoria()
	sin_celda["rects"].erase("f1")
	var r := AtlasAudit.auditar(SpriteAtlas.desde_datos(sano.textura, sin_celda), opciones)
	t.ok(not r["ok"] and _tiene_error(r, "celda declarada sin recorte"),
		"falla cuando una celda declarada no tiene recorte")

	var fuera := _datos_auditoria()
	fuera["rects"]["f1"]["x"] = 60
	r = AtlasAudit.auditar(SpriteAtlas.desde_datos(sano.textura, fuera), opciones)
	t.ok(not r["ok"] and _tiene_error(r, "recorte fuera de la textura"),
		"falla cuando un recorte se sale de la textura")

	var pie_movido := SpriteAtlas.desde_datos(
		ImageTexture.create_from_image(_imagen_auditoria(0, 4)), datos_sanos)
	r = AtlasAudit.auditar(pie_movido, opciones)
	t.ok(not r["ok"] and _tiene_error(r, "ancla de pies inestable"),
		"falla cuando el ancla de pies se mueve más de dos píxeles")

	var centro_tiembla := SpriteAtlas.desde_datos(
		ImageTexture.create_from_image(_imagen_auditoria(5, 0)), datos_sanos)
	r = AtlasAudit.auditar(centro_tiembla, opciones)
	t.ok(not r["ok"] and _tiene_error(r, "centro horizontal inestable"),
		"falla cuando el centro del paso tiembla más de tres píxeles")

	var ritmo_roto := _datos_auditoria()
	ritmo_roto["animaciones"]["walk"]["fps"] = 20.0
	r = AtlasAudit.auditar(SpriteAtlas.desde_datos(sano.textura, ritmo_roto), opciones)
	t.ok(not r["ok"] and _tiene_error(r, "ritmo de walk"),
		"falla cuando el fps no coincide con la duración esperada")

	var mascara_llena := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	mascara_llena.fill(Color.WHITE)
	var opciones_mascara := opciones.duplicate()
	opciones_mascara[&"mascara"] = mascara_llena
	r = AtlasAudit.auditar(sano, opciones_mascara)
	t.ok(not r["ok"] and _tiene_error(r, "máscara de jugador cubre"),
		"falla cuando la máscara cubre más del 20 % de los píxeles opacos")

	var mascara_chica := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	mascara_chica.fill(Color(0, 0, 0, 0))
	opciones_mascara[&"mascara"] = mascara_chica
	r = AtlasAudit.auditar(sano, opciones_mascara)
	t.ok(not r["ok"] and _tiene_error(r, "la máscara mide"),
		"falla cuando la máscara no tiene las mismas dimensiones")


static func _tiene_error(resultado: Dictionary, fragmento: String) -> bool:
	for error: String in resultado["errores"]:
		if error.contains(fragmento):
			return true
	return false


static func _datos_auditoria() -> Dictionary:
	return {
		"animaciones": {
			"walk": {"fps": 10.0, "rumbos": {"0": ["f0", "f1"]}},
		},
		"rumbos": [0],
		"rects": {
			"f0": {"x": 0, "y": 0, "w": 32, "h": 32},
			"f1": {"x": 32, "y": 0, "w": 32, "h": 32},
		},
	}


static func _imagen_auditoria(desplazamiento: int = 0, recorte_pies: int = 0) -> Image:
	var imagen := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	imagen.fill(Color(0, 0, 0, 0))
	for fotograma: int in 2:
		var base := fotograma * 32
		var turno := desplazamiento if fotograma == 1 else 0
		for y: int in range(8, 32 - recorte_pies):
			for x: int in range(10 + turno, 25 + turno):
				imagen.set_pixel(base + x, y, Color.WHITE)
	return imagen


static func _test_animaciones_reales(t: TestContext) -> void:
	t.begin("Sprites: animaciones reales y ritmo del horneado")
	const Baker := preload("res://scripts/tools/bake_sprites.gd")
	var horneador := FileAccess.get_file_as_string("res://scripts/tools/bake_sprites.gd")
	for token: String in ["--animacion", "fps.json", "rig_body", "pose_body", "_asentar_suelo"]:
		t.ok(horneador.contains(token), "el horneador integra %s" % token)
	var empaquetador := FileAccess.get_file_as_string("res://scripts/tools/quantize_and_atlas.py")
	t.ok(empaquetador.contains("--fps-archivo") and empaquetador.contains("fps.json"),
		"el empaquetador lee el ritmo horneado")

	var duraciones := {
		&"idle": 0.750,
		&"walk": 0.600,
		&"attack": 1.500,
		&"death": 1.200,
	}
	for anim: StringName in duraciones.keys():
		var fps := float(Baker.FPS_POR_ANIMACION[anim])
		var fotogramas := int(Baker.FOTOGRAMAS_POR_ANIMACION[anim])
		var duracion := float(fotogramas) / fps
		t.ok(absf(duracion - float(duraciones[anim])) < 0.001,
			"%s dura %.3f s, igual que la simulación" % [anim, duracion])
		var datos := {
			"animaciones": {anim: {"fps": fps, "rumbos": {"0": []}}},
			"rumbos": [0],
			"rects": {},
		}
		for i: int in fotogramas:
			var clave := "%s_%03d" % [anim, i]
			datos["animaciones"][anim]["rumbos"]["0"].append(clave)
			datos["rects"][clave] = {"x": 0, "y": 0, "w": 8, "h": 8}
		var textura := ImageTexture.create_from_image(_imagen_auditoria())
		var resultado := AtlasAudit.auditar(SpriteAtlas.desde_datos(textura, datos), {
			&"rumbos_esperados": 1,
			&"duraciones": duraciones,
			&"exigir_fps": true,
			&"exigir_estabilidad": false,
		})
		t.ok(resultado["ok"], "la auditoría aprueba el ritmo de %s" % anim)

	var medio := UnitAnimation.rig_pose(3, 3, true)
	t.ok(absf(float(medio[&"leg_left"]) + float(medio[&"leg_right"])) < 0.0001,
		"las piernas van en contrafase al caminar")
	t.ok(float(medio[&"arm_left"]) * float(medio[&"leg_left"]) < 0.0,
		"el brazo izquierdo contradice a la pierna izquierda")
	var opuesto := UnitAnimation.rig_pose(3, 9, true)
	t.ok(float(opuesto[&"leg_left"]) * float(medio[&"leg_left"]) < 0.0,
		"la zancada invierte las piernas a mitad del ciclo")
	var cuerpo := UnitAnimation.pose_body(&"infanteria", 3, 3, true)
	var piezas: Dictionary = cuerpo.get(&"parts", {})
	for nombre: StringName in [&"leg_left", &"leg_right", &"arm_left", &"arm_right"]:
		t.ok(piezas.has(nombre), "el cuerpo articulado mueve %s" % nombre)


static func _mascara_auditoria() -> Image:
	var mascara := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	mascara.fill(Color(0, 0, 0, 0))
	for fotograma: int in 2:
		var base := fotograma * 32
		for y: int in range(10, 15):
			for x: int in range(12, 22):
				mascara.set_pixel(base + x, y, Color.WHITE)
	return mascara
