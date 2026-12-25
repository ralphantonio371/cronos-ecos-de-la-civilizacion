class_name ModelLibrary
extends RefCounted

## Modelos, materiales y texturas generados por código. No hay mallas externas:
## cada unidad y cada edificio se construye con primitivas combinadas, y cada
## era y cada civilización aportan proporciones, material y textura propios.
##
## Todo es determinista y medible: la malla se puede contar (vértices,
## triángulos, superficies) y medir (caja envolvente), y el material declara sus
## valores reales de color, metal y rugosidad.

## Altura base de una unidad y cuánto crece por era. Las eras avanzadas tienen
## unidades más altas y con más equipo, que es lo que se lee en la silueta.
const UNIT_BASE_HEIGHT := 0.85
const UNIT_HEIGHT_PER_ERA := 0.03
const UNIT_TORSO_WIDTH := 0.26
const UNIT_HEAD_RADIUS := 0.15
## Tamaño de la textura procedural por era.
const TEXTURE_SIZE := 512
## Niveles de detalle de la unidad: 0 es el modelo completo y 2 el más simple.
## Cada nivel tiene menos triángulos que el anterior y se usa de más lejos.
const UNIT_LOD_LEVELS := 3


## Proporciones y equipo de la unidad por era. Cada fila es
## [piernas, ancho de torso, alto de torso, radio de cabeza, equipo], en
## fracciones de la altura total. El equipo es lo que distingue la silueta.
const UNIT_SHAPES := {
	1: [0.34, 0.30, 0.38, 0.16, []],
	2: [0.35, 0.32, 0.38, 0.15, [&"staff"]],
	3: [0.36, 0.34, 0.38, 0.15, [&"shield"]],
	4: [0.38, 0.30, 0.38, 0.14, [&"spear"]],
	5: [0.38, 0.32, 0.38, 0.14, [&"spear", &"shield"]],
	6: [0.36, 0.38, 0.36, 0.15, [&"shield", &"helmet"]],
	7: [0.38, 0.36, 0.38, 0.14, [&"spear", &"crest"]],
	8: [0.40, 0.32, 0.36, 0.14, [&"rifle"]],
	9: [0.40, 0.30, 0.36, 0.13, [&"rifle", &"brim"]],
	10: [0.40, 0.34, 0.34, 0.13, [&"rifle", &"tall_hat"]],
	11: [0.40, 0.36, 0.34, 0.13, [&"rifle", &"helmet"]],
	12: [0.40, 0.38, 0.34, 0.13, [&"launcher"]],
	13: [0.40, 0.34, 0.34, 0.14, [&"antenna"]],
	14: [0.38, 0.36, 0.34, 0.14, [&"drone"]],
	15: [0.42, 0.30, 0.34, 0.12, [&"halo", &"staff"]],
}

## Forma del edificio por era:
## [ancho de base, alto de muro, alto del zócalo, cubierta, alto de cubierta,
##  añadidos]. Las proporciones cambian mucho entre eras para que la silueta se
## lea distinta, no solo el color.
const BUILDING_SHAPES := {
	1: [1.50, 0.52, 0.14, &"pyramid", 0.42, []],
	2: [1.62, 0.58, 0.14, &"pyramid", 0.38, [&"chimney"]],
	3: [1.38, 0.72, 0.16, &"stepped", 0.46, [&"columns"]],
	4: [1.72, 0.80, 0.16, &"gable", 0.40, [&"chimney"]],
	5: [1.95, 1.00, 0.18, &"gable", 0.42, [&"columns"]],
	6: [1.42, 1.00, 0.18, &"spire", 0.55, [&"buttress"]],
	7: [1.85, 1.15, 0.18, &"pyramid", 0.45, [&"tower_l"]],
	8: [1.62, 1.20, 0.18, &"dome", 0.50, []],
	9: [1.75, 1.72, 0.18, &"flat", 0.14, [&"tower_l", &"tower_r"]],
	10: [1.88, 1.55, 0.20, &"sawtooth", 0.30, [&"chimney"]],
	11: [1.60, 1.85, 0.20, &"flat", 0.18, [&"tower_l"]],
	12: [1.98, 1.85, 0.20, &"flat", 0.18, [&"chimney", &"tower_r"]],
	13: [1.38, 1.75, 0.20, &"stepped", 0.40, [&"antenna"]],
	14: [1.72, 2.30, 0.20, &"flat", 0.16, [&"solar", &"antenna"]],
	15: [1.28, 2.10, 0.22, &"spire", 0.55, []],
}


## Altura relativa de cada rol sobre la de la era. La caballería es más alta
## porque lleva caballo y el asedio porque es una máquina: son las dos siluetas
## que más se distinguen de lejos.
const ROLE_HEIGHT := {
	&"civil": 0.97,
	&"infanteria": 1.00,
	&"arquero": 0.99,
	&"caballeria": 1.32,
	&"asedio": 1.60,
}

## Roles con cuerpo humano. Caballería y asedio se construyen de otra forma.
const HUMANOID_ROLES: Array[StringName] = [&"", &"civil", &"infanteria", &"arquero"]


static func unit_mesh(
	era: int, civilization: StringName = &"", role: StringName = &""
) -> ArrayMesh:
	## Unidad de frente: cuerpo humano proporcionado —piernas con rodilla, cadera,
	## torso que se abre en el pecho, hombros, brazos, cuello y cabeza— y el
	## equipo que corresponde a su rol. La silueta cambia por rol, así que un
	## arquero no se confunde con un infante ni con un jinete.
	var safe_era := clampi(era, 1, 15)
	var shape: Array = UNIT_SHAPES[safe_era]
	var base_height := unit_height(safe_era)
	var leg_height := base_height * float(shape[0])
	var torso_width := base_height * float(shape[1])
	var torso_height := base_height * float(shape[2])
	## La cabeza de una persona mide más o menos una séptima parte de su altura.
	## El valor de la tabla es el diámetro, no el radio.
	var head_radius := base_height * float(shape[3]) * 0.42
	var gear: Array = shape[4]
	var safe_role := normalize_role(role)
	var target_height := base_height
	if ROLE_HEIGHT.has(safe_role):
		target_height = base_height * float(ROLE_HEIGHT[safe_role])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var is_humanoid := safe_role in HUMANOID_ROLES
	var head_y := 0.0
	if is_humanoid:
		head_y = _add_body(
			st, base_height, torso_width, leg_height, torso_height, head_radius
		)
		if safe_role == &"":
			for item: StringName in gear:
				_add_unit_gear(
					st, item, base_height, torso_width, leg_height, torso_height, head_radius, head_y
				)
		else:
			_add_role_gear(
				st, safe_role, base_height, torso_width, leg_height, torso_height, head_radius, head_y
			)
	elif safe_role == &"caballeria":
		_add_cavalry(st, base_height, torso_width)
	else:
		_add_siege(st, base_height)
		return _scale_to_height(st, target_height)
	if civilization != &"" and is_humanoid:
		## Emblema de la civilización sobre el pecho: una placa de tamaño propio
		## que hace que dos civilizaciones no compartan la misma geometría.
		var emblem := BoxMesh.new()
		var seed_value := _hash(String(civilization).length(), String(civilization).hash())
		var width := torso_width * (0.34 + 0.12 * float(seed_value % 3))
		var height_emblem := torso_height * (0.16 + 0.08 * float((seed_value / 3) % 3))
		emblem.size = Vector3(width, height_emblem, 0.05)
		_append(
			st,
			emblem,
			Transform3D(
				Basis(), Vector3(0.0, leg_height + torso_height * 0.72, torso_width * 0.42)
			)
		)
		## Remaches del hombro: la cantidad sale de la civilización, así que dos
		## civilizaciones tampoco comparten el número de piezas de la unidad.
		for stud: int in seed_value % 3:
			var rivet := BoxMesh.new()
			rivet.size = Vector3(0.035, 0.035, 0.035)
			_append(
				st,
				rivet,
				Transform3D(
					Basis(),
					Vector3(
						-torso_width * 0.45 + 0.08 * float(stud),
						leg_height + torso_height * 0.96,
						torso_width * 0.10
					)
				)
			)
	## La altura final se fija a la del rol: el equipo cambia la forma, no el
	## tamaño con el que la unidad se planta en el mapa.
	return _scale_to_height(st, target_height)


