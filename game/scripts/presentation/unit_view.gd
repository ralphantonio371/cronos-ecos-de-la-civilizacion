class_name UnitView
extends Node3D

## Representación de una unidad. Solo lee del estado de simulación.

var entity_id: int = 0
var target_position: Vector3 = Vector3.ZERO
var selected: bool = false

var _mesh: MeshInstance3D
var _selection_ring: MeshInstance3D
var _material: StandardMaterial3D
var _health_bar: HealthBar
## Color de bando puro, sin el matiz de era y civilización. Se conserva para
## poder volver a él y para comprobar que el bando sigue siendo reconocible.
var base_color: Color = Color.WHITE
## Altura de reposo de la malla, para que la animación sume sobre ella sin
## arrastrar el desplazamiento del cuadro anterior.
var _mesh_base_y: float = 0.0
var _is_building: bool = false
## Los nodos de recurso tienen su propio modelo y no cambian con la era.
var _is_resource: bool = false
## Huella en celdas del edificio, para escalar su modelo al tamaño real.
var _footprint: int = 1
## Era con la que se montó el modelo, que es la que anima la pose.
var _era_for_animation: int = 1
## Mallas de menor detalle para la distancia. Cada una se muestra en su tramo
## de distancia y Godot las intercambia solo, sin código por cuadro.
var _lod_meshes: Array[MeshInstance3D] = []
## Era y civilización con las que está montado el modelo ahora mismo. Sirve
## para no rehacer la malla en cada cuadro y para detectar un cambio de era.
var style_era: int = 0
var style_civilization: StringName = &""
## Rol con el que está montado el modelo. Cambia la silueta —no es lo mismo un
## aldeano que un jinete—, así que también obliga a rehacer la malla.
var style_role: StringName = &""
var style_unidad: StringName = &""
## Sombra de contacto: una mancha suave bajo la unidad que la asienta en el
## suelo. Sin ella la unidad parece flotar sobre el terreno.
var _contact_shadow: MeshInstance3D
## Cuerpo articulado: la raíz con las piezas de la unidad, y cada extremidad en
## su nodo para poder girarla en el paso y en el golpe. Cuando hay cuerpo
## articulado, la malla de una pieza queda oculta.
var _rig: Node3D
## Sprite direccional horneado. Cuando existe, sustituye a la malla y al
## cuerpo articulado: la imagen ya trae la luz y la sombra cocidas.
var _sprite: DirectionalSprite
## Piezas del cuerpo por nombre, con su posición de reposo. La pose se aplica
## como un giro sobre esa posición, así que hace falta recordarla: el vaivén del
## paso se suma a la altura de reposo, no la sustituye.
var _rig_pieces: Dictionary = {}
var _rig_rest: Dictionary = {}
## Primera pieza del cuerpo: es la que se informa como malla en dibujo.
var _rig_main: MeshInstance3D
var _rig_era: int = 0
var _rig_role: StringName = &""
## Banderín del edificio: el paño ondea con el tick. Un edificio quieto se lee
## como una caja; con la bandera moviéndose se lee como algo vivo.
var _banner: Node3D
var _banner_material: ShaderMaterial

## Distancias a las que la unidad cambia de nivel de detalle, en unidades de
## mundo (una celda del mapa mide una unidad).
const LOD_DISTANCE_1 := 26.0
const LOD_DISTANCE_2 := 55.0
## Velocidad con la que ondea el banderín, en radianes por tick.
const BANNER_SPEED := 0.40
const BANNER_SHADER := "res://shaders/banderin.gdshader"


func setup(team_color: Color) -> void:
	base_color = team_color
	_mesh = MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.28
	capsule.height = 0.9
	_mesh.mesh = capsule
	_material = StandardMaterial3D.new()
	_material.albedo_color = team_color
	_material.roughness = 0.7
	_mesh.material_override = _material
	_mesh.position.y = 0.45
	_mesh_base_y = 0.45
	add_child(_mesh)

	_add_selection_ring(0.36)
	_add_health_bar(1.15)
	_add_contact_shadow(0.42)


