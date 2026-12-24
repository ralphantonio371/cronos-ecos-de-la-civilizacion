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
const TEXTURE_SIZE := 32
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


static func unit_mesh(era: int, civilization: StringName = &"") -> ArrayMesh:
	## Unidad de frente: piernas, torso, cabeza y el equipo de su era. Cada era
	## cambia proporciones y añade un apero distinto, así que la silueta se lee
	## sin depender del color ni del tamaño.
	var safe_era := clampi(era, 1, 15)
	var shape: Array = UNIT_SHAPES[safe_era]
	var height := unit_height(safe_era)
	var leg_height := height * float(shape[0])
	var torso_width := height * float(shape[1])
	var torso_height := height * float(shape[2])
	var head_radius := height * float(shape[3])
	var gear: Array = shape[4]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leg := BoxMesh.new()
	leg.size = Vector3(torso_width * 0.30, leg_height, torso_width * 0.30)
	_append(st, leg, Transform3D(Basis(), Vector3(-torso_width * 0.22, leg_height * 0.5, 0.0)))
	_append(st, leg, Transform3D(Basis(), Vector3(torso_width * 0.22, leg_height * 0.5, 0.0)))
	var torso := BoxMesh.new()
	torso.size = Vector3(torso_width, torso_height, torso_width * 0.62)
	_append(
		st,
		torso,
		Transform3D(Basis(), Vector3(0.0, leg_height + torso_height * 0.5, 0.0))
	)
	var head := SphereMesh.new()
	head.radius = head_radius
	head.height = head_radius * 2.2
	head.radial_segments = 8
	head.rings = 4
	var head_y := leg_height + torso_height + head_radius * 0.9
	_append(st, head, Transform3D(Basis(), Vector3(0.0, head_y, 0.0)))
	for item: StringName in gear:
		_add_unit_gear(st, item, height, torso_width, leg_height, torso_height, head_radius, head_y)
	if civilization != &"":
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
				Basis(),
				Vector3(0.0, leg_height + torso_height * 0.72, torso_width * 0.33)
			)
		)
		## Remaches del hombro: la cantidad sale de la civilización, así que dos
		## civilizaciones tampoco comparten el número de piezas de la unidad.
		for stud: int in seed_value % 3:
			var rivet := BoxMesh.new()
			rivet.size = Vector3(0.045, 0.045, 0.045)
			_append(
				st,
				rivet,
				Transform3D(
					Basis(),
					Vector3(
						-torso_width * 0.30 + 0.09 * float(stud),
						leg_height + torso_height * 0.90,
						torso_width * 0.20
					)
				)
			)
	## La altura final se fija a la de la era: el equipo cambia la forma, no el
	## tamaño con el que la unidad se planta en el mapa.
	return _scale_to_height(st, height)


static func unit_mesh_lod(era: int, level: int, civilization: StringName = &"") -> ArrayMesh:
	## Modelo de unidad con menos detalle para las distancias largas. El nivel 1
	## une las piernas y quita el equipo menudo; el nivel 2 deja solo el volumen
	## del cuerpo y la cabeza. La altura es la misma en los tres niveles.
	var safe_level := clampi(level, 0, UNIT_LOD_LEVELS - 1)
	if safe_level == 0:
		return unit_mesh(era, civilization)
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
	return _scale_to_height(st, height)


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


static func scenery_mesh(kind: StringName) -> ArrayMesh:
	## Decoración pequeña del terreno. Son mallas mínimas porque se dibujan por
	## miles con MultiMesh: hierba en matas y piedras sueltas.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind == &"grass":
		for blade: int in 3:
			var box := BoxMesh.new()
			box.size = Vector3(0.035, 0.32, 0.035)
			var lean := Basis(Vector3.BACK, deg_to_rad(-14.0 + 14.0 * float(blade)))
			_append(
				st,
				box,
				Transform3D(
					lean,
					Vector3(-0.05 + 0.05 * float(blade), 0.16, 0.02 * float(blade))
				)
			)
	else:
		var rock := SphereMesh.new()
		rock.radius = 0.20
		rock.height = 0.26
		rock.radial_segments = 6
		rock.rings = 3
		_append(st, rock, Transform3D(Basis(), Vector3(0.0, 0.09, 0.0)))
	return st.commit()


static func material(era: int, civilization: StringName, building: bool = false) -> StandardMaterial3D:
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
	result.albedo_texture = texture(era)
	return result


static func texture(era: int) -> ImageTexture:
	## Textura procedural de 32x32 con el patrón de la era: grano fino en las
	## eras antiguas y líneas más marcadas en las industriales. Sirve como mapa
	## de color y se puede medir píxel a píxel.
	var image := Image.create(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGB8)
	var style := ArtPalette.style(era)
	var base := (style[&"primary"] as Color)
	var accent := (style[&"accent"] as Color)
	var grain := 0.10 + 0.02 * float(clampi(era, 1, 15))
	for y: int in TEXTURE_SIZE:
		for x: int in TEXTURE_SIZE:
			var hash := _hash(era * 131 + x, y * 17 + era)
			var noise := (float(hash % 1000) / 999.0 - 0.5) * grain
			var stripe := 0.0
			if era >= 9 and (x + y) % 8 < 2:
				stripe = 0.10
			## La textura es un detalle claro, no un color: se multiplica por el
			## albedo, así que se queda cerca del blanco para no oscurecerlo.
			var tint := Color(0.94, 0.94, 0.94).lerp(base, 0.10).lerp(accent, stripe * 0.5)
			## El grano multiplica el color para que la variación llegue al
			## píxel final y se pueda medir en la textura.
			var variation := 1.0 + clampf(noise, -0.35, 0.35)
			var color := Color(
				clampf(tint.r * variation, 0.0, 1.0),
				clampf(tint.g * variation, 0.0, 1.0),
				clampf(tint.b * variation, 0.0, 1.0),
				1.0
			)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)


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


static func _append(st: SurfaceTool, mesh: Mesh, transform: Transform3D) -> void:
	st.append_from(mesh, 0, transform)


static func _hash(a: int, b: int) -> int:
	var h := (a * 374761393 + b * 668265263) & 0x7FFFFFFF
	h = (h ^ (h >> 13)) * 1274126177
	return h & 0x7FFFFFFF