## Nombre de rol válido a partir de una categoría de datos. Lo que no se
## reconoce se queda sin rol, que es el modelo genérico de la era.
static func normalize_role(role: StringName) -> StringName:
	if ROLE_HEIGHT.has(role):
		return role
	return &""


static func _limb(
	st: SurfaceTool,
	from: Vector3,
	to: Vector3,
	radius_top: float,
	radius_bottom: float,
	segments: int = 6
) -> void:
	## Miembro entre dos puntos: un cilindro orientado y escalado a la distancia
	## real. Sin esto el cuerpo solo puede ser bloques rectangulares.
	var delta := to - from
	var length := delta.length()
	if length <= 0.0001:
		return
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius_top
	cylinder.bottom_radius = radius_bottom
	cylinder.height = length
	cylinder.radial_segments = segments
	cylinder.rings = 1
	var direction := delta / length
	var basis := Basis()
	if absf(direction.dot(Vector3.UP)) < 0.9999:
		var axis := Vector3.UP.cross(direction).normalized()
		basis = Basis(axis, acos(clampf(Vector3.UP.dot(direction), -1.0, 1.0)))
	elif direction.y < 0.0:
		basis = Basis(Vector3.RIGHT, PI)
	_append(st, cylinder, Transform3D(basis, (from + to) * 0.5))


static func _add_body(
	st: SurfaceTool,
	height: float,
	torso_width: float,
	leg_height: float,
	torso_height: float,
	head_radius: float
) -> float:
	## Cuerpo humano de siete cabezas y media: piernas con muslo, rodilla y pie,
	## cadera, torso que se abre del talle al pecho, hombros, brazos con codo,
	## cuello y cabeza. Devuelve la altura del centro de la cabeza, que es donde
	## se anclan cascos, sombreros y crestas.
	var hip_y := leg_height
	var shoulder_y := leg_height + torso_height
	var half := torso_width * 0.5
	for side: float in [-1.0, 1.0]:
		var hip := Vector3(half * 0.42 * side, hip_y * 0.98, 0.0)
		var knee := Vector3(half * 0.48 * side, hip_y * 0.52, height * 0.012)
		var ankle := Vector3(half * 0.46 * side, height * 0.048, 0.0)
		_limb(st, hip, knee, torso_width * 0.15, torso_width * 0.11)
		_limb(st, knee, ankle, torso_width * 0.11, torso_width * 0.08)
		var foot := BoxMesh.new()
		foot.size = Vector3(torso_width * 0.30, height * 0.048, height * 0.11)
		_append(
			st,
			foot,
			Transform3D(Basis(), Vector3(ankle.x, height * 0.024, height * 0.035))
		)
	## Cadera y torso: dos tramos, más ancho el pecho que la cintura.
	_limb(
		st,
		Vector3(0.0, hip_y * 0.92, 0.0),
		Vector3(0.0, hip_y * 1.10, 0.0),
		torso_width * 0.30,
		torso_width * 0.34,
		8
	)
	_limb(
		st,
		Vector3(0.0, hip_y * 1.05, 0.0),
		Vector3(0.0, shoulder_y - torso_height * 0.06, 0.0),
		torso_width * 0.46,
		torso_width * 0.29,
		8
	)
	## Hombros y brazos, con codo: la pose es relajada, no en cruz.
	_limb(
		st,
		Vector3(-half * 0.90, shoulder_y - torso_height * 0.14, 0.0),
		Vector3(half * 0.90, shoulder_y - torso_height * 0.14, 0.0),
		torso_width * 0.14,
		torso_width * 0.14,
		8
	)
	for side: float in [-1.0, 1.0]:
		var shoulder := Vector3(half * 0.86 * side, shoulder_y - torso_height * 0.14, 0.0)
		var elbow := Vector3(half * 1.00 * side, shoulder_y - torso_height * 0.62, height * 0.02)
		var hand := Vector3(half * 0.98 * side, shoulder_y - torso_height * 1.05, height * 0.03)
		_limb(st, shoulder, elbow, torso_width * 0.13, torso_width * 0.10)
		_limb(st, elbow, hand, torso_width * 0.10, torso_width * 0.08)
	## Cuello y cabeza.
	var neck_top := shoulder_y + height * 0.022
	_limb(
		st,
		Vector3(0.0, shoulder_y - torso_height * 0.04, 0.0),
		Vector3(0.0, neck_top, 0.0),
		head_radius * 0.52,
		head_radius * 0.64,
		6
	)
	var head := SphereMesh.new()
	head.radius = head_radius
	head.height = head_radius * 2.05
	head.radial_segments = 10
	head.rings = 6
	_append(st, head, Transform3D(Basis(), Vector3(0.0, neck_top + head_radius * 0.95, 0.0)))
	return neck_top + head_radius * 0.95


static func _add_role_gear(
	st: SurfaceTool,
	role: StringName,
	height: float,
	torso_width: float,
	leg_height: float,
	torso_height: float,
	head_radius: float,
	head_y: float
) -> void:
	## Equipo del rol. Cada rol lleva algo que sobresale del cuerpo en una
	## dirección distinta, que es lo que hace legible la silueta.
	var chest_y := leg_height + torso_height * 0.62
	var reach := torso_width * 0.95
	match role:
		&"civil":
			## Azada al hombro y saco a la espalda: se lee como trabajador.
			_limb(
				st,
				Vector3(reach * 0.55, leg_height * 0.55, 0.0),
				Vector3(reach * 0.72, height * 0.98, 0.0),
				0.018,
				0.022,
				6
			)
			var blade := BoxMesh.new()
			blade.size = Vector3(torso_width * 0.26, height * 0.05, torso_width * 0.10)
			_append(
				st,
				blade,
				Transform3D(Basis(), Vector3(reach * 0.72, height * 0.99, 0.0))
			)
			var sack := SphereMesh.new()
			sack.radius = torso_width * 0.26
			sack.height = torso_width * 0.44
			sack.radial_segments = 8
			sack.rings = 4
			_append(
				st,
				sack,
				Transform3D(Basis(), Vector3(0.0, leg_height * 0.92, -torso_width * 0.42))
			)
		&"infanteria":
			## Escudo redondo al brazo izquierdo y espada en alto a la derecha.
			var shield := CylinderMesh.new()
			shield.top_radius = height * 0.15
			shield.bottom_radius = height * 0.15
			shield.height = 0.045
			shield.radial_segments = 14
			_append(
				st,
				shield,
				Transform3D(
					Basis(Vector3.FORWARD, deg_to_rad(90.0)),
					Vector3(-torso_width * 0.62, chest_y, height * 0.02)
				)
			)
			_limb(
				st,
				Vector3(reach * 0.62, chest_y - torso_height * 0.12, height * 0.03),
				Vector3(reach * 0.78, chest_y + torso_height * 0.50, height * 0.06),
				0.010,
				0.014,
				6
			)
			var guard := BoxMesh.new()
			guard.size = Vector3(torso_width * 0.34, 0.022, 0.03)
			_append(
				st,
				guard,
				Transform3D(
					Basis(),
					Vector3(reach * 0.66, chest_y - torso_height * 0.08, height * 0.03)
				)
			)
		&"arquero":
			## Arco de tres tramos delante y carcaj con flechas a la espalda.
			# El arco llega del muslo a por encima de la cabeza y se abre hacia
			# fuera del cuerpo: visto desde la cámara de RTS, que mira casi desde
			# arriba, un arco pegado al pecho no cambia la silueta y el arquero se
			# confunde con el infante. Medido en `audit_zoom_roles.gd`.
			var bow_bottom := Vector3(reach * 0.86, chest_y - height * 0.34, height * 0.06)
			var bow_mid := Vector3(reach * 1.22, chest_y, height * 0.14)
			var bow_top := Vector3(reach * 0.86, chest_y + height * 0.40, height * 0.06)
			_limb(st, bow_bottom, bow_mid, 0.012, 0.012, 5)
			_limb(st, bow_mid, bow_top, 0.012, 0.012, 5)
			_limb(
				st,
				bow_bottom,
				bow_top,
				0.004,
				0.004,
				3
			)
			_limb(
				st,
				Vector3(-torso_width * 0.30, chest_y - torso_height * 0.10, -torso_width * 0.34),
				Vector3(-torso_width * 0.46, chest_y + torso_height * 0.42, -torso_width * 0.48),
				torso_width * 0.12,
				torso_width * 0.14,
				6
			)
			for arrow: int in 3:
				var offset := float(arrow) * torso_width * 0.06
				_limb(
					st,
					Vector3(
						-torso_width * 0.46 + offset,
						chest_y + torso_height * 0.44,
						-torso_width * 0.48
					),
					Vector3(
						-torso_width * 0.46 + offset,
						chest_y + torso_height * 0.78,
						-torso_width * 0.48
					),
					0.007,
					0.007,
					4
				)
		&"caballeria":
			## Lanza larga en la mano derecha, que sobresale por delante.
			_limb(
				st,
				Vector3(reach * 0.55, chest_y - height * 0.30, -height * 0.16),
				Vector3(reach * 0.55, chest_y + height * 0.18, height * 0.62),
				0.014,
				0.018,
				6
			)
		_:
			## Sin rol reconocido no se añade equipo: manda el de la era.
			var unused := head_radius + head_y
			unused += 0.0