func setup_building(team_color: Color, footprint: int) -> void:
	## Los edificios se ven como bloques del tamaño de su huella en celdas.
	base_color = team_color
	_footprint = maxi(footprint, 1)
	var size := float(maxi(footprint, 1))
	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(size * 0.9, 1.4, size * 0.9)
	_mesh.mesh = box
	_material = StandardMaterial3D.new()
	_material.albedo_color = team_color.darkened(0.25)
	_material.roughness = 0.8
	_mesh.material_override = _material
	_mesh.position.y = 0.0
	_mesh_base_y = 0.0
	_is_building = true
	add_child(_mesh)
	_add_selection_ring(size * 0.62)
	# El bloque mide 1.4 de alto y está centrado en 0.7: la barra va por encima.
	_add_health_bar(1.75)
	_add_contact_shadow(size * 0.72)


func setup_resource(kind: StringName) -> void:
	## Los nodos de recursos usan el modelo de recurso de la biblioteca de arte:
	## una columna con remate propio por recurso, no el modelo de una unidad.
	_is_resource = true
	_mesh = MeshInstance3D.new()
	_mesh.mesh = ModelLibrary.resource_mesh(kind)
	_material = StandardMaterial3D.new()
	_material.albedo_color = _resource_color(kind)
	_material.roughness = 0.85
	_mesh.material_override = _material
	## El modelo de recurso crece desde el suelo, así que no lleva altura extra.
	_mesh.position.y = 0.0
	_mesh_base_y = 0.0
	add_child(_mesh)
	_add_selection_ring(0.55)


const STYLE_BLEND := 0.35


func apply_era_style(era: int, civilization: StringName, role: StringName = &"",
		unidad: StringName = &"") -> void:
	## Matiz de arte sobre el color de bando. La era y la civilización tiñen la
	## unidad, pero el bando manda: el resultado queda más cerca de su color de
	## equipo que de cualquier otro, para no romper la lectura del bando.
	if _material == null or _is_resource or not ArtPalette.has_era(era):
		return
	## Si la era y la civilización no cambiaron, el modelo ya está montado: no se
	## rehace la malla. Así se puede llamar en cada cuadro sin coste.
	var safe_role := ModelLibrary.normalize_role(role)
	if (era == style_era and civilization == style_civilization
			and safe_role == style_role and unidad == style_unidad):
		return
	## El modelo y el material salen de la biblioteca de arte; el color de bando
	## se mezcla encima para que la unidad siga siendo reconocible.
	_era_for_animation = era
	style_era = era
	style_civilization = civilization
	style_role = safe_role
	style_unidad = unidad
	## Si hay arte horneado para esta unidad y el modo sprite está encendido, se
	## usa el sprite direccional: es el aspecto de Age of Empires II, con la luz
	## ya cocida en la imagen. Si no hay atlas, se sigue con la malla de siempre.
	if not _is_building and SpriteLibrary.activo():
		var atlas := SpriteLibrary.atlas_unidad(era, civilization, safe_role, unidad)
		if atlas != null:
			_montar_sprite(atlas, era, safe_role)
			return
	_limpiar_sprite()
	var material := ModelLibrary.material(era, civilization, _is_building, wear_factor())
	material.albedo_color = base_color.lerp(material.albedo_color, STYLE_BLEND)
	_material = material
	_mesh.material_override = material
	if _is_building:
		_clear_rig()
		_mesh.visible = true
		_mesh.mesh = ModelLibrary.building_mesh(era)
		## La huella del edificio manda en el ancho: el modelo se escala en el
		## plano del suelo y conserva su altura real.
		var footprint_scale := maxf(float(_footprint), 1.0) / 2.4
		_mesh.scale = Vector3(footprint_scale, 1.0, footprint_scale)
		_build_banner(footprint_scale)
	elif ModelLibrary.has_rig(safe_role) and not _is_resource:
		## El rol tiene cuerpo articulado: se monta por piezas para poder animar
		## el paso y el golpe de verdad.
		_clear_banner()
		_build_rig(era, civilization, safe_role, material)
	else:
		_clear_rig()
		_clear_banner()
		_mesh.visible = true
		_mesh.mesh = ModelLibrary.unit_mesh(era, civilization, style_role)
	_setup_lods(era, material, civilization)


