class_name HealthBar
extends Node3D

## Barra de vida de una unidad o un edificio. Es presentación pura: lee la vida
## que ya calcula la simulación y no la modifica.
##
## Se dibuja plana sobre el suelo y no como cartel enfrentado a la cámara: la
## cámara de RTS mira desde arriba y un plano se lee mejor que un billboard, que
## se estrecha al inclinarse. El relleno crece desde el borde izquierdo para que
## el extremo de la barra no se mueva al bajar la vida; si se centrara, el
## jugador tendría que releer la barra en cada golpe.
##
## El color sale de la paleta de `GameSettings`, así que el modo daltónico
## cambia los tramos de verdad y no solo el ajuste guardado.

const WIDTH: float = 0.9
const HEIGHT: float = 0.12
const DEPTH_OFFSET: float = 0.01

## Umbrales de color. Por encima de 0.6 la vida va sobrada, entre 0.3 y 0.6
## está comprometida y por debajo de 0.3 está en peligro.
const WARN_RATIO: float = 0.6
const DANGER_RATIO: float = 0.3

## Margen para no considerar dañada una entidad con la vida redondeada al
## máximo; la simulación usa enteros y una división puede dar 0.9999.
const FULL_RATIO: float = 0.999

const BACKGROUND_COLOR := Color(0.05, 0.06, 0.08, 0.85)

var ratio: float = 1.0
var selected: bool = false
var colorblind_mode: StringName = GameSettings.COLORBLIND_OFF

var _background: MeshInstance3D
var _fill: MeshInstance3D
var _fill_material: StandardMaterial3D


## Tramo semántico de una proporción de vida. Se separa del color para poder
## probar la clasificación sin depender de la paleta activa.
static func color_role(value: float) -> StringName:
	if value > WARN_RATIO:
		return &"ok"
	if value > DANGER_RATIO:
		return &"warn"
	return &"danger"


## Color del tramo en la paleta pedida. Una vida sana no es verde por
## casualidad: usa el papel «ok» de la paleta, que en daltonismo es azul.
static func color_for(value: float, mode: StringName) -> Color:
	var palette := GameSettings.palette(mode)
	return palette.get(color_role(value), Color.WHITE)


## Una barra a plena vida solo se muestra si la entidad está seleccionada: así
## el mapa no se llena de barras y la selección sigue sirviendo para inspeccionar.
static func should_show(value: float, is_selected: bool) -> bool:
	return is_selected or value < FULL_RATIO


func setup(offset_y: float = 1.15) -> void:
	position.y = offset_y
	# El quad mira a +Z por defecto; girarlo sobre X lo deja plano mirando
	# hacia arriba, que es lo que ve la cámara de RTS.
	rotation.x = -PI / 2.0
	_background = _make_quad(BACKGROUND_COLOR, 1)
	_fill_material = StandardMaterial3D.new()
	_fill_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fill_material.albedo_color = color_for(ratio, colorblind_mode)
	_fill_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fill = _make_quad(BACKGROUND_COLOR, 2, _fill_material)
	# El relleno se dibuja por delante del fondo para que no haya parpadeo por
	# coincidencia de profundidad.
	_fill.position.z = DEPTH_OFFSET
	_refresh()


func _make_quad(color: Color, priority: int, material_override: StandardMaterial3D = null) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDTH, HEIGHT)
	mesh.mesh = quad
	var material := material_override
	if material == null:
		material = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = color
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = priority
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.custom_aabb = AABB(Vector3(-WIDTH, -HEIGHT, -0.1), Vector3(WIDTH * 2.0, HEIGHT * 2.0, 0.2))
	add_child(mesh)
	return mesh


func set_ratio(value: float) -> void:
	ratio = clampf(value, 0.0, 1.0)
	_refresh()


func set_selected(value: bool) -> void:
	selected = value
	_refresh()


func set_colorblind_mode(mode: StringName) -> void:
	colorblind_mode = mode
	_refresh()


## Ancho visible del relleno en unidades del mundo. Lo usa la propia barra y
## las pruebas, para no tener que leer la malla escalada.
func fill_width() -> float:
	return WIDTH * ratio


func _refresh() -> void:
	if _fill == null:
		return
	var visible_now := should_show(ratio, selected)
	visible = visible_now
	_background.visible = visible_now
	_fill.visible = visible_now and ratio > 0.0
	# El anclaje a la izquierda se consigue desplazando el centro del relleno
	# media anchura visible hacia la izquierda en vez de escalar desde el centro.
	_fill.scale.x = maxf(ratio, 0.0001)
	_fill.position.x = -WIDTH * 0.5 + fill_width() * 0.5
	_fill_material.albedo_color = color_for(ratio, colorblind_mode)