static func _add_cavalry(st: SurfaceTool, height: float, torso_width: float) -> void:
	## Jinete a caballo. El caballo es un cuerpo alargado sobre cuatro patas, con
	## cuello, cabeza y cola, y el jinete va montado encima.
	var length := height * 1.10
	# El lomo sube y el cuerpo engorda: con el lomo bajo y las patas largas el
	# caballo se leía como un animal zancudo y no como un caballo. El cuerpo va
	# recogido, que alargarlo lo convertía en un tronco con patas.
	var body_y := height * 0.56
	var radius := height * 0.175
	_limb(
		st,
		Vector3(0.0, body_y, -length * 0.42),
		Vector3(0.0, body_y + height * 0.02, length * 0.40),
		radius * 0.92,
		radius,
		8
	)
	for side: float in [-1.0, 1.0]:
		for front: float in [-1.0, 1.0]:
			var hip := Vector3(
				radius * 0.62 * side, body_y - radius * 0.20, length * 0.30 * front
			)
			var hoof := Vector3(
				radius * 0.72 * side, 0.0, length * (0.30 * front + 0.04 * front)
			)
			_limb(st, hip, hoof, height * 0.052, height * 0.036, 6)
	## Cuello y cabeza.
	var neck_base := Vector3(0.0, body_y + height * 0.04, length * 0.38)
	var neck_top := Vector3(0.0, body_y + height * 0.34, length * 0.46)
	_limb(st, neck_base, neck_top, height * 0.085, height * 0.12, 8)
	_limb(
		st,
		neck_top,
		Vector3(0.0, body_y + height * 0.24, length * 0.66),
		height * 0.055,
		height * 0.085,
		6
	)
	## Cola.
	_limb(
		st,
		Vector3(0.0, body_y + height * 0.02, -length * 0.42),
		Vector3(0.0, body_y - height * 0.22, -length * 0.54),
		height * 0.035,
		height * 0.018,
		5
	)
	## Jinete: cuerpo humano más pequeño montado sobre el lomo. Se hunde en el
	## caballo hasta la cadera, así que las piernas quedan a los lados del lomo y
	## se lee como alguien montado, no como alguien de pie sobre el animal.
	var rider_height := height * 0.58
	var rider_width := torso_width * 0.86
	var rider := SurfaceTool.new()
	rider.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_body(
		rider,
		rider_height,
		rider_width,
		rider_height * 0.44,
		rider_height * 0.36,
		rider_height * 0.075
	)
	var rider_mesh := rider.commit()
	_append(
		st,
		rider_mesh,
		Transform3D(
			Basis(),
			Vector3(0.0, body_y + radius - rider_height * 0.44, -length * 0.02)
		)
	)


static func _add_siege(st: SurfaceTool, height: float) -> void:
	## Máquina de asedio: bastidor con ruedas, montantes y brazo de lanzar con
	## contrapeso. No hay figura humana, así que la silueta no se parece a nada
	## de lo anterior.
	var deck_y := height * 0.20
	var deck := BoxMesh.new()
	deck.size = Vector3(height * 1.10, height * 0.13, height * 0.55)
	_append(st, deck, Transform3D(Basis(), Vector3(0.0, deck_y, 0.0)))
	for side: float in [-1.0, 1.0]:
		for front: float in [-1.0, 1.0]:
			var wheel := CylinderMesh.new()
			wheel.top_radius = height * 0.17
			wheel.bottom_radius = height * 0.17
			wheel.height = height * 0.07
			wheel.radial_segments = 12
			_append(
				st,
				wheel,
				Transform3D(
					Basis(Vector3.BACK, deg_to_rad(90.0)),
					Vector3(height * 0.56 * side, height * 0.17, height * 0.22 * front)
				)
			)
		## Montantes del bastidor.
		_limb(
			st,
			Vector3(height * 0.14 * side, deck_y, 0.0),
			Vector3(height * 0.09 * side, height * 0.62, 0.0),
			height * 0.030,
			height * 0.038,
			6
		)
	## Brazo de lanzar, inclinado, con cuchara en la punta y contrapeso detrás.
	_limb(
		st,
		Vector3(0.0, height * 0.58, -height * 0.34),
		Vector3(0.0, height * 1.28, height * 0.30),
		height * 0.046,
		height * 0.056,
		6
	)
	var cup := BoxMesh.new()
	cup.size = Vector3(height * 0.22, height * 0.10, height * 0.14)
	_append(st, cup, Transform3D(Basis(), Vector3(0.0, height * 1.30, height * 0.32)))
	## El contrapeso va sobre el extremo bajo del brazo, no colgando debajo de
	## él: si no, se lee como una caja suelta al lado de la máquina.
	var weight := BoxMesh.new()
	weight.size = Vector3(height * 0.24, height * 0.26, height * 0.20)
	_append(
		st,
		weight,
		Transform3D(Basis(), Vector3(0.0, height * 0.54, -height * 0.38))
	)


static func unit_mesh_lod(
	era: int, level: int, civilization: StringName = &"", role: StringName = &""
) -> ArrayMesh:
	## Modelo de unidad con menos detalle para las distancias largas. El nivel 1
	## une las piernas y quita el equipo menudo; el nivel 2 deja solo el volumen
	## del cuerpo y la cabeza. La altura es la misma en los tres niveles.
	var safe_role := normalize_role(role)
	if safe_role == &"caballeria" or safe_role == &"asedio":
		## En estas dos el modelo ES la silueta —caballo y máquina—, así que
		## simplificarlo a un bloque cambiaría lo que se lee a lo lejos. Se
		## mantiene entero en todos los niveles de detalle.
		return unit_mesh(era, civilization, safe_role)
	var safe_level := clampi(level, 0, UNIT_LOD_LEVELS - 1)
	if safe_level == 0:
		return unit_mesh(era, civilization, safe_role)
	var safe_era := clampi(era, 1, 15)
	var shape: Array = UNIT_SHAPES[safe_era]
	var height := unit_height(safe_era)
	var leg_height := height * float(shape[0])
	var torso_width := height * float(shape[1])
	var torso_height := height * float(shape[2])
	var head_radius := height * float(shape[3])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := BoxMesh.new()
	if safe_level == 1:
		body.size = Vector3(torso_width * 0.9, leg_height + torso_height, torso_width * 0.62)
		_append(
			st,
			body,
			Transform3D(Basis(), Vector3(0.0, (leg_height + torso_height) * 0.5, 0.0))
		)
		var head := SphereMesh.new()
		head.radius = head_radius
		head.height = head_radius * 2.2
		head.radial_segments = 4
		head.rings = 2
		_append(
			st,
			head,
			Transform3D(Basis(), Vector3(0.0, leg_height + torso_height + head_radius * 0.9, 0.0))
		)
	else:
		body.size = Vector3(torso_width, leg_height + torso_height, torso_width * 0.62)
		_append(
			st,
			body,
			Transform3D(Basis(), Vector3(0.0, (leg_height + torso_height) * 0.5, 0.0))
		)
		var head_box := BoxMesh.new()
		head_box.size = Vector3(head_radius * 1.8, head_radius * 1.8, head_radius * 1.8)
		_append(
			st,
			head_box,
			Transform3D(Basis(), Vector3(0.0, leg_height + torso_height + head_radius * 0.9, 0.0))
		)
	var target := height
	if ROLE_HEIGHT.has(safe_role):
		target = height * float(ROLE_HEIGHT[safe_role])
	return _scale_to_height(st, target)