func _montar_sprite(atlas: SpriteAtlas, era: int, role: StringName) -> void:
	## Monta el sprite direccional y oculta la malla procedural. La altura sale
	## de la tabla de modelos para que el sprite ocupe lo mismo que la malla a la
	## que sustituye: si midiera distinto, las unidades parecerían de otra escala.
	if _sprite == null:
		_sprite = DirectionalSprite.new()
		add_child(_sprite)
	_clear_rig()
	_clear_banner()
	_mesh.visible = false
	for lod: MeshInstance3D in _lod_meshes:
		lod.visible = false
	var altura := ModelLibrary.unit_height(era)
	if ModelLibrary.ROLE_HEIGHT.has(role):
		altura *= float(ModelLibrary.ROLE_HEIGHT[role])
	_sprite.configurar(atlas, _animacion_inicial(atlas))
	_sprite.ajustar_altura(altura)
	_sprite.fijar_color_jugador(base_color)
	_sprite.visible = true
	_sprite.fijar_rumbo(0)


func _limpiar_sprite() -> void:
	## Apaga el sprite cuando la unidad vuelve a la malla procedural.
	if _sprite != null:
		_sprite.visible = false
	for lod: MeshInstance3D in _lod_meshes:
		lod.visible = true


func _animacion_inicial(atlas: SpriteAtlas) -> StringName:
	## Prefiere la animación de reposo; si el atlas no la trae, usa la primera.
	if atlas.tiene_animacion(&"idle"):
		return &"idle"
	return atlas.primera_animacion()


## Desgaste de esta unidad, entre 0 y casi 1, sacado de su identificador. Es
## estable: la misma unidad siempre sale igual de sucia, y dos unidades
## distintas casi nunca coinciden.
func wear_factor() -> float:
	return float(absi(entity_id * 2654435761) % 1000) / 1000.0


func contact_shadow() -> MeshInstance3D:
	return _contact_shadow


func _add_contact_shadow(radius: float) -> void:
	## Mancha radial oscura pegada al suelo, sin sombreado y sin proyectar
	## sombra propia. Es la sombra de contacto que ata la unidad al terreno.
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.0, 0.0, 0.0, 0.5))
	gradient.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2(radius * 2.0, radius * 2.0)
	plane.orientation = PlaneMesh.FACE_Y
	_contact_shadow = MeshInstance3D.new()
	_contact_shadow.mesh = plane
	_contact_shadow.material_override = material
	_contact_shadow.position = Vector3(0.0, 0.02, 0.0)
	_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_contact_shadow)


func _setup_lods(era: int, material: StandardMaterial3D, civilization: StringName) -> void:
	## Dos mallas de respaldo con menos triángulos, cada una visible a partir de
	## su distancia. Sustituyen al modelo completo cuando la unidad está lejos.
	for lod: MeshInstance3D in _lod_meshes:
		remove_child(lod)
		lod.queue_free()
	_lod_meshes.clear()
	if _mesh == null:
		return
	if _rig != null:
		## El cuerpo articulado se dibuja siempre completo: sus piezas son tan
		## pequeñas que un nivel de detalle menor no ahorraría nada legible, y
		## además hay que poder animarlas.
		_mesh.visibility_range_begin = 0.0
		_mesh.visibility_range_end = 0.0
		return
	for level: int in [1, 2]:
		var lod := MeshInstance3D.new()
		if _is_building:
			lod.mesh = ModelLibrary.building_mesh_lod(era, level)
		else:
			lod.mesh = ModelLibrary.unit_mesh_lod(era, level, civilization, style_role)
		lod.material_override = material
		lod.position.y = _mesh_base_y
		lod.scale = _mesh.scale
		lod.visibility_range_begin = LOD_DISTANCE_1 if level == 1 else LOD_DISTANCE_2
		lod.visibility_range_end = LOD_DISTANCE_2 if level == 1 else 0.0
		add_child(lod)
		_lod_meshes.append(lod)
	## La malla completa solo se dibuja hasta la primera distancia de cambio.
	_mesh.visibility_range_begin = 0.0
	_mesh.visibility_range_end = LOD_DISTANCE_1