static func building_mesh_lod(era: int, level: int) -> ArrayMesh:
	## Edificio simplificado: el nivel 1 quita los añadidos y deja el volumen
	## con la cubierta; el nivel 2 deja un solo bloque del tamaño total.
	var safe_level := clampi(level, 0, UNIT_LOD_LEVELS - 1)
	if safe_level == 0:
		return building_mesh(era)
	var safe_era := clampi(era, 1, 15)
	var shape: Array = BUILDING_SHAPES[safe_era]
	var base_size: float = shape[0]
	var wall_height: float = shape[1]
	var base_height: float = shape[2]
	var roof_height: float = shape[4]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if safe_level == 1:
		var walls := BoxMesh.new()
		walls.size = Vector3(base_size * 0.9, base_height + wall_height, base_size * 0.9)
		_append(
			st,
			walls,
			Transform3D(Basis(), Vector3(0.0, (base_height + wall_height) * 0.5, 0.0))
		)
		var roof := BoxMesh.new()
		roof.size = Vector3(base_size * 0.9, roof_height, base_size * 0.9)
		_append(
			st,
			roof,
			Transform3D(Basis(), Vector3(0.0, base_height + wall_height + roof_height * 0.5, 0.0))
		)
	else:
		var block := BoxMesh.new()
		block.size = Vector3(
			base_size * 0.9, base_height + wall_height + roof_height * 0.6, base_size * 0.9
		)
		_append(
			st,
			block,
			Transform3D(
				Basis(),
				Vector3(0.0, (base_height + wall_height + roof_height * 0.6) * 0.5, 0.0)
			)
		)
	return st.commit()


static func _scale_to_height(st: SurfaceTool, target_height: float) -> ArrayMesh:
	## Escala uniforme de la malla para que su altura medida sea la de la era.
	## Así una era con más equipo no sale más alta por accidente.
	var mesh := st.commit()
	if mesh == null or mesh.get_surface_count() == 0:
		return mesh
	var measured := mesh.get_aabb().size.y
	if measured <= 0.0:
		return mesh
	var factor := target_height / measured
	var out := SurfaceTool.new()
	out.begin(Mesh.PRIMITIVE_TRIANGLES)
	var basis := Basis().scaled(Vector3(factor, factor, factor))
	out.append_from(mesh, 0, Transform3D(basis, Vector3.ZERO))
	return out.commit()


static func _add_unit_gear(
	st: SurfaceTool,
	item: StringName,
	height: float,
	torso_width: float,
	leg_height: float,
	torso_height: float,
	head_radius: float,
	head_y: float
) -> void:
	## Equipo de la unidad. Cada pieza sobresale del cuerpo, que es lo que la
	## prueba de silueta mide: si no sobresale, no distingue nada.
	var chest_y := leg_height + torso_height * 0.6
	match item:
		&"spear":
			var pole := BoxMesh.new()
			pole.size = Vector3(0.035, height * 0.95, 0.035)
			var basis := Basis(Vector3.FORWARD, deg_to_rad(8.0))
			_append(
				st,
				pole,
				Transform3D(basis, Vector3(torso_width * 0.62, height * 0.5, 0.0))
			)
		&"staff":
			var staff := BoxMesh.new()
			staff.size = Vector3(0.03, height * 0.72, 0.03)
			_append(
				st,
				staff,
				Transform3D(Basis(), Vector3(torso_width * 0.95, height * 0.40, 0.0))
			)
			var blade := BoxMesh.new()
			blade.size = Vector3(torso_width * 0.45, 0.05, 0.05)
			_append(
				st,
				blade,
				Transform3D(Basis(), Vector3(torso_width * 0.80, height * 0.74, 0.0))
			)
		&"shield":
			var shield := CylinderMesh.new()
			shield.top_radius = height * 0.16
			shield.bottom_radius = height * 0.16
			shield.height = 0.05
			shield.radial_segments = 12
			var shield_basis := Basis(Vector3.RIGHT, deg_to_rad(90.0))
			_append(
				st,
				shield,
				Transform3D(shield_basis, Vector3(-torso_width * 0.72, chest_y, 0.0))
			)
		&"helmet":
			var helmet := CylinderMesh.new()
			helmet.top_radius = 0.0
			helmet.bottom_radius = head_radius * 1.05
			helmet.height = head_radius * 1.2
			helmet.radial_segments = 8
			_append(
				st,
				helmet,
				Transform3D(Basis(), Vector3(0.0, head_y + head_radius * 0.75, 0.0))
			)
		&"crest":
			var crest := BoxMesh.new()
			crest.size = Vector3(0.04, head_radius * 1.6, head_radius * 1.6)
			_append(
				st,
				crest,
				Transform3D(Basis(), Vector3(0.0, head_y + head_radius * 1.35, 0.0))
			)
		&"brim":
			var brim := CylinderMesh.new()
			brim.top_radius = head_radius * 1.9
			brim.bottom_radius = head_radius * 1.9
			brim.height = 0.03
			brim.radial_segments = 12
			_append(st, brim, Transform3D(Basis(), Vector3(0.0, head_y + head_radius * 0.55, 0.0)))
		&"tall_hat":
			var hat := CylinderMesh.new()
			hat.top_radius = head_radius * 0.7
			hat.bottom_radius = head_radius * 0.9
			hat.height = head_radius * 2.2
			hat.radial_segments = 8
			_append(st, hat, Transform3D(Basis(), Vector3(0.0, head_y + head_radius * 1.5, 0.0)))
		&"rifle":
			var rifle := BoxMesh.new()
			rifle.size = Vector3(height * 0.52, 0.05, 0.05)
			var rifle_basis := Basis(Vector3.BACK, deg_to_rad(-12.0))
			_append(
				st,
				rifle,
				Transform3D(rifle_basis, Vector3(torso_width * 0.35, chest_y, 0.0))
			)
		&"launcher":
			var tube := BoxMesh.new()
			tube.size = Vector3(height * 0.40, height * 0.10, height * 0.10)
			_append(
				st,
				tube,
				Transform3D(Basis(), Vector3(torso_width * 0.55, chest_y + torso_height * 0.25, 0.0))
			)
		&"antenna":
			var antenna := BoxMesh.new()
			antenna.size = Vector3(0.03, height * 0.30, 0.03)
			_append(
				st,
				antenna,
				Transform3D(Basis(), Vector3(torso_width * 0.40, head_y + height * 0.18, 0.0))
			)
		&"drone":
			var drone := BoxMesh.new()
			drone.size = Vector3(height * 0.22, height * 0.09, height * 0.16)
			_append(
				st,
				drone,
				Transform3D(Basis(), Vector3(0.0, head_y + height * 0.26, 0.0))
			)
		&"halo":
			var halo := TorusMesh.new()
			halo.inner_radius = height * 0.12
			halo.outer_radius = height * 0.17
			halo.rings = 12
			halo.ring_segments = 4
			var halo_basis := Basis(Vector3.RIGHT, deg_to_rad(90.0))
			_append(
				st,
				halo,
				Transform3D(halo_basis, Vector3(0.0, head_y + height * 0.22, 0.0))
			)


static func building_mesh(era: int) -> ArrayMesh:
	## Edificio con zócalo, muros y cubierta. La cubierta y los añadidos cambian
	## con la era, y las proporciones también, para que dos eras no se lean como
	## el mismo edificio.
	var safe_era := clampi(era, 1, 15)
	var shape: Array = BUILDING_SHAPES[safe_era]
	var base_size: float = shape[0]
	var wall_height: float = shape[1]
	var base_height: float = shape[2]
	var roof_kind: StringName = shape[3]
	var roof_height: float = shape[4]
	var extras: Array = shape[5]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := BoxMesh.new()
	base.size = Vector3(base_size, base_height, base_size)
	_append(st, base, Transform3D(Basis(), Vector3(0.0, base_height * 0.5, 0.0)))
	var walls := BoxMesh.new()
	walls.size = Vector3(base_size * 0.82, wall_height, base_size * 0.82)
	_append(
		st,
		walls,
		Transform3D(Basis(), Vector3(0.0, base_height + wall_height * 0.5, 0.0))
	)
	var roof_y := base_height + wall_height
	_add_roof(st, roof_kind, base_size, roof_y, roof_height, wall_height)
	for item: StringName in extras:
		_add_building_extra(
			st, item, base_size, wall_height, base_height, roof_y, roof_height
		)
	return st.commit()