func _build_rig(
	era: int, civilization: StringName, role: StringName, material: StandardMaterial3D
) -> void:
	## Monta el cuerpo por piezas. La raíz lleva la escala del rol y cada
	## extremidad cuelga de su articulación: las piernas de la raíz y los brazos
	## y la cabeza del torso, para que al inclinarse el cuerpo la cabeza y los
	## brazos lo acompañen.
	_clear_rig()
	var body := ModelLibrary.rig_body(era, civilization, role)
	if body.is_empty():
		return
	_rig = Node3D.new()
	var factor := float(body[&"scale"])
	_rig.scale = Vector3(factor, factor, factor)
	add_child(_rig)
	_rig_era = era
	_rig_role = role
	_mesh.visible = false
	for part: Dictionary in body[&"parts"]:
		var parent: Node3D = _rig
		var parent_name := part[&"parent"] as StringName
		if parent_name != &"" and _rig_pieces.has(parent_name):
			parent = _rig_pieces[parent_name] as Node3D
		var piece := _rig_piece(part[&"mesh"], material, part[&"position"], parent)
		var name := part[&"name"] as StringName
		_rig_pieces[name] = piece
		_rig_rest[name] = part[&"position"]
		if _rig_main == null:
			_rig_main = piece


func _build_banner(footprint_scale: float) -> void:
	## Banderín sobre la cumbre del edificio. El asta nace en el punto más alto del
	## modelo: puesta en una esquina quedaría flotando junto al faldón del tejado,
	## que es peor que no tener bandera.
	_clear_banner()
	if _mesh == null or _mesh.mesh == null:
		return
	var shader := load(BANNER_SHADER) as Shader
	if shader == null:
		return
	var box := _mesh.mesh.get_aabb()
	var pole_height := maxf(box.size.y * 0.42, 0.5)
	var length := maxf(box.size.x * footprint_scale * 0.55, 0.32)
	var cloth_height := pole_height * 0.40
	_banner = Node3D.new()
	_banner.position = Vector3(0.0, box.end.y - 0.02, 0.0)
	add_child(_banner)
	var pole := CylinderMesh.new()
	pole.top_radius = 0.016
	pole.bottom_radius = 0.024
	pole.height = pole_height
	pole.radial_segments = 6
	var rod := MeshInstance3D.new()
	rod.mesh = pole
	rod.material_override = _material
	rod.position.y = pole_height * 0.5
	_banner.add_child(rod)
	_banner_material = ShaderMaterial.new()
	_banner_material.shader = shader
	## La bandera lleva el color del bando: es lo que deja saber de quién es el
	## edificio de un vistazo, a la distancia a la que se juega.
	_banner_material.set_shader_parameter(&"cloth_color", base_color)
	var cloth := ModelLibrary.pennant_mesh(length, cloth_height)
	var flag := MeshInstance3D.new()
	flag.mesh = cloth
	flag.material_override = _banner_material
	## El paño nace en el propio asta —su malla arranca en el origen— y cuelga hacia
	## un lado con el ancho a lo largo de la fachada: de frente se ve la tela entera
	## y el ondeo se lee en el borde.
	flag.position = Vector3(0.0, pole_height - cloth_height * 0.5 - 0.02, 0.0)
	_banner.add_child(flag)


func _clear_banner() -> void:
	_banner_material = null
	if _banner == null:
		return
	remove_child(_banner)
	_banner.queue_free()
	_banner = null