static func _add_roof(
	st: SurfaceTool,
	kind: StringName,
	base_size: float,
	roof_y: float,
	roof_height: float,
	wall_height: float
) -> void:
	## Cubierta según la era. La forma cambia de verdad: pirámide, tejado a dos
	## aguas, cúpula, aguja, azotea, dientes de sierra o escalonada.
	match kind:
		&"pyramid":
			var pyramid := CylinderMesh.new()
			pyramid.top_radius = 0.0
			pyramid.bottom_radius = base_size * 0.66
			pyramid.height = roof_height
			pyramid.radial_segments = 4
			var turn := Basis(Vector3.UP, deg_to_rad(45.0))
			_append(
				st,
				pyramid,
				Transform3D(turn, Vector3(0.0, roof_y + roof_height * 0.5, 0.0))
			)
		&"gable":
			var gable := PrismMesh.new()
			gable.size = Vector3(base_size * 0.92, roof_height, base_size * 0.92)
			_append(
				st,
				gable,
				Transform3D(Basis(), Vector3(0.0, roof_y + roof_height * 0.5, 0.0))
			)
		&"flat":
			var parapet := BoxMesh.new()
			parapet.size = Vector3(base_size * 0.88, roof_height, base_size * 0.88)
			_append(
				st,
				parapet,
				Transform3D(Basis(), Vector3(0.0, roof_y + roof_height * 0.5, 0.0))
			)
		&"dome":
			var dome := SphereMesh.new()
			dome.radius = base_size * 0.44
			dome.height = roof_height * 1.9
			dome.radial_segments = 12
			dome.rings = 6
			_append(
				st,
				dome,
				Transform3D(Basis(), Vector3(0.0, roof_y + roof_height * 0.30, 0.0))
			)
		&"spire":
			var spire := CylinderMesh.new()
			spire.top_radius = 0.0
			spire.bottom_radius = base_size * 0.30
			spire.height = roof_height
			spire.radial_segments = 8
			_append(
				st,
				spire,
				Transform3D(Basis(), Vector3(0.0, roof_y + roof_height * 0.5, 0.0))
			)
		&"stepped":
			for step: int in 3:
				var slab := BoxMesh.new()
				var shrink := 1.0 - 0.22 * float(step)
				slab.size = Vector3(
					base_size * 0.86 * shrink, roof_height / 3.0, base_size * 0.86 * shrink
				)
				_append(
					st,
					slab,
					Transform3D(
						Basis(),
						Vector3(0.0, roof_y + roof_height * (float(step) + 0.5) / 3.0, 0.0)
					)
				)
		&"sawtooth":
			for tooth: int in 3:
				var tooth_mesh := PrismMesh.new()
				tooth_mesh.size = Vector3(base_size * 0.28, roof_height, base_size * 0.8)
				_append(
					st,
					tooth_mesh,
					Transform3D(
						Basis(),
						Vector3(
							-base_size * 0.30 + base_size * 0.30 * float(tooth),
							roof_y + roof_height * 0.5,
							0.0
						)
					)
				)


static func _add_building_extra(
	st: SurfaceTool,
	item: StringName,
	base_size: float,
	wall_height: float,
	base_height: float,
	roof_y: float,
	roof_height: float
) -> void:
	## Añadidos que también se leen en la silueta: chimenea, torres, antena,
	## paneles solares, columnas y contrafuertes.
	match item:
		&"chimney":
			var chimney := BoxMesh.new()
			chimney.size = Vector3(0.14, roof_height * 0.9, 0.14)
			_append(
				st,
				chimney,
				Transform3D(
					Basis(),
					Vector3(base_size * 0.28, roof_y + roof_height * 1.05, 0.0)
				)
			)
		&"tower_l":
			var tower := BoxMesh.new()
			tower.size = Vector3(0.24, wall_height * 0.85, 0.24)
			_append(
				st,
				tower,
				Transform3D(
					Basis(),
					Vector3(-base_size * 0.46, base_height + wall_height * 0.60, 0.0)
				)
			)
		&"tower_r":
			var tower := BoxMesh.new()
			tower.size = Vector3(0.24, wall_height * 0.85, 0.24)
			_append(
				st,
				tower,
				Transform3D(
					Basis(),
					Vector3(base_size * 0.46, base_height + wall_height * 0.60, 0.0)
				)
			)
		&"antenna":
			var antenna := BoxMesh.new()
			antenna.size = Vector3(0.04, roof_height * 1.2, 0.04)
			_append(
				st,
				antenna,
				Transform3D(Basis(), Vector3(0.0, roof_y + roof_height * 0.9, 0.0))
			)
		&"solar":
			var panel := BoxMesh.new()
			panel.size = Vector3(base_size * 0.55, 0.05, base_size * 0.42)
			var tilt := Basis(Vector3.RIGHT, deg_to_rad(18.0))
			_append(
				st,
				panel,
				Transform3D(tilt, Vector3(0.0, roof_y + roof_height * 1.1, 0.0))
			)
		&"columns":
			for side: int in [-1, 1]:
				var column := BoxMesh.new()
				column.size = Vector3(0.09, wall_height, 0.09)
				_append(
					st,
					column,
					Transform3D(
						Basis(),
						Vector3(
							float(side) * base_size * 0.46,
							base_height + wall_height * 0.5,
							0.0
						)
					)
				)
		&"buttress":
			for side: int in [-1, 1]:
				var buttress := BoxMesh.new()
				buttress.size = Vector3(0.18, wall_height * 0.8, 0.30)
				var lean := Basis(Vector3.BACK, deg_to_rad(18.0 * float(side)))
				_append(
					st,
					buttress,
					Transform3D(
						lean,
						Vector3(
							float(side) * base_size * 0.5,
							base_height + wall_height * 0.4,
							0.0
						)
					)
				)


static func resource_mesh(kind: StringName) -> ArrayMesh:
	## Nodos de recurso: una columna según el recurso, con distinto remate para
	## que madera, piedra y oro se distingan por forma y no solo por color.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.22
	trunk.bottom_radius = 0.32
	trunk.height = 1.0
	trunk.radial_segments = 8
	_append(st, trunk, Transform3D(Basis(), Vector3(0.0, 0.5, 0.0)))
	var cap := SphereMesh.new()
	cap.radius = 0.34 if kind == &"wood" else 0.28
	cap.height = 0.7 if kind == &"wood" else 0.5
	cap.radial_segments = 8
	cap.rings = 4
	_append(st, cap, Transform3D(Basis(), Vector3(0.0, 1.05, 0.0)))
	return st.commit()


## Columnas y filas del paño del banderín. Con una sola cara de cuatro esquinas
## el shader no tendría dónde doblar la tela y la bandera saldría rígida como un
## cartel: el ondeo necesita vértices de sobra.
const PENNANT_COLUMNS := 12
const PENNANT_ROWS := 4


static func pennant_mesh(length: float, height: float) -> ArrayMesh:
	## Paño del banderín: rectángulo subdividido que se afila un poco hacia la
	## punta. Va tumbado sobre su eje X, con el asta en el origen, y el ancho del
	## paño a lo largo de X, que es lo que lee el shader para ondearlo.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns := PENNANT_COLUMNS
	var rows := PENNANT_ROWS
	for i in columns:
		for j in rows:
			var t0 := float(i) / float(columns)
			var t1 := float(i + 1) / float(columns)
			var v0 := float(j) / float(rows)
			var v1 := float(j + 1) / float(rows)
			var a := _pennant_point(length, height, t0, v0)
			var b := _pennant_point(length, height, t0, v1)
			var c := _pennant_point(length, height, t1, v0)
			var d := _pennant_point(length, height, t1, v1)
			_pennant_vertex(st, a, Vector2(t0, v0))
			_pennant_vertex(st, c, Vector2(t1, v0))
			_pennant_vertex(st, b, Vector2(t0, v1))
			_pennant_vertex(st, b, Vector2(t0, v1))
			_pennant_vertex(st, c, Vector2(t1, v0))
			_pennant_vertex(st, d, Vector2(t1, v1))
	st.index()
	st.generate_normals()
	return st.commit()


static func _pennant_point(length: float, height: float, t: float, v: float) -> Vector3:
	var half := height * 0.5 * lerpf(1.0, 0.86, t)
	return Vector3(length * t, lerpf(-half, half, v), 0.0)


static func _pennant_vertex(st: SurfaceTool, point: Vector3, uv: Vector2) -> void:
	st.set_uv(uv)
	st.add_vertex(point)


static func scenery_mesh(kind: StringName) -> ArrayMesh:
	## Decoración del terreno. Son mallas mínimas porque se dibujan por miles con
	## MultiMesh, pero con forma: la hierba son hojas afiladas que se abren desde
	## la base y el árbol tiene tronco y copa de tres pisos, no un palo.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		&"grass":
			## Cinco hojas que salen del mismo punto y se abren en abanico. Cada
			## hoja es un cilindro que se afila hasta casi nada en la punta.
			for blade: int in 6:
				var angle := TAU * float(blade) / 6.0
				var lean := 0.18 + 0.05 * float(blade % 2)
				var base := Vector3(cos(angle) * 0.012, 0.0, sin(angle) * 0.012)
				var tip := Vector3(
					cos(angle) * lean, 0.28 - 0.03 * float(blade % 3), sin(angle) * lean
				)
				_limb(st, base, tip, 0.003, 0.021, 4)
		&"tree":
			## Tronco que se afina y copa de tres conos decrecientes: se lee como
			## árbol a cualquier distancia y proyecta sombra de árbol.
			_limb(st, Vector3.ZERO, Vector3(0.0, 1.15, 0.0), 0.045, 0.085, 6)
			for layer: int in 3:
				var radius := 0.52 - 0.11 * float(layer)
				var cone := CylinderMesh.new()
				cone.top_radius = 0.0
				cone.bottom_radius = radius
				cone.height = 0.62
				cone.radial_segments = 8
				_append(
					st,
					cone,
					Transform3D(Basis(), Vector3(0.0, 0.95 + 0.34 * float(layer), 0.0))
				)
			var skirt := CylinderMesh.new()
			skirt.top_radius = 0.34
			skirt.bottom_radius = 0.16
			skirt.height = 0.22
			skirt.radial_segments = 8
			_append(st, skirt, Transform3D(Basis(), Vector3(0.0, 0.86, 0.0)))
		&"rock":
			## Piedra achatada y algo irregular: dos esferas aplastadas.
			var rock := SphereMesh.new()
			rock.radius = 0.20
			rock.height = 0.26
			rock.radial_segments = 7
			rock.rings = 4
			_append(st, rock, Transform3D(Basis(), Vector3(0.0, 0.09, 0.0)))
			var chip := SphereMesh.new()
			chip.radius = 0.11
			chip.height = 0.14
			chip.radial_segments = 6
			chip.rings = 3
			_append(st, chip, Transform3D(Basis(), Vector3(0.16, 0.05, 0.08)))
		_:
			var pebble := SphereMesh.new()
			pebble.radius = 0.16
			pebble.height = 0.20
			pebble.radial_segments = 6
			pebble.rings = 3
			_append(st, pebble, Transform3D(Basis(), Vector3(0.0, 0.07, 0.0)))
	return st.commit()


static func material(
	era: int, civilization: StringName, building: bool = false, wear: float = 0.0
) -> StandardMaterial3D:
	## Material real con los valores de la paleta: color de unidad o edificio,
	## metal y rugosidad de la era, y una textura procedural como albedo.
	var style := ArtPalette.style(era)
	var result := StandardMaterial3D.new()
	result.albedo_color = (
		ArtPalette.building_albedo(era, civilization)
		if building
		else ArtPalette.unit_albedo(era, civilization)
	)
	result.metallic = float(style[&"metal"])
	result.roughness = float(style[&"roughness"])
	# Juego PBR completo generado por código: albedo con detalle, normal para que
	# la luz revele la superficie, rugosidad por píxel y oclusión de contacto.
	# Antes solo había albedo, así que todo se veía plano bajo cualquier luz.
	var maps := MaterialLibrary.era_texture_set(era)
	result.albedo_texture = maps[&"albedo"] as Texture2D
	result.normal_enabled = true
	result.normal_texture = maps[&"normal"] as Texture2D
	result.normal_scale = 0.9
	result.roughness_texture = maps[&"roughness"] as Texture2D
	result.ao_enabled = true
	result.ao_texture = maps[&"ao"] as Texture2D
	result.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	result.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	## Desgaste por instancia: cada unidad sale con su propio grado de suciedad,
	## sacado de un hash estable de su identificador. Sin esto todas las unidades
	## de un mismo bando son clones exactos y el ejército se lee como un patrón.
	if wear > 0.0:
		var amount := clampf(wear, 0.0, 1.0)
		var dirt := Color(0.40, 0.36, 0.30)
		result.albedo_color = result.albedo_color.lerp(dirt, 0.24 * amount)
		result.roughness = clampf(result.roughness + 0.18 * amount, 0.0, 1.0)
		result.metallic = clampf(result.metallic * (1.0 - 0.25 * amount), 0.0, 1.0)
	return result


static func texture(era: int) -> ImageTexture:
	## Albedo de la era: el detalle del material generado por `MaterialLibrary`,
	## con resolución de 512 px, mipmaps y los mismos píxeles deterministas que el
	## resto del juego. El color lo pone la civilización al multiplicar el albedo.
	return MaterialLibrary.era_texture_set(era, TEXTURE_SIZE)[&"albedo"] as ImageTexture


static func metrics(mesh: Mesh) -> Dictionary:
	## Medición real de una malla: superficies, vértices, triángulos y caja
	## envolvente. Es lo que usan las pruebas y la auditoría de silueta.
	if mesh == null:
		return {&"surfaces": 0, &"vertices": 0, &"triangles": 0, &"size": Vector3.ZERO}
	var vertices := 0
	var triangles := 0
	for surface: int in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		vertices += points.size()
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if indices.size() > 0:
			triangles += indices.size() / 3
		else:
			triangles += points.size() / 3
	var aabb := mesh.get_aabb()
	return {
		&"surfaces": mesh.get_surface_count(),
		&"vertices": vertices,
		&"triangles": triangles,
		&"size": aabb.size,
	}


static func unit_height(era: int) -> float:
	return UNIT_BASE_HEIGHT + UNIT_HEIGHT_PER_ERA * float(clampi(era, 1, 15) - 1)


## Roles que se montan por piezas: cada pieza tiene su eje de giro, así que se
## puede animar de verdad. Los tres roles de a pie llevan cuerpo humano
## articulado; el jinete lleva caballo con cuatro patas y jinete encima; y la
## máquina de asedio lleva ruedas que giran y brazo que lanza.
const RIG_ROLES: Array[StringName] = [
	&"civil", &"infanteria", &"arquero", &"caballeria", &"asedio"
]


static func has_rig(role: StringName) -> bool:
	return normalize_role(role) in RIG_ROLES


## Cuerpo articulado de cualquier rol, en piezas con su jerarquía. Cada pieza
## trae su malla —ya desplazada para que el origen caiga en su articulación—, el
## nombre de la pieza de la que cuelga y su posición. Con eso la vista monta el
## cuerpo sin saber qué animal o máquina está montando.
static func rig_body(era: int, civilization: StringName, role: StringName) -> Dictionary:
	var safe_role := normalize_role(role)
	if not has_rig(safe_role):
		return {}
	match safe_role:
		&"caballeria":
			return _rig_cavalry(era)
		&"asedio":
			return _rig_siege(era)
	return _rig_humanoid(era, civilization, safe_role)


static func _rig_humanoid(era: int, civilization: StringName, role: StringName) -> Dictionary:
	## El cuerpo de a pie ya estaba resuelto en `rig_parts`; aquí solo se le pone
	## jerarquía: el torso y las piernas cuelgan de la raíz, y la cabeza y los
	## brazos del torso, para que al inclinarse el cuerpo la acompañen.
	var parts := rig_parts(era, civilization, role)
	var list: Array[Dictionary] = [
		_rig_entry(&"torso", parts[&"torso"], &"", Vector3(0.0, float(parts[&"hip_height"]), 0.0)),
		_rig_entry(&"head", parts[&"head"], &"torso", Vector3(0.0, float(parts[&"shoulder_offset"]), 0.0)),
		_rig_entry(
			&"arm_left",
			parts[&"arm_left"],
			&"torso",
			Vector3(-float(parts[&"arm_offset"]), float(parts[&"arm_height"]), 0.0)
		),
		_rig_entry(
			&"arm_right",
			parts[&"arm_right"],
			&"torso",
			Vector3(float(parts[&"arm_offset"]), float(parts[&"arm_height"]), 0.0)
		),
		_rig_entry(
			&"leg_left",
			parts[&"leg_left"],
			&"",
			Vector3(-float(parts[&"leg_offset"]), float(parts[&"leg_pivot"]), 0.0)
		),
		_rig_entry(
			&"leg_right",
			parts[&"leg_right"],
			&"",
			Vector3(float(parts[&"leg_offset"]), float(parts[&"leg_pivot"]), 0.0)
		),
	]
	return {&"scale": float(parts[&"scale"]), &"parts": list}