func banner() -> Node3D:
	## Banderín del edificio, o nulo si no es un edificio.
	return _banner


func update_banner(tick: int) -> void:
	## La fase del ondeo sale del tick y del identificador: cada edificio ondea a
	## su aire y la misma bandera se ve igual en todos los clientes.
	if _banner_material == null:
		return
	var phase := float(maxi(tick, 0)) * BANNER_SPEED + float(absi(entity_id) % 7) * 0.9
	_banner_material.set_shader_parameter(&"phase", phase)


func _rig_piece(
	mesh: Mesh, material: StandardMaterial3D, offset: Vector3, parent: Node3D
) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = material
	piece.position = offset
	parent.add_child(piece)
	return piece


func _clear_rig() -> void:
	_rig_pieces.clear()
	_rig_rest.clear()
	_rig_main = null
	_rig_era = 0
	_rig_role = &""
	if _rig == null:
		return
	remove_child(_rig)
	_rig.queue_free()
	_rig = null


func rig() -> Node3D:
	## Raíz del cuerpo articulado, o nulo si la unidad se dibuja de una pieza.
	return _rig


func current_mesh() -> Mesh:
	## Malla que se está dibujando. Sirve para comprobar qué modelo quedó montado
	## y que no se rehace cuando no cambia la era.
	if _rig_main != null:
		return _rig_main.mesh
	return _mesh.mesh if _mesh != null else null


func albedo_color() -> Color:
	## Color visible actual de la malla. Sirve para comprobar el matiz de arte.
	return _material.albedo_color if _material != null else Color.WHITE


func _resource_color(kind: StringName) -> Color:
	match kind:
		&"wood":
			return Color(0.22, 0.45, 0.20)
		&"stone":
			return Color(0.55, 0.55, 0.58)
		&"gold":
			return Color(0.85, 0.70, 0.20)
		_:
			return Color(0.45, 0.45, 0.45)


func _add_selection_ring(radius: float) -> void:
	_selection_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = radius
	ring.outer_radius = radius + 0.1
	_selection_ring.mesh = ring
	var ring_material := StandardMaterial3D.new()
	ring_material.albedo_color = Color(0.95, 0.95, 0.35)
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_selection_ring.material_override = ring_material
	_selection_ring.position.y = 0.05
	_selection_ring.visible = false
	add_child(_selection_ring)


func _add_health_bar(offset_y: float) -> void:
	## Los nodos de recurso no llevan barra: no tienen vida que mostrar. Las
	## unidades y los edificios sí, porque el jugador necesita ver el daño.
	_health_bar = HealthBar.new()
	_health_bar.setup(offset_y)
	add_child(_health_bar)


func get_health_bar() -> HealthBar:
	return _health_bar


func set_selected(value: bool) -> void:
	selected = value
	if _selection_ring != null:
		_selection_ring.visible = value
	if _health_bar != null:
		_health_bar.set_selected(value)


func set_health_ratio(ratio: float) -> void:
	## Tinte de daño sobre la propia malla. Se conserva el color de bando y se
	## acerca al rojo oscuro según se pierde vida, sin llegar a borrarlo.
	if _material != null:
		_material.albedo_color = _material.albedo_color.lerp(Color(0.6, 0.1, 0.1), clampf(1.0 - ratio, 0.0, 0.75))
	if _health_bar != null:
		_health_bar.set_ratio(ratio)


func update_health(ratio: float, is_selected: bool) -> void:
	## Punto único de entrada del daño visible: tinte y barra salen del mismo
	## valor, para que no puedan contradecirse.
	if _health_bar == null:
		set_health_ratio(ratio)
		return
	_health_bar.set_colorblind_mode(GameSettings.active_colorblind_mode())
	_health_bar.set_selected(is_selected)
	set_health_ratio(ratio)


func health_ratio_from(entity: SimEntity) -> float:
	if entity.max_hp <= 0:
		return 0.0
	return clampf(float(entity.hp) / float(entity.max_hp), 0.0, 1.0)