static func _rig_entry(name: StringName, mesh: Mesh, parent: StringName, position: Vector3) -> Dictionary:
	return {&"name": name, &"mesh": mesh, &"parent": parent, &"position": position}


static func _rig_cavalry(era: int) -> Dictionary:
	## Caballo y jinete por separado: el lomo pivota para mecer el galope, las
	## cuatro patas cuelgan de su cadera para poder alternar, y el jinete pivota
	## en la silla para inclinarse. Un jinete de una pieza no podría hacer nada
	## de eso.
	var safe_era := clampi(era, 1, 15)
	var height := unit_height(safe_era)
	var shape: Array = UNIT_SHAPES[safe_era]
	var torso_width := height * float(shape[1])
	var length := height * 1.10
	var body_y := height * 0.56
	var radius := height * 0.175
	var horse := SurfaceTool.new()
	horse.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb(
		horse,
		Vector3(0.0, body_y, -length * 0.42),
		Vector3(0.0, body_y + height * 0.02, length * 0.40),
		radius * 0.92,
		radius,
		8
	)
	var neck_base := Vector3(0.0, body_y + height * 0.04, length * 0.38)
	var neck_top := Vector3(0.0, body_y + height * 0.34, length * 0.46)
	_limb(horse, neck_base, neck_top, height * 0.085, height * 0.12, 8)
	_limb(
		horse,
		neck_top,
		Vector3(0.0, body_y + height * 0.24, length * 0.66),
		height * 0.055,
		height * 0.085,
		6
	)
	_limb(
		horse,
		Vector3(0.0, body_y + height * 0.02, -length * 0.42),
		Vector3(0.0, body_y - height * 0.22, -length * 0.54),
		height * 0.035,
		height * 0.018,
		5
	)
	var list: Array[Dictionary] = [
		_rig_entry(
			&"horse",
			_shift_mesh(horse.commit(), Vector3(0.0, -body_y, 0.0)),
			&"",
			Vector3(0.0, body_y, 0.0)
		)
	]
	for side: float in [-1.0, 1.0]:
		for front: float in [-1.0, 1.0]:
			var hip := Vector3(radius * 0.62 * side, body_y - radius * 0.20, length * 0.30 * front)
			var hoof := Vector3(radius * 0.72 * side, 0.0, length * 0.34 * front)
			var leg := SurfaceTool.new()
			leg.begin(Mesh.PRIMITIVE_TRIANGLES)
			_limb(leg, hip, hoof, height * 0.052, height * 0.036, 6)
			var leg_name := &"leg_front_left" if front > 0.0 and side < 0.0 else &""
			if front > 0.0 and side > 0.0:
				leg_name = &"leg_front_right"
			elif front < 0.0 and side < 0.0:
				leg_name = &"leg_back_left"
			elif front < 0.0 and side > 0.0:
				leg_name = &"leg_back_right"
			list.append(_rig_entry(leg_name, _shift_mesh(leg.commit(), -hip), &"", hip))
	var rider_height := height * 0.58
	var rider_width := torso_width * 0.86
	var rider := SurfaceTool.new()
	rider.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_body(
		rider,
		rider_height,
		rider_width,
		rider_height * 0.44,
		rider_height * 0.36,
		rider_height * 0.075
	)
	list.append(
		_rig_entry(
			&"rider",
			_shift_mesh(rider.commit(), Vector3(0.0, -rider_height * 0.44, 0.0)),
			&"",
			Vector3(0.0, body_y + radius, -length * 0.02)
		)
	)
	var target := height * float(ROLE_HEIGHT[&"caballeria"])
	return {&"scale": _rig_scale(list, target), &"parts": list}


static func _rig_siege(era: int) -> Dictionary:
	## Máquina por partes: bastidor fijo, las dos ruedas de cada lado —que giran
	## sobre su eje— y el brazo de lanzar con su contrapeso, que pivota en la
	## base para poder echarse atrás y descargar.
	var safe_era := clampi(era, 1, 15)
	var height := unit_height(safe_era)
	var deck_y := height * 0.20
	var base := SurfaceTool.new()
	base.begin(Mesh.PRIMITIVE_TRIANGLES)
	var deck := BoxMesh.new()
	deck.size = Vector3(height * 1.10, height * 0.13, height * 0.55)
	_append(base, deck, Transform3D(Basis(), Vector3(0.0, deck_y, 0.0)))
	for side: float in [-1.0, 1.0]:
		_limb(
			base,
			Vector3(height * 0.14 * side, deck_y, 0.0),
			Vector3(height * 0.09 * side, height * 0.62, 0.0),
			height * 0.030,
			height * 0.038,
			6
		)
	var list: Array[Dictionary] = [
		_rig_entry(&"base", base.commit(), &"", Vector3.ZERO)
	]
	for side: float in [-1.0, 1.0]:
		var wheels := SurfaceTool.new()
		wheels.begin(Mesh.PRIMITIVE_TRIANGLES)
		for front: float in [-1.0, 1.0]:
			var wheel := CylinderMesh.new()
			wheel.top_radius = height * 0.17
			wheel.bottom_radius = height * 0.17
			wheel.height = height * 0.07
			wheel.radial_segments = 12
			_append(
				wheels,
				wheel,
				Transform3D(
					Basis(Vector3.BACK, deg_to_rad(90.0)),
					Vector3(height * 0.56 * side, height * 0.17, height * 0.22 * front)
				)
			)
		var axle := Vector3(height * 0.56 * side, height * 0.17, 0.0)
		var wheel_name := &"wheel_left" if side < 0.0 else &"wheel_right"
		list.append(_rig_entry(wheel_name, _shift_mesh(wheels.commit(), -axle), &"", axle))
	var arm := SurfaceTool.new()
	arm.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb(
		arm,
		Vector3(0.0, height * 0.58, -height * 0.34),
		Vector3(0.0, height * 1.28, height * 0.30),
		height * 0.046,
		height * 0.056,
		6
	)
	var cup := BoxMesh.new()
	cup.size = Vector3(height * 0.22, height * 0.10, height * 0.14)
	_append(arm, cup, Transform3D(Basis(), Vector3(0.0, height * 1.30, height * 0.32)))
	## El contrapeso va sobre el extremo bajo del brazo, no colgando debajo de
	## él: si no, se lee como una caja suelta al lado de la máquina.
	var weight := BoxMesh.new()
	weight.size = Vector3(height * 0.24, height * 0.26, height * 0.20)
	_append(arm, weight, Transform3D(Basis(), Vector3(0.0, height * 0.54, -height * 0.38)))
	var pivot := Vector3(0.0, height * 0.58, -height * 0.34)
	list.append(_rig_entry(&"arm", _shift_mesh(arm.commit(), -pivot), &"", pivot))
	var target := height * float(ROLE_HEIGHT[&"asedio"])
	return {&"scale": _rig_scale(list, target), &"parts": list}


static func _rig_scale(parts: Array[Dictionary], target_height: float) -> float:
	## Factor de escala que deja el cuerpo montado a la altura del rol. Se mide
	## la pieza que más sube —contando lo que sobresale de su eje— y se ajusta a
	## la altura objetivo, igual que hace el modelo de una pieza.
	var top := 0.0
	for part: Dictionary in parts:
		var mesh := part[&"mesh"] as Mesh
		if mesh == null:
			continue
		top = maxf(top, (part[&"position"] as Vector3).y + mesh.get_aabb().end.y)
	if top <= 0.0:
		return 1.0
	return target_height / top


static func rig_parts(era: int, civilization: StringName, role: StringName) -> Dictionary:
	## Cuerpo humano dividido por articulaciones, con cada pieza pivotada en su
	## eje: la pierna gira en la cadera, el brazo en el hombro y la cabeza en el
	## cuello. Las piezas salen en coordenadas absolutas y se desplazan para que
	## el origen de cada una caiga en su articulación; así la vista solo tiene
	## que girar el nodo y la extremidad pivota donde debe.
	var safe_era := clampi(era, 1, 15)
	var shape: Array = UNIT_SHAPES[safe_era]
	var base_height := unit_height(safe_era)
	var leg_height := base_height * float(shape[0])
	var torso_width := base_height * float(shape[1])
	var torso_height := base_height * float(shape[2])
	var head_radius := base_height * float(shape[3]) * 0.42
	var half := torso_width * 0.5
	var hip_y := leg_height * 0.98
	var shoulder_y := leg_height + torso_height
	var safe_role := normalize_role(role)
	var head_y := shoulder_y + base_height * 0.022 + head_radius * 0.95
	## Torso con el equipo del rol encima: la lanza, el escudo y el arco van en
	## el cuerpo, así que acompañan al torso cuando se inclina al caminar.
	var torso_surface := SurfaceTool.new()
	torso_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rig_torso(torso_surface, base_height, torso_width, leg_height, torso_height)
	if safe_role == &"":
		for item: StringName in shape[4]:
			_add_unit_gear(
				torso_surface,
				item,
				base_height,
				torso_width,
				leg_height,
				torso_height,
				head_radius,
				head_y
			)
	else:
		_add_role_gear(
			torso_surface,
			safe_role,
			base_height,
			torso_width,
			leg_height,
			torso_height,
			head_radius,
			head_y
		)
	var head_surface := SurfaceTool.new()
	head_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rig_head(head_surface, base_height, torso_height, head_radius, shoulder_y)
	var arm_x := half * 0.86
	var arm_y := shoulder_y - torso_height * 0.14
	var arm_surfaces := {}
	var leg_surfaces := {}
	for side: float in [-1.0, 1.0]:
		var arm_surface := SurfaceTool.new()
		arm_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_rig_arm(arm_surface, base_height, torso_width, torso_height, shoulder_y, side)
		arm_surfaces[side] = arm_surface
		var leg_surface := SurfaceTool.new()
		leg_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_rig_leg(leg_surface, base_height, torso_width, leg_height, side)
		leg_surfaces[side] = leg_surface
	## La escala deja la figura a la altura del rol, igual que la malla de una
	## pieza, para que el cambio de modelo no cambie el tamaño en el mapa.
	var target_height := base_height
	if ROLE_HEIGHT.has(safe_role):
		target_height = base_height * float(ROLE_HEIGHT[safe_role])
	var measured := head_y + head_radius
	var factor := target_height / measured if measured > 0.0 else 1.0
	return {
		&"torso": _shift_mesh(torso_surface.commit(), Vector3(0.0, -hip_y, 0.0)),
		&"head": _shift_mesh(head_surface.commit(), Vector3(0.0, -shoulder_y, 0.0)),
		&"arm_left": _shift_mesh(arm_surfaces[-1.0].commit(), Vector3(arm_x, -arm_y, 0.0)),
		&"arm_right": _shift_mesh(arm_surfaces[1.0].commit(), Vector3(-arm_x, -arm_y, 0.0)),
		&"leg_left": _shift_mesh(leg_surfaces[-1.0].commit(), Vector3(half * 0.42, -hip_y * 0.98, 0.0)),
		&"leg_right": _shift_mesh(leg_surfaces[1.0].commit(), Vector3(-half * 0.42, -hip_y * 0.98, 0.0)),
		&"hip_height": hip_y,
		&"leg_pivot": hip_y * 0.98,
		&"leg_offset": half * 0.42,
		&"shoulder_offset": torso_height,
		&"arm_offset": arm_x,
		&"arm_height": torso_height * 0.86,
		&"scale": factor,
	}


static func _rig_torso(
	st: SurfaceTool, height: float, torso_width: float, leg_height: float, torso_height: float
) -> void:
	## Cadera, cintura y pecho, más la barra de los hombros. Sin piernas, sin
	## brazos y sin cabeza: esas van en sus propias piezas.
	var hip_y := leg_height
	var shoulder_y := leg_height + torso_height
	var half := torso_width * 0.5
	_limb(
		st,
		Vector3(0.0, hip_y * 0.92, 0.0),
		Vector3(0.0, hip_y * 1.10, 0.0),
		torso_width * 0.30,
		torso_width * 0.34,
		8
	)
	_limb(
		st,
		Vector3(0.0, hip_y * 1.05, 0.0),
		Vector3(0.0, shoulder_y - torso_height * 0.06, 0.0),
		torso_width * 0.46,
		torso_width * 0.29,
		8
	)
	_limb(
		st,
		Vector3(-half * 0.90, shoulder_y - torso_height * 0.14, 0.0),
		Vector3(half * 0.90, shoulder_y - torso_height * 0.14, 0.0),
		torso_width * 0.14,
		torso_width * 0.14,
		8
	)


static func _rig_head(
	st: SurfaceTool, height: float, torso_height: float, head_radius: float, shoulder_y: float
) -> void:
	## Cuello y cabeza, anclados en la base del cuello.
	var neck_top := shoulder_y + height * 0.022
	_limb(
		st,
		Vector3(0.0, shoulder_y - torso_height * 0.04, 0.0),
		Vector3(0.0, neck_top, 0.0),
		head_radius * 0.52,
		head_radius * 0.64,
		6
	)
	var head := SphereMesh.new()
	head.radius = head_radius
	head.height = head_radius * 2.05
	head.radial_segments = 10
	head.rings = 6
	_append(st, head, Transform3D(Basis(), Vector3(0.0, neck_top + head_radius * 0.95, 0.0)))


static func _rig_arm(
	st: SurfaceTool,
	height: float,
	torso_width: float,
	torso_height: float,
	shoulder_y: float,
	side: float
) -> void:
	## Brazo entero con codo, colgando del hombro: el hombro es el eje de giro.
	var half := torso_width * 0.5
	var shoulder := Vector3(half * 0.86 * side, shoulder_y - torso_height * 0.14, 0.0)
	var elbow := Vector3(half * 1.00 * side, shoulder_y - torso_height * 0.62, height * 0.02)
	var hand := Vector3(half * 0.98 * side, shoulder_y - torso_height * 1.05, height * 0.03)
	_limb(st, shoulder, elbow, torso_width * 0.17, torso_width * 0.14)
	_limb(st, elbow, hand, torso_width * 0.14, torso_width * 0.12)


static func _rig_leg(
	st: SurfaceTool, height: float, torso_width: float, leg_height: float, side: float
) -> void:
	## Pierna entera con rodilla y pie: la cadera es el eje de giro, así que el
	## pie describe el arco del paso cuando la pierna gira.
	var half := torso_width * 0.5
	var hip_y := leg_height
	var hip := Vector3(half * 0.42 * side, hip_y * 0.98, 0.0)
	var knee := Vector3(half * 0.48 * side, hip_y * 0.52, height * 0.012)
	var ankle := Vector3(half * 0.46 * side, height * 0.048, 0.0)
	_limb(st, hip, knee, torso_width * 0.15, torso_width * 0.11)
	_limb(st, knee, ankle, torso_width * 0.11, torso_width * 0.08)
	var foot := BoxMesh.new()
	foot.size = Vector3(torso_width * 0.30, height * 0.048, height * 0.11)
	_append(st, foot, Transform3D(Basis(), Vector3(ankle.x, height * 0.024, height * 0.035)))


static func _shift_mesh(mesh: Mesh, offset: Vector3) -> ArrayMesh:
	## Mueve una malla para que su origen caiga en la articulación. Sin esto la
	## extremidad giraría alrededor del centro del cuerpo y no del hombro o de la
	## cadera.
	if mesh == null or mesh.get_surface_count() == 0:
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append(st, mesh, Transform3D(Basis(), offset))
	return st.commit()


static func _append(st: SurfaceTool, mesh: Mesh, transform: Transform3D) -> void:
	st.append_from(mesh, 0, transform)


static func _hash(a: int, b: int) -> int:
	var h := (a * 374761393 + b * 668265263) & 0x7FFFFFFF
	h = (h ^ (h >> 13)) * 1274126177
	return h & 0x7FFFFFFF