func update_from(entity: SimEntity, delta: float, tick: int = -1) -> void:
	## Interpolación visual: la simulación va a 20 Hz y el render a más.
	target_position = Vector3(
		float(entity.position.x.raw) / 1000.0,
		0.0,
		float(entity.position.y.raw) / 1000.0
	)
	var weight := clampf(delta * 12.0, 0.0, 1.0)
	position = position.lerp(target_position, weight)
	var velocity := Vector2(
		float(entity.velocity.x.raw) / 1000.0,
		float(entity.velocity.y.raw) / 1000.0
	)
	if velocity.length_squared() > 0.01:
		var desired_yaw := atan2(velocity.x, velocity.y)
		rotation.y = lerp_angle(rotation.y, desired_yaw, clampf(delta * 10.0, 0.0, 1.0))
	var moving := velocity.length_squared() > 0.01
	if _sprite != null and _sprite.visible:
		## El sprite se elige por la dirección de avance y se anima con el reloj
		## real, no con el tick: la imagen ya viene horneada a pocos fotogramas.
		if moving:
			_sprite.fijar_direccion(Vector3(velocity.x, 0.0, velocity.y))
			if _sprite.atlas.tiene_animacion(&"walk"):
				_sprite.reproducir(&"walk")
		elif _sprite.atlas.tiene_animacion(&"idle"):
			_sprite.reproducir(&"idle")
		_sprite.avanzar(delta)
		## El nodo gira para mirar hacia donde camina, pero el sprite ya trae el
		## rumbo dibujado: se contrarresta el giro para que no se tuerza.
		_sprite.rotation.y = -rotation.y
	elif _rig != null and tick >= 0:
		_animate_rig(entity, tick, moving)
	elif _mesh != null and tick >= 0:
		# Animación procedural: sale del tick de simulación, no del reloj real.
		var pose := UnitAnimation.pose(
			_era_for_animation, tick, moving, entity.id
		)
		for mesh: MeshInstance3D in [_mesh] + _lod_meshes:
			mesh.position.y = _mesh_base_y + float(pose[&"bob"])
			mesh.rotation.x = float(pose[&"lean"])
			mesh.rotation.z = float(pose[&"swing"]) * 0.5
	if _is_building and tick >= 0:
		update_banner(tick)
	if _health_bar != null:
		# La barra es hija de la unidad, pero no debe girar con ella: se gira al
		# revés para que quede siempre alineada con el mundo y plana.
		_health_bar.rotation.y = -rotation.y
	update_health(health_ratio_from(entity), selected)


func _animate_rig(entity: SimEntity, tick: int, moving: bool) -> void:
	## Paso y golpe del cuerpo articulado. El avance del golpe sale del
	## enfriamiento de ataque de la simulación, así que dura lo que dura el
	## ataque real y no una animación inventada aparte.
	var attack := -1.0
	if entity.attack_target_id != 0:
		attack = UnitAnimation.attack_progress(
			entity.attack_cooldown_ticks, entity.attack_cooldown_remaining
		)
	pose_rig(tick, moving, attack)


func pose_rig(tick: int, moving: bool, attack: float = -1.0) -> void:
	## Aplica la pose del cuerpo articulado sin pasar por la simulación. Lo usan
	## las capturas y las pruebas para fijar un cuadro concreto del paso o del
	## golpe; en el juego la pose la pide `update_from` con el tick real.
	if _rig == null:
		return
	var pose := UnitAnimation.pose_body(
		_rig_role, _era_for_animation, tick, moving, entity_id, attack
	)
	var parts := pose[&"parts"] as Dictionary
	for name: StringName in parts:
		var piece := _rig_pieces.get(name) as Node3D
		if piece == null:
			continue
		var entry := parts[name] as Dictionary
		piece.rotation = entry[&"rotation"] as Vector3
		piece.position = (_rig_rest[name] as Vector3) + (entry[&"offset"] as Vector3)
	var root := pose[&"root"] as Vector3
	_rig.position.z = root.z
